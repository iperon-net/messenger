#ifndef RUNNER_TOAST_NOTIFIER_H_
#define RUNNER_TOAST_NOTIFIER_H_

#include <windows.h>
#include <wrl/client.h>

#include <functional>
#include <map>
#include <memory>
#include <mutex>
#include <string>

namespace ABI {
namespace Windows {
namespace UI {
namespace Notifications {
interface IToastNotification;
interface IToastNotificationFactory;
interface IToastNotifier;
interface IToastNotificationHistory;
}  // namespace Notifications
}  // namespace UI
}  // namespace Windows
}  // namespace ABI

namespace toast {

// Системное уведомление Windows — тост (Windows.UI.Notifications) от AUMID
// приложения, как UNUserNotificationCenter на macOS: тап — окно вперёд и
// маршрут в Dart, «Ответить» — текст ответа в Dart. Пока приложение работает,
// события приходят в процесс; тап по лежащему в Центре уведомлений тосту без
// COM-активатора не доходит (открытый вопрос плана 39).

// Что показать.
struct Params {
  // «<chatID>:<мс>» или «call:<id>» — повтор с тем же заменяет прежнее.
  std::wstring id;
  std::wstring title;
  std::wstring body;
  // Маршрут для тапа; пусто — только окно вперёд.
  std::wstring route;
  // Чат: сообщения одного чата — одной группой в Центре уведомлений.
  std::wstring thread;
  bool sound = true;
  // Действие «Ответить» с полем ввода; [reply_title] — подпись кнопки.
  bool reply = false;
  std::wstring reply_title;
};

// Событие уведомления. Приходит на потоке WinRT — не на потоке окна.
struct Event {
  enum class Kind {
    // Тап по уведомлению (или кнопка без поля).
    Activated,
    // «Ответить» с текстом.
    Reply,
    // Пользователь убрал уведомление, истекло или заменено.
    Dismissed,
    // Система не показала ([error]).
    Failed,
  };
  Kind kind;
  std::wstring id;
  std::wstring route;
  // Текст ответа ([Event::Reply]).
  std::wstring text;
  // Код ошибки ([Event::Failed]).
  HRESULT error = S_OK;
};

// Разрешение на уведомления. Системного вопроса на Windows нет: система либо
// показывает уведомления приложению, либо они выключены в Параметрах.
enum class Access {
  Granted,
  Denied,
  // Не удалось спросить у системы.
  Unknown,
};

class ToastNotifier {
 public:
  // [on_event] — тап, «Ответить», … (на потоке WinRT); [app_id] — AUMID
  // приложения (kAppUserModelId).
  ToastNotifier(std::function<void(const Event&)> on_event,
                const wchar_t* app_id);
  ~ToastNotifier();
  ToastNotifier(const ToastNotifier&) = delete;
  ToastNotifier& operator=(const ToastNotifier&) = delete;

  // Показать уведомление; код ошибки — система не готова или отказала (тост
  // мог не приняться и позже — событие Failed).
  HRESULT Show(const Params& params);

  // Убрать уведомление [id] из Центра уведомлений.
  void Remove(const std::wstring& id);

  // Убрать все уведомления приложения из Центра уведомлений.
  void RemoveAll();

  // Сколько уведомлений приложения лежит в Центре уведомлений.
  unsigned int HistoryCount();

  // Разрешение в [access]. Granted — система включила уведомления либо ещё не
  // знает AUMID (до первого тоста: Windows нового приложения не спрашивает, у
  // него уведомления включены); Denied — выключены приложению в Параметрах;
  // Unknown — система ответила другой ошибкой. Код — ответ системы: для
  // неизвестного AUMID это ERROR_NOT_FOUND, вызывающий код смотрит на [access].
  HRESULT Setting(Access* access);

  // Ярлык «Пуска» с AUMID есть только у установленной копии; сборка без
  // установщика (тестовая, `flutter run`) записывает AUMID в реестр — иначе
  // система принимает тост и молча не показывает его.
  static void EnsureRegistered(const std::wstring& app_id,
                                 const std::wstring& display_name);

 private:
  struct Entry;
  // То, к чему обращаются обработчики событий на потоке WinRT: живёт, пока
  // работает последний обработчик, — дольше самого ToastNotifier.
  struct Shared;

  void Initialize();
  // Событие от делегата: уведомление прожито — убрать из записей.
  static void OnEvent(const std::weak_ptr<Shared>& shared,
                      const std::shared_ptr<Entry>& entry,
                      const Event& event);

  std::shared_ptr<Shared> shared_;
  const std::wstring app_id_;
  Microsoft::WRL::ComPtr<
      ABI::Windows::UI::Notifications::IToastNotificationFactory>
      factory_;
  Microsoft::WRL::ComPtr<ABI::Windows::UI::Notifications::IToastNotifier>
      notifier_;
  Microsoft::WRL::ComPtr<
      ABI::Windows::UI::Notifications::IToastNotificationHistory>
      history_;
  bool initialized_ = false;
};

}  // namespace toast

#endif  // RUNNER_TOAST_NOTIFIER_H_
