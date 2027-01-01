#include "desktop_channel.h"

#include <flutter/standard_method_codec.h>

#include <windows.h>
#include <objbase.h>
#include <shellapi.h>
#include <shlobj.h>

#include <deque>
#include <functional>
#include <mutex>
#include <optional>
#include <string>
#include <utility>

#include "app_user_model_id.h"
#include "flutter_window.h"
#include "launch_at_login.h"
#include "media_access.h"
#include "settings.h"
#include "tray_icon.h"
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

// Строка [key] (UTF-8 из Dart) в UTF-16 для Win32; нет такой — пустая.
std::wstring TextArg(const EncodableMap* args, const char* key) {
  const std::string* text = Arg<std::string>(args, key);
  return text != nullptr ? Utf16FromUtf8(*text) : std::wstring();
}

// Целый аргумент [key]; нет такого — 0.
int64_t IntArg(const EncodableMap* args, const char* key) {
  const int64_t* value = Arg<int64_t>(args, key);
  if (value != nullptr) {
    return *value;
  }
  // Имя не «small»: в rpcndr.h (идёт с windows.h) это макрос.
  const int32_t* narrow = Arg<int32_t>(args, key);
  return narrow != nullptr ? *narrow : 0;
}

// Текст ошибки системы на языке системы — его Dart показывает в snackbar.
std::string ErrorMessage(LSTATUS status) {
  wchar_t* text = nullptr;
  DWORD length = FormatMessageW(
      FORMAT_MESSAGE_ALLOCATE_BUFFER | FORMAT_MESSAGE_FROM_SYSTEM |
          FORMAT_MESSAGE_IGNORE_INSERTS,
      nullptr, static_cast<DWORD>(status),
      MAKELANGID(LANG_NEUTRAL, SUBLANG_DEFAULT),
      reinterpret_cast<LPWSTR>(&text), 0, nullptr);
  std::string message;
  if (length != 0 && text != nullptr) {
    // Система добавляет перевод строки в конце.
    while (length > 0 &&
           (text[length - 1] == L'\r' || text[length - 1] == L'\n' ||
            text[length - 1] == L' ')) {
      text[--length] = 0;
    }
    message = Utf8FromUtf16(text);
  }
  if (text != nullptr) {
    LocalFree(text);
  }
  return message.empty() ? "error " + std::to_string(status) : message;
}

// `kind` аргумента: камера, микрофон или что-то другое (macOS тоже считает
// только эти два средами).
enum class MediaKind { kCamera, kMicrophone, kOther };

MediaKind KindOf(const EncodableMap* args) {
  const std::string* kind = Arg<std::string>(args, "kind");
  if (kind != nullptr && *kind == "camera") {
    return MediaKind::kCamera;
  }
  if (kind != nullptr && *kind == "microphone") {
    return MediaKind::kMicrophone;
  }
  return MediaKind::kOther;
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
    // «Уведомления и действия»: общий переключатель и переключатели
    // приложений («показывать баннеры») — страница «Уведомления» в разделе
    // «Конфиденциальность» из старых сборок.
    return L"ms-settings:notifications";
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

struct DesktopChannel::ToastQueue {
  std::mutex mutex;
  std::deque<toast::Event> events;
};

DesktopChannel::DesktopChannel(flutter::BinaryMessenger* messenger,
                               FlutterWindow* window, TrayIcon* tray)
    : channel_(messenger,
               kChannelName,
               &flutter::StandardMethodCodec::GetInstance()),
      window_(window),
      tray_(tray) {
  channel_.SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) { Handle(call, std::move(result)); });
  // Сборка без установщика (ярлыка «Пуска» с AUMID нет): без записи в реестре
  // система молча не показывает уведомления.
  toast::ToastNotifier::EnsureRegistered(kAppUserModelId, L"Iperon");
  toast_message_ = RegisterWindowMessageW(L"Iperon.ToastEvent");
  toast_queue_ = std::make_shared<ToastQueue>();
  // События приходят на потоке WinRT: в очередь, окну — только сигнал, а из
  // окна — на поток платформы. Очередь и окно — по значению: событие может
  // прийти, когда канала уже нет. Зарегистрированное сообщение умеет послать
  // любой процесс, поэтому указатель через LPARAM не передаётся.
  std::function<void(const toast::Event&)> forward = [](const toast::Event&) {};
  if (toast_message_ != 0) {
    const std::shared_ptr<ToastQueue> queue = toast_queue_;
    const HWND handle = window_->GetHandle();
    const UINT signal = toast_message_;
    forward = [queue, handle, signal](const toast::Event& event) {
      {
        std::lock_guard<std::mutex> lock(queue->mutex);
        queue->events.push_back(event);
      }
      // Отказ — окна уже нет: событие остаётся в очереди и уходит вместе с ней.
      PostMessageW(handle, signal, 0, 0);
    };
  }
  toasts_ = std::make_unique<toast::ToastNotifier>(std::move(forward),
                                                   kAppUserModelId);
}

