#include "video_reader.h"

#include <mferror.h>

#include <cstring>

namespace video_reader {
namespace {

using Microsoft::WRL::ComPtr;

// Константы читателя в Windows SDK — значения отрицательного перечисления
// (0xFFFFFFFC): без явного приведения MSVC /W4 отказывает (C4245).
constexpr DWORD kVideoStream = static_cast<DWORD>(MF_SOURCE_READER_FIRST_VIDEO_STREAM);

// Насколько далеко вперёд кадры читаются подряд, без перемотки: перемотка
// декодирует от ключевого кадра (GOP бывает длинным), а лента редактора просит
// кадры по возрастанию — за один проход выходит быстрее. Дальше — перемотка.
constexpr int64_t kForwardWindowMs = 3000;

bool QuarterTurns(UINT32 rotation) { return rotation == 90 || rotation == 270; }

// Подтип дорожки → имя кодека контракта (пусто — неизвестен).
std::string CodecName(REFGUID subtype) {
  if (subtype == MFVideoFormat_H264) return "h264";
  if (subtype == MFVideoFormat_HEVC) return "hevc";
  if (subtype == MFVideoFormat_VP90) return "vp9";
  if (subtype == MFVideoFormat_AV1) return "av1";
  if (subtype == MFVideoFormat_MPEG2) return "mpeg2";
  if (subtype == MFVideoFormat_MP4V) return "mp4v";
  return std::string();
}

// Бит/с видеодорожки: из медиатипа (MF_MT_AVG_BITRATE); нет в файле — размер
// файла на длительность (звук входит, но порядок тот же).
int64_t Bitrate(IMFMediaType* native, const std::wstring& path,
                int64_t duration_ms) {
  UINT32 rate = 0;
  if (SUCCEEDED(native->GetUINT32(MF_MT_AVG_BITRATE, &rate)) && rate > 0) {
    return rate;
  }
  WIN32_FILE_ATTRIBUTE_DATA file{};
  if (!GetFileAttributesExW(path.c_str(), GetFileExInfoStandard, &file) ||
      duration_ms <= 0) {
    return 0;
  }
  const uint64_t bytes =
      (static_cast<uint64_t>(file.nFileSizeHigh) << 32) | file.nFileSizeLow;
  return static_cast<int64_t>(bytes * 8 * 1000 /
                              static_cast<uint64_t>(duration_ms));
}

// Шаг строк линейного буфера (без IMF2DBuffer). Шаг медиатипа верен не для
// всякого буфера: RGB32 видео-процессора читателя — ряды, выровненные до
// 64 байтов (1440 → 1472 при ширине 360), а MF_MT_DEFAULT_STRIDE сообщает шаг
// без выравнивания; явно запросить шаг процессор не даёт. Чтение по типу
// сдвигает каждую строку на разницу и вносит в кадр мусор заполнения — тонкие
// диагонали на ровном фоне (портретные 360 и 1080 пикселей; ширины 640 и 1920
// выровнены сами, дефекта не видно). Длина такого буфера — шаг на число строк,
// округленное вверх до 16; шаг выводится из неё: наименьший не меньше шага
// типа, при котором длина делится нацело на число строк от [height] до
// [height] + 63. Не вывёлся — шаг типа.
LONG BufferStride(DWORD length, UINT32 height, LONG type_stride) {
  const LONG magnitude = type_stride < 0 ? -type_stride : type_stride;
  LONG best = magnitude;
  for (UINT32 rows = height; rows < height + 64; rows++) {
    if (length % rows != 0) {
      continue;
    }
    const LONG pitch = static_cast<LONG>(length / rows);
    // Каждая строка несёт весь кадр — меньше шага типа не бывает.
    if (pitch >= magnitude && (best == magnitude || pitch < best)) {
      best = pitch;
    }
  }
  return type_stride < 0 ? -best : best;
}

// Строки кадра ([top] — верхняя, шаг [pitch], знак любой) лежат внутри буфера
// [start] длиной [length]: иначе чтение уходило бы за его пределы. Кадр
// обязан быть размера медиатипа, но читатель этого не гарантирует.
bool RowsFit(const BYTE* start, size_t length, const BYTE* top, LONG pitch,
             UINT32 width, UINT32 height) {
  if (top < start) {
    return false;
  }
  const size_t offset = static_cast<size_t>(top - start);
  const size_t row = static_cast<size_t>(width) * 4;
  if (height == 0) {
    return offset <= length;
  }
  const size_t between = static_cast<size_t>(pitch < 0 ? -pitch : pitch) * (height - 1);
  const size_t down = pitch < 0 ? 0 : between;
  // Отрицательный шаг: верхняя строка в конце, нижние — выше неё.
  const size_t up = pitch < 0 ? between : 0;
  return up <= offset && offset + down + row <= length;
}

// Кадр [source] (верхняя строка, между строками [pitch] байт — знак любой)
// → [rgb] сверху вниз в показываемой ориентации: поворот на [rotation] по
// часовой. Точка (x, y) переходит в (высота − 1 − y, x) при 90° и в
// (y, ширина − 1 − x) при 270°.
void Rotate(const BYTE* source, LONG pitch, UINT32 width, UINT32 height,
            UINT32 rotation, std::vector<uint8_t>* rgb) {
  const UINT32 out_width = QuarterTurns(rotation) ? height : width;
  // Без поворота кадр копируется строками (по пикселю — только с поворотом).
  if (rotation == 0) {
    rgb->assign(static_cast<size_t>(width) * height * 4, 0);
    for (UINT32 y = 0; y < height; y++) {
      std::memcpy(rgb->data() + static_cast<size_t>(y) * width * 4,
                  source + static_cast<LONG>(y) * pitch, static_cast<size_t>(width) * 4);
    }
    return;
  }
  rgb->assign(static_cast<size_t>(width) * height * 4, 0);
  for (UINT32 y = 0; y < height; y++) {
    const BYTE* from = source + static_cast<LONG>(y) * pitch;
    for (UINT32 x = 0; x < width; x++) {
      UINT32 out_x = x;
      UINT32 out_y = y;
      if (rotation == 90) {
        out_x = height - 1 - y;
        out_y = x;
      } else if (rotation == 180) {
        out_x = width - 1 - x;
        out_y = height - 1 - y;
      } else if (rotation == 270) {
        out_x = y;
        out_y = width - 1 - x;
      }
      std::memcpy(
          rgb->data() + (static_cast<size_t>(out_y) * out_width + out_x) * 4,
          from + static_cast<size_t>(x) * 4, 4);
    }
  }
}

}  // namespace

Reader::~Reader() = default;

std::unique_ptr<Reader> Reader::Open(const std::wstring& path, bool decode,
                                     HRESULT* error) {
  *error = S_OK;
  std::unique_ptr<Reader> reader(new Reader());
  ComPtr<IMFAttributes> attributes;
  HRESULT hr = MFCreateAttributes(&attributes, 2);
  // Декодер → RGB32 превращает сам читатель (цветовое преобразование).
  if (SUCCEEDED(hr)) {
    hr = attributes->SetUINT32(MF_SOURCE_READER_ENABLE_VIDEO_PROCESSING, TRUE);
  }
  // Устройства D3D у читателя нет — аппаратный декодер всё равно недоступен;
  // не тратим время на его поиск.
  if (SUCCEEDED(hr)) {
    hr = attributes->SetUINT32(MF_SOURCE_READER_DISABLE_DXVA, TRUE);
  }
  ComPtr<IMFSourceReader> source;
  if (SUCCEEDED(hr)) {
    hr = MFCreateSourceReaderFromURL(path.c_str(), attributes.Get(), &source);
  }
  // Только видеодорожка: звук для кадров и свойств не нужен.
  if (SUCCEEDED(hr)) {
    hr = source->SetStreamSelection(static_cast<DWORD>(MF_SOURCE_READER_ALL_STREAMS), FALSE);
  }
  if (SUCCEEDED(hr)) {
    hr = source->SetStreamSelection(kVideoStream, TRUE);
  }
  ComPtr<IMFMediaType> native;
  if (SUCCEEDED(hr)) {
    hr = source->GetNativeMediaType(kVideoStream, 0, &native);
  }
  UINT64 frame_size = 0;
  if (SUCCEEDED(hr)) {
    hr = native->GetUINT64(MF_MT_FRAME_SIZE, &frame_size);
  }
  if (FAILED(hr)) {
    *error = hr;
    return nullptr;
  }

  Info& info = reader->info_;
  UINT32 rotation = MFVideoRotationFormat_0;
  native->GetUINT32(MF_MT_VIDEO_ROTATION, &rotation);
  // Значения перечисления — сами углы.
  info.rotation = rotation;
  info.coded_rotation = rotation;
  info.coded_width = static_cast<UINT32>(frame_size >> 32);
  info.coded_height = static_cast<UINT32>(frame_size & 0xffffffff);
  info.width = QuarterTurns(info.rotation) ? info.coded_height : info.coded_width;
  info.height = QuarterTurns(info.rotation) ? info.coded_width : info.coded_height;

  UINT64 frame_rate = 0;
  if (SUCCEEDED(native->GetUINT64(MF_MT_FRAME_RATE, &frame_rate))) {
    const UINT32 denominator = static_cast<UINT32>(frame_rate & 0xffffffff);
    if (denominator > 0) {
      info.fps = static_cast<double>(static_cast<UINT32>(frame_rate >> 32)) /
                 denominator;
    }
  }
  GUID subtype{};
  if (SUCCEEDED(native->GetGUID(MF_MT_SUBTYPE, &subtype))) {
    info.codec = CodecName(subtype);
  }
  PROPVARIANT duration{};
  HRESULT duration_hr = source->GetPresentationAttribute(
      static_cast<DWORD>(MF_SOURCE_READER_MEDIASOURCE), MF_PD_DURATION, &duration);
  if (FAILED(duration_hr) || duration.vt != VT_UI8 ||
      duration.uhVal.QuadPart == 0) {
    // Длительности файла нет — длительность дорожки.
    PropVariantClear(&duration);
    duration_hr = source->GetPresentationAttribute(kVideoStream, MF_PD_DURATION,
                                                   &duration);
  }
  if (SUCCEEDED(duration_hr) && duration.vt == VT_UI8) {
    info.duration_ms = static_cast<int64_t>(duration.uhVal.QuadPart / 10000);
  }
  PropVariantClear(&duration);
  info.bitrate = Bitrate(native.Get(), path, info.duration_ms);

  reader->reader_ = source;
  if (!decode) {
    return reader;
  }

  ComPtr<IMFMediaType> rgb;
  hr = MFCreateMediaType(&rgb);
  if (SUCCEEDED(hr)) {
    hr = rgb->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video);
  }
  if (SUCCEEDED(hr)) {
    hr = rgb->SetGUID(MF_MT_SUBTYPE, MFVideoFormat_RGB32);
  }
  if (SUCCEEDED(hr)) {
    hr = source->SetCurrentMediaType(kVideoStream, nullptr, rgb.Get());
  }
  ComPtr<IMFMediaType> current;
  UINT64 output_size = 0;
  if (SUCCEEDED(hr)) {
    hr = source->GetCurrentMediaType(kVideoStream, &current);
  }
  if (SUCCEEDED(hr)) {
    hr = current->GetUINT64(MF_MT_FRAME_SIZE, &output_size);
  }
  if (FAILED(hr)) {
    // Декодера для этого кодека в системе нет (HEVC без «Расширений видео
    // HEVC») или декодер не встал — свойства читателя остаются верны.
    reader->decoder_error_ = hr;
    return reader;
  }
  reader->output_width_ = static_cast<UINT32>(output_size >> 32);
  reader->output_height_ = static_cast<UINT32>(output_size & 0xffffffff);
  INT32 stride = 0;
  current->GetUINT32(MF_MT_DEFAULT_STRIDE, reinterpret_cast<UINT32*>(&stride));
  reader->output_stride_ = stride != 0 ? stride
                                       : static_cast<INT32>(reader->output_width_) * 4;
  // Поворот из метаданных обработчик читателя к кадру не применяет — атрибут
  // остаётся на выходном типе; кадр поворачивается здесь. (Пропал атрибут —
  // значит применён.)
  UINT32 output_rotation = MFVideoRotationFormat_0;
  current->GetUINT32(MF_MT_VIDEO_ROTATION, &output_rotation);
  reader->output_rotated_ = output_rotation == 0;
  reader->decodable_ = true;
  return reader;
}

