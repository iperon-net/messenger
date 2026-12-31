#ifndef RUNNER_SETTINGS_H_
#define RUNNER_SETTINGS_H_

#include <windows.h>

#include <optional>

// Значения пользователя раннера в реестре, HKCU\Software\Iperon (на macOS то
// же лежит в UserDefaults): ширина списка чатов, положение и размер окна.
// [key] — подраздел (пустая строка — сам раздел); создаётся при первой записи.
namespace settings {

// Целое (REG_DWORD).
std::optional<DWORD> GetDword(const wchar_t* key, const wchar_t* name);
void SetDword(const wchar_t* key, const wchar_t* name, DWORD value);

// Дробное целиком: 8 байт IEEE (REG_BINARY), без потери точности — его читает
// Dart как double.
std::optional<double> GetDouble(const wchar_t* key, const wchar_t* name);
void SetDouble(const wchar_t* key, const wchar_t* name, double value);

// Удалить значение; нет такого — ничего.
void Remove(const wchar_t* key, const wchar_t* name);

}  // namespace settings

#endif  // RUNNER_SETTINGS_H_
