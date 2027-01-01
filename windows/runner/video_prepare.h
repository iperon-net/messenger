#ifndef RUNNER_VIDEO_PREPARE_H_
#define RUNNER_VIDEO_PREPARE_H_

#include <windows.h>

#include <cstdint>
#include <string>
#include <vector>

#include "video_reader.h"

// Подготовка видео к отправке без сжатия (план 39, шаг 15): свойства файла,
// кадр-превью и кадры для ленты редактора — ответы `info` и `frames` канала
// `net.iperon.messenger/video` (video_channel.cpp) и те же действия в харнессе
// ноутбука. COM и Media Foundation инициализированы на потоке вызывающего.
namespace video_prepare {

// Ответ `info`.
struct Info {
  video_reader::Info info;

  // Пусто — кадр-превью записан в запрошенный файл; иначе почему его нет:
  // "decoder" (декодера для кодека видео в системе нет — HEVC без «Расширений
  // видео HEVC»), "read" (файл не декодируется), "write" (JPEG не записался).
  std::string thumb_error;

  // Метка записанного кадра, мс (диагностика: декодер отдаёт кадр с запаздыванием
  // в кадр относительно метки).
  int64_t thumb_ms = 0;
};

// Открыть файл, прочитать свойства и записать кадр-превью момента
// [thumb_at_ms] (0 — первый кадр) не больше [thumb_side] по стороне в [thumb]
// (пустой — кадр не нужен). false — файл не открылся или видеодорожки нет,
// [error] — HRESULT.
bool ReadInfo(const std::wstring& path, const std::wstring& thumb,
              int64_t thumb_side, int64_t thumb_at_ms, Info* out,
              HRESULT* error);

// [count] кадров равномерно по длине видео (по центрам равных отрезков, как
// AVAssetImageGenerator в VideoCompressor.swift), не больше [side] по стороне,
// в `<prefix>_<i>.jpg`: пути записанных, не записался — пустая строка. Файл не
// читается — сколько просили, все пустые.
std::vector<std::wstring> ReadFrames(const std::wstring& path, int64_t count,
                                     int64_t side,
                                     const std::wstring& prefix);

}  // namespace video_prepare

#endif  // RUNNER_VIDEO_PREPARE_H_
