// Харнесс уведомлений (план 39, шаг 13): тот же toast_notifier.cpp, что в
// раннере, собранный консольной программой для тестового ноутбука — клиент
// там не залогинен, уведомления в нём не вызвать. Сборка — build.sh (mingw-w64
// на станции), на ноутбуке запускается в интерактивном сеансе
// (scripts/windows_laptop/check-notifications.ps1).
//
// toast-harness.exe serve <каталог> [AUMID]
//
// AUMID по умолчанию — пробный net.iperon.toastprobe.harness, а не приложения:
// «register» и «clear» действуют на свой AUMID и не трогают уведомления
// установленного Iperon. Без команды в cmd.txt дольше 10 минут — выходит
// (сценарий погиб): иначе харнесс остался бы в процессах с живыми баннерами.
//
// Команды читает из <каталог>\cmd.txt (UTF-8, по строке: «<номер> <команда>»),
// ответы и события уведомлений пишет в <каталог>\status.txt:
//   register                                    — записать AUMID в реестр (имя «Iperon»,
//                                                 как установщик)
//   setting                                     — granted | denied | unknown
//   show <id> <заголовок> <текст> [reply=<кнопка>] [silent] [route=<маршрут>] [thread=<чат>]
//   remove <id>                                 — убрать из Центра уведомлений
//   history                                     — сколько уведомлений в Центре
//   clear                                       — убрать все
//   quit
// Подчёркивание в заголовке и тексте — пробел. Событие — строка
// «event <вид> <id> text=… error=… thread=…».
//
// Запуск без команды serve (так система поднимает программу по тосту, когда
// у AUMID есть ярлык «Пуска») не падает молча: аргументы пишутся в
// <TEMP>\toast-harness-args.txt — сценарий различает запуск и событие.

#include <windows.h>
#include <shobjidl_core.h>

#include <cstdio>
#include <mutex>
#include <sstream>
#include <string>
#include <vector>

#include "toast_notifier.h"