bool Reader::FrameAt(int64_t ms, int64_t tolerance_ms, Frame* frame) {
  last_error_ = S_OK;
  if (!decodable_) {
    last_error_ = decoder_error_ != S_OK ? decoder_error_ : E_FAIL;
    return false;
  }
  // Цель впереди недалеко от последнего прочитанного кадра — читаем дальше
  // без перемотки (кадры пойдут по возрастанию); иначе перемотка.
  const bool forward =
      position_ms_ >= 0 && ms >= position_ms_ && ms - position_ms_ <= kForwardWindowMs;
  if (!forward && !Seek(ms)) {
    return false;
  }
  const int64_t earliest = ms - tolerance_ms;
  HRESULT hr = S_OK;
  for (int guard = 0; guard < 10000; guard++) {
    DWORD flags = 0;
    INT64 time = 0;
    ComPtr<IMFSample> sample;
    hr = reader_->ReadSample(kVideoStream, 0, nullptr, &flags, &time, &sample);
    if (FAILED(hr)) {
      last_error_ = hr;
      return false;
    }
    if (flags & MF_SOURCE_READERF_ERROR) {
      // Причина декодирования читатель не сообщает.
      last_error_ = MF_E_UNEXPECTED;
      return false;
    }
    if (sample != nullptr) {
      if (!TakeFrame(sample.Get(), frame)) {
        return false;
      }
      frame->time_ms = time / 10000;
      position_ms_ = frame->time_ms;
      if (frame->time_ms >= earliest) {
        return true;
      }
    }
    if (flags & MF_SOURCE_READERF_ENDOFSTREAM) {
      // Момент за концом файла: последний декодированный кадр; нет и его —
      // файл не декодируется.
      if (!frame->rgb.empty()) {
        return true;
      }
      last_error_ = MF_E_END_OF_STREAM;
      return false;
    }
  }
  last_error_ = E_FAIL;
  return false;
}

