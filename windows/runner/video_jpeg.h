#ifndef RUNNER_VIDEO_JPEG_H_
#define RUNNER_VIDEO_JPEG_H_

#include <windows.h>

#include <cstdint>
#include <string>

// Кадры видео в JPEG (WIC) — превью и лента редактора (план 39, шаг 15).
namespace video_jpeg {

// Кадр RGB32 (BGRX, строки сверху вниз, шаг — ширина × 4) записать в [path]
// (перезаписывается) JPEG с качеством [quality] 0..1, не больше [max_side] по
// стороне (0 — без уменьшения). COM инициализирован на потоке вызывающего.
// false — не записалось.
bool Write(const uint8_t* rgb, uint32_t width, uint32_t height,
           uint32_t max_side, float quality, const std::wstring& path);

}  // namespace video_jpeg

#endif  // RUNNER_VIDEO_JPEG_H_
