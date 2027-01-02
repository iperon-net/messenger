#include "update_appcast.h"

#include <windows.h>
#include <objbase.h>
#include <winhttp.h>
#include <xmllite.h>
#include <wrl/client.h>

#include <algorithm>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#include "utils.h"

namespace update_appcast {
namespace {

using Microsoft::WRL::ComPtr;

// Appcast больше 1 МиБ — не appcast (страница ошибки целиком).
constexpr size_t kMaxBytes = 1024 * 1024;

// sparkle:os enclosure, годной для этой сборки: пусто, любая Windows и x64.
constexpr char kArchMarker[] = "windows-x64";

enum class CharKind { kNumber, kPeriod, kText };

CharKind KindOf(char c) {
  if (c == '.') {
    return CharKind::kPeriod;
  }
  return c >= '0' && c <= '9' ? CharKind::kNumber : CharKind::kText;
}

// "1.20rc3" → ["1", ".", "20", "rc", "3"]: непрерывные ряды одного рода, точка
// всегда делит.
std::vector<std::string> SplitVersion(const std::string& version) {
  std::vector<std::string> parts;
  if (version.empty()) {
    return parts;
  }
  size_t start = 0;
  CharKind kind = KindOf(version[0]);
  for (size_t i = 1; i < version.size(); i++) {
    const CharKind next = KindOf(version[i]);
    if (next != kind || kind == CharKind::kPeriod) {
      parts.push_back(version.substr(start, i - start));
      start = i;
      kind = next;
    }
  }
  parts.push_back(version.substr(start));
  return parts;
}

// Настоящая версия Windows: RtlGetVersion — GetVersionEx врёт по манифесту.
OSVERSIONINFOW CurrentOsVersion() {
  OSVERSIONINFOW info{};
  info.dwOSVersionInfoSize = sizeof(info);
  using RtlGetVersion = LONG(WINAPI*)(OSVERSIONINFOW*);
  const HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
  if (ntdll != nullptr) {
    // Через указатель на функцию без параметров: прямое приведение FARPROC
    // gcc считает несовместимым (-Wcast-function-type).
    const auto rtl_get_version = reinterpret_cast<RtlGetVersion>(
        reinterpret_cast<void (*)()>(GetProcAddress(ntdll, "RtlGetVersion")));
    if (rtl_get_version != nullptr) {
      rtl_get_version(&info);
    }
  }
  return info;
}

// minimumSystemVersion ("10.0", "10.0.22000") годится для [current] — как у
// WinSparkle (VerifyVersionInfo с «не меньше» по всем частям): части
// сравниваются по старшинству, 10.0 ≥ 6.3, хоть минор и меньше, а 11.0 не
// годится на Windows 10. Третья часть меньше 100 — номер пакета обновления
// старого формата (у Windows 10+ их нет): годится только нулевой. Не
// разобралось — годится.
bool SystemSupported(const std::string& minimum, const OSVERSIONINFOW& current) {
  if (minimum.empty()) {
    return true;
  }
  unsigned long parts[3] = {0, 0, 0};
  size_t count = 0;
  for (size_t i = 0; i < minimum.size() && count < 3;) {
    if (minimum[i] < '0' || minimum[i] > '9') {
      i++;
      continue;
    }
    unsigned long value = 0;
    while (i < minimum.size() && minimum[i] >= '0' && minimum[i] <= '9') {
      value = value * 10 + static_cast<unsigned long>(minimum[i] - '0');
      i++;
    }
    parts[count++] = value;
  }
  if (count == 0) {
    return true;
  }
  if (count == 3 && parts[2] < 100) {
    if (parts[2] != 0) {
      return false;
    }
    count = 2;
  }
  const unsigned long ours[3] = {current.dwMajorVersion, current.dwMinorVersion,
                                 current.dwBuildNumber};
  for (size_t i = 0; i < count; i++) {
    if (ours[i] != parts[i]) {
      return ours[i] > parts[i];
    }
  }
  return true;
}

// Возможные причины сбоя загрузки — кодом WinHTTP.
std::string WinHttpError(const char* step) {
  return std::string(step) + ": " + std::to_string(GetLastError());
}

// Дескрипторы WinHTTP закрываются на всех путях.
struct WinHttpHandles {
  ~WinHttpHandles() {
    if (request != nullptr) {
      WinHttpCloseHandle(request);
    }
    if (connect != nullptr) {
      WinHttpCloseHandle(connect);
    }
    if (session != nullptr) {
      WinHttpCloseHandle(session);
    }
  }
  HINTERNET session = nullptr;
  HINTERNET connect = nullptr;
  HINTERNET request = nullptr;
};

}  // namespace

int CompareVersions(const std::string& a, const std::string& b) {
  const std::vector<std::string> parts_a = SplitVersion(a);
  const std::vector<std::string> parts_b = SplitVersion(b);
  const size_t count = std::min(parts_a.size(), parts_b.size());
  for (size_t i = 0; i < count; i++) {
    const CharKind kind_a = KindOf(parts_a[i][0]);
    const CharKind kind_b = KindOf(parts_b[i][0]);
    if (kind_a == kind_b) {
      if (kind_a == CharKind::kText) {
        const int order = parts_a[i].compare(parts_b[i]);
        if (order != 0) {
          return order;
        }
      } else if (kind_a == CharKind::kNumber) {
        const int number_a = std::atoi(parts_a[i].c_str());
        const int number_b = std::atoi(parts_b[i].c_str());
        if (number_a != number_b) {
          return number_a > number_b ? 1 : -1;
        }
      }
    } else if (kind_a != CharKind::kText && kind_b == CharKind::kText) {
      return 1;  // 1.2.0 > 1.2rc1
    } else if (kind_a == CharKind::kText && kind_b != CharKind::kText) {
      return -1;  // 1.2rc1 < 1.2.0
    } else {
      // Число и точка: точка — пустой компонент, меньше числа.
      return kind_a == CharKind::kNumber ? 1 : -1;
    }
  }
  if (parts_a.size() == parts_b.size()) {
    return 0;
  }
  // Хвост более длинной: строка — длинная старше (1.5 > 1.5b3), иначе — новее
  // (1.5.1 > 1.5).
  const bool a_longer = parts_a.size() > parts_b.size();
  const CharKind missing = KindOf((a_longer ? parts_a : parts_b)[count][0]);
  return missing == CharKind::kText ? (a_longer ? -1 : 1) : (a_longer ? 1 : -1);
}

std::vector<Item> Parse(const std::string& xml) {
  std::vector<Item> items;
  if (xml.empty()) {
    return items;
  }
  // XmlLite читает из IStream: текст — в HGLOBAL, освобождается вместе с потоком.
  HGLOBAL global = GlobalAlloc(GMEM_MOVEABLE, xml.size());
  if (global == nullptr) {
    return items;
  }
  void* data = GlobalLock(global);
  if (data == nullptr) {
    GlobalFree(global);
    return items;
  }
  std::memcpy(data, xml.data(), xml.size());
  GlobalUnlock(global);
  ComPtr<IStream> stream;
  if (FAILED(CreateStreamOnHGlobal(global, TRUE, &stream))) {
    GlobalFree(global);
    return items;
  }
  ComPtr<IXmlReader> reader;
  if (FAILED(CreateXmlReader(__uuidof(IXmlReader),
                             reinterpret_cast<void**>(reader.GetAddressOf()), nullptr)) ||
      FAILED(reader->SetInput(stream.Get()))) {
    return items;
  }
  // DTD под запретом (так и по умолчанию — здесь явно).
  reader->SetProperty(XmlReaderProperty_DtdProcessing, DtdProcessing_Prohibit);

  // sparkle:version и sparkle:shortVersionString — дочерние элементы <item>
  // (наш appcast) или, в старом синтаксисе, атрибуты <enclosure>; читаются
  // оба вида, как у WinSparkle. Атрибуты самого <item> не читает и она.
  Item item;
  bool in_item = false;
  UINT item_depth = 0;
  std::string* text = nullptr;
  XmlNodeType node = XmlNodeType_None;
  const wchar_t* name = nullptr;
  const wchar_t* value = nullptr;
  // S_OK — узел прочитан; в конце потока Read отдаёт S_FALSE, и это тоже
  // «успех» — по SUCCEEDED цикл не кончился бы никогда. Иной итог — сбой
  // разбора: оборванный appcast с одним целым <item> не должен выдаваться за
  // прочитанный, поэтому такой разбор не возвращает ничего.
  bool broken = false;
  HRESULT read = E_FAIL;
  for (;;) {
    read = reader->Read(&node);
    if (read != S_OK) {
      break;
    }
    if (node == XmlNodeType_Element) {
      if (FAILED(reader->GetLocalName(&name, nullptr)) || name == nullptr) {
        broken = true;
        break;
      }
      // Указатель — в буфер читателя: копия до следующего вызова.
      const std::wstring element = name;
      UINT depth = 0;
      reader->GetDepth(&depth);
      if (element == L"item") {
        item = Item();
        in_item = true;
        item_depth = depth;
      }
      text = nullptr;
      if (!in_item || depth != item_depth + 1) {
        continue;
      }
      // Атрибуты: S_OK — следующий есть, S_FALSE — кончились (параметра
      // с флагом у методов нет).
      bool has_url = false;
      std::string enclosure_os;
      for (HRESULT moved = reader->MoveToFirstAttribute(); moved == S_OK;
           moved = reader->MoveToNextAttribute()) {
        const wchar_t* attribute = nullptr;
        if (SUCCEEDED(reader->GetLocalName(&attribute, nullptr)) && attribute != nullptr &&
            SUCCEEDED(reader->GetValue(&value, nullptr)) && value != nullptr) {
          const std::wstring key = attribute;
          const std::string text_value = Utf8FromUtf16(value);
          if (key == L"version") {
            item.version = text_value;
          } else if (key == L"shortVersionString") {
            item.short_version = text_value;
          } else if (key == L"minimumSystemVersion") {
            item.minimum_system_version = text_value;
          } else if (key == L"url") {
            has_url = true;
          } else if (key == L"os") {
            enclosure_os = text_value;
          }
        }
      }
      if (element == L"enclosure") {
        item.downloadable =
            has_url && (enclosure_os.empty() || enclosure_os == "windows" ||
                        enclosure_os == kArchMarker);
      } else if (element == L"version") {
        text = &item.version;
      } else if (element == L"shortVersionString") {
        text = &item.short_version;
      } else if (element == L"minimumSystemVersion") {
        text = &item.minimum_system_version;
      }
    } else if (in_item && text != nullptr &&
               (node == XmlNodeType_Text || node == XmlNodeType_CDATA)) {
      if (SUCCEEDED(reader->GetValue(&value, nullptr)) && value != nullptr) {
        *text += Utf8FromUtf16(value);
      }
    } else if (node == XmlNodeType_EndElement) {
      if (FAILED(reader->GetLocalName(&name, nullptr)) || name == nullptr) {
        broken = true;
        break;
      }
      text = nullptr;
      if (wcscmp(name, L"item") == 0 && in_item) {
        in_item = false;
        items.push_back(item);
      }
    }
  }
  if (broken || read != S_FALSE) {
    return {};
  }
  return items;
}

std::string Latest(const std::vector<Item>& items, const std::string& current_build) {
  const OSVERSIONINFOW os = CurrentOsVersion();
  const Item* best = nullptr;
  for (const Item& item : items) {
    // То, что WinSparkle предложил бы: запись для этой системы, новее стоящей.
    if (!item.downloadable || !SystemSupported(item.minimum_system_version, os)) {
      continue;
    }
    if (CompareVersions(current_build, item.version) >= 0) {
      continue;
    }
    if (best == nullptr || CompareVersions(item.version, best->version) > 0) {
      best = &item;
    }
  }
  if (best == nullptr) {
    return std::string();
  }
  return best->short_version.empty() ? best->version : best->short_version;
}

bool Download(const char* url, const char* user_agent, int timeout_ms,
              std::string* body, std::string* error) {
  body->clear();
  const std::wstring wide_url = Utf16FromUtf8(url);
  URL_COMPONENTSW parts{};
  parts.dwStructSize = sizeof(parts);
  parts.dwSchemeLength = static_cast<DWORD>(-1);
  parts.dwHostNameLength = static_cast<DWORD>(-1);
  parts.dwUrlPathLength = static_cast<DWORD>(-1);
  parts.dwExtraInfoLength = static_cast<DWORD>(-1);
  if (!WinHttpCrackUrl(wide_url.c_str(), 0, 0, &parts) ||
      (parts.nScheme != INTERNET_SCHEME_HTTP && parts.nScheme != INTERNET_SCHEME_HTTPS)) {
    *error = "url";
    return false;
  }
  const bool secure = parts.nScheme == INTERNET_SCHEME_HTTPS;
  const std::wstring host(parts.lpszHostName, parts.dwHostNameLength);
  std::wstring path(parts.lpszUrlPath, parts.dwUrlPathLength);
  if (parts.dwExtraInfoLength > 0) {
    path.append(parts.lpszExtraInfo, parts.dwExtraInfoLength);
  }

  WinHttpHandles handles;
  const std::wstring agent = Utf16FromUtf8(user_agent);
  // Прокси — системный (включая PAC): как у WinSparkle.
  handles.session = WinHttpOpen(agent.c_str(), WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY,
                                WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
  if (handles.session == nullptr) {
    *error = WinHttpError("WinHttpOpen");
    return false;
  }
  const int timeout = timeout_ms;
  WinHttpSetTimeouts(handles.session, timeout, timeout, timeout, timeout);
  // TLS 1.2 и новее: система может предлагать и SSL3 с TLS 1.0.
  DWORD protocols = WINHTTP_FLAG_SECURE_PROTOCOL_TLS1_2;
#ifdef WINHTTP_FLAG_SECURE_PROTOCOL_TLS1_3
  protocols |= WINHTTP_FLAG_SECURE_PROTOCOL_TLS1_3;
#endif
  WinHttpSetOption(handles.session, WINHTTP_OPTION_SECURE_PROTOCOLS, &protocols,
                   sizeof(protocols));

  handles.connect = WinHttpConnect(handles.session, host.c_str(), parts.nPort, 0);
  if (handles.connect == nullptr) {
    *error = WinHttpError("WinHttpConnect");
    return false;
  }
  handles.request = WinHttpOpenRequest(handles.connect, L"GET", path.c_str(), nullptr,
                                       WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES,
                                       secure ? WINHTTP_FLAG_SECURE : 0);
  if (handles.request == nullptr) {
    *error = WinHttpError("WinHttpOpenRequest");
    return false;
  }
  if (!WinHttpSendRequest(handles.request, WINHTTP_NO_ADDITIONAL_HEADERS, 0,
                          WINHTTP_NO_REQUEST_DATA, 0, 0, 0) ||
      !WinHttpReceiveResponse(handles.request, nullptr)) {
    *error = WinHttpError("WinHttpSendRequest");
    return false;
  }
  DWORD status = 0;
  DWORD status_size = sizeof(status);
  if (!WinHttpQueryHeaders(handles.request,
                           WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER,
                           WINHTTP_HEADER_NAME_BY_INDEX, &status, &status_size,
                           WINHTTP_NO_HEADER_INDEX) ||
      status != 200) {
    *error = status != 0 ? "HTTP " + std::to_string(status) : WinHttpError("status");
    return false;
  }
  for (;;) {
    DWORD available = 0;
    if (!WinHttpQueryDataAvailable(handles.request, &available)) {
      *error = WinHttpError("WinHttpQueryDataAvailable");
      return false;
    }
    if (available == 0) {
      break;
    }
    if (body->size() + available > kMaxBytes) {
      *error = "too large";
      return false;
    }
    const size_t offset = body->size();
    body->resize(offset + available);
    DWORD read = 0;
    if (!WinHttpReadData(handles.request, &(*body)[offset], available, &read)) {
      *error = WinHttpError("WinHttpReadData");
      return false;
    }
    body->resize(offset + read);
  }
  return true;
}

}  // namespace update_appcast
