#ifndef RUNNER_APP_UPDATER_H_
#define RUNNER_APP_UPDATER_H_

#include <windows.h>

#include <functional>
#include <string>

// Автообновление Windows-клиента — WinSparkle 0.9.4 (windows/winsparkle), тот
// же appcast и EdDSA-схема, что Sparkle в macos/Runner/MainFlutterWindow.swift:
// раз в 4 часа читает https://download.iperon.net/windows/appcast.xml и, если
// есть сборка новее, предлагает её поставить; подпись установщика сверяется с
// открытым ключом. Вручную — «Проверить обновления…» в меню трея. В debug и без
// ключа выключено. Приватный ключ — только секрет CI WINSPARKLE_ED_PRIVATE_KEY.
namespace app_updater {

// Сообщение окну: запустить обновитель. Выставляется в конце OnCreate:
// win_sparkle_init зовут, когда главное окно уже показано.
UINT start_message();

// Сообщение окну: WinSparkle запустила установщик, приложению нужно выйти
// (запрос приходит с её потока — окно отвечает Quit()).
UINT quit_message();

// Запустить обновитель для окна [window]: конфигурация и автоматическая
// проверка. false — обновлений в этой сборке нет: debug, DLL не загрузилась
// или ключ не принят; пункт меню и «Проверить обновления» тогда спрятаны.
bool Start(HWND window);

// Остановить при выходе приложения (до разрушения окна).
void Cleanup();

// Жив ли обновитель ([Start] прошёл).
bool enabled();

// Проверить обновления с окном WinSparkle — «Проверить обновления…».
void Check();

// Тихая проверка без окна: короткая версия новой сборки либо пусто — новее
// нет или проверка не удалась. Выключен — пусто. [callback] придёт с рабочего
// потока: в Dart ответ уходит через поток платформы.
void LatestVersion(const std::function<void(std::string)>& callback);

}  // namespace app_updater

#endif  // RUNNER_APP_UPDATER_H_
