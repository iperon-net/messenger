#include "video_compressor.h"

#include <codecapi.h>
#include <icodecapi.h>
#include <mfapi.h>
#include <mferror.h>
#include <mfidl.h>
#include <mfobjects.h>
#include <mfreadwrite.h>
#include <wrl/client.h>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <limits>
#include <memory>
#include <utility>

#include "video_reader.h"

namespace video_compressor {
namespace {

using Microsoft::WRL::ComPtr;
using video_reader::Reader;

// Константы читателя — значения отрицательного перечисления (0xFFFFFFFC):
// без явного приведения MSVC /W4 отказывает (C4245).
constexpr DWORD kReaderAudio = static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM);
constexpr DWORD kAllStreams = static_cast<DWORD>(MF_SOURCE_READER_ALL_STREAMS);

// Звук на выходе — как на iOS: AAC 44,1 кГц, стерео, 128 кбит/с.
constexpr UINT32 kAudioRate = 44100;
constexpr UINT32 kAudioChannels = 2;
constexpr UINT32 kAudioBytesPerSecond = 128000 / 8;

// Опорные кадры — каждые 2 с: обложки и лента редактора читают результат.
constexpr double kKeyframeSeconds = 2.0;

// Минимальная сторона кадра на выходе: кодировщику нужны разумные размеры.
constexpr int kMinFrameSide = 32;

// Длительность клипа, у которого файл её не сообщает: сутки от начала клипа
// (дальше файла всё равно нет).
constexpr int64_t kMaxUnknownDurationMs = 86400000;

std::string Hex(HRESULT value) {
  char text[16];
  std::snprintf(text, sizeof(text), "0x%08X", static_cast<unsigned int>(value));
  return text;
}

// Диагностика: IPERON_VIDEO_TRACE=1 — шаги с затратами времени в stderr
// (сколько декодируется, перекадрируется и кодируется кадр; где стоит сжатие).
bool Tracing() {
  static const bool tracing = GetEnvironmentVariableW(L"IPERON_VIDEO_TRACE", nullptr, 0) > 0;
  return tracing;
}

int64_t NowMs() {
  return std::chrono::duration_cast<std::chrono::milliseconds>(
             std::chrono::steady_clock::now().time_since_epoch())
      .count();
}

void Trace(const char* what, int64_t since_ms) {
  if (!Tracing()) {
    return;
  }
  std::fprintf(stderr, "video compress: %s %lld ms\n", what,
               static_cast<long long>(NowMs() - since_ms));
}

// Диагностика: IPERON_VIDEO_DUMP=<файл> — первый кадр на входе кодировщика
// сырым NV12 (ширина × высота × 3/2 байта; ffmpeg -f rawvideo -pix_fmt nv12),
// чтобы отличить кривую конверсию от кривого кодировщика.
void DumpFrame(const std::vector<uint8_t>& nv12, uint32_t width, uint32_t height) {
  wchar_t path[MAX_PATH * 2]{};
  const DWORD length = GetEnvironmentVariableW(L"IPERON_VIDEO_DUMP", path, MAX_PATH * 2);
  if (length == 0 || length >= MAX_PATH * 2) {
    return;
  }
  SetEnvironmentVariableW(L"IPERON_VIDEO_DUMP", nullptr);  // один раз
  FILE* file = nullptr;
  if (_wfopen_s(&file, path, L"wb") != 0 || file == nullptr) {
    return;
  }
  std::fwrite(nv12.data(), 1, nv12.size(), file);
  std::fclose(file);
  std::fprintf(stderr, "video compress: dumped %ux%u NV12 frame to %ls\n", width, height, path);
}

// Файл результата прочь — и после сбоя тоже. Кодировщик отпускает его не сразу
// (рабочие потоки sink writer'а доживают свои ссылки), поэтому с повторами.
void DeleteOutput(const std::wstring& path) {
  for (int attempt = 0; attempt < 40; attempt++) {
    if (DeleteFileW(path.c_str()) || GetLastError() == ERROR_FILE_NOT_FOUND) {
      return;
    }
    Sleep(25);
  }
}

// Чётная сторона для кодека, не меньше 2 (как even() в VideoCompressor.swift).
int Even(double value) {
  return std::max(2, static_cast<int>(std::lround(value)) & ~1);
}

// Медиатип: каждая установка несёт сбой предыдущей.
class MediaType {
 public:
  MediaType() { hr_ = MFCreateMediaType(&type_); }
  MediaType& Guid(REFGUID key, REFGUID value) {
    if (SUCCEEDED(hr_)) hr_ = type_->SetGUID(key, value);
    return *this;
  }
  MediaType& UInt32(REFGUID key, UINT32 value) {
    if (SUCCEEDED(hr_)) hr_ = type_->SetUINT32(key, value);
    return *this;
  }
  MediaType& UInt64(REFGUID key, UINT64 value) {
    if (SUCCEEDED(hr_)) hr_ = type_->SetUINT64(key, value);
    return *this;
  }
  HRESULT hr() const { return hr_; }
  IMFMediaType* Get() const { return type_.Get(); }

