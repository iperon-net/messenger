#!/usr/bin/env bash
# Сборка и выпуск Windows-клиента (docs/plans/39-windows-client.md, шаг 18):
# flutter build → VC++ runtime → проверка PE (версия, x64) → подпись кода exe и
# DLL → смоук → установщик Inno Setup → подпись установщика → тихая установка,
# смоук, удаление → EdDSA-подпись WinSparkle → appcast → GitHub Release (раздаёт
# nginx на download.iperon.net). Git Bash на раннере Windows; шаги, которым нужен
# PowerShell, — pwsh-скрипты рядом.
#
#   scripts/windows_release.sh <build-name> <build-number>
#
# Шаги включаются своими переменными, без них — пропускаются:
#   AUTHENTICODE_PFX_FILE (+ AUTHENTICODE_PASSWORD) — подпись кода (signtool);
#                           без неё установщик не подписан, SmartScreen покажет
#                           «Windows защитила ваш компьютер».
#   WINSPARKLE_ED_KEY_FILE — приватный EdDSA-ключ WinSparkle (CI);
#                           scripts/windows_sign_update.sh знает и другие источники.
#                           Без ключа appcast не собрать: публикуемая сборка падает
#                           (клиенты не увидели бы версию), непубликуемая идёт дальше.
#   GITHUB_RELEASE_REPO + GH_TOKEN — публикация (релиз v<версия>, тег уже есть).
#
# Windows-файлы уходят в общий с macOS и Android релиз на каждый тег. Установщик
# Iperon-<версия>.exe — тот, на который ведёт appcast (nginx кэширует его 30 дней),
# Iperon.exe — та же версия под постоянным именем (ссылка «Скачать»). Этот скрипт
# никогда не создаёт релиз с --latest и не переключает latest: его ставит
# scripts/macos_release.sh, когда его appcast уже лежит и в релизе есть Iperon.exe.
# Здесь — грузим установщики, appcast-windows.xml последним: клиенты увидят
# версию, только когда установщик уже лежит.
#
# Результат — build/windows/release/: Iperon-<версия>.exe, Iperon.exe и
# appcast-windows.xml.
set -euo pipefail

