// Харнесс доступа к микрофону и камере (план 39, шаг 14): тот же
// media_access.cpp, что и в раннере, консольной программой для тестового
// ноутбука — статус права знает только процесс, которому оно выдано, а клиент
// на ноутбуке не залогинен. Сборка — build.sh (mingw-w64 на станции), на
// ноутбуке запускается в интерактивном сеансе (scripts/windows_laptop/
// check-media-access.ps1). Стандартный вывод:
//
//   microphone: allowed (4)
//   webcam: denied (2)
//
// Слово — как его трактует раннер (allowed | promptRequired | denied |
// unknown), число в скобках — ответ системы (AppCapabilityAccessStatus:
// 0 DeniedBySystem, 1 NotDeclaredByApp, 2 DeniedByUser, 3 UserPromptRequired,
// 4 Allowed), -1 — спросить не удалось.

#include <windows.h>

#include <cstdio>
#include <initializer_list>

#include "media_access.h"

namespace {

const char* Text(media_access::Access access) {
  switch (access) {
    case media_access::Access::kAllowed:
      return "allowed";
    case media_access::Access::kPromptRequired:
      return "promptRequired";
    case media_access::Access::kDenied:
      return "denied";
    case media_access::Access::kUnknown:
      return "unknown";
  }
  return "?";
}

}  // namespace

int main() {
  // Как в раннере: COM инициализирован, WinRT поднимается при первом обращении.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  for (const bool microphone : {true, false}) {
    int raw = -1;
    const media_access::Access access = media_access::Check(microphone, &raw);
    std::printf("%s: %s (%d)\n", microphone ? "microphone" : "webcam",
                Text(access), raw);
  }
  return 0;
}
