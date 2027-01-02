#ifndef RUNNER_UPDATE_APPCAST_H_
#define RUNNER_UPDATE_APPCAST_H_

#include <string>
#include <vector>

// Appcast обновлений — тот же формат, что читает Sparkle на macOS и WinSparkle
// (docs/plans/39-windows-client.md, шаг 17). Нужен для тихой проверки «есть ли
// новее» без окна WinSparkle: «Общие» → «Проверить обновления» подписывает
// «Доступна новая версия» (Desktop.latestVersion). У WinSparkle тихого запроса
// нет — check_update_without_ui показывает окно, если обновление нашлось.
namespace update_appcast {

// Запись <item> — то, что нужно для решения «новее ли».
struct Item {
  // sparkle:version — номер сборки; с ним сравнивается номер сборки приложения
  // (как CFBundleVersion со Sparkle).
  std::string version;
  // sparkle:shortVersionString — версия, которую показывают (0.0.724); пусто —
  // показывают version.
  std::string short_version;
  // sparkle:minimumSystemVersion, пусто — любая.
  std::string minimum_system_version;

  // В записи есть enclosure для этой системы (sparkle:os пуст, "windows" или
  // "windows-x64").
  bool downloadable = false;
};

// Разобрать appcast (Sparkle-формат): версия — дочерние элементы <item>
// sparkle:version / sparkle:shortVersionString / sparkle:minimumSystemVersion
// или, в старом синтаксисе, атрибуты <enclosure>; enclosure берётся для
// windows-x64. Записи без version остаются (их отсеивает Latest); не
// разобрался — пусто, как и в appcast без записей.
std::vector<Item> Parse(const std::string& xml);

// Сравнение версий Sparkle (SUStandardVersionComparator — его же использует
// WinSparkle): >0 — a новее, <0 — b новее, 0 — равны. Компоненты — числа,
// точки и всё остальное ("rc", "+"): 1.2.0 > 1.2rc1, 1.5.1 > 1.5, 1.5 > 1.5b3.
int CompareVersions(const std::string& a, const std::string& b);

// Короткая версия самой новой записи новее [current_build] ("72301"), для этой
// системы; пусто — новее нет.
std::string Latest(const std::vector<Item>& items, const std::string& current_build);

// Скачать текст по http(s)-адресу (WinHTTP): редиректы, кроме https→http, —
// как обычно; не больше 1 МиБ. false — [error] с причиной ("HTTP 404").
bool Download(const char* url, const char* user_agent, int timeout_ms,
              std::string* body, std::string* error);

}  // namespace update_appcast

#endif  // RUNNER_UPDATE_APPCAST_H_
