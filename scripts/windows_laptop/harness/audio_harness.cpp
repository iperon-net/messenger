// Харнесс устройств вывода звука (план 39, шаг 19): тот же audio_output.cpp,
// что и в раннере, консольной программой для тестового ноутбука. Сборка —
// build.sh (mingw-w64 на станции), на ноутбуке запускается в интерактивном
// сеансе (scripts/windows_laptop/check-audio-output.ps1): перечислить
// устройства можно и от службы, но играет поток пользователя.
//
//   audio-harness.exe outputs                       активные устройства: «id | имя»
//   audio-harness.exe state                         снимок sessionState
//   audio-harness.exe play <wav> [id] [--loop] [--ms N]
//                                                   играть N мс (по умолчанию
//                                                   1000), затем остановить;
//                                                   итог игры и ошибка
//   audio-harness.exe missing                       несуществующий файл
//
// Проверка без звука — silence.wav рядом с харнессом (нулевые отсчёты в
// формате рингтона: моно, 16 бит, 44,1 кГц): на общем ноутбуке проверка
// ничего не проигрывает вслух.

#include <windows.h>

#include <cstdio>
#include <cstring>
#include <string>

#include "audio_output.h"

namespace {

// UTF-16 → UTF-8 в консоль (в потоке по SSH её читает станция).
std::string Utf8(const std::wstring& text) {
  const int length = static_cast<int>(text.size());
  const int size = ::WideCharToMultiByte(CP_UTF8, 0, text.data(), length, nullptr, 0, nullptr, nullptr);
  std::string out(size, '\0');
  if (size > 0) {
    ::WideCharToMultiByte(CP_UTF8, 0, text.data(), length, &out[0], size, nullptr, nullptr);
  }
  return out;
}

int Outputs() {
  for (const audio_output::Device& device : audio_output::Outputs()) {
    std::printf("%ls | %s\n", device.id.c_str(), Utf8(device.name).c_str());
  }
  return 0;
}

const char* Yes(bool value) { return value ? "yes" : "no"; }

int State() {
  const audio_output::State state = audio_output::Snapshot();
  std::printf("output: %s\n", Utf8(state.output).c_str());
  std::printf("consoleOutput: %s\n", Utf8(state.console_output).c_str());
  std::string outputs;
  for (const std::wstring& name : state.outputs) {
    outputs += (outputs.empty() ? "" : ", ") + Utf8(name);
  }
  std::printf("outputs: [%s]\n", outputs.c_str());
  std::printf("volume: %.2f (known: %s), muted: %s (known: %s)\n", state.volume,
              Yes(state.has_volume), Yes(state.muted), Yes(state.has_muted));
  std::printf("appVolume: %.2f (known: %s), appMuted: %s (known: %s)\n",
              state.app_volume, Yes(state.has_app_volume), Yes(state.app_muted),
              Yes(state.has_app_muted));
  return 0;
}

// Играть [path] через [device] (пусто — для связи) [loop] по кругу [ms] мс,
// затем остановить: печатает итог и ошибку. [ms] — 0…600 000: отрицательное
// или огромное значение превращало Sleep в дни ожидания.
int Play(const std::string& path, const std::string& device, bool loop, int ms) {
  audio_output::Player player;
  player.Play(std::wstring(path.begin(), path.end()), std::wstring(device.begin(), device.end()), loop);
  const DWORD started = ::GetTickCount();
  ::Sleep(static_cast<DWORD>(ms < 0 ? 0 : (ms > 600000 ? 600000 : ms)));
  player.Stop();
  std::printf("wall: %u ms\n", static_cast<unsigned int>(::GetTickCount() - started));
  std::printf("play: %s\n", Utf8(player.last_play()).c_str());
  std::printf("error: %s\n", Utf8(player.last_error()).c_str());
  return player.last_error().empty() ? 0 : 1;
}

}  // namespace

int main(int argc, char** argv) {
  // COM основному потоку (MMDeviceEnumerator, WIC не нужны) — без него перечисление и снимок молча пусты.
  const HRESULT com = ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  if (FAILED(com)) {
    std::printf("CoInitializeEx failed: 0x%08lX\n", static_cast<unsigned long>(com));
    return 1;
  }
  const std::string command = argc > 1 ? argv[1] : "";
  if (command == "outputs") {
    return Outputs();
  }
  if (command == "state") {
    return State();
  }
  if (command == "play" && argc > 2) {
    std::string device;
    bool loop = false;
    int ms = 1000;
    for (int i = 3; i < argc; i++) {
      const std::string arg = argv[i];
      if (arg == "--loop") {
        loop = true;
      } else if (arg == "--ms" && i + 1 < argc) {
        ms = std::atoi(argv[++i]);
      } else {
        device = arg;
      }
    }
    return Play(argv[2], device, loop, ms);
  }
  if (command == "missing") {
    return Play("missing-file.wav", "", false, 100);
  }
  std::printf("usage: audio-harness.exe outputs | state | play <wav> [id] [--loop] [--ms N] | missing\n");
  return 2;
}
