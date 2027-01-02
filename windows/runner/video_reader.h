#ifndef RUNNER_VIDEO_READER_H_
#define RUNNER_VIDEO_READER_H_

#include <windows.h>
#include <mfapi.h>
#include <mfidl.h>
#include <mfobjects.h>
#include <mfreadwrite.h>
#include <wrl/client.h>

#include <cstdint>
#include <memory>
#include <string>
#include <vector>

// Чтение видео для подготовки к отправке (Media Foundation; план 39, шаги
// 15–16): свойства файла и кадры, декодированные в RGB32, — как они
// показываются, с поворотом из метаданных. Зеркало по смыслу — Video.load в
// ios/Runner/VideoCompressor.swift.
//
// Один объект — один файл, всё на потоке владельца (рабочий поток канала);
// COM и Media Foundation инициализирует вызывающий.
namespace video_reader {

// Свойства видеодорожки.
struct Info {
  // Показываемый кадр (с поворотом), пиксели.
  uint32_t width = 0;
  uint32_t height = 0;
  int64_t duration_ms = 0;

  // Бит/с видеодорожки (из файла; нет в файле — размер файла на длительность).
  int64_t bitrate = 0;

  // 0 — неизвестна.
  double fps = 0;

  // Поворот из метаданных по часовой стрелке: 0 / 90 / 180 / 270.
  uint32_t rotation = 0;

  // Кадр и поворот, как их сообщает тип дорожки (MPEG-4 source Windows 10
  // отдаёт уже показываемый размер и поворот 0); показываемый размер выше —
  // либо он сам, либо повёрнутый здесь.
  uint32_t coded_width = 0;
  uint32_t coded_height = 0;
  uint32_t coded_rotation = 0;

  // Кодек именем контракта канала: "h264", "hevc", "vp9", "av1", …; пусто —
  // неизвестен.
  std::string codec;
};

class Reader {
 public:
  // Открыть файл и прочитать свойства. [decode] — подготовить и
  // декодированный вывод (RGB32): кадры нужны не всегда, а декодера для кодека
  // в системе может не быть (HEVC без «Расширений видео HEVC») — тогда свойства
  // читаются, [decodable] false, [decoder_error] — почему. Не открылся или
  // видеодорожки нет — nullptr, [error] — HRESULT.
  static std::unique_ptr<Reader> Open(const std::wstring& path, bool decode,
                                      HRESULT* error);

  ~Reader();
  Reader(const Reader&) = delete;
  Reader& operator=(const Reader&) = delete;

  const Info& info() const { return info_; }

  // Декодированный вывод готов: [FrameAt] читает кадры.
  bool decodable() const { return decodable_; }

  // Почему вывод не готов ([decodable] false).
  HRESULT decoder_error() const { return decoder_error_; }

  // Кадр на выходе декодера (для сжатия — шаг 16): размер, шаг строк
  // линейного буфера (отрицательный — снизу вверх) и повернул ли его читатель
  // сам.
  struct Output {
    uint32_t width = 0;
    uint32_t height = 0;
    INT32 stride = 0;
    bool rotated = false;
  };
  Output output() const {
    return Output{output_width_, output_height_, output_stride_, output_rotated_};
  }

  // Декодированный кадр.
  struct Frame {
    // RGB32 (BGRX), строки сверху вниз, показываемая ориентация (поворот
    // применён).
    std::vector<uint8_t> rgb;
    uint32_t width = 0;
    uint32_t height = 0;

    // Метка кадра, мс от начала файла.
    int64_t time_ms = 0;
  };

  // Декодировать кадр в момент [ms]: первый после перемотки, если он не раньше
  // [ms] − [tolerance_ms] (ближайший ключевой — для ленты редактора
  // достаточно), иначе кадры читаются вперёд до этого момента. Первый кадр
  // после перемотки выходит декодированием всех кадров от ключевого до него —
  // длинный GOP читается дольше; поэтому близкая цель впереди читается с
  // текущего места, без перемотки. false — сбой ([last_error]).
  bool FrameAt(int64_t ms, int64_t tolerance_ms, Frame* frame);

  // Перемотка к моменту [ms] — приблизительная: читатель встаёт на ключевой
  // кадр до цели (GOP бывает длинным — целый ролик), кадры от него читаются
  // дальше как обычно, метки у них настоящие; лишние до цели отбрасывает
  // вызывающий. После конца потока перемотка не работает — для нового прохода
  // открывается новый читатель. false — сбой ([last_error]).
  bool Seek(int64_t ms);

  // Следующий декодированный кадр подряд. false — кадры кончились ([last_error]
  // S_OK) или сбой.
  bool NextFrame(Frame* frame);

  HRESULT last_error() const { return last_error_; }

 private:
  Reader() = default;
  // Кадр из примера: буфер → RGB32 сверху вниз с поворотом.
  bool TakeFrame(IMFSample* sample, Frame* frame);

  Microsoft::WRL::ComPtr<IMFSourceReader> reader_;
  Info info_;
  bool decodable_ = false;
  HRESULT decoder_error_ = S_OK;
  HRESULT last_error_ = S_OK;

  // Кадр на выходе декодера (до поворота, если читатель его не применяет).
  UINT32 output_width_ = 0;
  UINT32 output_height_ = 0;

  // Шаг строк линейного буфера (MF_MT_DEFAULT_STRIDE); отрицательный — кадр
  // снизу вверх.
  INT32 output_stride_ = 0;

  // Читатель уже повернул кадр (атрибут поворота исчез с выходного типа);
  // иначе кадр поворачивается здесь по [Info.rotation].
  bool output_rotated_ = false;

  // Метка последнего прочитанного кадра, мс; отрицательная — после открытия
  // кадров ещё не было (первая цель — с перемоткой).
  int64_t position_ms_ = -1;
};

}  // namespace video_reader

#endif  // RUNNER_VIDEO_READER_H_
