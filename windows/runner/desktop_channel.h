#ifndef RUNNER_DESKTOP_CHANNEL_H_
#define RUNNER_DESKTOP_CHANNEL_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/method_result.h>
#include <windows.h>

#include <memory>
#include <string>

#include "toast_notifier.h"

class FlutterWindow;
class TrayIcon;
struct DesktopTaskQueue;

// Канал `net.iperon.messenger/desktop` (lib/desktop.dart) — окно и система:
// ширина списка чатов, бездействие пользователя, окно вперёд, тема рамки,
// системные настройки. Зеркало — macos/Runner/MainFlutterWindow.swift.
//
// Отвечает на каждый метод контракта. То, чего в раннере ещё нет (звук — шаг 19
// плана 39), отвечает честной заглушкой — значением, которое для Dart значит
// «функции нет»: `Desktop._invoke` молчит при ошибке, а неответ повис бы
// навсегда.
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

  // Тап, «Ответить», … — на потоке окна ([HandleMessage]).
  void OnToastEvent(const toast::Event& event);

  // Очередь событий тостов от потока WinRT: окну уходит только сигнал
  // (зарегистрированное сообщение может прислать любой процесс — указатель
  // через LPARAM не передаётся).
  struct ToastQueue;

  flutter::MethodChannel<flutter::EncodableValue> channel_;
  FlutterWindow* window_;
  TrayIcon* tray_;
  std::unique_ptr<toast::ToastNotifier> toasts_;
  UINT toast_message_ = 0;
  std::shared_ptr<ToastQueue> toast_queue_;
  // Задачи на поток платформы (ответ latestVersion с рабочего потока) — та же
  // схема: очередь, окну — только сигнал.
  UINT task_message_ = 0;
  std::shared_ptr<DesktopTaskQueue> task_queue_;
};

#endif  // RUNNER_DESKTOP_CHANNEL_H_
