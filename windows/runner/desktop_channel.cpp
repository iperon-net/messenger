#include "desktop_channel.h"

#include <flutter/standard_method_codec.h>

#include <windows.h>
#include <objbase.h>
#include <shellapi.h>
#include <shlobj.h>

#include <cstdio>
#include <deque>
#include <functional>
#include <mutex>
#include <optional>
#include <string>
#include <utility>

#include "app_updater.h"
#include "app_user_model_id.h"
#include "channel_args.h"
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
using Result = flutter::MethodResult<EncodableValue>;

constexpr char kChannelName[] = "net.iperon.messenger/desktop";
constexpr char kCallAudioChannelName[] = "net.iperon.messenger/call_audio";

// Ширина списка чатов — как splitListWidth в UserDefaults на macOS.
constexpr wchar_t kListWidthName[] = L"SplitListWidth";

using channel_args::Arg;
using channel_args::Flag;
using channel_args::IntArg;
using channel_args::TextArg;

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

// Задача на поток платформы — как в канале видео: очередь + сигнал окну.
// Окна уже нет — задача остаётся в очереди и уходит вместе с ней.
struct DesktopTaskQueue {
  std::mutex mutex;
  std::deque<std::function<void()>> tasks;
};

// Из любого потока. Канал не ловится: очередь и окно — по значению.
void PostTask(const std::shared_ptr<DesktopTaskQueue>& queue, HWND window,
              UINT message, std::function<void()> task) {
  {
    std::lock_guard<std::mutex> lock(queue->mutex);
    queue->tasks.push_back(std::move(task));
  }
  // Не отправилось (очередь сообщений окна полна) — задача ждёт следующего
  // успешного сигнала: одно сообщение разбирает всю очередь.
  if (!PostMessageW(window, message, 0, 0)) {
    std::fprintf(stderr, "desktop channel: PostMessage failed, %lu\n",
                 GetLastError());
  }
}

