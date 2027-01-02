#!/bin/sh
# Копии заголовков mingw-w64 (Homebrew 14+) с правками для сборки раннера на
# станции: синтаксическая проверка (scripts/windows_runner_syntax_check.sh) и
# харнессы для ноутбука (build.sh). MSVC в CI собирает с настоящими заголовками
# Windows SDK — правки только там, где mingw расходится с ними:
#
#   shobjidl_core.h       — в mingw нет (его включает main.cpp).
#   windows.foundation.h  — не собирается: специализация IReference<boolean>
#                           совпадает с IReference<BYTE> (в rpcndr.h boolean —
#                           unsigned char). Копия без специализации.
#   winhttp.h             — поле URL_COMPONENTS называется dwStructSize, в SDK —
#                           dwStructLength. Копия с именем SDK.
#
# Использование:
#   . scripts/windows_laptop/harness/mingw_shims.sh
#   SHIM=$(mktemp -d); trap 'rm -rf "$SHIM"' EXIT
#   mingw_shims "$SHIM"      → в $SHIM правленые копии; компилировать с -I"$SHIM"
mingw_shims() {
  out=$1
  inc="$(dirname "$(x86_64-w64-mingw32-g++ -print-libgcc-file-name)")/../../../../x86_64-w64-mingw32/include"
  if [ ! -f "$inc/windows.foundation.h" ]; then
    echo "mingw-w64 headers not found near x86_64-w64-mingw32-g++ (brew install mingw-w64)" >&2
    return 1
  fi
  echo '#include <shobjidl.h>' > "$out/shobjidl_core.h"
  python3 - "$inc" "$out" <<'EOF' || return 2
import re, sys

inc, out = sys.argv[1], sys.argv[2]

# windows.foundation.h: убрать специализацию IReference<boolean> и её UUID.
src = open(f'{inc}/windows.foundation.h').read()
pattern = re.compile(
    r'\n[ \t]*template<>\n[ \t]*MIDL_INTERFACE\("3c00fd60-2950-5939-a21a-2d12c5a01b8a"\)\n'
    r'[ \t]*IReference<boolean > : IReference_impl<boolean >\n[ \t]*\{\n[ \t]*\};\n')
src, removed = pattern.subn('\n', src)
marker = '__CRT_UUID_DECL(__FIReference_1_boolean,'
if removed != 1 or marker not in src:
    sys.exit('unexpected windows.foundation.h: the shim was not applied')
start = src.index(marker)
src = src[:start] + src[src.index('\n', start) + 1:]
open(f'{out}/windows.foundation.h', 'w').write(src)

# winhttp.h: dwStructSize → dwStructLength (оба — URL_COMPONENTSA/W).
src = open(f'{inc}/winhttp.h').read()
if src.count('dwStructSize') != 2 or 'dwStructLength' in src:
    sys.exit('unexpected winhttp.h: the shim was not applied')
open(f'{out}/winhttp.h', 'w').write(src.replace('dwStructSize', 'dwStructLength'))
EOF
}
