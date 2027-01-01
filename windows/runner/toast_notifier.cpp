#include "toast_notifier.h"

#include <windows.data.xml.dom.h>
#include <windows.foundation.collections.h>
#include <windows.foundation.h>
#include <windows.ui.notifications.h>
#include <objbase.h>
#include <objidl.h>
#include <roapi.h>
#include <winstring.h>

#include <algorithm>
#include <cstdint>
#include <type_traits>
#include <utility>

#include "app_user_model_id.h"

namespace toast {
namespace {

using ABI::Windows::Data::Xml::Dom::IXmlDocument;
using ABI::Windows::Data::Xml::Dom::IXmlDocumentIO;
using ABI::Windows::Foundation::Collections::IPropertySet;
using ABI::Windows::Foundation::IPropertyValue;
using ABI::Windows::UI::Notifications::IToastActivatedEventArgs;
using ABI::Windows::UI::Notifications::IToastActivatedEventArgs2;
using ABI::Windows::UI::Notifications::IToastDismissedEventArgs;
using ABI::Windows::UI::Notifications::IToastFailedEventArgs;
using ABI::Windows::UI::Notifications::IToastNotification;
using ABI::Windows::UI::Notifications::IToastNotification2;
using ABI::Windows::UI::Notifications::IToastNotification6;
using ABI::Windows::UI::Notifications::IToastNotificationFactory;
using ABI::Windows::UI::Notifications::IToastNotificationHistory;
using ABI::Windows::UI::Notifications::IToastNotificationManagerStatics;
using ABI::Windows::UI::Notifications::IToastNotificationManagerStatics2;
using HistoryView = ABI::Windows::Foundation::Collections::IVectorView<
    ABI::Windows::UI::Notifications::ToastNotification*>;
using ABI::Windows::UI::Notifications::IToastNotificationHistory2;
using ABI::Windows::UI::Notifications::IToastNotifier;
using Microsoft::WRL::ComPtr;

// Значения параметризованных интерфейсов: поле «Ответить» и его кнопка.
using InputMap =
    ABI::Windows::Foundation::Collections::IMap<HSTRING, ::IInspectable*>;
// Интерфейсы событий тоста опознаются классом ToastNotification (как в IDL),
// а в Invoke приходит его интерфейс IToastNotification.
using ActivatedHandler = ABI::Windows::Foundation::ITypedEventHandler<
    ABI::Windows::UI::Notifications::ToastNotification*, ::IInspectable*>;
using DismissedHandler = ABI::Windows::Foundation::ITypedEventHandler<
    ABI::Windows::UI::Notifications::ToastNotification*,
    ABI::Windows::UI::Notifications::ToastDismissedEventArgs*>;
using FailedHandler = ABI::Windows::Foundation::ITypedEventHandler<
    ABI::Windows::UI::Notifications::ToastNotification*,
    ABI::Windows::UI::Notifications::ToastFailedEventArgs*>;

// Имя поля ввода и аргумент кнопки «Ответить» в тосте.
constexpr wchar_t kReply[] = L"reply";

// HSTRING с владением.
class HString {
 public:
  HString() = default;
  explicit HString(const std::wstring& text) {
    WindowsCreateString(text.c_str(), static_cast<UINT32>(text.size()),
                        &value_);
  }
  ~HString() {
    if (value_ != nullptr) {
      WindowsDeleteString(value_);
    }
  }
  HString(const HString&) = delete;
  HString& operator=(const HString&) = delete;

  HSTRING get() const { return value_; }

  // Куда системе положить строку (владение переходит сюда).
  HSTRING* Receive() {
    if (value_ != nullptr) {
      WindowsDeleteString(value_);
      value_ = nullptr;
    }
    return &value_;
  }

  // Значение строки, созданной системой.
  static std::wstring Text(HSTRING value) {
    if (value == nullptr) {
      return std::wstring();
    }
    UINT32 length = 0;
    const wchar_t* text = WindowsGetStringRawBuffer(value, &length);
    return text != nullptr ? std::wstring(text, length) : std::wstring();
  }

