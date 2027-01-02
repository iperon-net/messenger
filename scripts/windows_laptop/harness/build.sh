#!/bin/sh
# Харнессы для тестового ноутбука: сборка на станции mingw-w64 из тех же
# исходников windows/runner, что и в раннере (MSVC в CI собирает их с
# заголовками Windows SDK; здесь проверяется поведение на ноутбуке, а не сборка).
#
#   toast_harness.cpp  — уведомления (план 39, шаг 13), toast_notifier.cpp
#   media_harness.cpp  — доступ к микрофону и камере (шаг 14), media_access.cpp
#   video_harness.cpp  — свойства видео и кадры перед отправкой (шаг 15),
#                        сжатие (шаг 16): video_reader.cpp, video_prepare.cpp,
#                        video_jpeg.cpp, video_compressor.cpp
#   updater_harness.cpp — автообновление (шаг 17): update_appcast.cpp,
#                        update_client.cpp, utils.cpp; WinSparkle.dll — рядом.
#                        updater-target.exe — «установщик», который она
#                        запускает (подписывает станция,
#                        scripts/windows_sign_update.sh)
#
#   scripts/windows_laptop/harness/build.sh [выходной каталог]
#   → <выходной каталог>/toast-harness.exe, media-harness.exe,
#     video-harness.exe, updater-harness.exe, updater-target.exe,
#     WinSparkle.dll
#
set -eu
cd "$(dirname "$0")"
OUT=${1:-/tmp/iperon-harness13}
mkdir -p "$OUT"

SHIM=$(mktemp -d)
trap 'rm -rf "$SHIM"' EXIT
# Копии заголовков mingw с правками (shobjidl_core.h, windows.foundation.h,
# winhttp.h) — общие с синтаксической проверкой раннера.
. ./mingw_shims.sh
mingw_shims "$SHIM" || exit 1

x86_64-w64-mingw32-g++ -std=c++17 -O1 -Wall -Wextra -Wno-unused-parameter \
  -static -municode -DUNICODE -D_UNICODE -DNOMINMAX -D_WIN32_WINNT=0x0A00 \
  -I"$SHIM" -I../../../windows/runner \
  toast_harness.cpp ../../../windows/runner/toast_notifier.cpp \
  -o "$OUT/toast-harness.exe" \
  -lruntimeobject -lwindowsapp -lole32 -ladvapi32 -lshell32 -luuid
# Харнесс доступа к микрофону и камере (шаг 14): тот же AppCapability, что и в
# раннере; windows.foundation.h — с той же правкой.
x86_64-w64-mingw32-g++ -std=c++17 -O1 -Wall -Wextra -Wno-unused-parameter \
  -static -DUNICODE -D_UNICODE -DNOMINMAX -D_WIN32_WINNT=0x0A00 \
  -I"$SHIM" -I../../../windows/runner \
  media_harness.cpp ../../../windows/runner/media_access.cpp \
  -o "$OUT/media-harness.exe" \
  -lruntimeobject -lole32
# Харнесс чтения видео (шаг 15) и сжатия (шаг 16): Media Foundation и WIC.
# Заголовки MF в mingw есть (windows.foundation.h харнессу не нужен);
# кодировщики и запись (IMFSinkWriter) — mfreadwrite.
x86_64-w64-mingw32-g++ -std=c++17 -O1 -Wall -Wextra -Wno-unused-parameter \
  -static -municode -DUNICODE -D_UNICODE -DNOMINMAX -D_WIN32_WINNT=0x0A00 \
  -I../../../windows/runner \
  video_harness.cpp ../../../windows/runner/video_reader.cpp \
  ../../../windows/runner/video_prepare.cpp ../../../windows/runner/video_jpeg.cpp \
  ../../../windows/runner/video_compressor.cpp \
  -o "$OUT/video-harness.exe" \
  -lmfplat -lmfreadwrite -lmfuuid -lwindowscodecs -lole32 -loleaut32 -luuid
# «Установщик» харнесса обновления (шаг 17): оконное приложение без консоли.
x86_64-w64-mingw32-g++ -std=c++17 -O1 -Wall -Wextra -Wno-unused-parameter \
  -static -municode -mwindows -DUNICODE -D_UNICODE -DNOMINMAX -D_WIN32_WINNT=0x0A00 \
  -I"$SHIM" -I../../../windows/runner -I../../../windows/winsparkle/include \
  updater_target.cpp -o "$OUT/updater-target.exe"
# Харнесс обновления (шаг 17): движок — те же update_appcast.cpp и
# update_client.cpp, что в раннере; DLL WinSparkle — из windows/winsparkle,
# библиотека импорта MSVC mingw читает как есть. utils.cpp включает
# flutter_windows.h — заголовки движка из кэша Flutter, а его единственный
# вызов заглушает engine_stub.cpp. xmllite — appcast, winhttp — загрузка,
# ole32 и uuid — COM в XmlLite.
ENGINE=${FLUTTER_ENGINE_DIR:-$(dirname "$(dirname "$(command -v flutter)")")/bin/cache/artifacts/engine}
ENGINE_INC=$(ls -d "$ENGINE"/windows-x64 "$ENGINE"/windows-arm64 2>/dev/null | head -1)
if [ -z "$ENGINE_INC" ]; then
  echo "no Windows engine headers under $ENGINE (flutter precache --windows)" >&2
  exit 1
fi
x86_64-w64-mingw32-g++ -std=c++17 -O1 -Wall -Wextra -Wno-unused-parameter \
  -static -municode -DUNICODE -D_UNICODE -DNOMINMAX -D_WIN32_WINNT=0x0A00 \
  -I"$SHIM" -I"$ENGINE_INC" -I../../../windows/runner -I../../../windows/winsparkle/include \
  updater_harness.cpp engine_stub.cpp ../../../windows/runner/update_appcast.cpp \
  ../../../windows/runner/update_client.cpp ../../../windows/runner/utils.cpp \
  -o "$OUT/updater-harness.exe" \
  -L../../../windows/winsparkle/bin-x64 -lWinSparkle -lxmllite -lwinhttp -lole32 -luuid -ladvapi32
cp ../../../windows/winsparkle/bin-x64/WinSparkle.dll "$OUT/WinSparkle.dll"
# Без отладочной информации (13 МБ → 1 МБ) — быстрее перекачать на ноутбук.
# updater-target.exe подписывают после этого — подпись снимет любой байт.
x86_64-w64-mingw32-strip "$OUT/toast-harness.exe" "$OUT/media-harness.exe" "$OUT/video-harness.exe" \
  "$OUT/updater-harness.exe" "$OUT/updater-target.exe"
ls -l "$OUT/toast-harness.exe" "$OUT/media-harness.exe" "$OUT/video-harness.exe" \
  "$OUT/updater-harness.exe" "$OUT/updater-target.exe" "$OUT/WinSparkle.dll"
