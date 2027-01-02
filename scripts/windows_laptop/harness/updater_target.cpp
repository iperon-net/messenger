// «Установщик» для харнесса обновления (план 39, шаг 17): WinSparkle
// скачивает этот файл, сверяет подпись EdDSA и запускает. Настоящей установки
// нет — он ставит метку C:\iperon\out\updater-target-ran.txt (командная строка
// и каталог запуска) и выходит: по ней сценарий видит, что подпись сошлась и
// файл запустился. Подписывает его станция — scripts/windows_sign_update.sh.
#include <windows.h>

#include <string>

int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR, int) {
  wchar_t directory[MAX_PATH];
  GetCurrentDirectoryW(MAX_PATH, directory);
  // Фиксированный путь, известный сценарию; каталоги — на случай чистого
  // ноутбука.
  CreateDirectoryW(L"C:\\iperon", nullptr);
  CreateDirectoryW(L"C:\\iperon\\out", nullptr);
  const std::wstring marker = L"C:\\iperon\\out\\updater-target-ran.txt";
  HANDLE file = CreateFileW(marker.c_str(), GENERIC_WRITE, 0, nullptr,
                            CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (file == INVALID_HANDLE_VALUE) {
    return 2;
  }
  // UTF-16 с BOM — PowerShell прочитает как текст.
  const std::wstring line =
      L"ran at tick " + std::to_wstring(GetTickCount64()) + L"\r\ncommand line: " +
      GetCommandLineW() + L"\r\ndirectory: " + directory + L"\r\n";
  DWORD written = 0;
  WriteFile(file, "\xFF\xFE", 2, &written, nullptr);
  WriteFile(file, line.data(), static_cast<DWORD>(line.size() * 2), &written,
            nullptr);
  CloseHandle(file);
  return 0;
}
