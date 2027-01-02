// Харнесс автообновления (план 39, шаг 17) для тестового ноутбука: те же
// исходники, что в раннере, — update_appcast.cpp (сравнение версий, разбор
// appcast, загрузка по WinHTTP) и update_client.cpp (обвязка WinSparkle.dll из
// windows/winsparkle; она лежит рядом с харнессом). Константы Iperon
// (app_updater.cpp) сюда не входят: адрес appcast и ключ — аргументы.
// Сценарий — scripts/windows_laptop/check-updater.ps1.
//
//   updater-harness selftest
//       Сравнение версий (SUStandardVersionComparator), разбор appcast, выбор
//       новейшего. Код выхода — число ошибок.
//   updater-harness compare <a> <b>            → -1 | 0 | 1
//   updater-harness parse <appcast.xml>        → записи
//   updater-harness latest <appcast.xml> <сборка>
//   updater-harness fetch <url>                → байты либо ошибка
//   updater-harness check <url> <сборка>       — тихая проверка целиком
//   updater-harness attrs <appcast.xml>        — элементы и атрибуты (диагностика)
//   updater-harness e2e <url> <ключ|-> <сборка> <раздел реестра> <секунд> [noclick] [manual]
//       WinSparkle по-настоящему: Configure, Init (автоматическая проверка
//       appcast), окно «доступно обновление» — в SSH-сессии его не видно,
//       харнесс сам нажимает кнопку «Установить» (WM_COMMAND владельцу), DLL
//       скачивает enclosure, сверяет подпись EdDSA с <ключом>, запускает файл
//       (updater-target.exe ставит метку) и просит приложение завершиться.
//       Код выхода: 0 — запрос на выход пришёл, 3 — окна не было, 2 — окно
//       было, выхода не попросили (плохая подпись — «Ошибка обновления»), 5 —
//       Configure не прошёл (ключ «-»), 4 — DLL не загрузилась. Флаги:
//       noclick — окно искать, кнопки не трогать; manual — проверка не
//       автоматическая, а «Проверить обновления…» (окно появляется сразу).
//   updater-harness e2ed <те же аргументы>
//       То же под отладчиком этого процесса: журнал WinSparkle уходит только в
//       OutputDebugString — здесь он в выводе строками [ods].
//
// Показанное окно опознаётся по стилю WS_VISIBLE: IsWindowVisible в
// SSH-сессии отвечает «нет» окну с этим стилем (невидимый рабочий стол).
#include <windows.h>
#include <objbase.h>
#include <xmllite.h>

#include <algorithm>
#include <atomic>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <set>
#include <sstream>
#include <string>
#include <vector>

#include "update_appcast.h"
#include "update_client.h"
#include "utils.h"