 private:
  ComPtr<IMFMediaType> type_;
  HRESULT hr_ = S_OK;
};

// ---------------------------------------------------------------------------
// Кадрирование, уменьшение, поворот и отражение
// ---------------------------------------------------------------------------

// Веса ресэмплинга — фиксированная точка.
constexpr int kFixed = 1 << 14;

// Одна ось: для каждого выходного пикселя — номер первого исходного и
// [count] весов с суммой kFixed. Фильтр треугольный, опорка растянута
// пропорционально сжатию: при уменьшении усредняет все исходные пиксели под
// выходным — без ступенчатости.
struct Axis {
  std::vector<int> starts;
  std::vector<int16_t> weights;
  int count = 0;
};

// [origin] — начало вырезаемого отрезка в исходных пикселях (дробное),
// [source_length] — его длина, [dest_length] — выходная.
Axis MakeAxis(double origin, double source_length, int dest_length) {
  Axis axis;
  const double ratio = source_length / dest_length;
  axis.count = std::max(1, static_cast<int>(std::ceil(ratio * 2)) + 1);
  axis.starts.resize(static_cast<size_t>(dest_length));
  axis.weights.resize(static_cast<size_t>(dest_length) * static_cast<size_t>(axis.count));
  std::vector<double> raw(static_cast<size_t>(axis.count));
  for (int i = 0; i < dest_length; i++) {
    const double center = origin + (i + 0.5) * ratio;
    const int start = static_cast<int>(std::floor(center - ratio));
    double sum = 0;
    for (int k = 0; k < axis.count; k++) {
      // Центр исходного пикселя k — в k + 0.5.
      raw[static_cast<size_t>(k)] =
          std::max(0.0, 1.0 - std::fabs(start + k + 0.5 - center) / ratio);
      sum += raw[static_cast<size_t>(k)];
    }
    axis.starts[static_cast<size_t>(i)] = start;
    int largest = 0;
    int assigned = 0;
    int16_t* weights = axis.weights.data() + static_cast<size_t>(i) * static_cast<size_t>(axis.count);
    for (int k = 0; k < axis.count; k++) {
      const int weight = static_cast<int>(std::lround(raw[static_cast<size_t>(k)] / sum * kFixed));
      weights[k] = static_cast<int16_t>(weight);
      assigned += weight;
      if (weight > weights[largest]) {
        largest = k;
      }
    }
    // Остаток округления — самому большому весу: сумма ровно kFixed.
    weights[largest] = static_cast<int16_t>(weights[largest] + kFixed - assigned);
  }
  return axis;
}

// Кадр RGB32 (BGRX, показываемая ориентация) → NV12. Всё осевое: вырезание и
// масштаб — разделимые оси, поворот кратно 90° и отражение — перенумерация
// пикселей.
class Reframer {
 public:
  Reframer(uint32_t width, uint32_t height, const std::vector<double>& crop,
           int64_t short_side, int64_t rotation, bool mirror)
      : source_width_(static_cast<int>(width)), source_height_(static_cast<int>(height)) {
    // Вырез — в пикселях показываемого кадра, внутри кадра.
    const double full_width = static_cast<double>(width);
    const double full_height = static_cast<double>(height);
    crop_x_ = crop.empty() ? 0 : crop[0] * full_width;
    crop_y_ = crop.empty() ? 0 : crop[1] * full_height;
    crop_w_ = crop.empty() ? full_width : std::max(1.0, crop[2] * full_width);
    crop_h_ = crop.empty() ? full_height : std::max(1.0, crop[3] * full_height);
    crop_x_ = std::min(std::max(crop_x_, 0.0), full_width - 1.0);
    crop_y_ = std::min(std::max(crop_y_, 0.0), full_height - 1.0);
    crop_w_ = std::min(crop_w_, full_width - crop_x_);
    crop_h_ = std::min(crop_h_, full_height - crop_y_);

    // Меньший кадр не растягивается; стороны чётные — и после поворота.
    const double shortest = std::min(crop_w_, crop_h_);
    const double scale =
        short_side > 0 ? std::min(1.0, static_cast<double>(short_side) / shortest) : 1.0;
    crop_width_ = std::max(kMinFrameSide, Even(crop_w_ * scale));
    crop_height_ = std::max(kMinFrameSide, Even(crop_h_ * scale));

    horizontal_ = MakeAxis(crop_x_, crop_w_, crop_width_);
    vertical_ = MakeAxis(crop_y_, crop_h_, crop_height_);
    // Строки исходного кадра, до которых дотягивается вертикальный фильтр.
    row_begin_ = std::max(0, static_cast<int>(std::floor(crop_y_ - 1.0)));
    row_end_ = std::min(source_height_, static_cast<int>(std::ceil(crop_y_ + crop_h_ + 1.0)));

    int turns = static_cast<int>((rotation % 360 + 360) % 360);
    turns = static_cast<int>(std::lround(turns / 90.0) * 90) % 360;
    rotation_ = turns;
    mirror_ = mirror;
    const bool quarter = turns == 90 || turns == 270;
    width_ = static_cast<uint32_t>(quarter ? crop_height_ : crop_width_);
    height_ = static_cast<uint32_t>(quarter ? crop_width_ : crop_height_);
  }

  uint32_t width() const { return width_; }
  uint32_t height() const { return height_; }

  // Размер кадра, на который настроен: кадр иного размера обрабатывать нельзя.
  uint32_t source_width() const { return static_cast<uint32_t>(source_width_); }
  uint32_t source_height() const { return static_cast<uint32_t>(source_height_); }

  // Кадр [rgb] (строки сверху вниз, [stride] байт между ними) → [nv12]
  // (ширина × высота × 3/2 байта: Y, затем UV чередованием).
  void Render(const uint8_t* rgb, size_t stride, std::vector<uint8_t>* nv12) const {
    const int crop_w = crop_width_;
    const int crop_h = crop_height_;
    const int rows = row_end_ - row_begin_;
    const size_t row_bytes = static_cast<size_t>(crop_w) * 3;

    // 1. Горизонтально: нужные строки → RGB, по 3 байта на пиксель.
    rows_.assign(static_cast<size_t>(rows) * row_bytes, 0);
    for (int r = 0; r < rows; r++) {
      const uint8_t* from = rgb + static_cast<size_t>(row_begin_ + r) * stride;
      uint8_t* to = rows_.data() + static_cast<size_t>(r) * row_bytes;
      for (int x = 0; x < crop_w; x++, to += 3) {
        const int16_t* weights =
            horizontal_.weights.data() + static_cast<size_t>(x) * static_cast<size_t>(horizontal_.count);
        int b = kFixed / 2;
        int g = kFixed / 2;
        int rr = kFixed / 2;
        for (int k = 0; k < horizontal_.count; k++) {
          int index = horizontal_.starts[static_cast<size_t>(x)] + k;
          index = std::min(std::max(index, 0), source_width_ - 1);
          const uint8_t* p = from + static_cast<size_t>(index) * 4;
          b += weights[k] * p[0];
          g += weights[k] * p[1];
          rr += weights[k] * p[2];
        }
        // Округление — уже в начальном значении; второй раз 255 превратилось
        // бы в 256 и обнулилось в uint8_t (яркие цвета выходили чёрными).
        to[0] = static_cast<uint8_t>(b >> 14);
        to[1] = static_cast<uint8_t>(g >> 14);
        to[2] = static_cast<uint8_t>(rr >> 14);
      }
    }

    // 2. Вертикально: RGB-кадр crop_w × crop_h. Накопление — строка целых
    // чисел, строки читаются подряд.
    frame_.assign(static_cast<size_t>(crop_h) * row_bytes, 0);
    accum_.assign(row_bytes, 0);
    for (int y = 0; y < crop_h; y++) {
      const int16_t* weights =
          vertical_.weights.data() + static_cast<size_t>(y) * static_cast<size_t>(vertical_.count);
      std::fill(accum_.begin(), accum_.end(), kFixed / 2);
      for (int k = 0; k < vertical_.count; k++) {
        // Номера строк фильтра — в исходном кадре, буфер начинается с
        // [row_begin_].
        int row = vertical_.starts[static_cast<size_t>(y)] + k - row_begin_;
        row = std::min(std::max(row, 0), rows - 1);
        const uint8_t* from = rows_.data() + static_cast<size_t>(row) * row_bytes;
        const int weight = weights[k];
        for (size_t i = 0; i < row_bytes; i++) {
          accum_[i] += weight * from[i];
        }
      }
      uint8_t* to = frame_.data() + static_cast<size_t>(y) * row_bytes;
      for (size_t i = 0; i < row_bytes; i++) {
        to[i] = static_cast<uint8_t>(accum_[i] >> 14);
      }
    }

    // 3. Поворот и отражение + RGB → NV12 (блоками 2×2: стороны чётные).
    nv12->assign(static_cast<size_t>(width_) * height_ * 3 / 2, 0);
    uint8_t* y_plane = nv12->data();
    uint8_t* uv_plane = y_plane + static_cast<size_t>(width_) * height_;
    const int half_width = static_cast<int>(width_) / 2;
    const int half_height = static_cast<int>(height_) / 2;
    for (int by = 0; by < half_height; by++) {
      for (int bx = 0; bx < half_width; bx++) {
        int u_sum = 0;
        int v_sum = 0;
        for (int dy = 0; dy < 2; dy++) {
          for (int dx = 0; dx < 2; dx++) {
            const int ox = bx * 2 + dx;
            const int oy = by * 2 + dy;
            // Точка выходного кадра → точка до поворота и отражения.
            int u = ox;
            int v = oy;
            if (rotation_ == 90) {
              u = oy;
              v = crop_h - 1 - ox;
            } else if (rotation_ == 180) {
              u = crop_w - 1 - ox;
              v = crop_h - 1 - oy;
            } else if (rotation_ == 270) {
              u = crop_w - 1 - oy;
              v = ox;
            }
            if (mirror_) {
              u = crop_w - 1 - u;
            }
            // BT.601, ограниченный диапазон.
            const uint8_t* p = frame_.data() + (static_cast<size_t>(v) * crop_w + u) * 3;
            const int b = p[0];
            const int g = p[1];
            const int r = p[2];
            y_plane[static_cast<size_t>(oy) * width_ + ox] =
                static_cast<uint8_t>(((66 * r + 129 * g + 25 * b + 128) >> 8) + 16);
            u_sum += ((-38 * r - 74 * g + 112 * b + 128) >> 8) + 128;
            v_sum += ((112 * r - 94 * g - 18 * b + 128) >> 8) + 128;
          }
        }
        uint8_t* uv = uv_plane + (static_cast<size_t>(by) * half_width + bx) * 2;
        uv[0] = static_cast<uint8_t>((u_sum + 2) >> 2);
        uv[1] = static_cast<uint8_t>((v_sum + 2) >> 2);
      }
    }
  }

