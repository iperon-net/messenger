// Харнесс чтения видео (план 39, шаг 15): те же video_reader.cpp,
// video_prepare.cpp и video_jpeg.cpp, что и в раннере, консольной программой
// для тестового ноутбука — `info` и `frames` канала `net.iperon.messenger/video`
// без Flutter. Сборка — build.sh (mingw-w64 на станции). На ноутбуке:
//
//   video-harness.exe info  <видео> [превью.jpg] [thumbAtMs] [thumbSide]
//   video-harness.exe frames <видео> <число> <сторона> <префикс>
//   video-harness.exe stamps <видео> [перемотка, мс]
//
// `info` печатает по строке: width height durationMs bitrate fps rotation
// codec coded (кодированный размер и поворот из типа дорожки), затем thumb
// (превью записано) или thumbError (decoder | read | write), thumbAtMs (метка
// записанного кадра) и время чтения; сбой открытия — error <HRESULT>. `frames`
// печатает по строке путь каждого кадра (пустая строка — не вышло) и время.
// `stamps` (диагностика для сжатия, шаг 16) читает файл подряд с начала: метки
// видео-примеров (первые 12 и набор интервалов), к какой метке какое
// содержимое (хэш кадра), метки звука; затем перемотка — первые метки видео и
// звука и содержимое первого кадра (хэш ищется в таблице).
//
//   video-harness.exe compress <результат.mp4> <видео> [--join <клип>]…
//       [--short-side N] [--bitrate N] [--max-fps N] [--start мс] [--end мс]
//       [--mute] [--crop x,y,w,h] [--rotation 90] [--mirror] [--cancel-after мс]
//
// `compress` — то же video_compressor.cpp, что и в раннере (шаг 16): печатает
// progress N по проценту и `ok <мс>` либо `error <код> <пояснение> <мс>`;
// `--cancel-after` ставит флаг отмены через N мс после старта.

#include <windows.h>
#include <mfapi.h>
#include <mfidl.h>
#include <mfreadwrite.h>
#include <objbase.h>
#include <wrl/client.h>

#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <thread>
#include <vector>

#include "video_compressor.h"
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

// ---- stamps: диагностика меток времени ------------------------------------

constexpr DWORD kVideo = static_cast<DWORD>(MF_SOURCE_READER_FIRST_VIDEO_STREAM);
constexpr DWORD kAudio = static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM);

// Подтип/тип как FourCC, если им является (H264, NV12, YV12…).
std::string FourCc(const GUID& guid) {
  const char c[4] = {static_cast<char>(guid.Data1 & 0xff), static_cast<char>((guid.Data1 >> 8) & 0xff),
                     static_cast<char>((guid.Data1 >> 16) & 0xff), static_cast<char>((guid.Data1 >> 24) & 0xff)};
  for (const char x : c) {
    if (x < 0x20 || x > 0x7e) return "(not a fourcc)";
  }
  return std::string(c, c + 4);
}

// Хэш содержимого примера (каждый 97-й байт) с длиной.
uint64_t Hash(IMFSample* sample) {
  Microsoft::WRL::ComPtr<IMFMediaBuffer> buffer;
  if (FAILED(sample->ConvertToContiguousBuffer(&buffer))) return 0;
  BYTE* bytes = nullptr;
  DWORD capacity = 0;
  DWORD length = 0;
  if (FAILED(buffer->Lock(&bytes, &capacity, &length)) || bytes == nullptr) return 0;
  uint64_t hash = 1469598103934665603ull;
  for (DWORD i = 0; i < length; i += 97) {
    hash = (hash ^ bytes[i]) * 1099511628211ull;
  }
  buffer->Unlock();
  return length == 0 ? 0 : hash ^ length;
}

