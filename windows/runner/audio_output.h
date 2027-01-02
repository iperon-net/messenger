#ifndef RUNNER_AUDIO_OUTPUT_H_
#define RUNNER_AUDIO_OUTPUT_H_

#include <atomic>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

// Устройства вывода звука (WASAPI) и проигрывание файла через выбранное —
// звонки (docs/plans/39-windows-client.md, шаг 19). Зеркало — audioOutputs /
// playTestSound / stopSound в macos/Runner/MainFlutterWindow.swift.
//
// Контракт с WebRTC: и id, и имя устройство получает те же, что WebRTC отдаёт
// своему списку устройств (audio_device_core_win.cc в libwebrtc m150): id —
// строка конечной точки (IMMDevice::GetId), имя — PKEY_Device_FriendlyName,
// список — активные устройства вывода. Поэтому id отсюда Dart передаёт в
// Room.setAudioOutputDevice как есть, а имя ищет в списке WebRTC.
//
// Без выбранного динамика WebRTC играет в устройство по умолчанию для связи
// (роль eCommunications), а не общесистемное — рингтон с пустым устройством
// идёт туда же, чтобы звонок и рингтон звучали из одного выхода.
namespace audio_output {

struct Device {
  std::wstring id;
  std::wstring name;
};

// Активные устройства вывода. Пусто — спросить системы не удалось.
std::vector<Device> Outputs();

// Снимок для диагностики звука звонка (строка `CALLAUDIO session`,
// lib/call_audio_diagnostics.dart): устройства по умолчанию, громкость и mute
// устройства и приложения в микшере. Чего прочитать не удалось, того и нет.
struct State {
  // Устройство по умолчанию для связи — в него играет WebRTC.
  std::wstring output;
  // Общесистемное по умолчанию — в него играют гудки audioplayers.
  std::wstring console_output;
  // Имена активных устройств вывода.
  std::vector<std::wstring> outputs;
  // Громкость (0..1) и mute устройства для связи.
  bool has_volume = false;
  float volume = 0;
  bool has_muted = false;
  bool muted = false;
  // То же для приложения в микшере на этом устройстве.
  bool has_app_volume = false;
  float app_volume = 0;
  bool has_app_muted = false;
  bool app_muted = false;
};

State Snapshot();

// Проигрыватель — один на приложение: файл читает и играет рабочий поток,
// новая игра останавливает предыдущую. Методы — с потока платформы.
class Player {
 public:
  Player();
  ~Player();

  // Проиграть WAV-файл [path] через устройство [device] (id конечной точки;
  // пусто — устройство для связи) один раз или по кругу ([loop]). Открывает
  // файл и устройство рабочий поток: ошибка (файла нет, файл не читается)
  // остаётся в [last_error] — её читает диагностика. Выбранного устройства
  // уже нет (вынули гарнитуру) — играет в устройство по умолчанию, ошибка в
  // отчёте сообщает об этом.
  void Play(const std::wstring& path, const std::wstring& device, bool loop);

  // Остановить текущую игру (ждёт поток — до буфера, ~20 мс).
  void Stop();

  // Почему не сыграл последний файл; пусто — файлы открывались.
  std::wstring last_error() const;

  // Итог последней игры (формат файла, сколько записано в устройство и куда,
  // чем кончилась) — проверка на ноутбуке (харнесс); пусто — игры ещё не было.
  std::wstring last_play() const;

 private:
  // Останавливает игру, если она была, и собирает её ошибку.
  void HaltLocked();

  mutable std::mutex mutex_;
  std::thread thread_;
  std::shared_ptr<std::atomic<bool>> stop_;
  // Ошибка рабочего потока: он пишет сюда под своей блокировкой — общая с
  // [mutex_] не годится, платформа держит её, дожидаясь поток в [Stop].
  std::shared_ptr<struct ErrorSlot> error_;
};

}  // namespace audio_output

#endif  // RUNNER_AUDIO_OUTPUT_H_
