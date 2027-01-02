#ifndef RUNNER_UPDATE_CLIENT_H_
#define RUNNER_UPDATE_CLIENT_H_

#include <windows.h>

#include <string>

// WinSparkle (windows/winsparkle) с обвязкой. DLL подгружается с задержкой
// (/DELAYLOAD): без неё приложение работает, обновлений просто нет. Слой над
// C API — его же проверяет харнесс ноутбука со своим адресом и ключом.
//
// Все функции — на главном потоке приложения.
namespace update_client {

// DLL рядом с exe загрузилась (вызывается остальными). Не просто имя: полное
// имя подставил бы чужой каталог из пути поиска.
bool Load();

// Конфигурация до Init. [ed_public_key] — открытый ключ EdDSA подписи
// обновлений (base64); не принят — false, обновления отключены: без проверки
// подписи WinSparkle файлы не ставит. [version] — «0.0.724» для показа,
// [build] — «72401»: им сравнивается sparkle:version (как CFBundleVersion у
// Sparkle). [registry_path] — раздел HKCU с настройками обновлений;
// [interval_seconds] — период автоматической проверки, не меньше часа.
// Настраивает реестр и включает автоматическую проверку.
bool Configure(const char* appcast_url, const char* ed_public_key,
               const wchar_t* app_name, const wchar_t* version,
               const wchar_t* build, const char* registry_path,
               int interval_seconds);

// Запрос на завершение приложения, когда WinSparkle запустила установщик:
// [can_shutdown] — можно ли сейчас (1/0), [request] — завершить. Оба придут
// не с главного потока. Без запроса приложение должно закрываться по
// WM_CLOSE — наше окно крестик лишь прячет в трей.
void SetShutdownCallbacks(int (*can_shutdown)(), void (*request)());

// Запустить: проверять обновления по расписанию. Окно приложения уже показано
// или вот-вот будет — окно WinSparkle может появиться сразу после проверки.
void Init();

// Остановить при выходе приложения.
void Cleanup();

// Проверить обновления с окном WinSparkle («Проверить обновления…»).
void Check();

}  // namespace update_client

#endif  // RUNNER_UPDATE_CLIENT_H_