void PrintType(IMFMediaType* type) {
  GUID major{};
  GUID sub{};
  UINT32 rate = 0;
  UINT32 channels = 0;
  type->GetMajorType(&major);
  type->GetGUID(MF_MT_SUBTYPE, &sub);
  type->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, &rate);
  type->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, &channels);
  std::printf("  type major %s subtype %s rate %u channels %u\n", FourCc(major).c_str(), FourCc(sub).c_str(), rate, channels);
}

// Читает поток [stream] с текущей позиции до конца: метки (мс) и хэши содержимого.
std::vector<std::pair<int64_t, uint64_t>> ReadAll(IMFSourceReader* reader, DWORD stream) {
  std::vector<std::pair<int64_t, uint64_t>> frames;
  for (int guard = 0; guard < 100000; guard++) {
    DWORD flags = 0;
    LONGLONG time = 0;
    Microsoft::WRL::ComPtr<IMFSample> sample;
    const HRESULT hr = reader->ReadSample(stream, 0, nullptr, &flags, &time, &sample);
    if (FAILED(hr) || (flags & MF_SOURCE_READERF_ERROR)) break;
    if (sample != nullptr) frames.emplace_back(time / 10000, Hash(sample.Get()));
    if (flags & MF_SOURCE_READERF_ENDOFSTREAM) break;
  }
  return frames;
}

Microsoft::WRL::ComPtr<IMFSourceReader> Open(const std::wstring& path) {
  Microsoft::WRL::ComPtr<IMFAttributes> attributes;
  MFCreateAttributes(&attributes, 2);
  attributes->SetUINT32(MF_SOURCE_READER_ENABLE_VIDEO_PROCESSING, TRUE);
  attributes->SetUINT32(MF_SOURCE_READER_DISABLE_DXVA, TRUE);
  Microsoft::WRL::ComPtr<IMFSourceReader> reader;
  MFCreateSourceReaderFromURL(path.c_str(), attributes.Get(), &reader);
  Microsoft::WRL::ComPtr<IMFMediaType> rgb;
  MFCreateMediaType(&rgb);
  rgb->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video);
  rgb->SetGUID(MF_MT_SUBTYPE, MFVideoFormat_RGB32);
  reader->SetCurrentMediaType(kVideo, nullptr, rgb.Get());
  return reader;
}

// Где хэш [hash] встречается в [table]: метка или -1.
int64_t ContentStamp(const std::vector<std::pair<int64_t, uint64_t>>& table, uint64_t hash) {
  for (const auto& f : table) {
    if (f.second == hash) return f.first;
  }
  return -1;
}