namespace {

ULONGLONG Tick() {
  return GetTickCount64();
}

std::string ReadFile(const char* path) {
  std::ifstream file(path, std::ios::binary);
  std::stringstream text;
  text << file.rdbuf();
  return text.str();
}

int Selftest() {
  int failures = 0;
  struct Case {
    const char* a;
    const char* b;
    int expected;
  };
  // Порядок — как в SUStandardVersionComparator (Sparkle) и WinSparkle.
  const Case cases[] = {
      {"1.0", "1.0", 0},      {"1.1", "1.0", 1},       {"1.0", "1.1", -1},
      {"1.2", "1.10", -1},    {"1.10", "1.2", 1},      {"1.2.0", "1.2rc1", 1},
      {"1.2rc1", "1.2.0", -1},{"1.5.1", "1.5", 1},     {"1.5", "1.5.1", -1},
      {"1.5", "1.5b3", 1},    {"1.5b3", "1.5", -1},    {"1.0b10", "1.0b9", 1},
      {"72901", "72902", -1}, {"72901", "7291", 1},    {"", "", 0},
      {"1.0", "1", 1},        {"2.0", "10.0", -1},
  };
  for (const Case& item : cases) {
    const int actual = update_appcast::CompareVersions(item.a, item.b);
    const bool ok = actual == item.expected;
    if (!ok) {
      failures++;
    }
    std::printf("%s compare \"%s\" vs \"%s\": %d (expected %d)\n",
                ok ? "ok  " : "FAIL", item.a, item.b, actual, item.expected);
  }

  // Последняя запись — старый синтаксис: версия атрибутами enclosure.
  static const char kXml[] = R"xml(<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
<channel><title>T</title>
<item><title>old</title><sparkle:version>100</sparkle:version><sparkle:shortVersionString>0.0.1</sparkle:shortVersionString>
<enclosure url="https://example.com/a.exe" length="1" type="application/octet-stream" sparkle:os="windows-x64" sparkle:edSignature="abc"/></item>
<item><title>attrs</title><sparkle:version>200</sparkle:version><sparkle:shortVersionString>0.0.2</sparkle:shortVersionString><sparkle:minimumSystemVersion>99.0</sparkle:minimumSystemVersion>
<enclosure url="https://example.com/b.exe" sparkle:os="windows"/></item>
<item><title>arm</title><sparkle:version>300</sparkle:version><sparkle:shortVersionString>0.0.3</sparkle:shortVersionString>
<enclosure url="https://example.com/c.exe" sparkle:os="windows-arm64"/></item>
<item><title>nourl</title><sparkle:version>400</sparkle:version></item>
<item><title>next</title><sparkle:version>250</sparkle:version><sparkle:shortVersionString>0.0.25</sparkle:shortVersionString>
<enclosure url="https://example.com/d.exe"/></item>
<item sparkle:version="999" sparkle:shortVersionString="9.9"><title>legacy</title>
<enclosure url="https://example.com/f.exe" sparkle:version="500" sparkle:shortVersionString="0.0.5"/></item>
</channel></rss>
)xml";
  const std::vector<update_appcast::Item> items = update_appcast::Parse(kXml);
  if (items.size() != 6) {
    failures++;
    std::printf("FAIL parse: %zu items (expected 6)\n", items.size());
  }
  const char* expected[][4] = {
      // version, short, minimum, downloadable
      {"100", "0.0.1", "", "1"},     {"200", "0.0.2", "99.0", "1"},
      {"300", "0.0.3", "", "0"},     {"400", "", "", "0"},
      {"250", "0.0.25", "", "1"},    {"500", "0.0.5", "", "1"},
  };
  size_t index = 0;
  for (const update_appcast::Item& item : items) {
    if (index >= 6) {
      break;
    }
    const char printable = item.downloadable ? '1' : '0';
    const bool ok = item.version == expected[index][0] &&
                    item.short_version == expected[index][1] &&
                    item.minimum_system_version == expected[index][2] &&
                    printable == expected[index][3][0];
    if (!ok) {
      failures++;
    }
    std::printf("%s parse item %zu: version=%s short=%s minimum=%s downloadable=%d\n",
                ok ? "ok  " : "FAIL", index, item.version.c_str(),
                item.short_version.c_str(), item.minimum_system_version.c_str(),
                item.downloadable ? 1 : 0);
    index++;
  }

  // «99.0» не годится ни для какой Windows; записи без x64-enclosure — тоже.
  const struct {
    const char* build;
    const char* expected;
  } latest[] = {
      {"150", "0.0.5"}, {"500", ""},   {"260", "0.0.5"}, {"0", "0.0.5"},
      {"501", ""},      {"499", "0.0.5"},
  };
  for (const auto& item : latest) {
    const std::string actual = update_appcast::Latest(items, item.build);
    const bool ok = actual == item.expected;
    if (!ok) {
      failures++;
    }
    std::printf("%s latest for build %s: \"%s\" (expected \"%s\")\n",
                ok ? "ok  " : "FAIL", item.build, actual.c_str(), item.expected);
  }
  // Ничего не разобралось (HTML страницы ошибки вместо appcast) — пусто, не
  // падение.
  if (!update_appcast::Parse("<html><body>404</body></html>").empty() ||
      !update_appcast::Parse("").empty() ||
      !update_appcast::Latest(update_appcast::Parse("<rss/>"), "1").empty()) {
    failures++;
    std::printf("FAIL parse: junk appcast yields items\n");
  } else {
    std::printf("ok   parse: junk appcast yields no items\n");
  }
  // Оборванный appcast (разрыв связи посреди документа): целых <item> до
  // обрыва сколько угодно — разбор не удался, «обновление есть» из него
  // не следует.
  const std::string whole = kXml;
  const std::string truncated = whole.substr(0, whole.find("<item><title>nourl"));
  if (truncated.empty() || !update_appcast::Parse(truncated).empty()) {
    failures++;
    std::printf("FAIL parse: truncated appcast yields items\n");
  } else {
    std::printf("ok   parse: truncated appcast yields no items\n");
  }