bool Reader::Seek(int64_t ms) {
  last_error_ = S_OK;
  if (!decodable_) {
    last_error_ = decoder_error_ != S_OK ? decoder_error_ : E_FAIL;
    return false;
  }
  // Позиция — в 100-наносекундных единицах.
  PROPVARIANT position{};
  position.vt = VT_I8;
  position.hVal.QuadPart = ms * 10000;
  const HRESULT seek = reader_->SetCurrentPosition(GUID_NULL, position);
  if (FAILED(seek)) {
    last_error_ = seek;
    return false;
  }
  // Первый кадр после перемотки считается первым.
  position_ms_ = -1;
  return true;
}

bool Reader::NextFrame(Frame* frame) {
  last_error_ = S_OK;
  if (!decodable_) {
    last_error_ = decoder_error_ != S_OK ? decoder_error_ : E_FAIL;
    return false;
  }
  for (int guard = 0; guard < 10000; guard++) {
    DWORD flags = 0;
    INT64 time = 0;
    ComPtr<IMFSample> sample;
    const HRESULT hr =
        reader_->ReadSample(kVideoStream, 0, nullptr, &flags, &time, &sample);
    if (FAILED(hr)) {
      last_error_ = hr;
      return false;
    }
    if (flags & MF_SOURCE_READERF_ERROR) {
      // Причина декодирования читатель не сообщает.
      last_error_ = MF_E_UNEXPECTED;
      return false;
    }
    if (sample != nullptr) {
      if (!TakeFrame(sample.Get(), frame)) {
        return false;
      }
      frame->time_ms = time / 10000;
      position_ms_ = frame->time_ms;
      return true;
    }
    if (flags & MF_SOURCE_READERF_ENDOFSTREAM) {
      return false;
    }
  }
  last_error_ = E_FAIL;
  return false;
}