DesktopChannel::DesktopChannel(flutter::BinaryMessenger* messenger,
                               FlutterWindow* window, TrayIcon* tray)
    : channel_(messenger,
               kChannelName,
               &flutter::StandardMethodCodec::GetInstance()),
      call_audio_channel_(messenger,
                           kCallAudioChannelName,
                           &flutter::StandardMethodCodec::GetInstance()),
      window_(window),
      tray_(tray) {
  channel_.SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) { Handle(call, std::move(result)); });
  call_audio_channel_.SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) { HandleCallAudio(call, std::move(result)); });
  // Сборка без установщика (ярлыка «Пуска» с AUMID нет): без записи в реестре
  // система молча не показывает уведомления.
  toast::ToastNotifier::EnsureRegistered(kAppUserModelId, L"Iperon");
  toast_message_ = RegisterWindowMessageW(L"Iperon.ToastEvent");
  toast_queue_ = std::make_shared<ToastQueue>();
  task_message_ = RegisterWindowMessageW(L"Iperon.DesktopTask");
  task_queue_ = std::make_shared<DesktopTaskQueue>();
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
  if (task_message_ != 0 && message == task_message_) {
    // Одно сообщение разбирает всю очередь: задач больше, чем дошедших
    // сигналов (PostMessage не обязана удаваться).
    for (;;) {
      std::function<void()> task;
      {
        std::lock_guard<std::mutex> lock(task_queue_->mutex);
        if (task_queue_->tasks.empty()) {
          return true;
        }
        task = std::move(task_queue_->tasks.front());
        task_queue_->tasks.pop_front();
      }
      task();
    }
  }
  if (toast_message_ == 0 || message != toast_message_) {
    return false;
  }
  for (;;) {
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
  }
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
    tray_->SetTitles(TextArg(args, "open"), TextArg(args, "quit"),
                     TextArg(args, "updates"));
    result->Success();
  } else if (method == "checkForUpdates") {
    // Окно WinSparkle: «Проверить обновления…». Обновитель не запущен (debug,
    // без ключа) — Dart сюда не зовёт (updatesEnabled), шуметь нечем.
    app_updater::Check();
    result->Success();
  } else if (method == "latestVersion") {
    // null — автообновление выключено (debug, сборка без ключа; так же отвечает
    // macOS без Sparkle), '' — новее нет или проверка не удалась.
    if (!app_updater::enabled() || task_message_ == 0) {
      result->Success();
    } else {
      // Сеть — на рабочем потоке, ответ в Dart — на потоке платформы. Канал
      // сюда не ловится: он может уйти раньше ответа.
      std::shared_ptr<Result> reply(std::move(result));
      const std::shared_ptr<DesktopTaskQueue> queue = task_queue_;
      const HWND handle = window_->GetHandle();
      const UINT signal = task_message_;
      app_updater::LatestVersion([queue, handle, signal, reply](std::string version) {
        PostTask(queue, handle, signal,
                 [reply, version = std::move(version)]() mutable {
                   reply->Success(EncodableValue(std::move(version)));
                 });
      });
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
  } else if (method == "showTextMenu") {
    // Нативного меню текста нет («позже»): Dart на Windows показывает своё.
    result->Success();
  } else if (method == "updatesEnabled") {
    result->Success(EncodableValue(app_updater::enabled()));
  } else if (method == "audioOutputs") {
    // Динамики: id конечной точки и имя — те же, что у WebRTC (audio_output.h).
    EncodableList outputs;
    for (const audio_output::Device& device : audio_output::Outputs()) {
      EncodableMap entry;
      entry[EncodableValue("id")] =
          EncodableValue(Utf8FromUtf16(device.id.c_str()));
      entry[EncodableValue("name")] =
          EncodableValue(Utf8FromUtf16(device.name.c_str()));
      outputs.push_back(EncodableValue(std::move(entry)));
    }
    result->Success(EncodableValue(std::move(outputs)));
  } else if (method == "playTestSound") {
    // Проверка динамика и рингтон входящего: файл (path) через устройство
    // (device — id конечной точки; пусто — устройство для связи) один раз или
    // по кругу (loop); останавливает stopSound. Файл открывает рабочий поток:
    // ошибка открытия придёт не сюда, а в sessionState (lastError).
    const std::string* path = Arg<std::string>(args, "path");
    if (path == nullptr) {
      result->Error("playTestSound", "no path");
    } else {
      player_.Play(Utf16FromUtf8(*path), TextArg(args, "device"),
                   Flag(args, "loop"));
      result->Success();
    }
  } else if (method == "stopSound") {
    player_.Stop();
    result->Success();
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

void DesktopChannel::HandleCallAudio(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (call.method_name() != "sessionState") {
    result->NotImplemented();
    return;
  }
  // Устройства по умолчанию, громкость и mute — строка CALLAUDIO session
  // (lib/call_audio_diagnostics.dart, formatWindowsSession). Чего прочитать не
  // удалось, того и нет в карте: Dart пишет «?».
  const audio_output::State state = audio_output::Snapshot();
  EncodableList outputs;
  for (const std::wstring& name : state.outputs) {
    outputs.push_back(EncodableValue(Utf8FromUtf16(name.c_str())));
  }
  EncodableMap map;
  map[EncodableValue("output")] =
      EncodableValue(Utf8FromUtf16(state.output.c_str()));
  map[EncodableValue("consoleOutput")] =
      EncodableValue(Utf8FromUtf16(state.console_output.c_str()));
  map[EncodableValue("outputs")] = EncodableValue(std::move(outputs));
  if (state.has_volume) {
    map[EncodableValue("volume")] = EncodableValue(static_cast<double>(state.volume));
  }
  if (state.has_muted) {
    map[EncodableValue("muted")] = EncodableValue(state.muted);
  }
  if (state.has_app_volume) {
    map[EncodableValue("appVolume")] =
        EncodableValue(static_cast<double>(state.app_volume));
  }
  if (state.has_app_muted) {
    map[EncodableValue("appMuted")] = EncodableValue(state.app_muted);
  }
  map[EncodableValue("lastError")] =
      EncodableValue(Utf8FromUtf16(player_.last_error().c_str()));
  result->Success(EncodableValue(std::move(map)));
}
