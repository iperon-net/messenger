#include "update_client.h"

#include <windows.h>
#include <winsparkle.h>

#include <string>
#include <vector>

namespace update_client {
namespace {

// Как CompanyName в Runner.rc: на него опирается раздел реестра по
// умолчанию — здесь раздел задаётся явно, имя нужно только в диалогах.
constexpr wchar_t kCompanyName[] = L"net.iperon";

// Модуль живёт до конца процесса: вызовы идут через отложенные импорты.
HMODULE g_module = nullptr;
bool g_ready = false;

// Путь может быть длиннее MAX_PATH (глубокая установка): усечённый дал бы
// каталог, где DLL нет. Буфер растёт, пока путь не влезет.
std::wstring DllPath() {
  std::vector<wchar_t> buffer(MAX_PATH);
  for (;;) {
    const DWORD length = GetModuleFileNameW(nullptr, buffer.data(),
                                            static_cast<DWORD>(buffer.size()));
    if (length == 0) {
      return std::wstring();
    }
    if (length < buffer.size()) {
      const std::wstring path(buffer.data(), length);
      const size_t slash = path.find_last_of(L"\\/");
      return (slash == std::wstring::npos ? std::wstring() : path.substr(0, slash + 1)) +
             L"WinSparkle.dll";
    }
    if (buffer.size() >= 32768) {
      return std::wstring();
    }
    buffer.resize(buffer.size() * 2);
  }
}

}  // namespace

bool Load() {
  if (g_module == nullptr) {
    g_module = LoadLibraryW(DllPath().c_str());
  }
  return g_module != nullptr;
}

bool Configure(const char* appcast_url, const char* ed_public_key,
               const wchar_t* app_name, const wchar_t* version,
               const wchar_t* build, const char* registry_path,
               int interval_seconds) {
  if (!Load()) {
    return false;
  }
  win_sparkle_set_registry_path(registry_path);
  win_sparkle_set_appcast_url(appcast_url);
  if (win_sparkle_set_eddsa_public_key(ed_public_key) != 1) {
    return false;
  }
  win_sparkle_set_app_details(kCompanyName, app_name, version);
  win_sparkle_set_app_build_version(build);
  // Проверять самому: иначе при втором запуске WinSparkle спрашивает у
  // пользователя разрешения диалогом.
  win_sparkle_set_automatic_check_for_updates(1);
  win_sparkle_set_update_check_interval(interval_seconds);
  g_ready = true;
  return true;
}

void SetShutdownCallbacks(int (*can_shutdown)(), void (*request)()) {
  if (!g_ready) {
    return;
  }
  win_sparkle_set_can_shutdown_callback(can_shutdown);
  win_sparkle_set_shutdown_request_callback(request);
}

void Init() {
  if (g_ready) {
    win_sparkle_init();
  }
}

void Cleanup() {
  if (g_ready) {
    win_sparkle_cleanup();
    g_ready = false;
  }
}

void Check() {
  if (g_ready) {
    win_sparkle_check_update_with_ui();
  }
}

}  // namespace update_client
