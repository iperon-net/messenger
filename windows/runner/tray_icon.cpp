#include "tray_icon.h"

#include <shellapi.h>

#include <string>

#include "flutter_window.h"
#include "resource.h"

namespace {

// Значок опознаётся парой «окно + идентификатор», как у большинства
// приложений. GUID (NIF_GUID) не используется: Windows привязывает его к пути
// exe (NOTIFYICONDATA: при переносе файла значок перерегистрируют с новым
// GUID), а после убитого процесса NIM_ADD с тем же GUID ещё несколько секунд
// отказывает.
constexpr UINT kIconId = 1;

// Таймер окна, по которому проверяется, что Explorer принял значок ([Add]).
constexpr UINT_PTR kCheckTimer = 0x4950;
constexpr UINT kCheckIntervalMs = 1000;
constexpr int kCheckAttempts = 20;

constexpr UINT kCommandOpen = 1;
constexpr UINT kCommandQuit = 2;
constexpr UINT kCommandUpdates = 3;

// Значок трея — маленький системный (16 px при 100 %), из ресурсов exe.
HICON LoadAppIcon() {
  const int size = GetSystemMetrics(SM_CXSMICON);
  return static_cast<HICON>(LoadImageW(
      GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
      size, size, LR_DEFAULTCOLOR));
}

}  // namespace

TrayIcon::TrayIcon(HWND window, FlutterWindow* owner)
    : window_(window), owner_(owner), open_(L"Open Iperon"),
      quit_(L"Quit Iperon"), updates_(L"Check for Updates\u2026") {
  // Подписи до setTrayMenu из Dart — там те же строки на языке приложения.
  callback_message_ = RegisterWindowMessageW(L"Iperon.TrayIcon");
  taskbar_created_message_ = RegisterWindowMessageW(L"TaskbarCreated");
  // Панель задач завела кнопку окна (окно показано впервые после её
  // перезапуска): бейдж на кнопке ставится заново.
  taskbar_button_created_message_ =
      RegisterWindowMessageW(L"TaskbarButtonCreated");
  icon_ = LoadAppIcon();
}

TrayIcon::~TrayIcon() {
  KillTimer(window_, kCheckTimer);
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(data);
  data.hWnd = window_;
  data.uID = kIconId;
  Shell_NotifyIconW(NIM_DELETE, &data);
  if (badge_ != nullptr) {
    DestroyIcon(badge_);
  }
  if (icon_ != nullptr) {
    DestroyIcon(icon_);
  }
}

NOTIFYICONDATAW TrayIcon::Data() const {
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(data);
  data.hWnd = window_;
  data.uID = kIconId;
  data.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  data.uCallbackMessage = callback_message_;
  data.hIcon = icon_;
  const std::wstring tip =
      count_ > 0 ? L"Iperon \u2014 " + std::to_wstring(count_)
                 : std::wstring(L"Iperon");
  lstrcpynW(data.szTip, tip.c_str(), 128);
  return data;
}

bool TrayIcon::Add() {
  KillTimer(window_, kCheckTimer);
  NOTIFYICONDATAW data = Data();
  // Прошлый экземпляр могли убить (не вышел) — Explorer ещё держит его значок
  // с тем же идентификатором: дескрипторы окон переиспользуются. Такой
  // дубликат Explorer не даёт добавить заново, зато даёт удалить.
  Shell_NotifyIconW(NIM_DELETE, &data);
  present_ = Shell_NotifyIconW(NIM_ADD, &data) != 0;
  if (present_) {
    UpdateOverlay();
  }
  // Explorer может отказаться (области уведомлений ещё нет — автозапуск при
  // входе, только что перезапущен): по таймеру значок проверяется и, если его
  // нет, ставится заново.
  attempts_ = 0;
  ScheduleCheck();
  return present_;
}

void TrayIcon::ScheduleCheck() {
  if (attempts_ < kCheckAttempts) {
    SetTimer(window_, kCheckTimer, kCheckIntervalMs, nullptr);
  }
}

