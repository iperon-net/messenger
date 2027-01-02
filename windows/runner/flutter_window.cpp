#include "flutter_window.h"

#include <flutter/flutter_view_controller.h>
#include <flutter_windows.h>

#include <algorithm>
#include <optional>

#include "app_updater.h"
#include "desktop_channel.h"
#include "tray_icon.h"
#include "video_channel.h"
#include "flutter/generated_plugin_registrant.h"
#include "settings.h"

namespace {

// Как окно macOS (MainMenu.xib): 1100×760; минимум — в Win32Window.
constexpr unsigned int kDefaultWidth = 1100;
constexpr unsigned int kDefaultHeight = 760;

// Положение и размер окна — HKCU\Software\Iperon\Window.
constexpr wchar_t kWindowKey[] = L"Window";

// Запомненное окно должно попадать в рабочий прямоугольник монитора хотя бы
// на столько пикселей с каждой стороны; иначе монитор отключили (или изменили
// масштаб) — окно возвращается на основной.
constexpr long kMinVisible = 80;

// GUID_CONSOLE_DISPLAY_STATE (winnt.h): задаём тут, не связываясь с uuid.lib.
constexpr GUID kDisplayStateGuid = {
    0x6fe69556, 0x704a, 0x47a0,
    {0x8f, 0x24, 0xc2, 0x8d, 0x93, 0x6f, 0xda, 0x47}};

// POWERBROADCAST_SETTING::Data для него: 0 — дисплей погашен, 1 — включён,
// 2 — приглушён.
constexpr UCHAR kDisplayOff = 0;

// Повторная перерисовка после включения дисплея (не kCheckTimer из
// tray_icon.cpp).
constexpr UINT_PTR kDisplayRedrawTimer = 0x4452;
constexpr UINT kDisplayRedrawDelayMs = 500;

struct Placement {
  // Физические пиксели.
  POINT origin;
  // Логические (в DPI монитора) — как принимает Win32Window::Create.
  Win32Window::Size size;
  bool maximized;
};

// Масштаб монитора (доля от 96 dpi).
double ScaleOf(HMONITOR monitor) {
  return FlutterDesktopGetDpiForMonitor(monitor) / 96.0;
}

// Запомненное окно (см. [SavePlacement]) или nullopt — не запомнено либо
// невидимо ни на одном мониторе. Больше рабочего прямоугольника не
// восстанавливается: масштаб монитора могли поменять.
std::optional<Placement> LoadPlacement() {
  const auto x = settings::GetDword(kWindowKey, L"X");
  const auto y = settings::GetDword(kWindowKey, L"Y");
  const auto width = settings::GetDword(kWindowKey, L"Width");
  const auto height = settings::GetDword(kWindowKey, L"Height");
  if (!x.has_value() || !y.has_value() || !width.has_value() ||
      !height.has_value() || *width == 0 || *height == 0) {
    return std::nullopt;
  }
  Placement placement{
      POINT{static_cast<LONG>(*x), static_cast<LONG>(*y)},
      Win32Window::Size(static_cast<unsigned int>(*width),
                        static_cast<unsigned int>(*height)),
      settings::GetDword(kWindowKey, L"Maximized").value_or(0) != 0};

  const HMONITOR monitor =
      MonitorFromPoint(placement.origin, MONITOR_DEFAULTTONEAREST);
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  if (!GetMonitorInfoW(monitor, &info)) {
    return std::nullopt;
  }
  const double scale = ScaleOf(monitor);
  RECT window{};
  window.left = placement.origin.x;
  window.top = placement.origin.y;
  window.right = placement.origin.x +
                 static_cast<LONG>(placement.size.width * scale);
  window.bottom = placement.origin.y +
                  static_cast<LONG>(placement.size.height * scale);
  RECT visible{};
  if (!IntersectRect(&visible, &window, &info.rcWork) ||
      visible.right - visible.left < kMinVisible ||
      visible.bottom - visible.top < kMinVisible) {
    return std::nullopt;
  }
  const RECT& work = info.rcWork;
  placement.size = Win32Window::Size(
      std::min(placement.size.width,
               static_cast<unsigned int>((work.right - work.left) / scale)),
      std::min(placement.size.height,
               static_cast<unsigned int>((work.bottom - work.top) / scale)));
  return placement;
}

// Умолчание: по центру рабочего прямоугольника основного монитора (как
// center() на macOS).
Placement DefaultPlacement() {
  const HMONITOR monitor =
      MonitorFromPoint(POINT{0, 0}, MONITOR_DEFAULTTOPRIMARY);
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  Placement placement{POINT{10, 10},
                       Win32Window::Size(kDefaultWidth, kDefaultHeight), false};
  if (GetMonitorInfoW(monitor, &info)) {
    const double scale = ScaleOf(monitor);
    const LONG width = static_cast<LONG>(kDefaultWidth * scale);
    const LONG height = static_cast<LONG>(kDefaultHeight * scale);
    const RECT& work = info.rcWork;
    placement.origin.x =
        work.left + std::max<LONG>(0, (work.right - work.left - width) / 2);
    placement.origin.y =
        work.top + std::max<LONG>(0, (work.bottom - work.top - height) / 2);
  }
  return placement;
}

// Вынести окно на передний план; true — получилось. SetForegroundWindow
// работает не из любого процесса: на время подключаем свой поток к потоку
// активного окна — тогда система даёт забрать фокус (вторая копия передаёт
// это право через AllowSetForegroundWindow).
bool BringToForeground(HWND window) {
  const HWND foreground = GetForegroundWindow();
  const DWORD foreground_thread =
      foreground != nullptr ? GetWindowThreadProcessId(foreground, nullptr)
                            : 0;
  const DWORD thread = GetCurrentThreadId();
  // К потоку зависшего приложения не подключаемся: общий с ним ввод замирает
  // вместе с ним, и наше окно повисло бы на месте фокуса.
  const bool attached =
      foreground_thread != 0 && foreground_thread != thread &&
      !IsHungAppWindow(foreground) &&
      AttachThreadInput(thread, foreground_thread, TRUE) != 0;
  BringWindowToTop(window);
  const bool activated = SetForegroundWindow(window) != 0;
  if (attached) {
    AttachThreadInput(thread, foreground_thread, FALSE);
  }
  return activated;
}

void Flash(HWND window, DWORD flags, UINT count) {
  FLASHWINFO flash{};
  flash.cbSize = sizeof(flash);
  flash.hwnd = window;
  flash.dwFlags = flags;
  flash.uCount = count;
  FlashWindowEx(&flash);
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {
  show_window_message_ = RegisterWindowMessageW(kShowWindowMessageName);
}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::CreateRestored(const std::wstring& title) {
  const Placement placement = LoadPlacement().value_or(DefaultPlacement());
  maximized_ = placement.maximized;
  return Win32Window::Create(
      title, Win32Window::Point(placement.origin.x, placement.origin.y),
      placement.size);
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  // Дисплей погасили и включили — WM_POWERBROADCAST с PBT_POWERSETTINGCHANGE.
  display_state_notification_ = RegisterPowerSettingNotification(
      GetHandle(), &kDisplayStateGuid, DEVICE_NOTIFY_WINDOW_HANDLE);

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  // Значок трея живёт с самого старта, как NSStatusItem: через него же
  // завершают приложение, окно которого спрятано.
  tray_ = std::make_unique<TrayIcon>(GetHandle(), this);
  tray_->Add();
  desktop_channel_ = std::make_unique<DesktopChannel>(
      flutter_controller_->engine()->messenger(), this, tray_.get());
  video_channel_ = std::make_unique<VideoChannel>(
      flutter_controller_->engine()->messenger(), GetHandle());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    if (!start_hidden_) {
      this->Show();
    }
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  // Обновитель (WinSparkle) запускается, когда окно уже показано: его окно
  // появляется поверх. Сообщение разбирается циклом — после Show().
  PostMessageW(GetHandle(), app_updater::start_message(), 0, 0);

  return true;
}

void FlutterWindow::OnDestroy() {
  // Остановить WinSparkle до того, как уйдут окно и каналы: её поток ещё
  // может послать окну запрос на выход.
  app_updater::Cleanup();
  video_channel_ = nullptr;
  desktop_channel_ = nullptr;
  tray_ = nullptr;
  if (display_state_notification_ != nullptr) {
    UnregisterPowerSettingNotification(display_state_notification_);
    display_state_notification_ = nullptr;
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::Redraw() {
  // Недействительная область → WM_PAINT → движок показывает кадр.
  RedrawWindow(GetHandle(), nullptr, nullptr,
               RDW_INVALIDATE | RDW_ALLCHILDREN | RDW_UPDATENOW);
}

bool FlutterWindow::Show() {
  // Было развёрнуто на весь экран — показываем развёрнутым.
  shown_ = true;
  return ShowWindow(GetHandle(),
                     maximized_ ? SW_SHOWMAXIMIZED : SW_SHOWNORMAL) != 0;
}

void FlutterWindow::ShowAndActivate(bool attention) {
  const HWND window = GetHandle();
  if (window == nullptr) {
    return;
  }
  // Входящий звонок: окно поверх остальных, пока звонят.
  if (attention) {
    SetWindowPos(window, HWND_TOPMOST, 0, 0, 0, 0,
                 SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
  }
  if (shown_) {
    ShowWindow(window, IsIconic(window) ? SW_RESTORE : SW_SHOW);
  } else {
    // Автозапуск без окна: окно ещё не показывалось ни разу — первый показ
    // как после первого кадра (развёрнутым, если так запомнено), иначе окно
    // стояло бы обычного размера.
    Show();
  }
  // Спрятанное окно могло не перерисовываться — кадр строится заново.
  if (flutter_controller_) {
    flutter_controller_->ForceRedraw();
  }
  const bool activated = BringToForeground(window);
  // Фокус у другого приложения система может не отдать — тогда окно
  // показано, а кнопка на панели задач мигает, пока его не откроют.
  if (attention) {
    Flash(window, FLASHW_ALL | FLASHW_TIMERNOFG, 0);
  } else if (!activated) {
    Flash(window, FLASHW_TRAY, 3);
  }
}

void FlutterWindow::Quit() {
  SavePlacement();
  DestroyWindow(GetHandle());
}

void FlutterWindow::CheckForUpdates() {
  app_updater::Check();
}

void FlutterWindow::RequestAttention() {
  const HWND window = GetHandle();
  if (window != nullptr) {
    Flash(window, FLASHW_TRAY, 3);
  }
}

void FlutterWindow::CancelAttention() {
  const HWND window = GetHandle();
  if (window == nullptr) {
    return;
  }
  Flash(window, FLASHW_STOP, 0);
  SetWindowPos(window, HWND_NOTOPMOST, 0, 0, 0, 0,
               SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
}

void FlutterWindow::SavePlacement() {
  const HWND window = GetHandle();
  // Свёрнутое окно лежит за экраном — его прямоугольник не трогаем.
  if (window == nullptr || IsIconic(window)) {
    return;
  }
  const bool maximized = IsZoomed(window) != 0;
  settings::SetDword(kWindowKey, L"Maximized", maximized ? 1 : 0);
  // Развёрнутое: нормальный прямоугольник не меняется, запомнен раньше.
  if (maximized) {
    return;
  }
  RECT rect;
  if (!GetWindowRect(window, &rect)) {
    return;
  }
  // Размер — логический, в DPI монитора окна: при другом масштабе окно
  // останется того же видимого размера (как при переносе между мониторами).
  const double scale =
      ScaleOf(MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST));
  settings::SetDword(kWindowKey, L"X", static_cast<DWORD>(rect.left));
  settings::SetDword(kWindowKey, L"Y", static_cast<DWORD>(rect.top));
  settings::SetDword(
      kWindowKey, L"Width",
      static_cast<DWORD>(std::max<LONG>(
          1, static_cast<LONG>((rect.right - rect.left) / scale))));
  settings::SetDword(
      kWindowKey, L"Height",
      static_cast<DWORD>(std::max<LONG>(
          1, static_cast<LONG>((rect.bottom - rect.top) / scale))));
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  if (message == show_window_message_ && show_window_message_ != 0) {
    // Вторая копия приложения: окно могло быть спрятано в трей.
    ShowAndActivate(false);
    return 0;
  }

  if (message == app_updater::start_message()) {
    // Запущен — «Проверить обновления…» в меню трея; нет (debug, без ключа,
    // без DLL) — пункта не будет.
    if (tray_ != nullptr) {
      tray_->SetUpdatesEnabled(app_updater::Start(GetHandle()));
    }
    return 0;
  }
  if (message == app_updater::quit_message()) {
    // WinSparkle запустила установщик: выйти, чтобы он заменил файлы.
    Quit();
    return 0;
  }

  if (tray_) {
    if (tray_->HandleMessage(message, lparam)) {
      return 0;
    }
    if (message == WM_TIMER && tray_->HandleTimer(wparam)) {
      return 0;
    }
    if (message == tray_->taskbar_created_message()) {
      tray_->OnTaskbarCreated();
      return 0;
    }
    if (message == tray_->taskbar_button_created_message()) {
      // Панель задач завела кнопку окна заново — бейдж на ней ставится снова.
      tray_->UpdateOverlay();
      return 0;
    }
  }
  // Уведомления: тап и «Ответить» приходят из системы через сообщение окна.
  if (desktop_channel_ != nullptr &&
      desktop_channel_->HandleMessage(message, lparam)) {
    return 0;
  }
  // Ответы канала видео: файл читает рабочий поток, в Dart ответ уходит здесь.
  if (video_channel_ != nullptr && video_channel_->HandleMessage(message, lparam)) {
    return 0;
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;

    case WM_POWERBROADCAST:
      // Дисплей включился (крышку открыли, разбудили вводом). Кадры, показанные
      // при погасшем дисплее, до экрана не дошли, а новый кадр Flutter сам не
      // планирует: окно, запущенное при погасшем дисплее, оставалось белым до
      // клика по нему или изменения размера. Сразу и ещё раз через полсекунды —
      // первый кадр мог уйти раньше, чем дисплей готов.
      if (wparam == PBT_POWERSETTINGCHANGE) {
        const auto* setting =
            reinterpret_cast<const POWERBROADCAST_SETTING*>(lparam);
        if (IsEqualGUID(setting->PowerSetting, kDisplayStateGuid) &&
            setting->Data[0] != kDisplayOff) {
          Redraw();
          SetTimer(hwnd, kDisplayRedrawTimer, kDisplayRedrawDelayMs, nullptr);
        }
      }
      break;

    case WM_DISPLAYCHANGE:
      // Сменился видеорежим (подключили монитор, изменили масштаб) — то же.
      Redraw();
      break;

    case WM_TIMER:
      if (wparam == kDisplayRedrawTimer) {
        KillTimer(hwnd, kDisplayRedrawTimer);
        Redraw();
        return 0;
      }
      break;

    case WM_CLOSE:
      // Крестик — в трей: окно только прячется, стрим живёт. Выход —
      // «Завершить» в меню трея и WM_ENDSESSION. Без значка (Explorer его не
      // принял) прятать окно некуда — закрываемся по-настоящему.
      SavePlacement();
      if (tray_ != nullptr && tray_->present()) {
        ShowWindow(hwnd, SW_HIDE);
      } else {
        Quit();
      }
      return 0;

    case WM_QUERYENDSESSION:
      // Завершение работы, выход из системы, обновление (Restart Manager шлёт
      // ENDSESSION_CLOSEAPP): закрываемся по-настоящему.
      return TRUE;

    case WM_SHOWWINDOW:
      // Окно снова видно — кнопка на панели задач вернулась, бейдж на ней
      // ставится заново.
      if (wparam != 0 && tray_ != nullptr) {
        tray_->UpdateOverlay();
      }
      break;

    case WM_ENDSESSION:
      if (wparam != 0) {
        Quit();
      }
      return 0;

    case WM_ENTERSIZEMOVE:
      // Пока тянут рамку, размеры меняются на каждом шаге — в реестр пишем
      // один раз, в конце.
      in_size_move_ = true;
      break;

    case WM_SIZE:
      // Нормальным или развёрнутым — запоминаем; свёрнутое (координаты за
      // экраном) — нет.
      if (!in_size_move_ &&
          (wparam == SIZE_RESTORED || wparam == SIZE_MAXIMIZED)) {
        SavePlacement();
      }
      break;

    case WM_EXITSIZEMOVE:
      in_size_move_ = false;
      SavePlacement();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