// stamps <видео> [перемотка, мс] [эталон]: метки видео и звука с начала, затем
// перемотка в свежем читателе (после конца потока перемотка не работает):
// метки примеров против их содержимого (хэш ищется в таблице; [эталон] — тот
// же файл до обрезки edit list'ом, кадры совпадают).
int Stamps(const std::vector<std::wstring>& args) {
  const std::wstring& path = args[2];
  const int64_t seek = args.size() > 3 ? _wtoi64(args[3].c_str()) : 3000;
  const bool has_ref = args.size() > 4;

  std::vector<std::pair<int64_t, uint64_t>> ref;
  if (has_ref) {
    ref = ReadAll(Open(args[4]).Get(), kVideo);
    std::printf("ref frames %zu, first %.3f s\n", ref.size(), ref.empty() ? 0.0 : ref.front().first / 1000.0);
  }

  // Таблицы: видео и звук с начала (один читатель, оба до конца).
  const Microsoft::WRL::ComPtr<IMFSourceReader> table_reader = Open(path);
  if (table_reader == nullptr) {
    std::printf("error: open failed\n");
    return 2;
  }
  Microsoft::WRL::ComPtr<IMFMediaType> audio_native;
  table_reader->GetNativeMediaType(kAudio, 0, &audio_native);
  std::printf("--- audio native\n");
  if (audio_native != nullptr) PrintType(audio_native.Get());
  const std::vector<std::pair<int64_t, uint64_t>> video = ReadAll(table_reader.Get(), kVideo);
  const std::vector<std::pair<int64_t, uint64_t>> audio = ReadAll(table_reader.Get(), kAudio);
  std::printf("--- from 0: video frames %zu (first %.3f s, last %.3f s), audio samples %zu (first %.3f s, last %.3f s)\n", video.size(),
              video.empty() ? 0.0 : video.front().first / 1000.0, video.empty() ? 0.0 : video.back().first / 1000.0, audio.size(),
              audio.empty() ? 0.0 : audio.front().first / 1000.0, audio.empty() ? 0.0 : audio.back().first / 1000.0);
  std::printf("video first 8 stamps ms:");
  for (size_t i = 0; i < video.size() && i < 8; i++) std::printf(" %lld", static_cast<long long>(video[i].first));
  std::printf("\n");
  std::vector<std::pair<int64_t, int>> deltas;
  for (size_t i = 1; i < video.size(); i++) {
    const int64_t d = video[i].first - video[i - 1].first;
    bool found = false;
    for (auto& x : deltas) {
      if (x.first == d) {
        x.second++;
        found = true;
      }
    }
    if (!found) deltas.emplace_back(d, 1);
  }
  std::printf("video stamp deltas ms (delta x count):");
  for (const auto& x : deltas) std::printf(" %lldx%d", static_cast<long long>(x.first), x.second);
  std::printf("\n");
  if (has_ref) {
    for (size_t i = 0; i < video.size() && i < 2; i++) {
      std::printf("video frame %zu: stamp %lld ms, content = ref frame at stamp %lld ms\n", i, static_cast<long long>(video[i].first),
                  static_cast<long long>(ContentStamp(ref, video[i].second)));
    }
  }

  // Перемотка в свежем читателе — по одному на поток.
  PROPVARIANT position{};
  position.vt = VT_I8;
  position.hVal.QuadPart = seek * 10000;
  {
    const Microsoft::WRL::ComPtr<IMFSourceReader> reader = Open(path);
    reader->SetCurrentPosition(GUID_NULL, position);
    std::printf("--- fresh seek %lld ms: video\n", static_cast<long long>(seek));
    for (int i = 0; i < 6; i++) {
      DWORD flags = 0;
      LONGLONG time = 0;
      Microsoft::WRL::ComPtr<IMFSample> sample;
      reader->ReadSample(kVideo, 0, nullptr, &flags, &time, &sample);
      if (sample == nullptr) {
        std::printf("video %d: no sample (flags %lx)\n", i, static_cast<unsigned long>(flags));
        continue;
      }
      const uint64_t hash = Hash(sample.Get());
      const int64_t content = ContentStamp(video, hash);
      std::printf("video %d: stamp %lld ms, content = table frame at stamp %lld ms (%s)\n", i, static_cast<long long>(time / 10000),
                  static_cast<long long>(content), content < 0 ? "no match" : "match");
    }
  }
  {
    const Microsoft::WRL::ComPtr<IMFSourceReader> reader = Open(path);
    reader->SetCurrentPosition(GUID_NULL, position);
    std::printf("--- fresh seek %lld ms: audio\n", static_cast<long long>(seek));
    for (int i = 0; i < 4; i++) {
      DWORD flags = 0;
      LONGLONG time = 0;
      Microsoft::WRL::ComPtr<IMFSample> sample;
      reader->ReadSample(kAudio, 0, nullptr, &flags, &time, &sample);
      if (sample == nullptr) continue;
      const int64_t content = ContentStamp(audio, Hash(sample.Get()));
      std::printf("audio %d: stamp %lld ms, content = table sample at stamp %lld ms (%s)\n", i, static_cast<long long>(time / 10000),
                  static_cast<long long>(content), content < 0 ? "no match" : "match");
    }
  }
  return 0;
}