bool Reader::TakeFrame(IMFSample* sample, Frame* frame) {
  ComPtr<IMFMediaBuffer> buffer;
  HRESULT hr = sample->ConvertToContiguousBuffer(&buffer);
  if (FAILED(hr)) {
    last_error_ = hr;
    return false;
  }
  const UINT32 width = output_width_;
  const UINT32 height = output_height_;
  if (width == 0 || height == 0) {
    last_error_ = MF_E_UNEXPECTED;
    return false;
  }
  const UINT32 rotation = output_rotated_ ? 0 : info_.rotation;

  // Поверхность (IMF2DBuffer2): верхняя строка и шаг между строками, знак
  // любой. Иначе линейный буфер: шаг строк — по длине буфера (BufferStride),
  // знак — как у шага медиатипа: отрицательный — кадр снизу вверх, верхняя
  // строка в конце, следующая ниже — на |шаг| меньше.
  ComPtr<IMF2DBuffer2> surface;
  BYTE* scanline = nullptr;
  LONG pitch = 0;
  BYTE* start = nullptr;
  DWORD buffer_length = 0;
  if (SUCCEEDED(buffer.As(&surface)) &&
      SUCCEEDED(surface->Lock2DSize(static_cast<MF2DBuffer_LockFlags>(0),
                                    &scanline, &pitch, &start, &buffer_length))) {
    if (RowsFit(start, buffer_length, scanline, pitch, width, height)) {
      Rotate(scanline, pitch, width, height, rotation, &frame->rgb);
    } else {
      last_error_ = MF_E_UNEXPECTED;
    }
    surface->Unlock2D();
    if (last_error_ != S_OK) {
      return false;
    }
  } else {
    BYTE* bytes = nullptr;
    DWORD capacity = 0;
    DWORD length = 0;
    hr = buffer->Lock(&bytes, &capacity, &length);
    if (FAILED(hr)) {
      last_error_ = hr;
      return false;
    }
    const LONG stride = BufferStride(length, height, output_stride_);
    const BYTE* top =
        stride < 0
            ? bytes + static_cast<size_t>(height - 1) * static_cast<size_t>(-stride)
            : bytes;
    if (RowsFit(bytes, length, top, stride, width, height)) {
      Rotate(top, stride, width, height, rotation, &frame->rgb);
    } else {
      // Шаг не вывёлся (буфер короче кадра) — читать нечего.
      last_error_ = MF_E_UNEXPECTED;
    }
    buffer->Unlock();
    if (last_error_ != S_OK) {
      return false;
    }
  }
  frame->width = QuarterTurns(rotation) ? height : width;
  frame->height = QuarterTurns(rotation) ? width : height;
  return true;
}

}  // namespace video_reader