bool DesktopChannel::HandleMessage(UINT message, LPARAM lparam) {
  if (toast_message_ == 0 || message != toast_message_) {
    return false;
  }
  toast::Event event;
  {
    std::lock_guard<std::mutex> lock(toast_queue_->mutex);
    // Чужое сообщение с тем же номером.
    if (toast_queue_->events.empty()) {
      return true;
    }
    event = toast_queue_->events.front();
    toast_queue_->events.pop_front();
  }
  OnToastEvent(event);
  return true;
}

void DesktopChannel::OnToastEvent(const toast::Event& event) {
  EncodableMap args;
  switch (event.kind) {
    // Тап: окно вперёд и маршрут в Dart — как на macOS.
    case toast::Event::Kind::Activated:
      window_->ShowAndActivate(false);
      if (!event.route.empty()) {
        args[EncodableValue("route")] =
            EncodableValue(Utf8FromUtf16(event.route.c_str()));
        channel_.InvokeMethod(
            "notificationTap",
            std::make_unique<EncodableValue>(std::move(args)));
      }
      break;
    // «Ответить»: текст уходит в Dart, окно не поднимается (уведомление
    // система убрала сама).
    case toast::Event::Kind::Reply:
      args[EncodableValue("id")] =
          EncodableValue(Utf8FromUtf16(event.id.c_str()));
      args[EncodableValue("text")] =
          EncodableValue(Utf8FromUtf16(event.text.c_str()));
      channel_.InvokeMethod(
          "notificationReply",
          std::make_unique<EncodableValue>(std::move(args)));
      break;
    case toast::Event::Kind::Dismissed:
    case toast::Event::Kind::Failed:
      break;
  }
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
  } else if (method == "setBadge") {
    // Число непрочитанных чатов: подсказка значка и бейдж на кнопке панели
    // задач (на macOS — значок в Dock и число у NSStatusItem).
    tray_->SetCount(static_cast<int>(IntArg(args, "count")));
    result->Success();
  } else if (method == "setTrayMenu") {
    tray_->SetTitles(TextArg(args, "open"), TextArg(args, "quit"));
    result->Success();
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
  } else if (method == "showNotification") {
    toast::Params params;
    params.id = TextArg(args, "id");
    params.title = TextArg(args, "title");
    params.body = TextArg(args, "body");
    params.route = TextArg(args, "route");
    params.thread = TextArg(args, "thread");
    // Без поля — со звуком, как на macOS.
    const bool* sound = Arg<bool>(args, "sound");
    params.sound = sound == nullptr || *sound;
    params.reply = Flag(args, "reply");
    params.reply_title = TextArg(args, "replyTitle");
    // Уведомления выключены приложению в Параметрах — не показывать (на macOS
    // add отказывает с ошибкой). Система, которая ещё не знает AUMID (до
    // первого тоста), — не отказ.
    toast::Access access = toast::Access::Unknown;
    toasts_->Setting(&access);
    result->Success(EncodableValue(access != toast::Access::Denied &&
                                   SUCCEEDED(toasts_->Show(params))));
  } else if (method == "removeNotification") {
    toasts_->Remove(TextArg(args, "id"));
    result->Success();
  } else if (method == "requestNotifications") {
    // Системного вопроса на Windows нет: включены ли уведомления приложению.
    // AUMID, которого система ещё не знает (до первого тоста), — включены:
    // Windows нового приложения не спрашивает.
    toast::Access access = toast::Access::Unknown;
    toasts_->Setting(&access);
    result->Success(EncodableValue(access == toast::Access::Granted));
  } else if (method == "notificationSettings") {
    toast::Access access = toast::Access::Unknown;
    toasts_->Setting(&access);
    // Статус без системного диалога: granted | denied. Не удалось спросить —
    // «denied»: Dart предложит настройки.
    result->Success(EncodableValue(access == toast::Access::Granted
                                       ? "granted"
                                       : "denied"));
  } else if (method == "openPrivacySettings") {
    // Значение выше 32 — успех; иначе это код ошибки («Параметры» могут не
    // открыться, и Dart узнает об этом из ошибки канала).
    const HINSTANCE opened =
        ShellExecuteW(window_->GetHandle(), L"open", PrivacyPage(args),
                      nullptr, nullptr, SW_SHOWNORMAL);
    const INT_PTR code = reinterpret_cast<INT_PTR>(opened);
    if (code <= 32) {
      result->Error("shell", "ShellExecute error " + std::to_string(code));
    } else {
      result->Success();
    }
  } else if (method == "revealFile") {
    const std::string* path = Arg<std::string>(args, "path");
    result->Success(EncodableValue(path != nullptr &&
                                   RevealFile(Utf16FromUtf8(*path))));

  } else if (method == "launchAtLogin") {
    result->Success(EncodableValue(launch_at_login::IsEnabled()));
  } else if (method == "setLaunchAtLogin") {
    const LSTATUS status = launch_at_login::Set(Flag(args, "enabled"));
    if (status == ERROR_SUCCESS) {
      result->Success(EncodableValue(launch_at_login::IsEnabled()
                                         ? "enabled"
                                         : "disabled"));
    } else {
      result->Error("launch_at_login", ErrorMessage(status));
    }

    // ---- Заглушки до своих шагов плана 39: не молчим, отвечаем тем, что для
    // Dart значит «функции в этой сборке нет». ----
  } else if (method == "checkForUpdates" || method == "playTestSound" ||
             method == "stopSound") {
    // Обновления — шаг 17, звук — 19.
    result->Success();
  } else if (method == "latestVersion") {
    // nil — автообновление выключено (debug, сборка без ключа; так же отвечает
    // macOS без Sparkle). Шаг 17.
    result->Success();
  } else if (method == "showTextMenu") {
    // Нативного меню текста нет («позже»): Dart на Windows показывает своё.
    result->Success();
  } else if (method == "updatesEnabled") {
    // Обновитель не жив.
    result->Success(EncodableValue(false));
  } else if (method == "audioOutputs") {
    // Динамики (WASAPI) — шаг 19: список пуст.
    result->Success(EncodableValue(EncodableList()));
  } else if (method == "mediaAccess") {
    // granted | notDetermined (система спросит при первом обращении) | denied.
    // Спросить не удалось (Windows без AppCapability, сбой) и «право не
    // объявлено» (у классического приложения нет манифеста) — «granted»: доступ
    // по умолчанию есть.
    const MediaKind kind = KindOf(args);
    const media_access::Access access =
        kind == MediaKind::kOther
            ? media_access::Access::kDenied
            : media_access::Check(kind == MediaKind::kMicrophone);
    result->Success(EncodableValue(
        access == media_access::Access::kDenied      ? "denied"
        : access == media_access::Access::kPromptRequired ? "notDetermined"
                                                           : "granted"));
  } else if (method == "requestMediaAccess") {
    // Системного вопроса у классического приложения нет: доступ решают
    // «Параметры → Конфиденциальность и безопасность». Здесь — повторный опрос
    // системы: запрещено (или не камера и не микрофон) — false, Dart ведёт в
    // настройки; остальное — true.
    const MediaKind kind = KindOf(args);
    const media_access::Access access =
        kind == MediaKind::kOther
            ? media_access::Access::kDenied
            : media_access::Check(kind == MediaKind::kMicrophone);
    result->Success(EncodableValue(access != media_access::Access::kDenied));
  } else {
    result->NotImplemented();
  }
}
