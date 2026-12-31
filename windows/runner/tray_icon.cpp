#include "tray_icon.h"

#include <shellapi.h>

#include <string>

#include "flutter_window.h"
#include "resource.h"

namespace {

// Идентификатор значка: по нему Windows помнит, показывать ли значок на панели
// задач, и по нему же значок находят тесты ноутбука (Shell_NotifyIconGetRect).
constexpr GUID kIconGuid = {0x9f4f2c3e, 0x6b1a, 0x4e2d,
                            {0x8c, 0x7b, 0x3a, 0x5d, 0x1e, 0x0f, 0x2b, 0x64}};
constexpr UINT kIconId = 1;

// Windows прячет новый значок в переполнение («^»). Настройка значения живёт
// здесь; записывается один раз — что пользователь настроил потом, не трогаем.
constexpr wchar_t kNotifyIconSettingsKey[] =
    L"Control Panel\\NotifyIconSettings\\"
    L"{9F4F2C3E-6B1A-4E2D-8C7B-3A5D1E0F2B64}";

constexpr UINT kCommandOpen = 1;
constexpr UINT kCommandQuit = 2;

void PromoteOnce() {
  DWORD promoted = 0;
  DWORD size = sizeof(promoted);
  if (RegGetValueW(HKEY_CURRENT_USER, kNotifyIconSettingsKey, L"IsPromoted",
                   RRF_RT_REG_DWORD, nullptr, &promoted,
                   &size) == ERROR_SUCCESS) {
    return;
  }
  promoted = 1;
  RegSetKeyValueW(HKEY_CURRENT_USER, kNotifyIconSettingsKey, L"IsPromoted",
                 REG_DWORD, &promoted, sizeof(promoted));
}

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
      quit_(L"Quit Iperon") {
  // Подписи до setTrayMenu из Dart — там те же строки на языке приложения.
  callback_message_ = RegisterWindowMessageW(L"Iperon.TrayIcon");
  taskbar_created_message_ = RegisterWindowMessageW(L"TaskbarCreated");
  icon_ = LoadAppIcon();
}

TrayIcon::~TrayIcon() {
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(data);
  data.hWnd = window_;
  data.uID = kIconId;
  data.guidItem = kIconGuid;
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
  data.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_GUID;
  data.uCallbackMessage = callback_message_;
  data.hIcon = icon_;
  data.guidItem = kIconGuid;
  const std::wstring tip =
      count_ > 0 ? L"Iperon \u2014 " + std::to_wstring(count_)
                 : std::wstring(L"Iperon");
  lstrcpynW(data.szTip, tip.c_str(), 128);
  return data;
}

bool TrayIcon::Add() {
  PromoteOnce();
  NOTIFYICONDATAW data = Data();
  if (!Shell_NotifyIconW(NIM_ADD, &data) &&
      !Shell_NotifyIconW(NIM_MODIFY, &data)) {
    return false;
  }
  UpdateOverlay();
  return true;
}

void TrayIcon::SetTitles(const std::wstring& open,
                         const std::wstring& quit) {
  open_ = open;
  quit_ = quit;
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
  if (lparam == WM_LBUTTONUP) {
    owner_->ShowAndActivate(false);
    return true;
  }
  // Правый клик и клавиша меню клавиатуры.
  if (lparam == WM_CONTEXTMENU) {
    ShowMenu();
    return true;
  }
  return false;
}

void TrayIcon::ShowMenu() {
  HMENU menu = CreatePopupMenu();
  AppendMenuW(menu, MF_STRING, kCommandOpen, open_.c_str());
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
  } else if (command == kCommandQuit) {
    owner_->Quit();
  }
}

void TrayIcon::OnTaskbarCreated() {
  taskbar_list_ = nullptr;
  Add();
}
