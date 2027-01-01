#include "toast_notifier.h"

#include <windows.data.xml.dom.h>
#include <windows.foundation.collections.h>
#include <windows.foundation.h>
#include <windows.ui.notifications.h>
#include <objbase.h>
#include <objidl.h>
#include <roapi.h>
#include <winstring.h>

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
  T* raw = nullptr;
  const HRESULT result =
      RoGetActivationFactory(name.get(), __uuidof(T),
                             reinterpret_cast<void**>(&raw));
  return SUCCEEDED(result) ? ComPtr<T>(raw) : ComPtr<T>();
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
    if (iid == __uuidof(IUnknown) || iid == __uuidof(IInspectable) ||
        iid == __uuidof(THandler)) {
      *object = static_cast<THandler*>(this);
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

  ULONG STDMETHODCALLTYPE AddRef() override { return ++references_; }

  ULONG STDMETHODCALLTYPE Release() override {
    const ULONG references = --references_;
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
  // вызова — работаем с копией.
  HRESULT STDMETHODCALLTYPE Invoke(IToastNotification* sender,
                                  TArgs* args) override {
    const Callback callback = callback_;
    callback(sender, args);
    return S_OK;
  }

 private:
  ~ToastDelegate() = default;

  Callback callback_;
  ULONG references_ = 0;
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

struct ToastNotifier::Entry {
  Params params;
  // Живёт, пока уведомление в Центре: источник событий — сам тост.
  ComPtr<IToastNotification> toast;
  EventRegistrationToken activated{};
  EventRegistrationToken dismissed{};
  EventRegistrationToken failed{};
};

ToastNotifier::ToastNotifier(std::function<void(const Event&)> on_event,
                             const wchar_t* app_id)
    : on_event_(std::move(on_event)), app_id_(app_id) {}

ToastNotifier::~ToastNotifier() {
  // Обработчики снимаются с живых тостов: событие, пришедшее на потоке WinRT
  // во время разрушения, иначе попало бы в уже уничтоженный объект.
  std::map<std::wstring, std::shared_ptr<Entry>> entries;
  {
    std::lock_guard<std::mutex> lock(mutex_);
    entries.swap(entries_);
  }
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
  IToastNotifier* notifier = nullptr;
  if (SUCCEEDED(manager->CreateToastNotifierWithId(app.get(), &notifier))) {
    notifier_ = ComPtr<IToastNotifier>(notifier);
  }
  ComPtr<IToastNotificationManagerStatics2> extended;
  IToastNotificationHistory* history = nullptr;
  if (Query(manager.Get(), extended.GetAddressOf()) &&
      SUCCEEDED(extended->get_History(&history))) {
    history_ = ComPtr<IToastNotificationHistory>(history);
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
  const HString markup(BuildXml(params));
  HRESULT result = RoActivateInstance(xml_class.get(), instance.GetAddressOf());
  if (SUCCEEDED(result) && !Query(instance.Get(), document.GetAddressOf())) {
    result = E_NOINTERFACE;
  }
  if (SUCCEEDED(result) && !Query(document.Get(), loader.GetAddressOf())) {
    result = E_NOINTERFACE;
  }
  if (SUCCEEDED(result)) {
    result = loader->LoadXml(markup.get());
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
  const std::weak_ptr<Entry> weak = entry;

  const auto activated = Handler<ActivatedHandler, ::IInspectable>(
      [weak, this](IToastNotification*, ::IInspectable* args) {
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
        OnEvent(entry, event);
      });
  const auto dismissed =
      Handler<DismissedHandler, IToastDismissedEventArgs>(
          [weak, this](IToastNotification*, IToastDismissedEventArgs* args) {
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
            OnEvent(entry, EventFor(Event::Kind::Dismissed, entry->params));
          });
  const auto failed = Handler<FailedHandler, IToastFailedEventArgs>(
      [weak, this](IToastNotification*, IToastFailedEventArgs* args) {
        const std::shared_ptr<Entry> entry = weak.lock();
        if (!entry) {
          return;
        }
        Event event = EventFor(Event::Kind::Failed, entry->params);
        event.error = E_FAIL;
        if (args != nullptr) {
          args->get_ErrorCode(&event.error);
        }
        OnEvent(entry, event);
      });
  toast->add_Activated(activated.Get(), &entry->activated);
  toast->add_Dismissed(dismissed.Get(), &entry->dismissed);
  toast->add_Failed(failed.Get(), &entry->failed);
  result = notifier_->Show(toast.Get());
  if (SUCCEEDED(result)) {
    std::lock_guard<std::mutex> lock(mutex_);
    entries_[params.id] = entry;
  }
  return result;
}

void ToastNotifier::Remove(const std::wstring& id) {
  std::wstring group;
  {
    std::lock_guard<std::mutex> lock(mutex_);
    const auto it = entries_.find(id);
    if (it == entries_.end()) {
      // Уже прожито (открыто, убрано) либо показано не было — в Центре его
      // нет.
      return;
    }
    group = Group(it->second->params);
    entries_.erase(it);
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
    std::lock_guard<std::mutex> lock(mutex_);
    entries_.clear();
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
  const bool enabled =
      setting == ABI::Windows::UI::Notifications::NotificationSetting_Enabled;
  *access = FAILED(result) || enabled ? Access::Granted : Access::Denied;
  // Отказ (ERROR_NOT_FOUND): система ещё не знает этот AUMID — до первого
  // показа (сборка без установщика) либо пока ярлык «Пуска» не обработан. Для
  // нового приложения уведомления включены по умолчанию, система не
  // спрашивает, — считаем разрешёнными; первый показ регистрирует AUMID.
  return result;
}

void ToastNotifier::OnEvent(const std::shared_ptr<Entry>& entry,
                            const Event& event) {
  {
    std::lock_guard<std::mutex> lock(mutex_);
    const auto it = entries_.find(event.id);
    if (it != entries_.end() && it->second == entry) {
      entries_.erase(it);
    }
  }
  if (on_event_) {
    on_event_(event);
  }
}

}  // namespace toast