 private:
  HSTRING value_ = nullptr;
};

// Фабрика активации класса WinRT [T] — интерфейс фабрики; пустая — класс
// недоступен.
template <typename T>
ComPtr<T> Factory(const wchar_t* class_name) {
  const HString name(class_name);
  ComPtr<T> factory;
  const HRESULT result = RoGetActivationFactory(
      name.get(), __uuidof(T), reinterpret_cast<void**>(factory.GetAddressOf()));
  return SUCCEEDED(result) ? factory : ComPtr<T>();
}

// [from] через интерфейс [T]; false — объекта нет или интерфейса у него нет.
template <typename T, typename TFrom>
bool Query(TFrom* from, T** to) {
  return from != nullptr &&
         SUCCEEDED(from->QueryInterface(__uuidof(T),
                                        reinterpret_cast<void**>(to)));
}

// Делегат события тоста без WRL (его нет в mingw, а код раннера проверяется
// им): IUnknown, IInspectable, IAgileObject и свободнопоточный маршалтизатор —
// событие приходит на потоке WinRT, не на потоке окна.
//
// Базы делегата: в Windows SDK интерфейс события наследует IInspectable, в
// mingw — только IUnknown, там IInspectable добавляется сам.
template <typename THandler, bool HandlerIsInspectable>
class DelegateBases;

template <typename THandler>
class DelegateBases<THandler, true> : public THandler, public IAgileObject {};

template <typename THandler>
class DelegateBases<THandler, false>
    : public THandler, public IInspectable, public IAgileObject {};

template <typename THandler, typename TArgs>
class ToastDelegate final
    : public DelegateBases<THandler,
                           std::is_base_of<::IInspectable, THandler>::value> {
 public:
  using Callback = std::function<void(IToastNotification* sender, TArgs* args)>;

  explicit ToastDelegate(Callback callback) : callback_(std::move(callback)) {
    CoCreateFreeThreadedMarshaler(
        static_cast<IUnknown*>(static_cast<THandler*>(this)),
        marshal_.GetAddressOf());
  }

  HRESULT STDMETHODCALLTYPE QueryInterface(REFIID iid, void** object) override {
    if (object == nullptr) {
      return E_POINTER;
    }
    *object = nullptr;
    if (iid == __uuidof(IUnknown) || iid == __uuidof(THandler)) {
      *object = static_cast<THandler*>(this);
    } else if (iid == __uuidof(IInspectable)) {
      // Своя база — в mingw IInspectable не предок обработчика, и указатель
      // обработчика здесь дал бы чужую таблицу методов.
      *object = static_cast<IInspectable*>(this);
    } else if (iid == __uuidof(IAgileObject)) {
      *object = static_cast<IAgileObject*>(this);
    } else if (iid == __uuidof(IMarshal) && marshal_ != nullptr) {
      return marshal_->QueryInterface(iid, object);
    } else {
      return E_NOINTERFACE;
    }
    AddRef();
    return S_OK;
  }

  // Делегат свободнопоточный: ссылки меняются на любом потоке.
  ULONG STDMETHODCALLTYPE AddRef() override {
    return static_cast<ULONG>(InterlockedIncrement(&references_));
  }

  ULONG STDMETHODCALLTYPE Release() override {
    const ULONG references =
        static_cast<ULONG>(InterlockedDecrement(&references_));
    if (references == 0) {
      delete this;
    }
    return references;
  }

  HRESULT STDMETHODCALLTYPE GetIids(ULONG* count, IID** iids) override {
    if (count == nullptr || iids == nullptr) {
      return E_POINTER;
    }
    *count = 0;
    *iids = nullptr;
    return S_OK;
  }

  HRESULT STDMETHODCALLTYPE GetRuntimeClassName(HSTRING* name) override {
    if (name == nullptr) {
      return E_POINTER;
    }
    *name = nullptr;
    return S_OK;
  }

  HRESULT STDMETHODCALLTYPE GetTrustLevel(TrustLevel* level) override {
    if (level == nullptr) {
      return E_POINTER;
    }
    *level = BaseTrust;
    return S_OK;
  }

  // Источник события может отпустить последнюю ссылку на делегат внутри этого
  // вызова — работаем с копией. Исключение C++ через границу WinRT не ходит.
  HRESULT STDMETHODCALLTYPE Invoke(IToastNotification* sender,
                                  TArgs* args) override {
    const Callback callback = callback_;
    try {
      callback(sender, args);
    } catch (...) {
      return E_FAIL;
    }
    return S_OK;
  }

 private:
  ~ToastDelegate() = default;

  Callback callback_;
  volatile LONG references_ = 0;
  ComPtr<IUnknown> marshal_;
};

template <typename THandler, typename TArgs>
ComPtr<THandler> Handler(
    typename ToastDelegate<THandler, TArgs>::Callback callback) {
  return ComPtr<THandler>(
      new ToastDelegate<THandler, TArgs>(std::move(callback)));
}

// Тост в Центре уведомлений опознаётся парой «тег + группа» (до 16 знаков
// каждая), а в id и чате знаков больше: хеш FNV-1a, 64 бита в hex — ровно 16.
std::wstring Tag(const std::wstring& text) {
  uint64_t hash = 1469598103934665603ull;
  for (const wchar_t c : text) {
    hash ^= static_cast<uint16_t>(c);
    hash *= 1099511628211ull;
  }
  wchar_t digits[17];
  swprintf(digits, 17, L"%016llx", static_cast<unsigned long long>(hash));
  return std::wstring(digits, 16);
}

// Группа в Центре уведомлений — чат; без чата (звонок, анонимный канал) тост
// ни с чем не группируется — группа своя, по id.
std::wstring Group(const Params& params) {
  return Tag(params.thread.empty() ? params.id : params.thread);
}

// Текст в XML уведомления.
void AppendEscaped(std::wstring* xml, const std::wstring& text) {
  for (const wchar_t c : text) {
    switch (c) {
      case L'&':
        *xml += L"&amp;";
        break;
      case L'<':
        *xml += L"&lt;";
        break;
      case L'>':
        *xml += L"&gt;";
        break;
      case L'"':
        *xml += L"&quot;";
        break;
      case L'\'':
        *xml += L"&apos;";
        break;
      default:
        // Управляющие символы XML не допускает (таб и перевод строки —
        // допускает).
        if (c >= 0x20 || c == L'\t' || c == L'\n') {
          *xml += c;
        }
    }
  }
}

// Разметка уведомления (схема toast, универсальный шаблон ToastGeneric):
// заголовок, текст, звук (тихое — <audio silent/>) и действие «Ответить».
std::wstring BuildXml(const Params& params) {
  std::wstring xml = L"<toast><visual><binding template=\"ToastGeneric\">";
  xml += L"<text>";
  AppendEscaped(&xml, params.title);
  xml += L"</text>";
  if (!params.body.empty()) {
    xml += L"<text>";
    AppendEscaped(&xml, params.body);
    xml += L"</text>";
  }
  xml += L"</binding></visual>";
  if (!params.sound) {
    xml += L"<audio silent=\"true\"/>";
  }
  if (params.reply) {
    xml += L"<actions><input id=\"";
    xml += kReply;
    xml += L"\" type=\"text\"/><action content=\"";
    AppendEscaped(&xml, params.reply_title);
    xml += L"\" arguments=\"";
    xml += kReply;
    xml += L"\" hint-inputId=\"";
    xml += kReply;
    xml += L"\"/></actions>";
  }
  xml += L"</toast>";
  return xml;
}

// Текст, введённый в поле «Ответить».
std::wstring ReplyText(IInspectable* args) {
  ComPtr<IToastActivatedEventArgs2> input;
  ComPtr<IPropertySet> set;
  ComPtr<InputMap> values;
  ComPtr<IInspectable> value;
  ComPtr<IPropertyValue> property;
  if (!Query(args, input.GetAddressOf()) ||
      FAILED(input->get_UserInput(set.GetAddressOf())) ||
      !Query(set.Get(), values.GetAddressOf())) {
    return std::wstring();
  }
  const HString key(kReply);
  if (FAILED(values->Lookup(key.get(), value.GetAddressOf())) ||
      !Query(value.Get(), property.GetAddressOf())) {
    return std::wstring();
  }
  HString text;
  if (FAILED(property->GetString(text.Receive()))) {
    return std::wstring();
  }
  return HString::Text(text.get());
}

Event EventFor(Event::Kind kind, const Params& params) {
  Event event;
  event.kind = kind;
  event.id = params.id;
  event.route = params.route;
  return event;
}

}  // namespace

// Живая запись об уведомлении: объект тоста живёт, пока уведомление в Центре
// (источник событий — сам тост).
struct ToastNotifier::Entry {
  Params params;
  ComPtr<IToastNotification> toast;
  EventRegistrationToken activated{};
  EventRegistrationToken dismissed{};
  EventRegistrationToken failed{};
  // Порядок показа: за пределами [kMaxEntries] забываются самые старые.
  uint64_t serial = 0;
};

// Состояние обработчиков событий (поток WinRT): записи и вывод событий.
struct ToastNotifier::Shared {
  explicit Shared(std::function<void(const Event&)> callback)
      : on_event(std::move(callback)) {}

