#include "desktop_channel.h"

#include <flutter/standard_method_codec.h>

#include <windows.h>
#include <objbase.h>
#include <shellapi.h>
#include <shlobj.h>

#include <optional>
#include <string>
#include <utility>

#include "flutter_window.h"
#include "settings.h"
#include "utils.h"

namespace {

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

constexpr char kChannelName[] = "net.iperon.messenger/desktop";

// Ширина списка чатов — как splitListWidth в UserDefaults на macOS.
constexpr wchar_t kListWidthName[] = L"SplitListWidth";

// Аргумент [key] вызова, если он есть и имеет тип T.
template <typename T>
const T* Arg(const EncodableMap* args, const char* key) {
  if (args == nullptr) {
    return nullptr;
  }
  const auto it = args->find(EncodableValue(key));
  if (it == args->end()) {
    return nullptr;
  }
  return std::get_if<T>(&it->second);
}

bool Flag(const EncodableMap* args, const char* key) {
  const bool* value = Arg<bool>(args, key);
  return value != nullptr && *value;
}

// `kind` — камера или микрофон (остальное macOS тоже считает запрещённым).
bool IsMediaKind(const EncodableMap* args) {
  const std::string* kind = Arg<std::string>(args, "kind");
  return kind != nullptr && (*kind == "camera" || *kind == "microphone");
}

// Секунд без ввода (клавиатура, мышь) во всей системе — как CGEventSource на
// macOS. Не удалось — nullopt («неизвестно»).
std::optional<double> IdleSeconds() {
  LASTINPUTINFO info{};
  info.cbSize = sizeof(info);
  if (!GetLastInputInfo(&info)) {
    return std::nullopt;
  }
  // Оба счётчика — 32-битные тики: разность беззнаковая, переполнение
  // не мешает.
  return static_cast<double>(GetTickCount() - info.dwTime) / 1000.0;
}

// Страница «Параметры» для `kind`: включить доступ после отказа можно
// только там.
const wchar_t* PrivacyPage(const EncodableMap* args) {
  const std::string* kind = Arg<std::string>(args, "kind");
  if (kind == nullptr) {
    return L"ms-settings:privacy-microphone";
  }
  if (*kind == "notifications") {
    return L"ms-settings:privacy-notifications";
  }
  if (*kind == "camera") {
    return L"ms-settings:privacy-webcam";
  }
  return L"ms-settings:privacy-microphone";
}

// «Показать в Проводнике»: окно Проводника с выделенным файлом.
bool RevealFile(const std::wstring& path) {
  PIDLIST_ABSOLUTE item = nullptr;
  if (FAILED(SHParseDisplayName(path.c_str(), nullptr, &item, 0, nullptr)) ||
      item == nullptr) {
    return false;
  }
  // Сам элемент вместо папки — Проводник открывает его папку и выделяет его.
  const HRESULT result = SHOpenFolderAndSelectItems(item, 0, nullptr, 0);
  CoTaskMemFree(item);
  return SUCCEEDED(result);
}

}  // namespace

DesktopChannel::DesktopChannel(flutter::BinaryMessenger* messenger,
                               FlutterWindow* window)
    : channel_(messenger,
               kChannelName,
               &flutter::StandardMethodCodec::GetInstance()),
      window_(window) {
  channel_.SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) { Handle(call, std::move(result)); });
}

void DesktopChannel::Handle(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const std::string& method = call.method_name();
  const EncodableMap* args = nullptr;
  if (call.arguments() != nullptr) {
    args = std::get_if<EncodableMap>(call.arguments());
  }

  if (method == "listWidth") {
    const auto width = settings::GetDouble(L"", kListWidthName);
    if (width.has_value()) {
      result->Success(EncodableValue(*width));
    } else {
      result->Success();
    }
  } else if (method == "setListWidth") {
    const double* width = Arg<double>(args, "width");
    if (width != nullptr) {
      settings::SetDouble(L"", kListWidthName, *width);
    } else {
      settings::Remove(L"", kListWidthName);
    }
    result->Success();
  } else if (method == "idleSeconds") {
    const auto idle = IdleSeconds();
    if (idle.has_value()) {
      result->Success(EncodableValue(*idle));
    } else {
      result->Success();
    }
  } else if (method == "showWindow") {
    window_->ShowAndActivate(Flag(args, "attention"));
    result->Success();
  } else if (method == "cancelAttention") {
    window_->CancelAttention();
    result->Success();
  } else if (method == "requestAttention") {
    window_->RequestAttention();
    result->Success();
  } else if (method == "setWindowTheme") {
    const std::string* mode = Arg<std::string>(args, "mode");
    std::optional<bool> dark = std::nullopt;
    if (mode != nullptr && *mode == "dark") {
      dark = true;
    }
    if (mode != nullptr && *mode == "light") {
      dark = false;
    }
    window_->SetFrameTheme(dark);
    result->Success();
  } else if (method == "openPrivacySettings") {
    ShellExecuteW(window_->GetHandle(), L"open", PrivacyPage(args), nullptr,
                  nullptr, SW_SHOWNORMAL);
    result->Success();
  } else if (method == "revealFile") {
    const std::string* path = Arg<std::string>(args, "path");
    result->Success(EncodableValue(path != nullptr &&
                                   RevealFile(Utf16FromUtf8(*path))));

    // ---- Заглушки до своих шагов плана 39: не молчим, отвечаем тем, что для
    // Dart значит «функции в этой сборке нет». ----
  } else if (method == "setBadge" || method == "setTrayMenu" ||
             method == "checkForUpdates" || method == "removeNotification" ||
             method == "playTestSound" || method == "stopSound") {
    // Трей и бейдж — шаг 12, уведомления — 13, обновления — 17, звук — 19.
    result->Success();
  } else if (method == "latestVersion") {
    // nil — автообновление выключено (debug, сборка без ключа; так же отвечает
    // macOS без Sparkle). Шаг 17.
    result->Success();
  } else if (method == "showTextMenu") {
    // Нативного меню текста нет («позже»): Dart на Windows показывает своё.
    result->Success();
  } else if (method == "showNotification" || method == "requestNotifications" ||
             method == "updatesEnabled") {
    // Не показано / не разрешено / обновитель не жив.
    result->Success(EncodableValue(false));
  } else if (method == "notificationSettings") {
    // Уведомлений нет (шаг 13) — «запрещено»: Dart предложит открыть настройки.
    result->Success(EncodableValue("denied"));
  } else if (method == "audioOutputs") {
    // Динамики (WASAPI) — шаг 19: список пуст.
    result->Success(EncodableValue(EncodableList()));
  } else if (method == "launchAtLogin") {
    // Ключ Run — шаг 12.
    result->Success(EncodableValue(false));
  } else if (method == "setLaunchAtLogin") {
    result->Success(EncodableValue("disabled"));
  } else if (method == "mediaAccess") {
    // Настоящая проверка (AppCapability) — шаг 14; у классических приложений
    // доступ по умолчанию есть, поэтому не «denied».
    result->Success(EncodableValue(IsMediaKind(args) ? "granted" : "denied"));
  } else if (method == "requestMediaAccess") {
    // Системного вопроса у классических приложений нет — сразу «да».
    result->Success(EncodableValue(IsMediaKind(args)));
  } else {
    result->NotImplemented();
  }
}
