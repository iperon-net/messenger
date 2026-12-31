#include "settings.h"

#include <string>

namespace settings {
namespace {

constexpr wchar_t kRootKey[] = L"Software\\Iperon";

// Путь до подраздела [key].
std::wstring Path(const wchar_t* key) {
  std::wstring path(kRootKey);
  if (key != nullptr && *key != L'\0') {
    path += L"\\";
    path += key;
  }
  return path;
}

}  // namespace

std::optional<DWORD> GetDword(const wchar_t* key, const wchar_t* name) {
  DWORD value = 0;
  DWORD size = static_cast<DWORD>(sizeof(value));
  const LSTATUS status =
      RegGetValueW(HKEY_CURRENT_USER, Path(key).c_str(), name,
                   RRF_RT_REG_DWORD, nullptr, &value, &size);
  if (status != ERROR_SUCCESS) {
    return std::nullopt;
  }
  return value;
}

void SetDword(const wchar_t* key, const wchar_t* name, DWORD value) {
  RegSetKeyValueW(HKEY_CURRENT_USER, Path(key).c_str(), name, REG_DWORD,
                  &value, static_cast<DWORD>(sizeof(value)));
}

std::optional<double> GetDouble(const wchar_t* key, const wchar_t* name) {
  double value = 0.0;
  DWORD size = static_cast<DWORD>(sizeof(value));
  const LSTATUS status =
      RegGetValueW(HKEY_CURRENT_USER, Path(key).c_str(), name,
                   RRF_RT_REG_BINARY, nullptr, &value, &size);
  if (status != ERROR_SUCCESS || size != static_cast<DWORD>(sizeof(value))) {
    return std::nullopt;
  }
  return value;
}

void SetDouble(const wchar_t* key, const wchar_t* name, double value) {
  RegSetKeyValueW(HKEY_CURRENT_USER, Path(key).c_str(), name, REG_BINARY,
                  &value, static_cast<DWORD>(sizeof(value)));
}

void Remove(const wchar_t* key, const wchar_t* name) {
  HKEY handle = nullptr;
  if (RegOpenKeyW(HKEY_CURRENT_USER, Path(key).c_str(), &handle) !=
      ERROR_SUCCESS) {
    return;
  }
  RegDeleteValueW(handle, name);
  RegCloseKey(handle);
}

}  // namespace settings