  // minimumSystemVersion сравнивается по старшинству — как VerifyVersionInfo
  // у WinSparkle: 11.0 не годится на Windows 10 и 11 (обе рапортуют 10.0), 6.3
  // и 10.0 — годятся; сборка выше любой существующей — нет; третья часть
  // меньше 100 и не ноль — пакет обновления старого формата, на Windows 10+
  // его нет; не разобралось — годится.
  const auto offered = [](const char* minimum) {
    const std::string xml =
        std::string(R"xml(<?xml version="1.0"?><rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle"><channel>
<item><sparkle:version>100</sparkle:version><sparkle:shortVersionString>1.0</sparkle:shortVersionString><sparkle:minimumSystemVersion>)xml") +
        minimum +
        R"xml(</sparkle:minimumSystemVersion><enclosure url="https://example.com/a.exe" sparkle:os="windows-x64"/></item></channel></rss>)xml";
    return update_appcast::Latest(update_appcast::Parse(xml), "0");
  };
  const struct {
    const char* minimum;
    bool suitable;
  } minimums[] = {
      {"11.0.0", false}, {"6.3", true},  {"10.0", true},       {"10.0.0", true},
      {"10.0.99999", false}, {"10.0.1", false}, {"", true},    {"abc", true},
  };
  for (const auto& item : minimums) {
    const bool actual = offered(item.minimum) == "1.0";
    if (actual != item.suitable) {
      failures++;
    }
    std::printf("%s minimumSystemVersion \"%s\": %s (expected %s)\n",
                actual == item.suitable ? "ok  " : "FAIL", item.minimum,
                actual ? "offered" : "not offered", item.suitable ? "offered" : "not offered");
  }
  std::printf("%s: %d failure(s)\n", failures == 0 ? "PASS" : "FAIL", failures);
  return failures;
}

// ---- WinSparkle по-настоящему ----

std::atomic<bool> g_shutdown_requested{false};
std::atomic<ULONGLONG> g_start{0};

// С потока WinSparkle: Tick() атомарен не сам по себе — читаю в переменную.
int HarnessCanShutdown() {
  const ULONGLONG tick = Tick();
  std::printf("[%6llu ms] can_shutdown: asked, answering 1\n", tick - g_start.load());
  return 1;
}

void HarnessRequestShutdown() {
  const ULONGLONG tick = Tick();
  g_shutdown_requested.store(true);
  std::printf("[%6llu ms] shutdown requested\n", tick - g_start.load());
}

// Видимые подписи окон нашего процесса (в SSH-сессии их никто не видит).
struct WindowScan {
  std::vector<std::string> texts;
  std::vector<HWND> buttons;
};

std::string Hex(LONG value) {
  char text[16];
  std::snprintf(text, sizeof(text), "%08lX", static_cast<unsigned long>(value));
  return text;
}

std::string WindowText(HWND window) {
  wchar_t text[512] = {};
  SendMessageTimeoutW(window, WM_GETTEXT, 512, reinterpret_cast<LPARAM>(text),
                      SMTO_ABORTIFHUNG, 1000, nullptr);
  return Utf8FromUtf16(text);
}

