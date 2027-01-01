#include "launch_at_login.h"

#include <string>

namespace launch_at_login {
namespace {

constexpr wchar_t kRunKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
constexpr wchar_t kValueName[] = L"Iperon";

// «Автозагрузка» Диспетчера задач помечает выключенные программы здесь: в
// двенадцати байтах первый — 2 (или 6) включено, 3 (или 7) выключено.
constexpr wchar_t kApprovedKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\StartupApproved"
    L"\\Run";

// «<exe>» --autostart.
std::wstring Command() {
  std::wstring path(MAX_PATH, L'\0');
  DWORD length = GetModuleFileNameW(nullptr, path.data(),
                                    static_cast<DWORD>(path.size()));
  while (length == path.size()) {
    path.resize(path.size() * 2);
    length = GetModuleFileNameW(nullptr, path.data(),
                                static_cast<DWORD>(path.size()));
  }
  path.resize(length);
  return L"\"" + path + L"\" --autostart";
}

// Значение Run — команда автозапуска именно этого exe. Перенесённая папка
// оставила бы в автозагрузке старый путь: тогда переключатель честно
// показывает «выключено», и включение переписывает значение.
bool HasRunValue() {
  std::wstring value(1024, L'\0');
  DWORD size = static_cast<DWORD>(value.size() * sizeof(wchar_t));
  if (RegGetValueW(HKEY_CURRENT_USER, kRunKey, kValueName,
                   RRF_RT_REG_SZ | RRF_ZEROONFAILURE, nullptr, value.data(),
                   &size) != ERROR_SUCCESS) {
    return false;
  }
  value.resize(size / sizeof(wchar_t));
  while (!value.empty() && value.back() == L'\0') {
    value.pop_back();
  }
  return _wcsicmp(value.c_str(), Command().c_str()) == 0;
}

bool DisabledByTaskManager() {
  BYTE data[12];
  DWORD size = sizeof(data);
  if (RegGetValueW(HKEY_CURRENT_USER, kApprovedKey, kValueName,
                   RRF_RT_REG_BINARY, nullptr, data, &size) != ERROR_SUCCESS ||
      size == 0) {
    return false;
  }
  return data[0] == 3 || data[0] == 7;
}

}  // namespace

bool IsEnabled() { return HasRunValue() && !DisabledByTaskManager(); }

LSTATUS Set(bool enabled) {
  if (!enabled) {
    const LSTATUS status =
        RegDeleteKeyValueW(HKEY_CURRENT_USER, kRunKey, kValueName);
    if (status != ERROR_SUCCESS && status != ERROR_FILE_NOT_FOUND) {
      return status;
    }
    // Значения Run нет — пометка Диспетчера задач больше ни о чём.
    RegDeleteKeyValueW(HKEY_CURRENT_USER, kApprovedKey, kValueName);
    return ERROR_SUCCESS;
  }
  const std::wstring command = Command();
  const LSTATUS status = RegSetKeyValueW(
      HKEY_CURRENT_USER, kRunKey, kValueName, REG_SZ, command.c_str(),
      static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t)));
  if (status != ERROR_SUCCESS) {
    return status;
  }
  // Пользователь выключал Iperon в Диспетчере задач — одно значение Run его
  // не вернёт. Пользователь теперь просит включить: пометка снимается.
  if (DisabledByTaskManager()) {
    const BYTE approved[12] = {2};
    // Не снялась — Диспетчер задач держит автозапуск выключенным, хотя
    // значение Run уже есть: ошибка уходит в Dart, переключатель не врёт.
    return RegSetKeyValueW(HKEY_CURRENT_USER, kApprovedKey, kValueName,
                           REG_BINARY, approved, sizeof(approved));
  }
  return ERROR_SUCCESS;
}

}  // namespace launch_at_login
