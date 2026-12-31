#ifndef RUNNER_DESKTOP_CHANNEL_H_
#define RUNNER_DESKTOP_CHANNEL_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/method_result.h>

#include <memory>
#include <string>

class FlutterWindow;
class TrayIcon;

// Канал `net.iperon.messenger/desktop` (lib/desktop.dart) — окно и система:
// ширина списка чатов, бездействие пользователя, окно вперёд, тема рамки,
// системные настройки. Зеркало — macos/Runner/MainFlutterWindow.swift.
//
// Отвечает на каждый метод контракта. То, чего в раннере ещё нет
// (уведомления, обновления, звук — шаги 13–19 плана 39), отвечает честной
// заглушкой — значением, которое для Dart значит «функции нет»: `Desktop
// ._invoke` молчит при ошибке, а неответ повис бы навсегда.
class DesktopChannel {
 public:
  DesktopChannel(flutter::BinaryMessenger* messenger, FlutterWindow* window,
                  TrayIcon* tray);

 private:
  void Handle(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  flutter::MethodChannel<flutter::EncodableValue> channel_;
  FlutterWindow* window_;
  TrayIcon* tray_;
};

#endif  // RUNNER_DESKTOP_CHANNEL_H_
