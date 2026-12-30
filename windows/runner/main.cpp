#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <shobjidl_core.h>

#include <cwchar>

#include "flutter_window.h"
#include "utils.h"

namespace {

// AppUserModelID — идентичность приложения для Windows (тот же идентификатор,
// что bundle id macOS). Без него панель задач и уведомления не связывают окно с
// приложением; ярлык «Пуска» установщика несёт тот же AUMID.
constexpr wchar_t kAppUserModelId[] = L"net.iperon.messenger";

// IPERON_IMPELLER=0 отключает Impeller (остаётся Skia) — обходной путь для
// машин, где Impeller через ANGLE не рисует: Intel HD 4400 с драйвером 2018
// года даёт пустое окно при работающем Dart (план 39, шаг 5). Ключ командной
// строки --enable-impeller=false движок в release не читает — для release
// документирован только этот переключатель, и Flutter собирается его убрать
// (docs.flutter.dev/perf/impeller).
void ApplyImpellerSwitch(flutter::DartProject& project) {
  wchar_t value[8] = {0};
  const DWORD length = ::GetEnvironmentVariableW(L"IPERON_IMPELLER", value, 8);
  if (length > 0 && length < 8 && wcscmp(value, L"0") == 0) {
    project.set_impeller_switch(flutter::ImpellerSwitch::Disabled);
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

  flutter::DartProject project(L"data");
  ApplyImpellerSwitch(project);

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  // Как окно macOS (MainMenu.xib): 1100×760, минимум — в Win32Window.
  Win32Window::Size size(1100, 760);
  if (!window.Create(L"Iperon", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