// `compress`: аргументы — как у метода канала.
int CompressRun(const std::vector<std::wstring>& args) {
  if (args.size() < 4) {
    std::fprintf(stderr, "usage: video-harness.exe compress <out.mp4> <video> [options]\n");
    return 1;
  }
  video_compressor::Options options;
  options.out = args[2];
  const std::wstring video = args[3];
  std::vector<std::wstring> join;
  int64_t cancel_after_ms = 0;
  for (size_t i = 4; i < args.size(); i++) {
    const std::wstring& arg = args[i];
    const auto next = [&args, &i]() -> std::wstring {
      return i + 1 < args.size() ? args[++i] : std::wstring();
    };
    if (arg == L"--join") {
      join.push_back(next());
    } else if (arg == L"--short-side") {
      options.short_side = _wtoi64(next().c_str());
    } else if (arg == L"--bitrate") {
      options.bitrate = _wtoi64(next().c_str());
    } else if (arg == L"--max-fps") {
      options.max_fps = _wtoi64(next().c_str());
    } else if (arg == L"--start") {
      options.start_ms = _wtoi64(next().c_str());
    } else if (arg == L"--end") {
      options.end_ms = _wtoi64(next().c_str());
    } else if (arg == L"--rotation") {
      options.rotation = _wtoi64(next().c_str());
    } else if (arg == L"--cancel-after") {
      cancel_after_ms = _wtoi64(next().c_str());
    } else if (arg == L"--crop") {
      const std::wstring value = next();
      size_t position = 0;
      while (position <= value.size() && options.crop.size() < 4) {
        const wchar_t* begin = value.c_str() + position;
        wchar_t* end = nullptr;
        options.crop.push_back(wcstod(begin, &end));
        if (end == begin) {
          break;
        }
        position += static_cast<size_t>(end - begin) + 1;
      }
    } else if (arg == L"--mute") {
      options.mute = true;
    } else if (arg == L"--mirror") {
      options.mirror = true;
    } else {
      std::fprintf(stderr, "unknown option %ls\n", arg.c_str());
      return 1;
    }
  }

  std::atomic<bool> cancelled(false);
  std::thread canceller;
  if (cancel_after_ms > 0) {
    canceller = std::thread([&cancelled, cancel_after_ms] {
      std::this_thread::sleep_for(std::chrono::milliseconds(cancel_after_ms));
      cancelled.store(true);
    });
  }
  int last_percent = -1;
  const auto progress = [&last_percent](double value) {
    const int percent = static_cast<int>(value * 100);
    if (percent != last_percent) {
      last_percent = percent;
      std::printf("progress %d\n", percent);
      std::fflush(stdout);
    }
  };
  const auto start = std::chrono::steady_clock::now();
  std::string error;
  std::string detail;
  const bool done = video_compressor::Compress(video, join, options, cancelled, progress, &error, &detail);
  const int64_t elapsed = MillisSince(start);
  if (canceller.joinable()) {
    canceller.join();
  }
  if (done) {
    std::printf("ok %lld ms\n", static_cast<long long>(elapsed));
    return 0;
  }
  std::printf("error %s %s %lld ms\n", error.c_str(), detail.c_str(), static_cast<long long>(elapsed));
  return 2;
}

}  // namespace

int wmain(int argc, wchar_t** argv) {
  if (argc < 3) {
    std::fprintf(stderr, "usage: video-harness.exe info <video> [thumb.jpg] [thumbAtMs] [thumbSide]\n"
                         "       video-harness.exe frames <video> <count> <side> <prefix>\n"
                         "       video-harness.exe stamps <video> [seekMs]\n"
                         "       video-harness.exe compress <out.mp4> <video> [options]\n");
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
  } else if (args[1] == L"stamps") {
    exit_code = Stamps(args);
  } else if (args[1] == L"compress") {
    exit_code = CompressRun(args);
  }
  MFShutdown();
  CoUninitialize();
  return exit_code;
}