 private:
  int source_width_ = 0;
  int source_height_ = 0;

  // Вырез в пикселях исходного кадра.
  double crop_x_ = 0;
  double crop_y_ = 0;
  double crop_w_ = 0;
  double crop_h_ = 0;

  // Кадрированный и уменьшенный кадр до поворота.
  int crop_width_ = 0;
  int crop_height_ = 0;
  Axis horizontal_;
  Axis vertical_;
  int row_begin_ = 0;
  int row_end_ = 0;
  int rotation_ = 0;
  bool mirror_ = false;
  uint32_t width_ = 0;
  uint32_t height_ = 0;

  // Промежуточные буферы — одни на все кадры.
  mutable std::vector<uint8_t> rows_;
  mutable std::vector<uint8_t> frame_;
  mutable std::vector<int> accum_;
};

// ---------------------------------------------------------------------------
// Звук
// ---------------------------------------------------------------------------

// Линейная передискретизация стерео подряд идущими блоками: выходной сэмпл
// между соседними входными кадрами, состояние — между блоками.
class StereoResampler {
 public:
  StereoResampler(uint32_t from, uint32_t to) : step_(static_cast<double>(from) / to) {}

  void Feed(const std::vector<int16_t>& stereo, std::vector<int16_t>* out) {
    const size_t frames = stereo.size() / 2;
    for (size_t n = 0; n < frames; n++) {
      // Глобальный номер входного кадра: выходные сэмплы между предыдущим
      // входным кадром и этим.
      const double position = static_cast<double>(seen_ + n);
      while (next_ <= position) {
        const double a = next_ - (position - 1.0);
        for (int channel = 0; channel < 2; channel++) {
          const double previous = previous_[static_cast<size_t>(channel)];
          const double current = stereo[n * 2 + static_cast<size_t>(channel)];
          const double value = previous * (1.0 - a) + current * a;
          out->push_back(static_cast<int16_t>(std::lround(value)));
        }
        next_ += step_;
      }
      previous_[0] = stereo[n * 2];
      previous_[1] = stereo[n * 2 + 1];
    }
    seen_ += frames;
  }

