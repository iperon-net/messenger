#ifndef RUNNER_DESKTOP_CHANNEL_H_
#define RUNNER_DESKTOP_CHANNEL_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/method_result.h>
#include <windows.h>

#include <memory>
#include <string>

#include "audio_output.h"
#include "toast_notifier.h"

class FlutterWindow;
class TrayIcon;
struct DesktopTaskQueue;

// Канал `net.iperon.messenger/desktop` (lib/desktop.dart) — окно и система:
// ширина списка чатов, бездействие пользователя, окно вперёд, тема рамки,
// системные настройки, устройства вывода звука и проигрывание файла через
// выбранное (audio_output). Зеркало — macos/Runner/MainFlutterWindow.swift.
//
// Отвечает на каждый метод контракта. То, чего в раннере ещё нет (нативное
// меню текста), отвечает честной заглушкой — значением, которое для Dart
// значит «функции нет»: `Desktop._invoke` молчит при ошибке, а неответ повис
// бы навсегда.
//
// Здесь же канал `net.iperon.messenger/call_audio` (lib/calls.dart,
// lib/call_audio_diagnostics.dart): на Windows по нему только диагностика
// звука звонка (`sessionState`), аудиосессии, как на iOS и Android, нет.
class DesktopChannel {
 public:
  DesktopChannel(flutter::BinaryMessenger* messenger, FlutterWindow* window,
                 TrayIcon* tray);

  // Сообщение окна: «есть событие уведомления» (события тостов приходят на
  // потоке WinRT и складываются в очередь) или «есть задача на поток
  // платформы» (ответ latestVersion с рабочего потока); true — сообщение
  // обработано.
  bool HandleMessage(UINT message, LPARAM lparam);

  // Зарегистрированное сообщение «событие уведомления».
  UINT toast_message() const { return toast_message_; }

 private:
  void Handle(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  // `call_audio`: снимок устройств вывода и громкости (CALLAUDIO session).
  void HandleCallAudio(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  // Тап, «Ответить», … — на потоке окна ([HandleMessage]).
  void OnToastEvent(const toast::Event& event);

  // Очередь событий тостов от потока WinRT: окну уходит только сигнал
  // (зарегистрированное сообщение может прислать любой процесс — указатель
  // через LPARAM не передаётся).
  struct ToastQueue;

  flutter::MethodChannel<flutter::EncodableValue> channel_;
  // `call_audio` — диагностика звука звонка (HandleCallAudio).
  flutter::MethodChannel<flutter::EncodableValue> call_audio_channel_;
  FlutterWindow* window_;
  TrayIcon* tray_;
  std::unique_ptr<toast::ToastNotifier> toasts_;
  UINT toast_message_ = 0;
  std::shared_ptr<ToastQueue> toast_queue_;
  // Задачи на поток платформы (ответ latestVersion с рабочего потока) — та же
  // схема: очередь, окну — только сигнал.
  UINT task_message_ = 0;
  std::shared_ptr<DesktopTaskQueue> task_queue_;
  // Проигрыватель рингтона и проверки динамика — один на приложение: новая
  // игра останавливает предыдущую.
  audio_output::Player player_;
};

#endif  // RUNNER_DESKTOP_CHANNEL_H_
