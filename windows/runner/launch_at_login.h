#ifndef RUNNER_LAUNCH_AT_LOGIN_H_
#define RUNNER_LAUNCH_AT_LOGIN_H_

#include <windows.h>

// Запуск при входе в систему — как SMAppService.mainApp на macOS: значение
// Iperon в HKCU\Software\Microsoft\Windows\CurrentVersion\Run —
// «<exe>» --autostart (окно спрятано, значок в трее; решение 2026-12-31 — как
// Telegram Desktop). Для каждого пользователя своё, без прав администратора.
namespace launch_at_login {

// Значение есть, и приложение не выключено в «Автозагрузке» Диспетчера задач.
bool IsEnabled();

// Включить или выключить. ERROR_SUCCESS либо код ошибки системы (значение в
// Run не записалось или не удалилось).
LSTATUS Set(bool enabled);

}  // namespace launch_at_login

#endif  // RUNNER_LAUNCH_AT_LOGIN_H_