 private:
  double step_ = 1.0;
  // Положение следующего выходного сэмпла во входных кадрах.
  double next_ = 0;
  size_t seen_ = 0;
  double previous_[2] = {0, 0};
};

// Звуковая дорожка файла: декодированный PCM в родной частоте и числе
// каналов (читателю остаётся только декодер — его передискретизация не
// гарантирована), на выходе — 44,1 кГц стерео 16 бит.
class AudioInput {
 public:
  // nullptr при [error] S_OK — звуковой дорожки нет; иначе — ошибка.
  static std::unique_ptr<AudioInput> Open(const std::wstring& path, HRESULT* error) {
    *error = S_OK;
    ComPtr<IMFAttributes> attributes;
    HRESULT hr = MFCreateAttributes(&attributes, 1);
    ComPtr<IMFSourceReader> reader;
    if (SUCCEEDED(hr)) {
      hr = MFCreateSourceReaderFromURL(path.c_str(), attributes.Get(), &reader);
    }
    if (FAILED(hr)) {
      // Файл только что открыл видеочитатель: читатель звука для него не
      // создаётся — это сбой (нет памяти, занят файл), а не «без дорожки».
      // Молча сжать видео без звука нельзя.
      *error = hr;
      return nullptr;
    }
    // Только звук: видео не декодируется.
    if (SUCCEEDED(hr)) {
      hr = reader->SetStreamSelection(kAllStreams, FALSE);
    }
    if (SUCCEEDED(hr)) {
      hr = reader->SetStreamSelection(kReaderAudio, TRUE);
    }
    ComPtr<IMFMediaType> native;
    if (SUCCEEDED(hr)) {
      hr = reader->GetNativeMediaType(kReaderAudio, 0, &native);
    }
    if (FAILED(hr)) {
      // Поток звука не выбирается или тип не выдаётся — звуковой дорожки нет
      // (код «нет потока» читатель не документирует; отказ выбора потока у
      // файла без звука тоже приходит сюда).
      *error = S_OK;
      return nullptr;
    }

    // PCM 16 бит в родной частоте и каналах: читателю — только декодер.
    UINT32 channels = kAudioChannels;
    UINT32 rate = kAudioRate;
    native->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, &channels);
    native->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, &rate);
    if (channels == 0) {
      channels = kAudioChannels;
    }
    if (rate == 0) {
      rate = kAudioRate;
    }
    const MediaType pcm = MediaType()
                              .Guid(MF_MT_MAJOR_TYPE, MFMediaType_Audio)
                              .Guid(MF_MT_SUBTYPE, MFAudioFormat_PCM)
                              .UInt32(MF_MT_AUDIO_BITS_PER_SAMPLE, 16)
                              .UInt32(MF_MT_AUDIO_NUM_CHANNELS, channels)
                              .UInt32(MF_MT_AUDIO_SAMPLES_PER_SECOND, rate);
    hr = pcm.hr();
    if (SUCCEEDED(hr)) {
      hr = reader->SetCurrentMediaType(kReaderAudio, nullptr, pcm.Get());
    }
    ComPtr<IMFMediaType> current;
    if (SUCCEEDED(hr)) {
      hr = reader->GetCurrentMediaType(kReaderAudio, &current);
    }
    GUID subtype{};
    if (SUCCEEDED(hr)) {
      hr = current->GetGUID(MF_MT_SUBTYPE, &subtype);
    }
    UINT32 bits = 16;
    if (SUCCEEDED(hr)) {
      current->GetUINT32(MF_MT_AUDIO_BITS_PER_SAMPLE, &bits);
      current->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, &channels);
      current->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, &rate);
    }
    const bool is_float = subtype == MFAudioFormat_Float;
    if (SUCCEEDED(hr) && !is_float && (subtype != MFAudioFormat_PCM || bits != 16)) {
      hr = MF_E_INVALIDMEDIATYPE;
    }
    if (FAILED(hr)) {
      *error = hr;
      return nullptr;
    }
    std::unique_ptr<AudioInput> input(new AudioInput());
    input->reader_ = reader;
    input->rate_ = rate;
    input->channels_ = channels;
    input->float_ = is_float;
    input->block_align_ = channels * (is_float ? 4 : 2);
    if (rate != kAudioRate) {
      input->resampler_ = std::make_unique<StereoResampler>(rate, kAudioRate);
    }
    return input;
  }

  // Перемотка: читатель садится грубо раньше цели, лишние сэмплы приходят
  // далее с настоящими метками — их отбрасывает вызывающий.
  bool Seek(int64_t ms) {
    last_error_ = S_OK;
    PROPVARIANT position{};
    position.vt = VT_I8;
    position.hVal.QuadPart = ms * 10000;
    const HRESULT seek = reader_->SetCurrentPosition(GUID_NULL, position);
    if (FAILED(seek)) {
      last_error_ = seek;
      return false;
    }
    return true;
  }

  // Декодированный блок; время и длительность — метки потока (у звука они
  // свои: первый сэмпл AAC — priming), мс.
  struct Chunk {
    std::vector<uint8_t> pcm;
    uint32_t frames = 0;
    int64_t time_ms = 0;
    int64_t duration_ms = 0;
  };

  // false — сэмплы кончились ([last_error] S_OK) или сбой.
  bool Next(Chunk* chunk) {
    last_error_ = S_OK;
    for (int guard = 0; guard < 1000000; guard++) {
      DWORD flags = 0;
      INT64 time = 0;
      ComPtr<IMFSample> sample;
      const HRESULT hr = reader_->ReadSample(kReaderAudio, 0, nullptr, &flags, &time, &sample);
      if (FAILED(hr)) {
        last_error_ = hr;
        return false;
      }
      if (flags & MF_SOURCE_READERF_ERROR) {
        last_error_ = MF_E_UNEXPECTED;
        return false;
      }
      if (sample != nullptr) {
        ComPtr<IMFMediaBuffer> buffer;
        if (FAILED(sample->ConvertToContiguousBuffer(&buffer))) {
          last_error_ = MF_E_UNEXPECTED;
          return false;
        }
        BYTE* bytes = nullptr;
        DWORD capacity = 0;
        DWORD length = 0;
        if (FAILED(buffer->Lock(&bytes, &capacity, &length)) || bytes == nullptr) {
          buffer->Unlock();
          last_error_ = MF_E_UNEXPECTED;
          return false;
        }
        chunk->pcm.assign(bytes, bytes + length);
        buffer->Unlock();
        chunk->frames = block_align_ > 0 ? length / block_align_ : 0;
        chunk->time_ms = time / 10000;
        LONGLONG duration = 0;
        sample->GetSampleDuration(&duration);
        chunk->duration_ms =
            duration > 0 ? duration / 10000 : static_cast<int64_t>(chunk->frames) * 1000 / rate_;
        return true;
      }
      if (flags & MF_SOURCE_READERF_ENDOFSTREAM) {
        return false;
      }
    }
    last_error_ = E_FAIL;
    return false;
  }

  // Блок → сэмплы 44,1 кГц стерео (int16, чередование), добавляются в [out].
  void Convert(const Chunk& chunk, std::vector<int16_t>* out) {
    stereo_.clear();
    const size_t frames = chunk.frames;
    const int16_t* pcm16 = reinterpret_cast<const int16_t*>(chunk.pcm.data());
    const float* pcm32 = reinterpret_cast<const float*>(chunk.pcm.data());
    for (size_t n = 0; n < frames; n++) {
      int16_t left = 0;
      int16_t right = 0;
      if (float_) {
        left = ToInt16(pcm32[n * channels_]);
        right = channels_ > 1 ? ToInt16(pcm32[n * channels_ + 1]) : left;
      } else {
        left = pcm16[n * channels_];
        right = channels_ > 1 ? pcm16[n * channels_ + 1] : left;
      }
      stereo_.push_back(left);
      stereo_.push_back(right);
    }
    if (rate_ == kAudioRate) {
      out->insert(out->end(), stereo_.begin(), stereo_.end());
    } else {
      resampler_->Feed(stereo_, out);
    }
  }

  HRESULT last_error() const { return last_error_; }

 private:
  static int16_t ToInt16(float value) {
    const double scaled = std::min(1.0, std::max(-1.0, static_cast<double>(value))) * 32767.0;
    return static_cast<int16_t>(std::lround(scaled));
  }

  AudioInput() = default;

  ComPtr<IMFSourceReader> reader_;
  UINT32 rate_ = kAudioRate;
  UINT32 channels_ = kAudioChannels;
  UINT32 block_align_ = 4;
  bool float_ = false;
  std::unique_ptr<StereoResampler> resampler_;
  std::vector<int16_t> stereo_;
  HRESULT last_error_ = S_OK;
};

// ---------------------------------------------------------------------------
// Запись
// ---------------------------------------------------------------------------