  std::mutex mutex;
  // Живые уведомления по id: повтор с тем же id заменяет прежнюю запись.
  std::map<std::wstring, std::shared_ptr<Entry>> entries;
  const std::function<void(const Event&)> on_event;
  uint64_t serial = 0;
};

// Плашка, ушедшая сама, оставляет уведомление в Центре — и запись здесь, пока
// событие его не закроет. Когда Центр вытесняет старые уведомнения сам, событие
// может не прийти; Центр держит не более 20 уведомлений приложения, поэтому
// записи не копятся сверх этого с запасом — забытые тапы уже не доходят.
constexpr size_t kMaxEntries = 40;

ToastNotifier::ToastNotifier(std::function<void(const Event&)> on_event,
                             const wchar_t* app_id)
    : shared_(new Shared(std::move(on_event))), app_id_(app_id) {}

ToastNotifier::~ToastNotifier() {
  // Обработчики снимаются с живых тостов. Событие, которое уже идёт на потоке
  // WinRT, держит свою ссылку на Shared и доводится до конца; новые видят
  // освобождённое состояние и останавливаются.
  std::map<std::wstring, std::shared_ptr<Entry>> entries;
  {
    std::lock_guard<std::mutex> lock(shared_->mutex);
    entries.swap(shared_->entries);
  }
  shared_.reset();
  for (const auto& item : entries) {
    const ComPtr<IToastNotification>& toast = item.second->toast;
    toast->remove_Activated(item.second->activated);
    toast->remove_Dismissed(item.second->dismissed);
    toast->remove_Failed(item.second->failed);
  }
}

void ToastNotifier::Initialize() {
  if (initialized_) {
    return;
  }
  initialized_ = true;
  factory_ = Factory<IToastNotificationFactory>(
      L"Windows.UI.Notifications.ToastNotification");
  const ComPtr<IToastNotificationManagerStatics> manager =
      Factory<IToastNotificationManagerStatics>(
          L"Windows.UI.Notifications.ToastNotificationManager");
  if (!manager) {
    return;
  }
  const HString app(app_id_);
  ComPtr<IToastNotifier> notifier;
  if (SUCCEEDED(manager->CreateToastNotifierWithId(app.get(),
                                                   notifier.GetAddressOf()))) {
    notifier_ = notifier;
  }
  ComPtr<IToastNotificationManagerStatics2> extended;
  ComPtr<IToastNotificationHistory> history;
  if (Query(manager.Get(), extended.GetAddressOf()) &&
      SUCCEEDED(extended->get_History(history.GetAddressOf())) && history) {
    history_ = history;
  }
}

void ToastNotifier::EnsureRegistered(const std::wstring& app_id,
                                     const std::wstring& display_name) {
  // AUMID приложения известен системе по ярлыку «Пуска» (установщик) либо по
  // этой записи — для сборки без установщика (Windows 10 1709+).
  const std::wstring key = L"Software\\Classes\\AppUserModelId\\" + app_id;
  std::wstring path(MAX_PATH, L'\0');
  DWORD length = GetModuleFileNameW(nullptr, path.data(),
                                    static_cast<DWORD>(path.size()));
  while (length == path.size()) {
    path.resize(path.size() * 2);
    length = GetModuleFileNameW(nullptr, path.data(),
                                static_cast<DWORD>(path.size()));
  }
  if (length == 0) {
    return;
  }
  const std::wstring icon = path.substr(0, length);
  RegSetKeyValueW(HKEY_CURRENT_USER, key.c_str(), L"DisplayName", REG_SZ,
                  display_name.c_str(),
                  static_cast<DWORD>((display_name.size() + 1) *
                                     sizeof(wchar_t)));
  RegSetKeyValueW(HKEY_CURRENT_USER, key.c_str(), L"IconUri", REG_SZ,
                  icon.c_str(),
                  static_cast<DWORD>((icon.size() + 1) * sizeof(wchar_t)));
}

HRESULT ToastNotifier::Show(const Params& params) {
  Initialize();
  if (!factory_ || !notifier_) {
    return HRESULT_FROM_WIN32(ERROR_NOT_READY);
  }
  ComPtr<IInspectable> instance;
  ComPtr<IXmlDocument> document;
  ComPtr<IXmlDocumentIO> loader;
  ComPtr<IToastNotification> toast;
  const HString xml_class(L"Windows.Data.Xml.Dom.XmlDocument");
  const HString xml(BuildXml(params));
  HRESULT result = RoActivateInstance(xml_class.get(), instance.GetAddressOf());
  if (SUCCEEDED(result) && !Query(instance.Get(), document.GetAddressOf())) {
    result = E_NOINTERFACE;
  }
  if (SUCCEEDED(result) && !Query(document.Get(), loader.GetAddressOf())) {
    result = E_NOINTERFACE;
  }
  if (SUCCEEDED(result)) {
    result = loader->LoadXml(xml.get());
  }
  if (SUCCEEDED(result)) {
    result = factory_->CreateToastNotification(document.Get(),
                                               toast.GetAddressOf());
  }
  if (FAILED(result) || !toast) {
    return FAILED(result) ? result : E_POINTER;
  }
  ComPtr<IToastNotification2> tagged;
  if (Query(toast.Get(), tagged.GetAddressOf())) {
    const HString tag(Tag(params.id));
    tagged->put_Tag(tag.get());
    const HString group(Group(params));
    tagged->put_Group(group.get());
  }
  // По перезагрузке компьютера уведомления не возвращаются в Центр.
  ComPtr<IToastNotification6> reboot;
  if (Query(toast.Get(), reboot.GetAddressOf())) {
    reboot->put_ExpiresOnReboot(TRUE);
  }

  std::shared_ptr<Entry> entry(new Entry);
  entry->params = params;
  entry->toast = toast;
  // Слабые ссылки: делегат держит тост, тост — делегата, сильная ссылка
  // делегата на запись была бы циклом. Слабая ссылка на состояние
  // останавливает событие, пришедшее после разрушения нотификатора.
  const std::weak_ptr<Shared> shared = shared_;
  const std::weak_ptr<Entry> weak = entry;

  const auto activated = Handler<ActivatedHandler, ::IInspectable>(
      [shared, weak](IToastNotification*, ::IInspectable* args) {
        const std::shared_ptr<Entry> entry = weak.lock();
        if (!entry) {
          return;
        }
        // Тап по уведомлению; кнопка «Ответить» — с аргументом и текстом.
        Event event = EventFor(Event::Kind::Activated, entry->params);
        ComPtr<IToastActivatedEventArgs> typed;
        HString arguments;
        if (Query(args, typed.GetAddressOf()) &&
            SUCCEEDED(typed->get_Arguments(arguments.Receive())) &&
            HString::Text(arguments.get()) == kReply) {
          event.kind = Event::Kind::Reply;
          event.text = ReplyText(args);
        }
        OnEvent(shared, entry, event);
      });
  const auto dismissed =
      Handler<DismissedHandler, IToastDismissedEventArgs>(
          [shared, weak](IToastNotification*, IToastDismissedEventArgs* args) {
            const std::shared_ptr<Entry> entry = weak.lock();
            if (!entry) {
              return;
            }
            // Плашка сама ушла, а уведомление осталось в Центре — его ещё
            // можно открыть; тост живёт.
            auto reason = ABI::Windows::UI::Notifications::
                ToastDismissalReason_UserCanceled;
            if (args != nullptr) {
              args->get_Reason(&reason);
            }
            if (reason == ABI::Windows::UI::Notifications::
                              ToastDismissalReason_TimedOut) {
              return;
            }
            OnEvent(shared, entry,
                    EventFor(Event::Kind::Dismissed, entry->params));
          });
  const auto failed = Handler<FailedHandler, IToastFailedEventArgs>(
      [shared, weak](IToastNotification*, IToastFailedEventArgs* args) {
        const std::shared_ptr<Entry> entry = weak.lock();
        if (!entry) {
          return;
        }
        Event event = EventFor(Event::Kind::Failed, entry->params);
        event.error = E_FAIL;
        if (args != nullptr) {
          args->get_ErrorCode(&event.error);
        }
        OnEvent(shared, entry, event);
      });
  // Тост без обработчика показывал бы уведомление, на которое приложение
  // не ответит, — отказ регистрации показа не отменяет.
  result = toast->add_Activated(activated.Get(), &entry->activated);
  if (SUCCEEDED(result)) {
    result = toast->add_Dismissed(dismissed.Get(), &entry->dismissed);
  }
  if (SUCCEEDED(result)) {
    result = toast->add_Failed(failed.Get(), &entry->failed);
  }
  if (FAILED(result)) {
    return result;
  }
  // Запись — до показа: событие Failed приходит и из самого Show, и запись
  // закрывается как любое другое; после отказа показа она снимается.
  {
    std::lock_guard<std::mutex> lock(shared_->mutex);
    entry->serial = ++shared_->serial;
    shared_->entries[params.id] = entry;
    while (shared_->entries.size() > kMaxEntries) {
      shared_->entries.erase(std::min_element(
          shared_->entries.begin(), shared_->entries.end(),
          [](const auto& left, const auto& right) {
            return left.second->serial < right.second->serial;
          }));
    }
  }
  result = notifier_->Show(toast.Get());
  if (FAILED(result)) {
    std::lock_guard<std::mutex> lock(shared_->mutex);
    const auto it = shared_->entries.find(params.id);
    if (it != shared_->entries.end() && it->second == entry) {
      shared_->entries.erase(it);
    }
  }
  return result;
}

void ToastNotifier::Remove(const std::wstring& id) {
  std::wstring group;
  {
    std::lock_guard<std::mutex> lock(shared_->mutex);
    const auto it = shared_->entries.find(id);
    if (it == shared_->entries.end()) {
      // Уже прожито (открыто, убрано) либо показано не было — в Центре его
      // нет.
      return;
    }
    group = Group(it->second->params);
    shared_->entries.erase(it);
  }
  if (!history_) {
    return;
  }
  const HString tag(Tag(id));
  const HString tag_group(group);
  const HString app(app_id_);
  history_->RemoveGroupedTagWithId(tag.get(), tag_group.get(), app.get());
}

void ToastNotifier::RemoveAll() {
  {
    std::lock_guard<std::mutex> lock(shared_->mutex);
    shared_->entries.clear();
  }
  Initialize();
  if (history_) {
    const HString app(app_id_);
    history_->ClearWithId(app.get());
  }
}

unsigned int ToastNotifier::HistoryCount() {
  Initialize();
  ComPtr<IToastNotificationHistory2> extended;
  if (!history_ || !Query(history_.Get(), extended.GetAddressOf())) {
    return 0;
  }
  const HString app(app_id_);
  ComPtr<HistoryView> history;
  UINT32 size = 0;
  if (SUCCEEDED(
          extended->GetHistoryWithId(app.get(), history.GetAddressOf())) &&
      history) {
    history->get_Size(&size);
  }
  return size;
}

HRESULT ToastNotifier::Setting(Access* access) {
  Initialize();
  if (access == nullptr) {
    return E_POINTER;
  }
  *access = Access::Unknown;
  if (!notifier_) {
    return HRESULT_FROM_WIN32(ERROR_NOT_READY);
  }
  auto setting = ABI::Windows::UI::Notifications::NotificationSetting_Enabled;
  const HRESULT result = notifier_->get_Setting(&setting);
  if (SUCCEEDED(result)) {
    const bool enabled =
        setting == ABI::Windows::UI::Notifications::NotificationSetting_Enabled;
    *access = enabled ? Access::Granted : Access::Denied;
  } else if (result == HRESULT_FROM_WIN32(ERROR_NOT_FOUND)) {
    // Система ещё не знает этот AUMID — до первого показа (сборка без
    // установщика) либо пока ярлык «Пуска» не обработан. Для нового приложения
    // уведомления включены по умолчанию, система не спрашивает.
    *access = Access::Granted;
  }
  return result;
}

void ToastNotifier::OnEvent(const std::weak_ptr<Shared>& weak_shared,
                            const std::shared_ptr<Entry>& entry,
                            const Event& event) {
  // Нотификатор разрушен, пока событие шло, — выводить некуда.
  const std::shared_ptr<Shared> shared = weak_shared.lock();
  if (!shared) {
    return;
  }
  {
    std::lock_guard<std::mutex> lock(shared->mutex);
    const auto it = shared->entries.find(event.id);
    if (it != shared->entries.end() && it->second == entry) {
      shared->entries.erase(it);
    }
  }
  // Событие дошло от тоста, который уже заменён или убран (ответ, введённый
  // на сменённой плашке, ещё актуален) — его получает Dart в любом случае.
  if (shared->on_event) {
    shared->on_event(event);
  }
}

}  // namespace toast
