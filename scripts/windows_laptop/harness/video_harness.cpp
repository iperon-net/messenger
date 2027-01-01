// Харнесс чтения видео (план 39, шаг 15): те же video_reader.cpp,
// video_prepare.cpp и video_jpeg.cpp, что и в раннере, консольной программой
// для тестового ноутбука — `info` и `frames` канала `net.iperon.messenger/video`
// без Flutter. Сборка — build.sh (mingw-w64 на станции). На ноутбуке:
//
//   video-harness.exe info  <видео> [превью.jpg] [thumbAtMs] [thumbSide]
//   video-harness.exe frames <видео> <число> <сторона> <префикс>
//
// `info` печатает по строке: width height durationMs bitrate fps rotation
// codec coded (кодированный размер и поворот из типа дорожки), затем thumb
// (превью записано) или thumbError (decoder | read | write), thumbAtMs (метка
// записанного кадра) и время чтения; сбой открытия — error <HRESULT>. `frames`
// печатает по строке путь каждого кадра (пустая строка — не вышло) и время.

#include <windows.h>
#include <mfapi.h>
#include <objbase.h>

#include <chrono>
#include <cstdio>
#include <string>
#include <vector>

#include "video_prepare.h"

namespace {

int64_t MillisSince(const std::chrono::steady_clock::time_point& start) {
  return std::chrono::duration_cast<std::chrono::milliseconds>(
             std::chrono::steady_clock::now() - start)
      .count();
}

int Info(const std::vector<std::wstring>& args) {
  const std::wstring& path = args[2];
  const std::wstring thumb = args.size() > 3 ? args[3] : std::wstring();
  const int64_t at_ms = args.size() > 4 ? _wtoi64(args[4].c_str()) : 0;
  const int64_t side = args.size() > 5 ? _wtoi64(args[5].c_str()) : 320;
  const auto start = std::chrono::steady_clock::now();
  video_prepare::Info info;
  HRESULT error = S_OK;
  if (!video_prepare::ReadInfo(path, thumb, side, at_ms, &info, &error)) {
    std::printf("error 0x%08X\n", static_cast<unsigned int>(error));
    return 2;
  }
  const int64_t spent = MillisSince(start);
  std::printf("width %u\nheight %u\ndurationMs %lld\nbitrate %lld\nfps %.3f\n"
              "rotation %u\ncodec %s\ncoded %ux%u rotation %u\n",
              info.info.width, info.info.height,
              static_cast<long long>(info.info.duration_ms),
              static_cast<long long>(info.info.bitrate), info.info.fps,
              info.info.rotation, info.info.codec.c_str(),
              info.info.coded_width, info.info.coded_height,
              info.info.coded_rotation);
  if (thumb.empty()) {
    std::printf("thumb not requested\n");
  } else if (info.thumb_error.empty()) {
    std::printf("thumb ok\n");
  } else {
    std::printf("thumbError %s\n", info.thumb_error.c_str());
  }
  std::printf("thumbAtMs %lld\n", static_cast<long long>(info.thumb_ms));
  std::printf("ms %lld\n", static_cast<long long>(spent));
  return 0;
}

int Frames(const std::vector<std::wstring>& args) {
  const std::wstring& path = args[2];
  const int64_t count = _wtoi64(args[3].c_str());
  const int64_t side = _wtoi64(args[4].c_str());
  const std::wstring& prefix = args[5];
  const auto start = std::chrono::steady_clock::now();
  const std::vector<std::wstring> files =
      video_prepare::ReadFrames(path, count, side, prefix);
  for (const std::wstring& file : files) {
    std::printf("%ls\n", file.c_str());
  }
  std::printf("ms %lld\n", static_cast<long long>(MillisSince(start)));
  return 0;
}

}  // namespace

int wmain(int argc, wchar_t** argv) {
  if (argc < 3) {
    std::fprintf(stderr, "usage: video-harness.exe info <video> [thumb.jpg] [thumbAtMs] [thumbSide]\n"
                         "       video-harness.exe frames <video> <count> <side> <prefix>\n");
    return 1;
  }
  const std::vector<std::wstring> args(argv, argv + argc);
  CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  MFStartup(MF_VERSION, MFSTARTUP_FULL);
  int exit_code = 1;
  if (args[1] == L"info") {
    exit_code = Info(args);
  } else if (args[1] == L"frames" && argc >= 6) {
    exit_code = Frames(args);
  }
  MFShutdown();
  CoUninitialize();
  return exit_code;
}