HRESULT WriteVideo(IMFSinkWriter* writer, DWORD stream, const std::vector<uint8_t>& nv12,
                   INT64 time_100ns, INT64 duration_100ns) {
  const DWORD bytes = static_cast<DWORD>(nv12.size());
  ComPtr<IMFSample> sample;
  ComPtr<IMFMediaBuffer> buffer;
  HRESULT hr = MFCreateSample(&sample);
  if (SUCCEEDED(hr)) {
    // MF_16_BYTE_ALIGNMENT — уже «выравнивание минус 1» (0xF).
    hr = MFCreateAlignedMemoryBuffer(bytes, MF_16_BYTE_ALIGNMENT, &buffer);
  }
  if (SUCCEEDED(hr)) {
    hr = buffer->SetCurrentLength(bytes);
  }
  if (SUCCEEDED(hr)) {
    BYTE* data = nullptr;
    DWORD capacity = 0;
    DWORD length = 0;
    hr = buffer->Lock(&data, &capacity, &length);
    if (SUCCEEDED(hr)) {
      std::memcpy(data, nv12.data(), nv12.size());
      buffer->Unlock();
    }
  }
  if (SUCCEEDED(hr)) {
    hr = sample->AddBuffer(buffer.Get());
  }
  if (SUCCEEDED(hr)) {
    hr = sample->SetSampleTime(time_100ns);
  }
  if (SUCCEEDED(hr)) {
    hr = sample->SetSampleDuration(duration_100ns);
  }
  if (SUCCEEDED(hr)) {
    hr = writer->WriteSample(stream, sample.Get());
  }
  return hr;
}

HRESULT WriteAudio(IMFSinkWriter* writer, DWORD stream, const int16_t* samples, size_t frames,
                   INT64 time_100ns) {
  const DWORD bytes = static_cast<DWORD>(frames * kAudioChannels * 2);
  ComPtr<IMFSample> sample;
  ComPtr<IMFMediaBuffer> buffer;
  HRESULT hr = MFCreateSample(&sample);
  if (SUCCEEDED(hr)) {
    hr = MFCreateMemoryBuffer(bytes, &buffer);
  }
  if (SUCCEEDED(hr)) {
    hr = buffer->SetCurrentLength(bytes);
  }
  if (SUCCEEDED(hr)) {
    BYTE* data = nullptr;
    DWORD capacity = 0;
    DWORD length = 0;
    hr = buffer->Lock(&data, &capacity, &length);
    if (SUCCEEDED(hr)) {
      std::memcpy(data, samples, bytes);
      buffer->Unlock();
    }
  }
  if (SUCCEEDED(hr)) {
    hr = sample->AddBuffer(buffer.Get());
  }
  if (SUCCEEDED(hr)) {
    hr = sample->SetSampleTime(time_100ns);
  }
  if (SUCCEEDED(hr)) {
    hr = sample->SetSampleDuration(static_cast<INT64>(frames) * 10000000 / kAudioRate);
  }
  if (SUCCEEDED(hr)) {
    hr = writer->WriteSample(stream, sample.Get());
  }
  return hr;
}

// Частота кадров на выходе: исходная рациональной дробью (29,97 = 30000/1001),
// не выше [max_fps].
std::pair<UINT32, UINT32> FrameRate(double fps, int64_t max_fps) {
  UINT32 numerator = 30;
  UINT32 denominator = 1;
  if (fps > 1.0 && fps < 121.0) {
    numerator = static_cast<UINT32>(std::lround(fps));
    // 1000/1001: 23,976 / 29,97 / 59,94.
    const double dropped = fps * 1001.0 / 1000.0;
    if (std::fabs(fps - static_cast<double>(numerator)) > 0.02 &&
        std::fabs(dropped - std::round(dropped)) < 0.02) {
      numerator = static_cast<UINT32>(std::lround(dropped));
      denominator = 1001;
    }
  }
  if (max_fps > 0 &&
      static_cast<double>(numerator) / denominator > static_cast<double>(max_fps)) {
    numerator = static_cast<UINT32>(max_fps);
    denominator = 1;
  }
  return std::make_pair(numerator, denominator);
}

}  // namespace