// Показанное окно — по стилю WS_VISIBLE: IsWindowVisible в SSH-сессии
// отвечал «нет» окну с этим стилем (дело в невидимом рабочем столе).
bool Shown(HWND window) {
  return (GetWindowLongW(window, GWL_STYLE) & WS_VISIBLE) != 0;
}

BOOL CALLBACK CollectChild(HWND child, LPARAM param) {
  if (!Shown(child)) {
    return TRUE;
  }
  wchar_t class_name[64] = {};
  GetClassNameW(child, class_name, 64);
  const std::wstring name = class_name;
  auto* scan = reinterpret_cast<WindowScan*>(param);
  if (name == L"Button") {
    scan->texts.push_back("[button] " + WindowText(child));
    scan->buttons.push_back(child);
  } else if (name == L"Static") {
    scan->texts.push_back(WindowText(child));
  }
  return TRUE;
}

// Все окна процесса, и невидимые тоже (виден сам факт создания окна
// WinSparkle); кнопки и подписи — только видимые.
BOOL CALLBACK CollectTop(HWND window, LPARAM param) {
  DWORD process = 0;
  GetWindowThreadProcessId(window, &process);
  if (process != GetCurrentProcessId() || window == GetConsoleWindow()) {
    return TRUE;
  }
  wchar_t class_name[64] = {};
  GetClassNameW(window, class_name, 64);
  auto* scan = reinterpret_cast<WindowScan*>(param);
  DWORD thread = 0;
  GetWindowThreadProcessId(window, &thread);
  DWORD_PTR pong = 0;
  // Отвечает ли поток окна на сообщения (SMTO_ABORTIFHUNG): 2 с.
  const LRESULT answered = SendMessageTimeoutW(window, WM_NULL, 0, 0, SMTO_ABORTIFHUNG, 2000, &pong);
  scan->texts.push_back("<window class=\"" + Utf8FromUtf16(class_name) + "\" title=\"" +
                        WindowText(window) + "\" visible=" +
                        (Shown(window) ? "1" : "0") + " style=0x" + Hex(GetWindowLongW(window, GWL_STYLE)) +
                        " thread=" + std::to_string(thread) +
                        " answers=" + (answered != 0 ? "1" : "0") + ">");
  if (Shown(window)) {
    EnumChildWindows(window, CollectChild, param);
  }
  return TRUE;
}

// Кнопка установки: «Install update» / «Установить» (без первой буквы — она
// заглавная, а регистр сверяется только для ASCII). Остальные — «Skip this
// version», «Remind me later», «Cancel», «Close» — не трогаем.
bool IsInstallLabel(const std::string& text) {
  std::string lower = text;
  std::transform(lower.begin(), lower.end(), lower.begin(), [](unsigned char c) {
    return static_cast<char>(std::tolower(c));
  });
  return lower.find("nstall") != std::string::npos ||
         lower.find("\xd1\x81\xd1\x82\xd0\xb0\xd0\xbd\xd0\xbe\xd0\xb2") !=
             std::string::npos;  // «станов»
}

// Нажатие: BN_CLICKED владельцу — так кнопка отчитывается о клике.
void Click(HWND button) {
  const HWND owner = GetParent(button);
  DWORD_PTR result = 0;
  // SendMessageTimeoutW возвращает 0 при отказе или таймауте.
  if (owner == nullptr ||
      SendMessageTimeoutW(owner, WM_COMMAND,
                          MAKEWPARAM(GetDlgCtrlID(button), BN_CLICKED),
                          reinterpret_cast<LPARAM>(button), SMTO_ABORTIFHUNG, 5000,
                          &result) == 0) {
    // Неактивному окну-сессии BM_CLICK может не сработать — запасной путь.
    SendMessageTimeoutW(button, BM_CLICK, 0, 0, SMTO_ABORTIFHUNG, 5000, &result);
  }
}

