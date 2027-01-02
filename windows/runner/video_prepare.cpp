#include "video_prepare.h"

#include <utility>

#include "video_jpeg.h"

namespace video_prepare {
namespace {

// Качество JPEG превью и кадров ленты — как UIImage.jpegData в
// VideoCompressor.swift.
constexpr float kThumbQuality = 0.75f;
constexpr float kFrameQuality = 0.70f;

// Кадров ленты не больше: число приходит из канала, лента редактора —
// несколько десятков.
constexpr int64_t kMaxFrames = 1000;

}  // namespace

bool ReadInfo(const std::wstring& path, const std::wstring& thumb,
              int64_t thumb_side, int64_t thumb_at_ms, Info* out,
              HRESULT* error) {
  *error = S_OK;
  std::unique_ptr<video_reader::Reader> reader =
      video_reader::Reader::Open(path, true, error);
  if (reader == nullptr) {
    return false;
  }
  out->info = reader->info();
  out->thumb_error.clear();
  if (thumb.empty()) {
    return true;
  }
  if (!reader->decodable()) {
    out->thumb_error = "decoder";
    return true;
  }
  video_reader::Reader::Frame frame;
  if (!reader->FrameAt(thumb_at_ms, 0, &frame)) {
    out->thumb_error = "read";
    return true;
  }
  out->thumb_ms = frame.time_ms;
  if (!video_jpeg::Write(frame.rgb.data(), frame.width, frame.height,
                         static_cast<uint32_t>(thumb_side), kThumbQuality,
                         thumb)) {
    out->thumb_error = "write";
  }
  return true;
}

std::vector<std::wstring> ReadFrames(const std::wstring& path, int64_t count,
                                     int64_t side,
                                     const std::wstring& prefix) {
  std::vector<std::wstring> files;
  HRESULT error = S_OK;
  std::unique_ptr<video_reader::Reader> reader =
      video_reader::Reader::Open(path, true, &error);
  if (count <= 0) {
    return files;
  }
  if (count > kMaxFrames) {
    count = kMaxFrames;
  }
  // Нет декодера или длительности — лента пустая, как на iOS для файла, который
  // не читается.
  if (reader == nullptr || !reader->decodable() ||
      reader->info().duration_ms <= 0) {
    files.resize(static_cast<size_t>(count));
    return files;
  }
  const int64_t duration = reader->info().duration_ms;
  // Для ленты точность не нужна: кадр не дальше половины отрезка от цели
  // (ближайший ключевой) — как requestedTimeTolerance на iOS.
  const int64_t tolerance = duration / count / 2;
  files.reserve(static_cast<size_t>(count));
  for (int64_t i = 0; i < count; i++) {
    const int64_t at = duration * (2 * i + 1) / (2 * count);
    video_reader::Reader::Frame frame;
    const std::wstring file = prefix + L"_" + std::to_wstring(i) + L".jpg";
    if (reader->FrameAt(at, tolerance, &frame) &&
        video_jpeg::Write(frame.rgb.data(), frame.width, frame.height,
                          static_cast<uint32_t>(side), kFrameQuality, file)) {
      files.push_back(file);
    } else {
      files.emplace_back();
    }
  }
  return files;
}

}  // namespace video_prepare