bool Compress(const std::wstring& path, const std::vector<std::wstring>& join,
              const Options& options, const std::atomic<bool>& cancelled,
              const std::function<void(double)>& progress, std::string* error,
              std::string* detail) {
  *error = "compress";
  *detail = "compress";
  const auto fail = [error, detail](const char* code, const std::string& reason) {
    *error = code;
    *detail = reason;
    return false;
  };

  std::vector<std::wstring> sources;
  sources.push_back(path);
  sources.insert(sources.end(), join.begin(), join.end());
  if (options.out.empty() || sources.front().empty()) {
    return fail("compress", "args");
  }
  // Кадрирование — ровно четыре конечных числа (x, y, ширина, высота):
  // список из канала мог потерять элементы не того типа, а Reframer читает
  // все четыре без проверки.
  if (!options.crop.empty() && options.crop.size() != 4) {
    return fail("args", "crop");
  }
  for (double value : options.crop) {
    if (!std::isfinite(value)) {
      return fail("args", "crop");
    }
  }
  const int64_t started_ms = NowMs();

  // Клипы склеиваются, обрезка — уже на склеенном времени: клип i начинается
  // в [cursor] от начала. Оба потока получают время t − start: у каждого
  // потока метки начинаются со своего сдвига, поэтому каждый приводится к
  // своему первому сэмплу — так картинка и звук стоят друг относительно друга
  // как в исходнике.
  struct Span {
    size_t clip = 0;
    int64_t start = 0;
    int64_t end = 0;
    int64_t cursor = 0;
  };
  std::vector<Span> spans;
  // Границы обрезки ложатся на склеенное время исходника ([source_ms] — где
  // клип начинается в нём), выходное время идёт по записанному ([cursor]).
  int64_t source_ms = 0;
  int64_t cursor = 0;
  for (size_t i = 0; i < sources.size(); i++) {
    HRESULT hr = S_OK;
    std::unique_ptr<Reader> info = Reader::Open(sources[i], false, &hr);
    if (!info) {
      return fail("unsupported", Hex(hr));
    }
    const int64_t duration = info->info().duration_ms;
    const int64_t start = std::max<int64_t>(0, options.start_ms - source_ms);
    // Длительности в файле нет — до конца дорожки; для арифметики неизвестная
    // длительность ограничена сутками от начала клипа (INT64_MAX переполнял
    // курсор склейки и позицию отчёта прогресса).
    const int64_t until_end = duration > 0 ? duration : start + kMaxUnknownDurationMs;
    const int64_t end = options.end_ms > 0 ? std::min(options.end_ms - source_ms, until_end) : until_end;
    if (end > start) {
      spans.push_back(Span{i, start, end, cursor});
      cursor += end - start;
    }
    source_ms += duration;
  }
  // Доля прогресса считается по клипам известной длины.
  const int64_t total_ms = std::min<int64_t>(cursor, 86400000);
  if (spans.empty()) {
    return fail("compress", "empty");
  }

  // Геометрия — по первому клипу (клипы одной записи, размер один).
  HRESULT hr = S_OK;
  std::unique_ptr<Reader> first = Reader::Open(sources[spans.front().clip], true, &hr);
  if (!first) {
    return fail("unsupported", Hex(hr));
  }
  if (!first->decodable()) {
    return fail("unsupported", Hex(first->decoder_error()));
  }
  const Reframer reframer(first->info().width, first->info().height, options.crop,
                          options.short_side, options.rotation, options.mirror);
  const UINT32 width = reframer.width();
  const UINT32 height = reframer.height();
  const std::pair<UINT32, UINT32> rate = FrameRate(first->info().fps, options.max_fps);
  // В 64 битах: для 29,97 fps (1001) произведение не влезает в 32.
  const INT64 frame_100ns = static_cast<INT64>(10000000) * rate.second / rate.first;
  Trace("spans and geometry ready", started_ms);

  // Звук пишется, только если он не выключен и есть в первом клипе; дорожка
  // есть, но не декодируется — сбой (видео не должно уходить без звука молча).
  bool has_audio = !options.mute;
  if (has_audio) {
    HRESULT audio_hr = S_OK;
    has_audio = AudioInput::Open(sources[spans.front().clip], &audio_hr) != nullptr;
    if (!has_audio && audio_hr != S_OK) {
      return fail("compress", Hex(audio_hr));
    }
  }
  Trace(has_audio ? "audio input ready" : "no audio input", started_ms);

  // Файл результата: кодировщик держит его открытым до Finalize.
  DeleteOutput(options.out);
  ComPtr<IMFAttributes> attributes;
  hr = MFCreateAttributes(&attributes, 1);
  if (SUCCEEDED(hr)) {
    hr = attributes->SetGUID(MF_TRANSCODE_CONTAINERTYPE, MFTranscodeContainerType_MPEG4);
  }
  ComPtr<IMFSinkWriter> writer;
  if (SUCCEEDED(hr)) {
    hr = MFCreateSinkWriterFromURL(options.out.c_str(), nullptr, attributes.Get(), &writer);
  }
  if (FAILED(hr)) {
    return fail("unsupported", Hex(hr));
  }
  const auto abandon = [&writer, &options] {
    writer.Reset();
    DeleteOutput(options.out);
  };

  // Видеодорожка: H.264 Main, средний битрейт.
  const MediaType video =
      MediaType()
          .Guid(MF_MT_MAJOR_TYPE, MFMediaType_Video)
          .Guid(MF_MT_SUBTYPE, MFVideoFormat_H264)
          .UInt32(MF_MT_AVG_BITRATE, static_cast<UINT32>(options.bitrate))
          .UInt64(MF_MT_FRAME_SIZE, (static_cast<UINT64>(width) << 32) | height)
          .UInt64(MF_MT_FRAME_RATE, (static_cast<UINT64>(rate.first) << 32) | rate.second)
          .UInt64(MF_MT_PIXEL_ASPECT_RATIO, static_cast<UINT64>(1) << 32 | 1)
          .UInt32(MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive)
          .UInt32(MF_MT_MPEG2_PROFILE, eAVEncH264VProfile_Main);
  DWORD video_stream = 0;
  hr = video.hr();
  if (SUCCEEDED(hr)) {
    hr = writer->AddStream(video.Get(), &video_stream);
  }

  // Звуковая дорожка: AAC 128 кбит/с.
  DWORD audio_stream = 0;
  if (SUCCEEDED(hr) && has_audio) {
    const MediaType audio = MediaType()
                                .Guid(MF_MT_MAJOR_TYPE, MFMediaType_Audio)
                                .Guid(MF_MT_SUBTYPE, MFAudioFormat_AAC)
                                .UInt32(MF_MT_AUDIO_SAMPLES_PER_SECOND, kAudioRate)
                                .UInt32(MF_MT_AUDIO_NUM_CHANNELS, kAudioChannels)
                                .UInt32(MF_MT_AUDIO_AVG_BYTES_PER_SECOND, kAudioBytesPerSecond);
    hr = audio.hr();
    if (SUCCEEDED(hr)) {
      hr = writer->AddStream(audio.Get(), &audio_stream);
    }
  }

  // Вход кодировщика — NV12 кадры подряд, ограниченный диапазон BT.601.
  const MediaType nv12_type =
      MediaType()
          .Guid(MF_MT_MAJOR_TYPE, MFMediaType_Video)
          .Guid(MF_MT_SUBTYPE, MFVideoFormat_NV12)
          .UInt64(MF_MT_FRAME_SIZE, (static_cast<UINT64>(width) << 32) | height)
          .UInt64(MF_MT_FRAME_RATE, (static_cast<UINT64>(rate.first) << 32) | rate.second)
          .UInt64(MF_MT_PIXEL_ASPECT_RATIO, static_cast<UINT64>(1) << 32 | 1)
          .UInt32(MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive)
          .UInt32(MF_MT_ALL_SAMPLES_INDEPENDENT, TRUE)
          .UInt32(MF_MT_FIXED_SIZE_SAMPLES, TRUE)
          .UInt32(MF_MT_DEFAULT_STRIDE, width)
          .UInt32(MF_MT_VIDEO_NOMINAL_RANGE, MFNominalRange_16_235)
          .UInt32(MF_MT_YUV_MATRIX, MFVideoTransferMatrix_BT601);
  hr = nv12_type.hr();
  if (SUCCEEDED(hr)) {
    hr = writer->SetInputMediaType(video_stream, nv12_type.Get(), nullptr);
  }
  if (SUCCEEDED(hr) && has_audio) {
    const MediaType pcm = MediaType()
                              .Guid(MF_MT_MAJOR_TYPE, MFMediaType_Audio)
                              .Guid(MF_MT_SUBTYPE, MFAudioFormat_PCM)
                              .UInt32(MF_MT_AUDIO_BITS_PER_SAMPLE, 16)
                              .UInt32(MF_MT_AUDIO_NUM_CHANNELS, kAudioChannels)
                              .UInt32(MF_MT_AUDIO_SAMPLES_PER_SECOND, kAudioRate)
                              .UInt32(MF_MT_AUDIO_BLOCK_ALIGNMENT, kAudioChannels * 2)
                              .UInt32(MF_MT_AUDIO_AVG_BYTES_PER_SECOND, kAudioRate * kAudioChannels * 2);
    hr = pcm.hr();
    if (SUCCEEDED(hr)) {
      hr = writer->SetInputMediaType(audio_stream, pcm.Get(), nullptr);
    }
  }

  // Кодировщик: постоянный битрейт, опорные кадры каждые 2 с. Не вышло —
  // кодировщик работает с тем, что задано в медиатипе.
  ComPtr<ICodecAPI> codec;
  // Какой кодировщик встал — в трассировку (для «видео сжимается криво»).
  if (Tracing()) {
    ComPtr<IMFTransform> encoder;
    if (SUCCEEDED(writer->GetServiceForStream(video_stream, GUID_NULL, __uuidof(IMFTransform),
                                              reinterpret_cast<void**>(encoder.GetAddressOf()))) &&
        encoder != nullptr) {
      ComPtr<IMFAttributes> encoder_attributes;
      UINT32 length = 0;
      if (SUCCEEDED(encoder->GetAttributes(&encoder_attributes)) &&
          SUCCEEDED(encoder_attributes->GetStringLength(MFT_FRIENDLY_NAME_Attribute, &length))) {
        // GetString(ключ, буфер, размер, длина).
        std::wstring name(length + 1, L'\0');
        encoder_attributes->GetString(MFT_FRIENDLY_NAME_Attribute, name.data(),
                                      static_cast<UINT32>(name.size()), &length);
        std::fprintf(stderr, "video compress: video encoder %ls\n", name.c_str());
      }
    }
  }
  if (SUCCEEDED(hr) &&
      SUCCEEDED(writer->GetServiceForStream(video_stream, GUID_NULL, __uuidof(ICodecAPI),
                                            reinterpret_cast<void**>(codec.GetAddressOf())))) {
    VARIANT value{};
    value.vt = VT_UI4;
    value.ulVal = eAVEncCommonRateControlMode_CBR;
    codec->SetValue(&CODECAPI_AVEncCommonRateControlMode, &value);
    value.ulVal = static_cast<UINT32>(options.bitrate);
    codec->SetValue(&CODECAPI_AVEncCommonMeanBitRate, &value);
    // Буфер декодера — секунда потока: сцены меняются без скачков качества.
    value.ulVal = static_cast<UINT32>(options.bitrate / 8);
    codec->SetValue(&CODECAPI_AVEncCommonBufferSize, &value);
    value.ulVal = static_cast<UINT32>(kKeyframeSeconds * rate.first / rate.second);
    codec->SetValue(&CODECAPI_AVEncMPVGOPSize, &value);
    // Один B-кадр: с перекодированием кадры выходят на кадр позже своих меток
    // (первый pts = длительность кадра; контейнер Microsoft это не правит) —
    // звук ниже сдвинут на столько же, чтобы картинка и звук остались вместе.
    value.ulVal = 1;
    codec->SetValue(&CODECAPI_AVEncMPVDefaultBPictureCount, &value);
  }
  if (FAILED(hr)) {
    abandon();
    return fail("compress", Hex(hr));
  }
  hr = writer->BeginWriting();
  if (FAILED(hr)) {
    abandon();
    return fail("compress", Hex(hr));
  }
  Trace("sink writer ready", started_ms);

  std::vector<uint8_t> nv12;
  std::vector<int16_t> pcm;
  const double min_interval_ms =
      options.max_fps > 0 ? 1000.0 / static_cast<double>(options.max_fps) - 2.0 : 0.0;
  bool wrote_video = false;
  int64_t last_out_ms = 0;
  int64_t last_percent = -1;
  const auto report = [&](int64_t done_ms) {
    if (!progress) {
      return;
    }
    int64_t percent = total_ms > 0 ? done_ms * 100 / total_ms : 100;
    percent = std::min<int64_t>(std::max<int64_t>(percent, 0), 100);
    if (percent <= last_percent) {
      return;
    }
    last_percent = percent;
    progress(static_cast<double>(percent) / 100.0);
  };

  for (Span& span : spans) {
    if (cancelled.load()) {
      break;
    }

    // Видео: свой читатель на клип — после конца потока перемотка не работает.
    std::unique_ptr<Reader> reader = Reader::Open(sources[span.clip], true, &hr);
    if (!reader) {
      abandon();
      return fail("unsupported", Hex(hr));
    }
    if (!reader->decodable()) {
      abandon();
      return fail("unsupported", Hex(reader->decoder_error()));
    }
    Reader::Frame frame;
    int64_t decode_ms = 0;
    int64_t render_ms = 0;
    bool have_frame = false;
    const auto next_frame = [&reader, &frame, &decode_ms]() {
      const int64_t begun_ms = NowMs();
      const bool got = reader->NextFrame(&frame);
      decode_ms = NowMs() - begun_ms;
      return got;
    };
    have_frame = next_frame();
    if (reader->last_error() != S_OK) {
      abandon();
      return fail("compress", Hex(reader->last_error()));
    }
    if (!have_frame) {
      // Клип без кадров — пропускается.
      continue;
    }
    // Метка первого кадра — начало времени клипа: у каждого потока она своя
    // (у видео — задержка декодера на B-кадрах, у звука — priming), общее
    // время — после приведения каждого к своему первому сэмплу.
    const int64_t first_ms = frame.time_ms;
    const int64_t target_ms = first_ms + span.start;
    if (frame.time_ms < target_ms - 1) {
      // Читатель встаёт на ключевой кадр до цели, кадры до цели читаются и
      // отбрасываются здесь же.
      have_frame = false;
      if (reader->Seek(span.start)) {
        have_frame = next_frame();
        while (have_frame && frame.time_ms < target_ms - 1) {
          have_frame = next_frame();
        }
      }
    }
    if (reader->last_error() != S_OK) {
      abandon();
      return fail("compress", Hex(reader->last_error()));
    }
    // Следующий записываемый кадр — перекадрированный в [nv12], с выходным
    // временем [video_out_ms]; кадры до границы обрезки и прореженные
    // пропускаются. false — в клипе кадров больше нет.
    int64_t video_out_ms = 0;
    // Кадр не той геометрии, что у первого клипа: Reframer читал бы его за
    // пределами буфера. Ошибка — после цикла записи.
    std::string frame_error;
    const auto next_video = [&]() {
      for (;;) {
        if (!have_frame) {
          have_frame = next_frame();
        }
        if (!have_frame || cancelled.load()) {
          return false;
        }
        have_frame = false;
        const int64_t in_clip = frame.time_ms - first_ms;
        if (in_clip >= span.end) {
          return false;
        }
        video_out_ms = span.cursor + in_clip - span.start;
        // Прореживание до max_fps: кадр пишется, только если от предыдущего
        // записанного прошло не меньше 1/max_fps (с допуском на неровные
        // интервалы — как на iOS).
        if (wrote_video && static_cast<double>(video_out_ms - last_out_ms) < min_interval_ms) {
          continue;
        }
        if (frame.width != reframer.source_width() || frame.height != reframer.source_height()) {
          frame_error = "frame size";
          return false;
        }
        const int64_t render_started_ms = NowMs();
        reframer.Render(frame.rgb.data(), static_cast<size_t>(frame.width) * 4, &nv12);
        render_ms = NowMs() - render_started_ms;
        DumpFrame(nv12, width, height);
        return true;
      }
    };

    // Звук: свой читатель, той же обрезки.
    std::unique_ptr<AudioInput> audio;
    if (has_audio) {
      audio = AudioInput::Open(sources[span.clip], &hr);
      if (!audio && hr != S_OK) {
        abandon();
        return fail("compress", Hex(hr));
      }
    }
    AudioInput::Chunk chunk;
    int64_t audio_decode_ms = 0;
    bool have_chunk = false;
    int64_t audio_first_ms = 0;
    const auto next_chunk = [&audio, &chunk, &audio_decode_ms]() {
      const int64_t begun_ms = NowMs();
      const bool got = audio->Next(&chunk);
      audio_decode_ms = NowMs() - begun_ms;
      return got;
    };
    // Следующий записываемый блок — 44,1 кГц стерео в [pcm], сэмплы
    // [audio_skip, audio_skip + audio_keep), выходное время [audio_out_ms].
    // false — блоков больше нет (звука в клипе нет — сразу).
    int64_t audio_out_ms = 0;
    size_t audio_skip = 0;
    size_t audio_keep = 0;
    const auto next_audio = [&]() {
      if (audio == nullptr) {
        return false;
      }
      for (;;) {
        if (!have_chunk) {
          have_chunk = next_chunk();
        }
        if (!have_chunk || cancelled.load()) {
          return false;
        }
        have_chunk = false;
        const int64_t in_clip = chunk.time_ms - audio_first_ms;
        const int64_t chunk_end = in_clip + chunk.duration_ms;
        if (in_clip >= span.end) {
          return false;
        }
        if (chunk_end <= span.start) {
          continue;
        }
        pcm.clear();
        audio->Convert(chunk, &pcm);
        const size_t frames = pcm.size() / kAudioChannels;
        // Голова блока до границы обрезки и хвост за её концом — посэмплно.
        audio_skip = 0;
        if (in_clip < span.start) {
          audio_skip = std::min(frames, static_cast<size_t>((span.start - in_clip) * kAudioRate / 1000));
        }
        audio_keep = frames - audio_skip;
        if (span.end < chunk_end) {
          const size_t until = static_cast<size_t>((span.end - in_clip) * kAudioRate / 1000);
          audio_keep = until > audio_skip ? std::min(audio_keep, until - audio_skip) : 0;
        }
        if (audio_keep == 0) {
          continue;
        }
        audio_out_ms = span.cursor;
        if (in_clip > span.start) {
          audio_out_ms = span.cursor + in_clip - span.start;
        }
        return true;
      }
    };
    if (audio) {
      have_chunk = next_chunk();
      // Ошибка первого чтения и перемотки не глотается следующим Next()
      // (он сбрасывает last_error): не документированное время первого
      // сэмпла сдвинуло бы звук, разовый сбой чтения остался бы без отчёта.
      if (!have_chunk && audio->last_error() != S_OK) {
        abandon();
        return fail("compress", Hex(audio->last_error()));
      }
      audio_first_ms = have_chunk ? chunk.time_ms : 0;
      if (have_chunk && chunk.duration_ms < span.start) {
        have_chunk = audio->Seek(span.start) && next_chunk();
        if (!have_chunk && audio->last_error() != S_OK) {
          abandon();
          return fail("compress", Hex(audio->last_error()));
        }
      }
    }

    // Кадры и звук пишутся чередованием по времени: sink writer душит поток,
    // убежавший вперёд другого (видео целиком, потом звук — секунда на кадр).
    const int64_t clip_started_ms = NowMs();
    bool video_ready = next_video();
    bool audio_ready = next_audio();
    while (video_ready || audio_ready) {
      if (cancelled.load()) {
        break;
      }
      const int64_t write_started_ms = NowMs();
      if (audio_ready && (!video_ready || audio_out_ms <= video_out_ms)) {
        hr = WriteAudio(writer.Get(), audio_stream, pcm.data() + audio_skip * kAudioChannels,
                        audio_keep, audio_out_ms * 10000 + frame_100ns);
        if (FAILED(hr)) {
          abandon();
          return fail("compress", Hex(hr));
        }
        if (Tracing()) {
          std::fprintf(stderr,
                       "video compress: clip %zu audio chunk at %lld ms: decode %lld, encode %lld ms\n",
                       span.clip, static_cast<long long>(audio_out_ms - span.cursor),
                       static_cast<long long>(audio_decode_ms),
                       static_cast<long long>(NowMs() - write_started_ms));
        }
        audio_ready = next_audio();
      } else {
        hr = WriteVideo(writer.Get(), video_stream, nv12, video_out_ms * 10000, frame_100ns);
        if (FAILED(hr)) {
          abandon();
          return fail("compress", Hex(hr));
        }
        wrote_video = true;
        last_out_ms = video_out_ms;
        report(video_out_ms);
        if (Tracing()) {
          std::fprintf(stderr,
                       "video compress: clip %zu frame at %lld ms: decode %lld, render %lld, "
                       "encode %lld ms\n",
                       span.clip, static_cast<long long>(video_out_ms - span.cursor),
                       static_cast<long long>(decode_ms), static_cast<long long>(render_ms),
                       static_cast<long long>(NowMs() - write_started_ms));
        }
        video_ready = next_video();
      }
    }
    if (reader->last_error() != S_OK) {
      abandon();
      return fail("compress", Hex(reader->last_error()));
    }
    if (audio && audio->last_error() != S_OK) {
      abandon();
      return fail("compress", Hex(audio->last_error()));
    }
    if (!frame_error.empty()) {
      abandon();
      return fail("compress", frame_error);
    }
    // Отменённая запись не отчитывается законченным клипом: 100 % перед
    // «cancelled» — неверная цифра.
    if (!cancelled.load()) {
      report(span.cursor + span.end - span.start);
    }
    Trace("clip written", clip_started_ms);
  }

  if (cancelled.load()) {
    abandon();
    return fail("cancelled", "");
  }
  if (!wrote_video) {
    abandon();
    return fail("compress", "no frames");
  }
  const int64_t finalize_started_ms = NowMs();
  hr = writer->Finalize();
  Trace("finalized", finalize_started_ms);
  if (FAILED(hr)) {
    abandon();
    return fail("compress", Hex(hr));
  }
  Trace("done", started_ms);
  writer.Reset();
  if (progress) {
    progress(1.0);
  }
  return true;
}

}  // namespace video_compressor
