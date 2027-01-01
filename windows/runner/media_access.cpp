#include "media_access.h"

#include <windows.foundation.collections.h>
#include <windows.foundation.h>
#include <windows.security.authorization.appcapabilityaccess.h>
#include <windows.system.h>
#include <objbase.h>
#include <roapi.h>
#include <winstring.h>
#include <wrl/client.h>

#include <cwchar>

namespace appcap = ABI::Windows::Security::Authorization::AppCapabilityAccess;
using appcap::AppCapabilityAccessStatus;
using appcap::IAppCapability;
using appcap::IAppCapabilityStatics;
using Microsoft::WRL::ComPtr;

namespace media_access {
namespace {

// HSTRING с владением.
class HString {
 public:
  HString() = default;
  explicit HString(const wchar_t* text) {
    WindowsCreateString(text, static_cast<UINT32>(wcslen(text)), &value_);
  }
  ~HString() {
    if (value_ != nullptr) {
      WindowsDeleteString(value_);
    }
  }
  HString(const HString&) = delete;
  HString& operator=(const HString&) = delete;

  HSTRING get() const { return value_; }

 private:
  HSTRING value_ = nullptr;
};

// Фабрика активации класса WinRT [T]; пустая — класс недоступен (Windows до
// 1809, сбой).
template <typename T>
ComPtr<T> Factory(const wchar_t* class_name) {
  const HString name(class_name);
  ComPtr<T> factory;
  const HRESULT result = RoGetActivationFactory(
      name.get(), __uuidof(T),
      reinterpret_cast<void**>(factory.GetAddressOf()));
  return SUCCEEDED(result) ? factory : ComPtr<T>();
}

}  // namespace

Access Check(bool microphone, int* raw_status) {
  if (raw_status != nullptr) {
    *raw_status = -1;
  }

  // Статический класс AppCapabilityAccess (CheckAccess для имени права) есть
  // только в Windows 11; Create + CheckAccess — с 1809.
  const HString capability_name(microphone ? L"microphoneCapability"
                                           : L"webcamCapability");
  ComPtr<IAppCapabilityStatics> statics =
      Factory<IAppCapabilityStatics>(
          RuntimeClass_Windows_Security_Authorization_AppCapabilityAccess_AppCapability);
  ComPtr<IAppCapability> capability;
  AppCapabilityAccessStatus status;
  if (!statics ||
      FAILED(statics->Create(capability_name.get(), &capability)) ||
      FAILED(capability->CheckAccess(&status))) {
    return Access::kUnknown;
  }
  if (raw_status != nullptr) {
    *raw_status = static_cast<int>(status);
  }
  switch (status) {
    case appcap::AppCapabilityAccessStatus_Allowed:
      return Access::kAllowed;
    case appcap::AppCapabilityAccessStatus_UserPromptRequired:
      return Access::kPromptRequired;
    case appcap::AppCapabilityAccessStatus_DeniedByUser:
    case appcap::AppCapabilityAccessStatus_DeniedBySystem:
      return Access::kDenied;
    case appcap::AppCapabilityAccessStatus_NotDeclaredByApp:
    default:
      // У классического приложения нет манифеста с объявлением прав — это не
      // отказ: доступ по умолчанию есть, запреты приходят как DeniedBy*.
      return Access::kUnknown;
  }
}

}  // namespace media_access