// [manual] — проверить не автоматически, а «Проверить обновления…»
// (win_sparkle_check_update_with_ui): окно WinSparkle появляется сразу.
int RunE2E(const std::string& url, const std::string& key, const std::string& build,
           const std::string& registry, int timeout_seconds, bool click, bool manual) {
  if (!update_client::Load()) {
    std::printf("dll: WinSparkle.dll not loaded\n");
    return 4;
  }
  const std::wstring build_wide = Utf16FromUtf8(build);
  // Версия «0.0.1» — для показа; сравнивается номер сборки.
  if (!update_client::Configure(url.c_str(), key.c_str(), L"Iperon harness", L"0.0.1",
                                build_wide.c_str(), registry.c_str(), 3600)) {
    std::printf("configure: failed (key rejected)\n");
    return 5;
  }
  std::printf("configured: url=%s build=%s registry=%s key=%s\n", url.c_str(),
              build.c_str(), registry.c_str(), key == "-" ? "-" : "accepted");
  update_client::SetShutdownCallbacks(&HarnessCanShutdown, &HarnessRequestShutdown);
  const ULONGLONG start = Tick();
  g_start.store(start);
  update_client::Init();
  std::printf("[%6llu ms] init: ok\n", Tick() - start);
  if (manual) {
    update_client::Check();
    std::printf("[%6llu ms] check_update_with_ui: called\n", Tick() - start);
  }

  std::set<HWND> clicked;
  std::vector<std::string> printed;
  bool window_seen = false;
  while (!g_shutdown_requested.load() &&
         Tick() - start < static_cast<ULONGLONG>(timeout_seconds) * 1000ULL) {
    Sleep(300);
    WindowScan scan;
    EnumWindows(CollectTop, reinterpret_cast<LPARAM>(&scan));
    if (scan.texts.empty()) {
      continue;
    }
    // Окно WinSparkle показано, когда у него есть видимые кнопки или подписи.
    window_seen = window_seen || scan.texts.size() > 1;
    // Состояние окна поменялось — печатаем его целиком.
    if (scan.texts != printed) {
      printed = scan.texts;
      for (const std::string& text : printed) {
        std::printf("[%6llu ms] window: %s\n", Tick() - start, text.c_str());
      }
    }
    if (!click) {
      continue;
    }
    for (HWND button : scan.buttons) {
      if (clicked.count(button) != 0 || !IsInstallLabel(WindowText(button))) {
        continue;
      }
      clicked.insert(button);
      std::printf("[%6llu ms] click \"%s\"\n", Tick() - start,
                  WindowText(button).c_str());
      Click(button);
    }
  }
  if (!g_shutdown_requested.load() && click && window_seen) {
    // Ничего не вышло: последнее состояние окна — в вывод (подпись, ошибки).
    Sleep(1000);
    WindowScan scan;
    EnumWindows(CollectTop, reinterpret_cast<LPARAM>(&scan));
    for (const std::string& text : scan.texts) {
      std::printf("[%6llu ms] final: %s\n", Tick() - start, text.c_str());
    }
  }
  const bool shutdown = g_shutdown_requested.load();
  std::printf("[%6llu ms] done: window %s, shutdown %s, clicks %zu\n",
              Tick() - start, window_seen ? "seen" : "not seen",
              shutdown ? "requested" : "not requested", clicked.size());
  update_client::Cleanup();
  if (!window_seen) {
    return 3;
  }
  return shutdown ? 0 : 2;
}

