#ifndef RUNNER_TRAY_ICON_H_
#define RUNNER_TRAY_ICON_H_

#include <windows.h>
#include <shobjidl.h>
#include <wrl/client.h>

#include <string>

#include "badge_icon.h"

class FlutterWindow;

// Значок в области уведомлений — как NSStatusItem в строке меню macOS
// (TrayIcon в MainFlutterWindow.swift): клик — окно, правый клик — меню
// («Открыть», «Проверить обновления…», «Завершить»), в подсказке — число
// непрочитанных чатов. То же число — бейдж на кнопке панели задач
// (ITaskbarList3::SetOverlayIcon), как бейдж значка в Dock.
class TrayIcon {
 public:
  // [window] получает клики по значку, его открывают и закрывают из меню.
  TrayIcon(HWND window, FlutterWindow* owner);
  ~TrayIcon();

  // Поставить значок. Новый Explorer о старом не знает, поэтому после его
  // перезапуска значок ставится заново ([OnTaskbarCreated]). Explorer может
  // принять значок и не показать его или отказаться, пока не готов, — тогда
  // добавление повторяется по таймеру ([HandleTimer]).
  bool Add();

  // Подписи пунктов меню на языке приложения (setTrayMenu из Dart).
  void SetTitles(const std::wstring& open, const std::wstring& quit,
                 const std::wstring& updates);

  // Обновитель этой сборки запущен: «Проверить обновления…» показывается
  // (в debug и без ключа пункта нет — как в строке меню macOS).
  void SetUpdatesEnabled(bool enabled);

  // Число непрочитанных чатов — в подсказке и бейджем на кнопке панели задач;
  // 0 — снять.
  void SetCount(int count);

  // Бейдж на кнопке панели задач: у спрятанного окна кнопки нет, показанное
  // окно получает бейдж снова.
  void UpdateOverlay();

  // Сообщение окну, относящееся к значку (клик, правый клик); true — оно.
  bool HandleMessage(UINT message, LPARAM lparam);

  // WM_TIMER окна: true — таймер значка (проверка, что значок на месте).
  bool HandleTimer(WPARAM timer_id);

  // Explorer перезапустился: значок и бейдж ставятся заново.
  void OnTaskbarCreated();

  // Explorer держит значок (последние NIM_ADD или NIM_MODIFY удались).
  bool present() const { return present_; }

  // Зарегистрированное сообщение TaskbarCreated.
  UINT taskbar_created_message() const { return taskbar_created_message_; }

  // Зарегистрированное сообщение TaskbarButtonCreated.
  UINT taskbar_button_created_message() const {
    return taskbar_button_created_message_;
  }

 private:
  NOTIFYICONDATAW Data() const;
  void ShowMenu();
  void ScheduleCheck();

  HWND window_;
  FlutterWindow* owner_;
  // Сеанс GDI+ для бейджа — живёт, пока живёт значок.
  GdiplusSession gdiplus_;
  Microsoft::WRL::ComPtr<ITaskbarList3> taskbar_list_;
  std::wstring open_;
  std::wstring quit_;
  std::wstring updates_;
  bool updates_enabled_ = false;
  int count_ = 0;
  HICON icon_ = nullptr;
  HICON badge_ = nullptr;
  UINT callback_message_ = 0;
  UINT taskbar_created_message_ = 0;
  UINT taskbar_button_created_message_ = 0;
  bool present_ = false;
  // Сколько раз добавляли заново после последнего успешного добавления.
  int attempts_ = 0;
};

#endif  // RUNNER_TRAY_ICON_H_
