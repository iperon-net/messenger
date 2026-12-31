#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <shobjidl_core.h>

#include <algorithm>
#include <string>

#include "flutter_window.h"
#include "utils.h"
#include "win32_window.h"

namespace {

// AppUserModelID — идентичность приложения для Windows (тот же идентификатор,
// что bundle id macOS). Без него панель задач и уведомления не связывают окно с
// приложением; ярлык «Пуска» установщика несёт тот же AUMID.
constexpr wchar_t kAppUserModelId[] = L"net.iperon.messenger";

// Одна копия приложения в сеансе — второй запуск поднимает окно первой.
// Имя то же, что AppMutex в windows/installer/Iperon.iss: так установщик
// видит работающее приложение (в том числе спрятанное в трей). Без префикса
// объект лежит в своём сеансе — у каждого пользователя своя копия.
constexpr wchar_t kSingleInstanceMutex[] = L"IperonSingleInstance";

// Автозапуск при входе в систему (launch_at_login.cpp): окно спрятано, значок
// в трее — окно открывает клик по значку.
constexpr char kAutostartArgument[] = "--autostart";

// Вторая копия: просит первую показать окно. Право забрать фокус отдаём ей —
// у второй копии оно есть (её запустил пользователь), у первой может не быть.
// Первая ещё поднимается (окна нет) — ждём, но недолго.
void ShowFirstInstance() {
  const UINT show_message = RegisterWindowMessageW(kShowWindowMessageName);
  for (int attempt = 0; attempt < 10; attempt++) {
    HWND window = FindWindowW(kWindowClassName, nullptr);
    if (window != nullptr) {
      DWORD process = 0;
      GetWindowThreadProcessId(window, &process);
      if (process != 0) {
        AllowSetForegroundWindow(process);
      }
      PostMessageW(window, show_message, 0, 0);
      return;
    }
    Sleep(300);
  }
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  ::SetCurrentProcessExplicitAppUserModelID(kAppUserModelId);

  HANDLE single_instance = ::CreateMutexW(nullptr, TRUE, kSingleInstanceMutex);
  if (single_instance != nullptr && ::GetLastError() == ERROR_ALREADY_EXISTS) {
    ShowFirstInstance();
    ::CoUninitialize();
    return EXIT_SUCCESS;
  }

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  const bool autostart =
      std::find(command_line_arguments.begin(), command_line_arguments.end(),
                kAutostartArgument) != command_line_arguments.end();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  if (autostart) {
    window.SetStartHidden();
  }
  // Размер 1100×760 и положение — запомненные или по центру, как окно macOS
  // (MainMenu.xib); минимум — в Win32Window.
  if (!window.CreateRestored(L"Iperon")) {
    return EXIT_FAILURE;
  }
  // Окно закрывается в трей (не завершает приложение); выход — WM_ENDSESSION
  // и «Завершить» в меню трея — тогда окно разрушается и цикл сообщений
  // получает WM_QUIT.
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
