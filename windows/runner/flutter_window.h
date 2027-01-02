#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <memory>
#include <string>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

  // Создаёт окно [title] там, где оно было в прошлый раз (значения X, Y, Width,
  // Height, Maximized в HKCU\Software\Iperon\Window: положение в физических
  // пикселях, размер — логический, в DPI монитора), иначе — 1100×760 по центру
  // основного монитора, как на macOS.
  bool CreateRestored(const std::wstring& title);

  // Показать и вынести вперёд (вторая копия, уведомление, звонок). [attention]
  // — входящий звонок: окно поверх остальных, пока звонят, а кнопка на панели
  // задач мигает, пока его не откроют; [CancelAttention] возвращает обычный
  // уровень (на macOS — level = .floating и criticalRequest).
  void ShowAndActivate(bool attention);

  // Кнопка на панели задач мигнула несколько раз (как один прыжок значка в
  // Dock).
  void RequestAttention();

  // Обычный уровень окна; мигание останавливается.
  void CancelAttention();

  // Завершить приложение — закрыть окно по-настоящему (крестик его только
  // прячет): «Завершить» в меню трея, WM_ENDSESSION и запуск установщика
  // обновления.
  void Quit();

  // Проверить обновления с окном WinSparkle — «Проверить обновления…» в меню
  // трея и пункт «Обновить» в «Общих» (канал desktop).
  void CheckForUpdates();

  // Автозапуск (--autostart): окно не показывается после первого кадра —
  // приложение живёт в трее, окно открывает клик по значку.
  void SetStartHidden() { start_hidden_ = true; }

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  bool Show() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // Запомнить положение и размер (свёрнутое и развёрнутое — только флаг).
  void SavePlacement();

  // Перерисовать окно — движок показывает кадр (после включения дисплея и
  // смены видеорежима: показанное при погасшем дисплее до экрана не дошло).
  void Redraw();

  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // Значок в области уведомлений (tray_icon.cpp).
  std::unique_ptr<class TrayIcon> tray_;

  // Канал net.iperon.messenger/desktop (lib/desktop.dart).
  std::unique_ptr<class DesktopChannel> desktop_channel_;

  // Канал net.iperon.messenger/video (lib/chats/video_prepare.dart) —
  // свойства видео и кадры перед отправкой.
  std::unique_ptr<class VideoChannel> video_channel_;

  // Первый кадр не показывает окно (автозапуск).
  bool start_hidden_ = false;

  // Зарегистрированное сообщение «показать окно» от второй копии.
  UINT show_window_message_ = 0;

  // Уведомления о включении дисплея (RegisterPowerSettingNotification).
  HPOWERNOTIFY display_state_notification_ = nullptr;

  // Окно было развёрнуто на весь экран — показать так же.
  bool maximized_ = false;

  // Окно уже показывалось (после первого кадра или из трея).
  bool shown_ = false;

  // Пользователь тянет рамку или заголовок (WM_ENTERSIZEMOVE … WM_EXITSIZEMOVE).
  bool in_size_move_ = false;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