namespace {

// Пробный AUMID по умолчанию (см. вверху).
constexpr wchar_t kProbeAppId[] = L"net.iperon.toastprobe.harness";

// Сколько харнесс живёт без команд, прежде чем выйти сам.
constexpr DWORD kIdleTimeoutMs = 10 * 60 * 1000;

std::mutex status_mutex;

std::string Utf8(const std::wstring& text) {
  if (text.empty()) {
    return std::string();
  }
  const int size = WideCharToMultiByte(CP_UTF8, 0, text.c_str(),
                                       static_cast<int>(text.size()), nullptr, 0,
                                       nullptr, nullptr);
  std::string result(size, '\0');
  WideCharToMultiByte(CP_UTF8, 0, text.c_str(), static_cast<int>(text.size()),
                      result.data(), size, nullptr, nullptr);
  return result;
}

std::string Hex(HRESULT value) {
  char text[16];
  snprintf(text, sizeof(text), "%08lx", static_cast<unsigned long>(value));
  return std::string(text);
}

// Строка в status.txt. Файл в это время читает сценарий, и открытие может не
// удаться: попытки повторяются — потерянных строк (событий) не бывает.
void Status(const std::wstring& directory, const std::string& line) {
  std::lock_guard<std::mutex> lock(status_mutex);
  const std::wstring path = directory + L"\\status.txt";
  for (int attempt = 0; attempt < 50; attempt++) {
    FILE* file = _wfopen(path.c_str(), L"ab");
    if (file == nullptr) {
      Sleep(20);
      continue;
    }
    // Недописанная строка (диск полон) — не «записана»: повтор и та же
    // запись в stderr, что и при занятом файле.
    const bool written = fwrite(line.data(), 1, line.size(), file) == line.size() &&
                         fputc('\n', file) != EOF;
    fclose(file);
    if (written) {
      return;
    }
    Sleep(20);
  }
  // Потерянная строка не молчит: хотя бы в stderr запустившего процесса.
  fwprintf(stderr, L"toast-harness: status line lost (file busy): %hs\n",
           line.c_str());
}

// Протокол status.txt построчный: перевод строки в тексте события разбил бы
// его на несколько записей.
std::string OneLine(std::string text) {
  for (char& c : text) {
    if (c == '\r' || c == '\n') {
      c = ' ';
    }
  }
  return text;
}

// Строки файла команд (UTF-8 с BOM или без). Полный совместный доступ:
// сценарий дописывает команды, пока файл читается здесь.
std::vector<std::wstring> CommandLines(const std::wstring& path) {
  std::vector<std::wstring> lines;
  std::string data;
  const HANDLE file =
      CreateFileW(path.c_str(), GENERIC_READ,
                  FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                  nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (file != INVALID_HANDLE_VALUE) {
    char buffer[4096];
    DWORD read = 0;
    while (ReadFile(file, buffer, sizeof(buffer), &read, nullptr) && read > 0) {
      data.append(buffer, read);
    }
    CloseHandle(file);
  }
  if (data.compare(0, 3, "\xEF\xBB\xBF") == 0) {
    data.erase(0, 3);
  }
  // Последняя строка без перевода — сценарий ещё дописывает её.
  if (!data.empty() && data.back() != '\n') {
    const size_t last = data.rfind('\n');
    data.resize(last == std::string::npos ? 0 : last + 1);
  }
  std::istringstream stream(data);
  std::string line;
  while (std::getline(stream, line)) {
    while (!line.empty() && (line.back() == '\r' || line.back() == '\n')) {
      line.pop_back();
    }
    if (line.empty()) {
      continue;
    }
    const int size = MultiByteToWideChar(CP_UTF8, 0, line.data(),
                                         static_cast<int>(line.size()), nullptr, 0);
    std::wstring wide(size, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, line.data(),
                        static_cast<int>(line.size()), wide.data(), size);
    lines.push_back(wide);
  }
  return lines;
}

std::vector<std::wstring> Split(const std::wstring& line) {
  std::vector<std::wstring> words;
  std::wistringstream stream(line);
  std::wstring word;
  while (stream >> word) {
    words.push_back(word);
  }
  return words;
}

std::wstring Spaced(std::wstring text) {
  for (wchar_t& c : text) {
    if (c == L'_') {
      c = L' ';
    }
  }
  return text;
}

const char* KindName(toast::Event::Kind kind) {
  switch (kind) {
    case toast::Event::Kind::Activated:
      return "activated";
    case toast::Event::Kind::Reply:
      return "reply";
    case toast::Event::Kind::Dismissed:
      return "dismissed";
    case toast::Event::Kind::Failed:
      return "failed";
  }
  return "?";
}

}  // namespace

int wmain(int argc, wchar_t** argv) {
  if (argc < 3 || argc > 4) {
    wchar_t temp[MAX_PATH];
    if (GetTempPathW(MAX_PATH, temp) != 0) {
      FILE* file = _wfopen((std::wstring(temp) + L"toast-harness-args.txt").c_str(), L"ab");
      if (file != nullptr) {
        SYSTEMTIME now;
        GetLocalTime(&now);
        fprintf(file, "%02u:%02u:%02u", now.wHour, now.wMinute, now.wSecond);
        for (int i = 0; i < argc; i++) {
          fprintf(file, " [%s]", Utf8(argv[i]).c_str());
        }
        fputc('\n', file);
        fclose(file);
      }
    }
    fwprintf(stderr, L"usage: toast-harness.exe serve <directory> [aumid]\n");
    Sleep(500);
    return 2;
  }
  const std::wstring directory = argv[2];
  const std::wstring app_id = argc == 4 ? argv[3] : kProbeAppId;
  // Подготовка проверяется: «ready» — только когда всё удалось, иначе сценарий
  // читал бы готовность у харнесса без COM или со старым cmd.txt (команды
  // прошлой попытки выполнились бы заново).
  const auto fail = [&](const char* what, DWORD error) -> int {
    Status(directory, std::string("error ") + what + " " + std::to_string(error));
    return 1;
  };
  if (!CreateDirectoryW(directory.c_str(), nullptr) &&
      GetLastError() != ERROR_ALREADY_EXISTS) {
    return fail("CreateDirectory", GetLastError());
  }
  const std::wstring commands = directory + L"\\cmd.txt";
  if (!DeleteFileW(commands.c_str()) && GetLastError() != ERROR_FILE_NOT_FOUND) {
    return fail("DeleteFile cmd.txt", GetLastError());
  }
  if (!DeleteFileW((directory + L"\\status.txt").c_str()) &&
      GetLastError() != ERROR_FILE_NOT_FOUND) {
    return fail("DeleteFile status.txt", GetLastError());
  }
  const HRESULT com = ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  if (FAILED(com)) {
    return fail("CoInitializeEx", static_cast<DWORD>(com));
  }
  const HRESULT set = ::SetCurrentProcessExplicitAppUserModelID(app_id.c_str());
  if (FAILED(set)) {
    ::CoUninitialize();
    return fail("SetCurrentProcessExplicitAppUserModelID", static_cast<DWORD>(set));
  }

  {
    toast::ToastNotifier notifier(
        [&](const toast::Event& event) {
          Status(directory,
                 std::string("event ") + KindName(event.kind) + " " +
                     Utf8(event.id) + " route=" + OneLine(Utf8(event.route)) +
                     " text=" + OneLine(Utf8(event.text)) +
                     " error=" + Hex(event.error) +
                     " thread=" + std::to_string(GetCurrentThreadId()));
        },
        app_id.c_str());
    Status(directory, "ready");

    size_t processed = 0;
    bool quit = false;
    // Последняя команда (или старт) — по ней решается, жив ли сценарий.
    DWORD last_activity = GetTickCount();
    while (!quit) {
      const std::vector<std::wstring> lines = CommandLines(commands);
      if (lines.size() > processed) {
        last_activity = GetTickCount();
      }
      for (; processed < lines.size() && !quit; processed++) {
        const std::vector<std::wstring> words = Split(lines[processed]);
        if (words.size() < 2) {
          continue;
        }
        const std::string number = Utf8(words[0]);
        const std::wstring& command = words[1];
        std::string reply;
        if (command == L"register") {
          toast::ToastNotifier::EnsureRegistered(app_id, L"Iperon");
          reply = "registered";
        } else if (command == L"setting") {
          toast::Access access = toast::Access::Unknown;
          const HRESULT result = notifier.Setting(&access);
          reply = std::string(access == toast::Access::Granted ? "granted"
                              : access == toast::Access::Denied ? "denied"
                                                                : "unknown") +
                  " hr=" + Hex(result);
        } else if (command == L"show" && words.size() >= 5) {
          toast::Params params;
          params.id = words[2];
          params.title = Spaced(words[3]);
          params.body = Spaced(words[4]);
          for (size_t i = 5; i < words.size(); i++) {
            const size_t equal = words[i].find(L'=');
            const std::wstring name = words[i].substr(0, equal);
            const std::wstring value =
                equal == std::wstring::npos ? L"" : words[i].substr(equal + 1);
            if (name == L"reply") {
              params.reply = true;
              params.reply_title = Spaced(value);
            } else if (name == L"silent") {
              params.sound = false;
            } else if (name == L"route") {
              params.route = value;
            } else if (name == L"thread") {
              params.thread = value;
            }
          }
          const HRESULT result = notifier.Show(params);
          reply = SUCCEEDED(result) ? "shown" : "failed hr=" + Hex(result);
        } else if (command == L"remove" && words.size() >= 3) {
          notifier.Remove(words[2]);
          reply = "removed";
        } else if (command == L"history") {
          reply = "count=" + std::to_string(notifier.HistoryCount());
        } else if (command == L"clear") {
          notifier.RemoveAll();
          reply = "cleared";
        } else if (command == L"quit") {
          quit = true;
          reply = "bye";
        } else {
          reply = "unknown";
        }
        Status(directory, number + " " + reply);
      }
      if (!quit) {
        if (GetTickCount() - last_activity > kIdleTimeoutMs) {
          Status(directory, "event idle-timeout");
          break;
        }
        Sleep(50);
      }
    }
  }
  // Деструктор notifier (COM-объекты WinRT) — до CoUninitialize.
  ::CoUninitialize();
  return 0;
}
