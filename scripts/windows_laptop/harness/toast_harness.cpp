// Харнесс уведомлений (план 39, шаг 13): тот же toast_notifier.cpp, что в
// раннере, собранный консольной программой для тестового ноутбука — клиент
// там не залогинен, уведомления в нём не вызвать. Сборка — build.sh (mingw-w64
// на станции), на ноутбуке запускается в интерактивном сеансе
// (scripts/windows_laptop/check-notifications.ps1).
//
// toast-harness.exe serve <каталог> [AUMID]
//
// Команды читает из <каталог>\cmd.txt (UTF-8, по строке: «<номер> <команда>»),
// ответы и события уведомлений пишет в <каталог>\status.txt:
//   register                                    — записать AUMID в реестр
//   setting                                     — granted | denied | unknown
//   show <id> <заголовок> <текст> [reply=<кнопка>] [silent] [route=<маршрут>] [thread=<чат>]
//   remove <id>                                 — убрать из Центра уведомлений
//   history                                     — сколько уведомлений в Центре
//   clear                                       — убрать все
//   quit
// Подчёркивание в заголовке и тексте — пробел. Событие — строка
// «event <вид> <id> text=… error=… thread=…».

#include <windows.h>
#include <shobjidl_core.h>

#include <cstdio>
#include <fstream>
#include <mutex>
#include <sstream>
#include <string>
#include <vector>

#include "app_user_model_id.h"
#include "toast_notifier.h"

namespace {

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

void Status(const std::wstring& directory, const std::string& line) {
  std::lock_guard<std::mutex> lock(status_mutex);
  FILE* file = _wfopen((directory + L"\\status.txt").c_str(), L"ab");
  if (file == nullptr) {
    return;
  }
  fwrite(line.data(), 1, line.size(), file);
  fputc('\n', file);
  fclose(file);
}

// Строки файла команд (UTF-8 с BOM или без).
std::vector<std::wstring> CommandLines(const std::wstring& path) {
  std::vector<std::wstring> lines;
  std::ifstream input(path.c_str(), std::ios::binary);
  std::string data((std::istreambuf_iterator<char>(input)),
                   std::istreambuf_iterator<char>());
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
    fwprintf(stderr, L"usage: toast-harness.exe serve <directory> [aumid]\n");
    return 2;
  }
  const std::wstring directory = argv[2];
  const std::wstring app_id = argc == 4 ? argv[3] : kAppUserModelId;
  CreateDirectoryW(directory.c_str(), nullptr);
  DeleteFileW((directory + L"\\status.txt").c_str());
  const std::wstring commands = directory + L"\\cmd.txt";
  DeleteFileW(commands.c_str());

  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  ::SetCurrentProcessExplicitAppUserModelID(app_id.c_str());

  toast::ToastNotifier notifier(
      [&](const toast::Event& event) {
    Status(directory,
           std::string("event ") + KindName(event.kind) + " " + Utf8(event.id) +
               " route=" + Utf8(event.route) + " text=" + Utf8(event.text) +
               " error=" + Hex(event.error) +
               " thread=" + std::to_string(GetCurrentThreadId()));
  },
      app_id.c_str());
  Status(directory, "ready");

  size_t processed = 0;
  bool quit = false;
  while (!quit) {
    const std::vector<std::wstring> lines = CommandLines(commands);
    for (; processed < lines.size() && !quit; processed++) {
      const std::vector<std::wstring> words = Split(lines[processed]);
      if (words.size() < 2) {
        continue;
      }
      const std::string number = Utf8(words[0]);
      const std::wstring& command = words[1];
      std::string reply;
      if (command == L"register") {
        toast::ToastNotifier::EnsureRegistered(app_id, L"Iperon Test");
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
      Sleep(50);
    }
  }

  ::CoUninitialize();
  return 0;
}