// e2e под отладчиком этого же процесса: журнал WinSparkle уходит только в
// OutputDebugString — здесь он попадает в вывод строками [ods]. Исключения
// (first-chance, в том числе C++ внутри WinSparkle) отдаются программе — иначе
// её catch не сработал бы.
int RunDebugged(int argc, wchar_t** argv) {
  std::wstring command = L"\"" + std::wstring(argv[0]) + L"\" e2e";
  // argv[2]… — аргументы e2e (адрес, ключ, сборка, раздел, секунды).
  for (int i = 2; i < argc; i++) {
    command += L" \"";
    command += argv[i];
    command += L"\"";
  }
  std::vector<wchar_t> line(command.begin(), command.end());
  line.push_back(0);
  STARTUPINFOW startup{};
  startup.cb = sizeof(startup);
  PROCESS_INFORMATION process{};
  if (CreateProcessW(nullptr, line.data(), nullptr, nullptr, TRUE, DEBUG_ONLY_THIS_PROCESS,
                     nullptr, nullptr, &startup, &process) == 0) {
    std::printf("CreateProcess: error %lu\n", GetLastError());
    return 1;
  }
  DEBUG_EVENT event{};
  // Код отлаживаемого — он и есть код «e2ed» (сценарий смотрит его, как у «e2e»).
  DWORD debuggee_exit = static_cast<DWORD>(-1);
  while (WaitForDebugEvent(&event, INFINITE)) {
    DWORD status = DBG_CONTINUE;
    if (event.dwDebugEventCode == OUTPUT_DEBUG_STRING_EVENT) {
      const OUTPUT_DEBUG_STRING_INFO& info = event.u.DebugString;
      std::string text(info.nDebugStringLength, '\0');
      SIZE_T read = 0;
      if (ReadProcessMemory(process.hProcess, info.lpDebugStringData, text.data(),
                            text.size(), &read) != 0) {
        text.resize(read);
        while (!text.empty() && (text.back() == '\n' || text.back() == '\r')) {
          text.pop_back();
        }
        std::printf("[ods] %s\n", text.c_str());
      }
    } else if (event.dwDebugEventCode == EXCEPTION_DEBUG_EVENT) {
      const DWORD code = event.u.Exception.ExceptionRecord.ExceptionCode;
      std::printf("[exception] 0x%08lX%s\n", static_cast<unsigned long>(code),
                  event.u.Exception.dwFirstChance == 0 ? " (second chance)" : "");
      if (code != EXCEPTION_BREAKPOINT) {
        status = DBG_EXCEPTION_NOT_HANDLED;
      }
    } else if (event.dwDebugEventCode == CREATE_PROCESS_DEBUG_EVENT &&
               event.u.CreateProcessInfo.hFile != nullptr) {
      CloseHandle(event.u.CreateProcessInfo.hFile);
    } else if (event.dwDebugEventCode == EXIT_PROCESS_DEBUG_EVENT) {
      debuggee_exit = event.u.ExitProcess.dwExitCode;
      std::printf("[debuggee] exit code %lu\n",
                  static_cast<unsigned long>(debuggee_exit));
      ContinueDebugEvent(event.dwProcessId, event.dwThreadId, DBG_CONTINUE);
      break;
    }
    ContinueDebugEvent(event.dwProcessId, event.dwThreadId, status);
  }
  CloseHandle(process.hThread);
  CloseHandle(process.hProcess);
  return static_cast<int>(debuggee_exit);
}

}  // namespace

