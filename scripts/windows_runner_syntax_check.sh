#!/bin/sh
# Синтаксическая проверка windows/runner/*.cpp на станции (план 39): mingw-w64
# и заголовки движка из кэша Flutter. Прогон CI (MSVC /W4 /WX) — 6–10 минут, а
# опечатка вроде RRF_ZEROONFAIL вместо RRF_ZEROONFAILURE ловится здесь за
# секунды. CI не заменяет: предупреждения MSVC (C4457 и другие) mingw не видит.
#
#   sh scripts/windows_runner_syntax_check.sh
#
# Заголовки windows-x64 появляются после `flutter precache --windows`; на macOS
# их нет — подходят и из windows-arm64 (заголовки от архитектуры не зависят).
set -eu
cd "$(dirname "$0")/.."
if ! command -v x86_64-w64-mingw32-g++ >/dev/null; then
  echo "x86_64-w64-mingw32-g++ not found (brew install mingw-w64)" >&2
  exit 2
fi
ENGINE=${FLUTTER_ENGINE_DIR:-$(dirname "$(dirname "$(command -v flutter)")")/bin/cache/artifacts/engine}
INC=$(ls -d "$ENGINE"/windows-x64 "$ENGINE"/windows-arm64 2>/dev/null | head -1)
if [ -z "$INC" ]; then
  echo "no Windows engine headers under $ENGINE (flutter precache --windows)" >&2
  exit 2
fi
# Копии заголовков mingw с правками (shobjidl_core.h, windows.foundation.h,
# winhttp.h) — общие с харнессами ноутбука.
SHIM=$(mktemp -d)
trap 'rm -rf "$SHIM"' EXIT
. scripts/windows_laptop/harness/mingw_shims.sh
mingw_shims "$SHIM" || exit 2
status=0
for f in windows/runner/*.cpp; do
  out=$(x86_64-w64-mingw32-g++ -std=c++17 -fsyntax-only -Wall -Wextra -Wno-unused-parameter \
    -DUNICODE -D_UNICODE -DNOMINMAX -D_WIN32_WINNT=0x0A00 \
    -I"$SHIM" -I"$INC" -I"$INC/cpp_client_wrapper/include" -Iwindows/flutter/ephemeral -Iwindows/runner -Iwindows \
    -Iwindows/winsparkle/include \
    "$f" 2>&1) || true
  # Предупреждения в чужом коде — заголовках обёртки Flutter и шаблоне раннера — не считаем.
  problems=$(printf '%s\n' "$out" | grep -E 'error:|warning:' | grep -v 'cpp_client_wrapper/include/' | grep -v 'win32_window.cpp:53:' || true)
  if [ -n "$problems" ]; then
    printf '== %s\n%s\n' "$f" "$problems"
    status=1
  fi
done
[ "$status" -eq 0 ] && echo "syntax ok: windows/runner"
exit "$status"
