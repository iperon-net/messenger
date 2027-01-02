#ifndef RUNNER_VIDEO_COMPRESSOR_H_
#define RUNNER_VIDEO_COMPRESSOR_H_

#include <windows.h>

#include <atomic>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

// Сжатие видео для отправки (Media Foundation; план 39, шаг 16): H.264 + AAC
// в MP4 — с обрезкой, кадрированием, поворотом, отражением, прореживанием
// кадров и склейкой клипов. Зеркало — Video.compress в
// ios/Runner/VideoCompressor.swift.
//
// Всё на потоке вызывающего (рабочий поток канала); COM и Media Foundation
// инициализирует вызывающий.
namespace video_compressor {

struct Options {
  std::wstring out;

  // Короткая сторона кадра после кадрирования — не больше (0 — без уменьшения;
  // меньший кадр не растягивается).
  int64_t short_side = 0;

  // Бит/с видеодорожки.
  int64_t bitrate = 0;

  // Кадров в секунду не более (0 — не прореживать).
  int64_t max_fps = 0;

  // Обрезка [start_ms, end_ms) склеенных клипов; end_ms 0 — до конца.
  int64_t start_ms = 0;
  int64_t end_ms = 0;

  // Без звуковой дорожки.
  bool mute = false;

  // Кадрирование показываемого кадра долями (x, y, ширина, высота); пусто —
  // без кадрирования.
  std::vector<double> crop;

  // Поворот по часовой (кратно 90°), затем отражение по горизонтали.
  int64_t rotation = 0;
  bool mirror = false;
};

// Сжать [path] и клипы [join] после него → [options.out]. [cancelled]
// проверяется между кадрами; отмена удаляет начатый файл. [progress] — доля
// 0..1. false — [error] "unsupported" (нет декодера или кодировщика),
// "compress" (сбой) или "cancelled"; [detail] — HRESULT либо пояснение.
bool Compress(const std::wstring& path, const std::vector<std::wstring>& join,
              const Options& options,
              const std::atomic<bool>& cancelled,
              const std::function<void(double)>& progress,
              std::string* error, std::string* detail);

}  // namespace video_compressor

#endif  // RUNNER_VIDEO_COMPRESSOR_H_