bool TrayIcon::HandleTimer(WPARAM timer_id) {
  if (timer_id != kCheckTimer) {
    return false;
  }
  KillTimer(window_, kCheckTimer);
  NOTIFYICONDATAW data = Data();
  // NIM_MODIFY отказывает, только если Explorer значка не знает.
  if (Shell_NotifyIconW(NIM_MODIFY, &data)) {
    present_ = true;
    return true;
  }
  present_ = false;
  ++attempts_;
  if (Shell_NotifyIconW(NIM_ADD, &data)) {
    present_ = true;
    UpdateOverlay();
  }
  ScheduleCheck();
  return true;
}

void TrayIcon::SetTitles(const std::wstring& open,
                         const std::wstring& quit,
                         const std::wstring& updates) {
  open_ = open;
  quit_ = quit;
  updates_ = updates;
}

void TrayIcon::SetUpdatesEnabled(bool enabled) {
  updates_enabled_ = enabled;
}

void TrayIcon::SetCount(int count) {
  if (count == count_) {
    return;
  }
  count_ = count;
  NOTIFYICONDATAW data = Data();
  Shell_NotifyIconW(NIM_MODIFY, &data);
  UpdateOverlay();
}

void TrayIcon::UpdateOverlay() {
  if (badge_ != nullptr) {
    DestroyIcon(badge_);
    badge_ = nullptr;
  }
  if (!taskbar_list_) {
    CoCreateInstance(CLSID_TaskbarList, nullptr, CLSCTX_INPROC_SERVER,
                     IID_ITaskbarList3,
                     reinterpret_cast<LPVOID*>(taskbar_list_.GetAddressOf()));
    if (taskbar_list_) {
      taskbar_list_->HrInit();
    }
  }
  if (!taskbar_list_) {
    return;
  }
  if (count_ > 0) {
    badge_ = MakeBadgeIcon(count_, GetSystemMetrics(SM_CXSMICON));
  }
  // Не нарисовался — бейджа нет, число остаётся в подсказке значка.
  const std::wstring description =
      badge_ != nullptr ? std::to_wstring(count_) : std::wstring();
  taskbar_list_->SetOverlayIcon(window_, badge_,
                                description.empty() ? nullptr
                                                    : description.c_str());
}

bool TrayIcon::HandleMessage(UINT message, LPARAM lparam) {
  if (message != callback_message_) {
    return false;
  }
  // Без NIM_SETVERSION Explorer присылает сами сообщения мыши: правый клик —
  // WM_RBUTTONUP, клавиша меню — WM_CONTEXTMENU.
  if (lparam == WM_LBUTTONUP || lparam == WM_LBUTTONDBLCLK) {
    owner_->ShowAndActivate(false);
    return true;
  }
  if (lparam == WM_RBUTTONUP || lparam == WM_CONTEXTMENU) {
    ShowMenu();
    return true;
  }
  return false;
}

void TrayIcon::ShowMenu() {
  HMENU menu = CreatePopupMenu();
  AppendMenuW(menu, MF_STRING, kCommandOpen, open_.c_str());
  // Как в строке меню macOS: обновления — между «Открыть» и «Завершить»,
  // только когда обновитель этой сборки жив.
  if (updates_enabled_) {
    AppendMenuW(menu, MF_STRING, kCommandUpdates, updates_.c_str());
  }
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kCommandQuit, quit_.c_str());
  POINT point{};
  GetCursorPos(&point);
  // Меню закрывается щелчком мимо, только пока окно активно: право забрать
  // передний план даёт сам клик по значку. После меню — сообщение, иначе
  // следующее меню не закроется.
  SetForegroundWindow(window_);
  const UINT command =
      TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON, point.x, point.y,
                     0, window_, nullptr);
  PostMessageW(window_, WM_NULL, 0, 0);
  DestroyMenu(menu);
  if (command == kCommandOpen) {
    owner_->ShowAndActivate(false);
  } else if (command == kCommandUpdates) {
    owner_->CheckForUpdates();
  } else if (command == kCommandQuit) {
    owner_->Quit();
  }
}

void TrayIcon::OnTaskbarCreated() {
  taskbar_list_ = nullptr;
  present_ = false;
  Add();
}
