#include "app_updater.h"

#include <windows.h>

#include <string>
#include <thread>

#include "update_appcast.h"
#include "update_client.h"
#include "utils.h"

namespace app_updater {
namespace {

constexpr char kAppcastUrl[] =
    "https://download.iperon.net/windows/appcast.xml";

// Открытый ключ EdDSA подписи обновлений (ed25519, base64). Приватный — только
// в CI (WINSPARKLE_ED_PRIVATE_KEY): с его потерей выпуски для установленных
// клиентов больше не подписать.
constexpr char kEdPublicKey[] = "K0fHQs86p4PRf6TTG1NRzM+kFMozrGy68ghRQpDXC1g=";

// Настройки обновлений — свой раздел HKCU, как настройки приложения.
constexpr char kRegistryPath[] = "Software\\Iperon\\WinSparkle";

// Раз в 4 часа — решение плана 39.
constexpr int kCheckIntervalSeconds = 4 * 60 * 60;

constexpr int kDownloadTimeoutMs = 15000;

// Отладочная сборка не обновляется релизом — как DEBUG на macOS.
#if defined(_DEBUG)
constexpr bool kDebugBuild = true;
#else
constexpr bool kDebugBuild = false;
#endif

#define IPERON_TEXT_(x) #x
#define IPERON_TEXT(x) IPERON_TEXT_(x)
#ifndef FLUTTER_VERSION
#define FLUTTER_VERSION "0.0.0"
#endif
#ifndef FLUTTER_VERSION_BUILD
#define FLUTTER_VERSION_BUILD 0
#endif

// Версия сборки из CMake: «0.0.724» — для показа, номер — им сравнивается
// sparkle:version (как CFBundleVersion у Sparkle).
const std::wstring kVersion = Utf16FromUtf8(FLUTTER_VERSION);
const char* const kBuild = IPERON_TEXT(FLUTTER_VERSION_BUILD);
const std::wstring kBuildWide = Utf16FromUtf8(kBuild);

// Окно для запроса на выход: пишется один раз до потоков WinSparkle.
HWND g_window = nullptr;
bool g_started = false;

// Завершаться можно всегда: незавершённого в приложении нет, состояние
// (сессия, настройки) пишется по мере изменения.
int CanShutdown() {
  return 1;
}

// Поток WinSparkle: окну — сообщение, выход — на потоке окна (Quit).
void RequestShutdown() {
  if (g_window != nullptr) {
    PostMessageW(g_window, quit_message(), 0, 0);
  }
}

}  // namespace

UINT start_message() {
  static const UINT message = RegisterWindowMessageW(L"Iperon.AppUpdaterStart");
  return message;
}

UINT quit_message() {
  static const UINT message = RegisterWindowMessageW(L"Iperon.AppUpdaterQuit");
  return message;
}

bool Start(HWND window) {
  g_window = window;
  if (kDebugBuild) {
    return false;
  }
  if (!update_client::Load() ||
      !update_client::Configure(kAppcastUrl, kEdPublicKey, L"Iperon",
                                kVersion.c_str(), kBuildWide.c_str(),
                                kRegistryPath, kCheckIntervalSeconds)) {
    return false;
  }
  update_client::SetShutdownCallbacks(&CanShutdown, &RequestShutdown);
  update_client::Init();
  g_started = true;
  return true;
}

void Cleanup() {
  if (g_started) {
    update_client::Cleanup();
    g_started = false;
  }
}

bool enabled() {
  return g_started;
}

void Check() {
  if (g_started) {
    update_client::Check();
  }
}

void LatestVersion(const std::function<void(std::string)>& callback) {
  if (!g_started) {
    callback(std::string());
    return;
  }
  // Сеть не ждёт на главной: поток одноразовый, через callback.
  std::thread([callback] {
    const std::string user_agent = std::string("Iperon/") + kBuild + " (Windows)";
    std::string body;
    std::string error;
    std::string latest;
    if (update_appcast::Download(kAppcastUrl, user_agent.c_str(),
                                 kDownloadTimeoutMs, &body, &error)) {
      latest = update_appcast::Latest(update_appcast::Parse(body), kBuild);
    }
    callback(latest);
  }).detach();
}

}  // namespace app_updater