BUILD_NAME="${1:?usage: $0 <build-name> <build-number>}"
# Только X.Y.Z: иначе (вход без build_name → «main») получили бы релиз «vmain».
if [[ ! "$BUILD_NAME" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "==> версия «$BUILD_NAME» не X.Y.Z — передай build_name (или запусти по тегу vX.Y.Z)" >&2
  exit 1
fi
# Номер сборки = sparkle:version: WinSparkle сравнивает его с номером сборки
# приложения, он обязан расти. Общий для всех платформ (scripts/build_number.sh):
# на CI его передаёт job Version, локально — из версии с попыткой 1.
BUILD_NUMBER="${2:-$("$(dirname "$0")/build_number.sh" "$BUILD_NAME")}"
if ! [[ "$BUILD_NUMBER" =~ ^[0-9]+$ ]]; then
  echo "==> номер сборки «$BUILD_NUMBER» не число" >&2
  exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_DIR="build/windows/x64/runner/Release"
OUT="build/windows/release"
INSTALLER="$OUT/Iperon-$BUILD_NAME.exe"
DOWNLOAD_HOST="https://download.iperon.net"
# Windows 10 и новее — как MinVersion установщика (windows/installer/Iperon.iss).
MIN_SYSTEM="10.0"
# Числовая версия PE: N % 100 четвёртой частью (windows/runner/CMakeLists.txt) —
# та же в ресурсах установщика.
NUMERIC_VERSION="$BUILD_NAME.$((10#$BUILD_NUMBER % 100))"
PWSH="pwsh -NoProfile -File"

has_key() {
  [ -n "${WINSPARKLE_ED_KEY_FILE:-}" ] || [ -n "${WINSPARKLE_ED_PRIVATE_KEY:-}" ] ||
    [ -f "$HOME/.iperon-secrets/WINSPARKLE_ED_PRIVATE_KEY" ]
}

# Публикация без ключа невозможна — падаем до сборки, а не после неё.
if [ -n "${GITHUB_RELEASE_REPO:-}" ] && ! has_key; then
  echo "::error::WINSPARKLE_ED_PRIVATE_KEY is not set — pass winsparkle_ed_private_key from the caller workflow; without it the appcast cannot be signed and the release is not published" >&2
  exit 1
fi

rm -rf "$OUT"
mkdir -p "$OUT"

echo "==> flutter build windows $BUILD_NAME ($BUILD_NUMBER)"
start=$(date +%s)
flutter build windows --release --build-name="$BUILD_NAME" --build-number="$BUILD_NUMBER"
echo "    $(( $(date +%s) - start )) s"

echo "==> VC++ runtime"
$PWSH scripts/windows_copy_crt.ps1

echo "==> проверка PE"
$PWSH scripts/windows_check_pe.ps1 -Dir "$APP_DIR" -Version "$BUILD_NAME+$BUILD_NUMBER" -NumericVersion "$NUMERIC_VERSION"

if [ -n "${AUTHENTICODE_PFX_FILE:-}" ]; then
  echo "==> Authenticode: exe и DLL"
  $PWSH scripts/windows_authenticode.ps1 -PfxFile "$AUTHENTICODE_PFX_FILE" -Password "${AUTHENTICODE_PASSWORD:-}" -Path "$APP_DIR"
else
  echo "==> подпись кода пропущена (нет AUTHENTICODE_PFX_FILE): установщик не подписан"
fi

echo "==> смоук (распакованная сборка)"
$PWSH scripts/windows_smoke.ps1 -Exe "$APP_DIR/Iperon.exe"

echo "==> установщик"
# В дереве сборки установщик зовётся IperonSetup.exe — не как exe приложения;
# под именами релиза кладётся в build/windows/release.
$PWSH scripts/windows_installer.ps1 -AppVersion "$BUILD_NAME+$BUILD_NUMBER" -AppVersionNumber "$NUMERIC_VERSION"
cp build/windows/installer/IperonSetup.exe "$INSTALLER"
if [ -n "${AUTHENTICODE_PFX_FILE:-}" ]; then
  echo "==> Authenticode: установщик"
  $PWSH scripts/windows_authenticode.ps1 -PfxFile "$AUTHENTICODE_PFX_FILE" -Password "${AUTHENTICODE_PASSWORD:-}" -Path "$INSTALLER"
fi

echo "==> тихая установка, смоук установленной копии, удаление"
$PWSH scripts/windows_install_smoke.ps1 -Installer "$INSTALLER" -Version "$BUILD_NAME+$BUILD_NUMBER"

if ! has_key; then
  echo "==> готово (без appcast, нет ключа WinSparkle): $OUT"
  exit 0
fi

echo "==> WinSparkle: подпись и appcast"
SIGNATURE="$(scripts/windows_sign_update.sh "$INSTALLER")"
if [ "${#SIGNATURE}" -ne 88 ]; then
  echo "==> подпись WinSparkle получилась длиной ${#SIGNATURE}, а не 88" >&2
  exit 1
fi
LENGTH="$(stat -c %s "$INSTALLER")"
INSTALLER_URL="$DOWNLOAD_HOST/windows/$(basename "$INSTALLER")"
PUB_DATE="$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S +0000')"

# Одна запись — последняя версия: WinSparkle ставит её поверх любой старой.
# minimumSystemVersion — версия Windows (10.0); os — как проверяет раннер
# (update_appcast.cpp: windows-x64, windows или без атрибута).
cat >"$OUT/appcast-windows.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Iperon</title>
    <item>
      <title>$BUILD_NAME</title>
      <pubDate>$PUB_DATE</pubDate>
      <sparkle:version>$BUILD_NUMBER</sparkle:version>
      <sparkle:shortVersionString>$BUILD_NAME</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$MIN_SYSTEM</sparkle:minimumSystemVersion>
      <enclosure url="$INSTALLER_URL" length="$LENGTH" type="application/octet-stream" sparkle:os="windows-x64" sparkle:edSignature="$SIGNATURE"/>
    </item>
  </channel>
</rss>
EOF
cp "$INSTALLER" "$OUT/Iperon.exe"

if [ -z "${GITHUB_RELEASE_REPO:-}" ]; then
  echo "==> готово (без публикации, нет GITHUB_RELEASE_REPO): $OUT"
  exit 0
fi

# Публикация — GitHub Release v<версия> в GITHUB_RELEASE_REPO (gh, токен в
# GH_TOKEN). Наружу файлы раздаёт nginx download.iperon.net, забирая их из
# релизов и кэшируя (сервер, docs/nginx/download.iperon.net.conf):
# `/windows/appcast.xml` и `/windows/Iperon.exe` — из последнего релиза (latest),
# `/windows/Iperon-<версия>.exe` — из релиза версии.
TAG="v$BUILD_NAME"
echo "==> GitHub Release $GITHUB_RELEASE_REPO $TAG"
# Тег должен уже существовать: иначе --verify-tag ниже умрёт с непонятной
# ошибкой после загрузки (или упадёт upload в несуществующий релиз).
if ! gh api "repos/$GITHUB_RELEASE_REPO/git/ref/tags/$TAG" >/dev/null 2>&1; then
  echo "==> тега $TAG нет в $GITHUB_RELEASE_REPO — сначала запушь тег (git push origin $TAG)" >&2
  exit 1
fi

# release_assets: имена активов релиза, по одному в строке. Код 1 — релиза нет;
# иная ошибка (сеть, токен) — стоп: «релиза нет» при сбое сети выглядело бы
# как первый запуск и заменяло бы уже опубликованные файлы.
release_assets() {
  local errors out
  errors="$(mktemp)"
  if ! out="$(gh api "repos/$GITHUB_RELEASE_REPO/releases/tags/$TAG" --jq '.assets[].name' 2>"$errors")"; then
    if grep -q '404' "$errors"; then
      rm -f "$errors"
      return 1
    fi
    cat "$errors" >&2
    rm -f "$errors"
    exit 1
  fi
  rm -f "$errors"
  printf '%s\n' "$out"
}

# Релиз версии общий для платформ: кто первый, тот создаёт — pre-release, latest
# не трогаем (его переключает macOS-скрипт, когда оба appcast уже лежат).
# Остальные дописывают файлы. Тег должен уже быть (--verify-tag).
VERSIONED="Iperon-$BUILD_NAME.exe"
versioned_uploaded=0
if ! assets="$(release_assets)"; then
  if gh release create "$TAG" --repo "$GITHUB_RELEASE_REPO" --verify-tag --prerelease --latest=false \
    --title "Iperon $BUILD_NAME" --notes "Iperon $BUILD_NAME" "$INSTALLER" "$OUT/Iperon.exe"; then
    versioned_uploaded=1
  elif assets="$(release_assets)"; then
    # Не создался — успела параллельная платформа: дальше как с существующим.
    :
  else
    echo "==> релиз $TAG в $GITHUB_RELEASE_REPO не создаётся" >&2
    exit 1
  fi
fi
if [ "$versioned_uploaded" = 0 ]; then
  if grep -qx "$VERSIONED" <<<"$assets"; then
    # Версионный установщик неизменяем: nginx кэширует его на 30 дней, а appcast
    # подписывает байты — по этому адресу всегда лежит один и тот же файл.
    # Повтор job по тому же тегу с тем же файлом — оставляем опубликованный;
    # другой файл (номер сборки несёт попытку: N×100+попытка) — исправленная
    # сборка, ей нужен новый тег. Недописанный релиз чинят удалением активов.
    published="$(mktemp -d)"
    gh release download "$TAG" --repo "$GITHUB_RELEASE_REPO" --pattern "$VERSIONED" --dir "$published"
    if [ "$(sha256sum <"$published/$VERSIONED")" = "$(sha256sum <"$INSTALLER")" ]; then
      echo "==> $VERSIONED уже в релизе $TAG тем же файлом — не трогаем"
    else
      echo "::error::$VERSIONED is already published in release $TAG with other bytes. A versioned installer is immutable (nginx caches it for 30 days, the appcast signs its bytes): a fixed build for users is a new tag; a half-published release is repaired by deleting its Windows assets (gh release delete-asset $TAG <name> -R $GITHUB_RELEASE_REPO) and re-running the job"
      exit 1
    fi
    rm -rf "$published"
  else
    gh release upload "$TAG" --repo "$GITHUB_RELEASE_REPO" "$INSTALLER"
  fi
  # Постоянное имя — указатель на «текущую» сборку версии (кэш nginx 5 минут).
  gh release upload "$TAG" --repo "$GITHUB_RELEASE_REPO" --clobber "$OUT/Iperon.exe"
fi
# appcast — последним: клиенты увидят версию, только когда установщик уже лежит.
gh release upload "$TAG" --repo "$GITHUB_RELEASE_REPO" --clobber "$OUT/appcast-windows.xml"

echo "==> готово: $INSTALLER_URL"