int wmain(int argc, wchar_t** argv) {
  if (argc < 2) {
    std::printf("usage: updater-harness selftest | compare a b | parse f | latest f build | "
                "fetch url | check url build | e2e url key|- build registry seconds [noclick]\n");
    return 1;
  }
  const std::string command = Utf8FromUtf16(argv[1]);
  if (command == "selftest") {
    return Selftest() == 0 ? 0 : 1;
  }
  if (command == "compare" && argc == 4) {
    std::printf("%d\n", update_appcast::CompareVersions(Utf8FromUtf16(argv[2]),
                                                        Utf8FromUtf16(argv[3])));
    return 0;
  }
  if (command == "parse" && argc == 3) {
    for (const update_appcast::Item& item :
         update_appcast::Parse(ReadFile(Utf8FromUtf16(argv[2]).c_str()))) {
      std::printf("version=%s short=%s minimum=%s downloadable=%d\n",
                  item.version.c_str(), item.short_version.c_str(),
                  item.minimum_system_version.c_str(), item.downloadable ? 1 : 0);
    }
    return 0;
  }
  if (command == "latest" && argc == 4) {
    const std::string latest = update_appcast::Latest(
        update_appcast::Parse(ReadFile(Utf8FromUtf16(argv[2]).c_str())),
        Utf8FromUtf16(argv[3]));
    std::printf("latest: \"%s\"\n", latest.c_str());
    return 0;
  }
  if (command == "attrs" && argc == 3) {
    // Диагностика разбора: каждый элемент с числом атрибутов и результатом
    // MoveToFirstAttribute.
    const std::string xml = ReadFile(Utf8FromUtf16(argv[2]).c_str());
    HGLOBAL global = GlobalAlloc(GMEM_MOVEABLE, xml.size());
    void* data = GlobalLock(global);
    std::memcpy(data, xml.data(), xml.size());
    GlobalUnlock(global);
    IStream* stream = nullptr;
    IXmlReader* reader = nullptr;
    CreateStreamOnHGlobal(global, TRUE, &stream);
    CreateXmlReader(__uuidof(IXmlReader), reinterpret_cast<void**>(&reader), nullptr);
    reader->SetInput(stream);
    XmlNodeType node = XmlNodeType_None;
    UINT count = 0;
    while (reader->Read(&node) == S_OK && count++ < 200) {
      if (node != XmlNodeType_Element) {
        continue;
      }
      const wchar_t* name = nullptr;
      reader->GetLocalName(&name, nullptr);
      UINT depth = 0;
      reader->GetDepth(&depth);
      UINT attributes = 0;
      reader->GetAttributeCount(&attributes);
      const HRESULT moved = reader->MoveToFirstAttribute();
      const wchar_t* attribute = nullptr;
      const wchar_t* value = nullptr;
      reader->GetLocalName(&attribute, nullptr);
      reader->GetValue(&value, nullptr);
      std::printf("depth %u <%ls> attributes %u: MoveToFirstAttribute hr=0x%08lX first=<%ls> = <%ls>\n",
                  depth, name, attributes, static_cast<unsigned long>(moved),
                  attribute != nullptr ? attribute : L"null", value != nullptr ? value : L"null");
    }
    reader->Release();
    stream->Release();
    return 0;
  }
  if (command == "fetch" && argc == 3) {
    std::string body;
    std::string error;
    const ULONGLONG start = Tick();
    if (update_appcast::Download(Utf8FromUtf16(argv[2]).c_str(), "updater-harness", 15000,
                                 &body, &error)) {
      std::printf("fetched: %zu bytes in %llu ms\n", body.size(), Tick() - start);
      return 0;
    }
    std::printf("fetch failed: %s\n", error.c_str());
    return 1;
  }
  if (command == "check" && argc == 4) {
    std::string body;
    std::string error;
    if (!update_appcast::Download(Utf8FromUtf16(argv[2]).c_str(), "updater-harness", 15000,
                                  &body, &error)) {
      std::printf("check: fetch failed: %s\n", error.c_str());
      return 1;
    }
    const std::string latest = update_appcast::Latest(
        update_appcast::Parse(body), Utf8FromUtf16(argv[3]));
    std::printf("check: latest for build %s: \"%s\"\n", Utf8FromUtf16(argv[3]).c_str(),
                latest.c_str());
    return 0;
  }
  if ((command == "e2e" || command == "e2ed") && argc >= 7) {
    const int seconds = std::atoi(Utf8FromUtf16(argv[6]).c_str());
    bool click = true;
    bool manual = false;
    for (int i = 7; i < argc; i++) {
      const std::string flag = Utf8FromUtf16(argv[i]);
      click = click && flag != "noclick";
      manual = manual || flag == "manual";
    }
    if (command == "e2ed") {
      return RunDebugged(argc, argv);
    }
    return RunE2E(Utf8FromUtf16(argv[2]), Utf8FromUtf16(argv[3]), Utf8FromUtf16(argv[4]),
                  Utf8FromUtf16(argv[5]), seconds, click, manual);
  }
  std::printf("unknown command\n");
  return 1;
}
