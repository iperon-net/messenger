#!/usr/bin/env bash
# Сборка и выпуск macOS-клиента (docs/plans/archive/desktop-client.md §10):
# flutter build → подпись Developer ID (hardened runtime) → нотаризация + staple
# приложения → DMG → подпись, нотаризация + staple DMG → EdDSA-подпись Sparkle →
# appcast → GitHub Release (раздаёт nginx на download.iperon.net).
#
#   scripts/macos_release.sh <build-name> [build-number]
#
# Каждый шаг включается своими переменными, без них — пропускается (локально
# можно собрать неподписанный DMG только для своего Mac):
#   MACOS_SIGN_IDENTITY   — «Developer ID Application: … (BPXUY5LQZC)»; без неё
#                           дальше подписи ничего не идёт (нотаризовать нечего).
#   нотаризация           — NOTARY_PROFILE (локально: `xcrun notarytool
#                           store-credentials`) или ASC_KEY_ID + ASC_ISSUER_ID +
#                           ASC_KEY_PATH (.p8, CI).
#   SPARKLE_ED_KEY_FILE   — приватный EdDSA-ключ Sparkle (CI); локально без неё
#                           sign_update берёт ключ из связки ключей. Подпись и
#                           appcast — только для нотаризованной сборки.
#   GITHUB_RELEASE_REPO + GH_TOKEN — публикация (релиз v<версия>, тег уже есть).
#
# Выпуск для всех — только версия X.Y.0 (тег v0.1.0, v1.2.0): её релиз
# становится последним (latest) — Iperon.dmg на сайте и appcast, установленные
# копии обновятся. Остальные (v0.0.541 — обычные сборки вместе с TestFlight) —
# pre-release: только Iperon-<версия>.dmg для тестеров по прямой ссылке.
# RELEASE=1/0 — переопределить.
#
# Результат — build/macos/release/: Iperon-<версия>.dmg, Iperon.dmg и appcast-macos.xml.
set -euo pipefail

BUILD_NAME="${1:?usage: $0 <build-name> [build-number]}"
# Только X.Y.Z: иначе (диспатч без build_name → «main») получили бы релиз «vmain».
if [[ ! "$BUILD_NAME" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "==> версия «$BUILD_NAME» не X.Y.Z — передай build_name (или запусти по тегу vX.Y.Z)" >&2
  exit 1
fi
# Номер сборки = CFBundleVersion = sparkle:version: Sparkle сравнивает его, он
# обязан расти. Общий для всех платформ (scripts/build_number.sh): на CI его
# передаёт job Version, локально — из версии с попыткой 1.
BUILD_NUMBER="${2:-$("$(dirname "$0")/build_number.sh" "$BUILD_NAME")}"

if [ -z "${RELEASE:-}" ]; then
  if [[ "$BUILD_NAME" =~ ^[0-9]+\.[0-9]+\.0$ ]]; then RELEASE=1; else RELEASE=0; fi
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP="build/macos/Build/Products/Release/Iperon.app"
OUT="build/macos/release"
DMG="$OUT/Iperon-$BUILD_NAME.dmg"
ENTITLEMENTS="macos/Runner/Release.entitlements"
# Sparkle пришёл в приложение через SPM (см. Package.resolved в
# macos/Runner.xcodeproj), а его CLI-утилиты в SPM-пакет не входят — sign_update
# берём из релизного архива. Пин версии: держать равным версии из Package.resolved.
SPARKLE_VERSION="2.10.1"
SPARKLE_DIR="build/sparkle/$SPARKLE_VERSION"
DOWNLOAD_HOST="https://download.iperon.net"
MIN_SYSTEM="14.0"

rm -rf "$OUT"
mkdir -p "$OUT"

echo "==> flutter build macos $BUILD_NAME ($BUILD_NUMBER)"
# Release на macOS — universal (arm64 + x86_64).
flutter build macos --release --build-name="$BUILD_NAME" --build-number="$BUILD_NUMBER"
ARCHS="$(lipo -archs "$APP/Contents/MacOS/Iperon")"
echo "    $ARCHS"
if [[ "$ARCHS" != *arm64* || "$ARCHS" != *x86_64* ]]; then
  echo "==> нужна universal-сборка (arm64 + x86_64), получилось: $ARCHS" >&2
  exit 1
fi

# Повтор codesign: сервер меток времени Apple (`--timestamp`) иногда
# отвечает «The timestamp service is not available» — через полминуты проходит.
codesign_retry() {
  local attempt
  for attempt in 1 2 3 4 5; do
    codesign "$@" && return 0
    [ "$attempt" = 5 ] && return 1
    echo "    codesign: попытка $attempt не удалась, повтор через 30 с"
    sleep 30
  done
}

sign() {
  codesign_retry --force --timestamp --options runtime --sign "$MACOS_SIGN_IDENTITY" "$@"
}

# notarize <файл .zip/.dmg>: отправить и дождаться ответа Apple; не Accepted —
# печатаем журнал и падаем.
notarize() {
  local auth
  if [ -n "${NOTARY_PROFILE:-}" ]; then
    auth=(--keychain-profile "$NOTARY_PROFILE")
  else
    auth=(--key "${ASC_KEY_PATH:?}" --key-id "${ASC_KEY_ID:?}" --issuer "${ASC_ISSUER_ID:?}")
  fi
  echo "==> notarytool submit $1"
  local result id status
  result="$(xcrun notarytool submit "$1" "${auth[@]}" --wait --output-format plist)"
  id="$(plutil -extract id raw - <<<"$result")"
  status="$(plutil -extract status raw - <<<"$result")"
  echo "    $id: $status"
  if [ "$status" != "Accepted" ]; then
    xcrun notarytool log "$id" "${auth[@]}" || true
    exit 1
  fi
}

can_notarize() {
  [ -n "${NOTARY_PROFILE:-}" ] || { [ -n "${ASC_KEY_ID:-}" ] && [ -n "${ASC_ISSUER_ID:-}" ] && [ -n "${ASC_KEY_PATH:-}" ]; }
}

NOTARIZED=0
if [ -n "${MACOS_SIGN_IDENTITY:-}" ]; then
  echo "==> codesign ($MACOS_SIGN_IDENTITY)"
  # Изнутри наружу. Sparkle — по его инструкции (XPC-сервисы, Autoupdate,
  # Updater.app), у Downloader.xpc сохраняем его entitlements.
  SPARKLE="$APP/Contents/Frameworks/Sparkle.framework"
  sign "$SPARKLE/Versions/B/XPCServices/Installer.xpc"
  sign --preserve-metadata=entitlements "$SPARKLE/Versions/B/XPCServices/Downloader.xpc"
  sign "$SPARKLE/Versions/B/Autoupdate"
  sign "$SPARKLE/Versions/B/Updater.app"
  sign "$SPARKLE"
  for f in "$APP"/Contents/Frameworks/*; do
    [ "$f" = "$SPARKLE" ] && continue
    sign "$f"
  done
  sign --entitlements "$ENTITLEMENTS" "$APP"
  codesign --verify --deep --strict --verbose=2 "$APP"

  if can_notarize; then
    # Приложение отдельно: staple на .app — Gatekeeper не ходит в сеть и после
    # копирования из DMG / обновления Sparkle.
    ditto -c -k --keepParent "$APP" "$OUT/Iperon.zip"
    notarize "$OUT/Iperon.zip"
    rm "$OUT/Iperon.zip"
    xcrun stapler staple "$APP"
    NOTARIZED=1
  else
    echo "==> нотаризация пропущена (нет NOTARY_PROFILE / ASC_*)"
  fi
else
  echo "==> подпись пропущена (нет MACOS_SIGN_IDENTITY): DMG откроется только на этом Mac"
fi

echo "==> DMG"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
ditto "$APP" "$STAGE/Iperon.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Iperon" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG"

if [ -n "${MACOS_SIGN_IDENTITY:-}" ]; then
  codesign_retry --force --timestamp --sign "$MACOS_SIGN_IDENTITY" "$DMG"
  if [ "$NOTARIZED" = 1 ]; then
    notarize "$DMG"
    xcrun stapler staple "$DMG"
    spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
  fi
fi

if [ "$NOTARIZED" != 1 ]; then
  echo "==> готово (без appcast): $DMG"
  exit 0
fi

KEY_ARGS=()
if [ -n "${SPARKLE_ED_KEY_FILE:-}" ]; then
  KEY_ARGS=(--ed-key-file "$SPARKLE_ED_KEY_FILE")
elif [ "${CI:-}" = "true" ]; then
  # В CI связки с ключом нет — без секрета appcast не собрать.
  echo "==> готово (без appcast, нет SPARKLE_ED_KEY_FILE): $DMG"
  exit 0
fi
echo "==> Sparkle: подпись и appcast"
if [ ! -x "$SPARKLE_DIR/bin/sign_update" ]; then
  mkdir -p "$SPARKLE_DIR"
  archive="$SPARKLE_DIR/Sparkle.tar.xz"
  curl -fL --retry 3 -o "$archive" \
    "https://github.com/sparkle-project/Sparkle/releases/download/$SPARKLE_VERSION/Sparkle-$SPARKLE_VERSION.tar.xz"
  tar -xJf "$archive" -C "$SPARKLE_DIR"
  rm "$archive"
  [ -x "$SPARKLE_DIR/bin/sign_update" ] || {
    echo "==> sign_update не нашёлся в архиве Sparkle $SPARKLE_VERSION (распаковано в $SPARKLE_DIR):" >&2
    ls "$SPARKLE_DIR" >&2 || true
    exit 1
  }
fi
# ${a[@]+…} — пустой массив под set -u в bash 3.2 (системный на macOS).
SIGNATURE="$("$SPARKLE_DIR/bin/sign_update" ${KEY_ARGS[@]+"${KEY_ARGS[@]}"} -p "$DMG")"
LENGTH="$(stat -f%z "$DMG")"
DMG_URL="$DOWNLOAD_HOST/macos/$(basename "$DMG")"
PUB_DATE="$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S +0000')"

# Только последняя версия: Sparkle ставит её поверх любой старой.
cat >"$OUT/appcast-macos.xml" <<EOF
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
      <enclosure url="$DMG_URL" length="$LENGTH" type="application/octet-stream" sparkle:edSignature="$SIGNATURE"/>
    </item>
  </channel>
</rss>
EOF

if [ -z "${GITHUB_RELEASE_REPO:-}" ]; then
  echo "==> готово (без публикации, нет GITHUB_RELEASE_REPO): $OUT"
  exit 0
fi

# Публикация — GitHub Release v<версия> в GITHUB_RELEASE_REPO (gh, токен в
# GH_TOKEN): DMG и appcast из раннера GitHub в Cloud.ru S3 не доходили —
# крупные передачи замирали на ~16 минутах. Наружу файлы раздаёт nginx
# download.iperon.net, забирая их из релизов и кэшируя (сервер,
# docs/nginx/download.iperon.net.conf): `/macos/appcast.xml` и `/macos/Iperon.dmg` —
# из последнего релиза (latest), `/macos/Iperon-<версия>.dmg` — из релиза версии.
# Не выпуск для всех — pre-release: latest на него не переключается, appcast и
# Iperon.dmg у клиентов прежние, DMG версии доступен тестерам по ссылке.
TAG="v$BUILD_NAME"
cp "$DMG" "$OUT/Iperon.dmg"
echo "==> GitHub Release $GITHUB_RELEASE_REPO $TAG"

# release_has_asset <тег> <файл>: есть ли актив в релизе.
release_has_asset() {
  gh release view "$1" --repo "$GITHUB_RELEASE_REPO" --json assets --jq '.assets[].name' 2>/dev/null |
    grep -qx "$2"
}

# wait_for_release_asset <тег> <файл>: ждать актив в релизе до
# WINDOWS_INSTALLER_WAIT_SECONDS (20 минут); не дождался — предупреждение в лог.
wait_for_release_asset() {
  local deadline=$((SECONDS + ${WINDOWS_INSTALLER_WAIT_SECONDS:-1200}))
  local left
  while ((SECONDS < deadline)); do
    # Опрос раз в 30 секунд; последний — короче, чтобы не выйти за срок.
    left=$((deadline - SECONDS)); ((left > 30)) && left=30
    sleep "$left"
    if release_has_asset "$1" "$2"; then
      echo "    $2 в релизе"
      return 0
    fi
  done
  echo "::warning::$2 is not in release $1 after $(( ${WINDOWS_INSTALLER_WAIT_SECONDS:-1200} / 60 )) min — going on without it"
  return 1
}

# Тег должен уже существовать: иначе --verify-tag ниже умрёт с непонятной
# ошибкой после загрузки (или упадёт upload в несуществующий релиз).
if ! gh api "repos/$GITHUB_RELEASE_REPO/git/ref/tags/$TAG" >/dev/null 2>&1; then
  echo "==> тега $TAG нет в $GITHUB_RELEASE_REPO — сначала запушь тег (git push origin $TAG)" >&2
  exit 1
fi
# Релиз создаётся только pre-release, и для выпуска для всех тоже: latest
# переключается одним местом — в конце, когда appcast уже лежит и (по флагу)
# Windows-установщик догрузился. Созданный сразу latest, он отдаёт
# download.iperon.net/windows/Iperon.exe 404, пока Windows-job не догнал.
FLAGS=(--prerelease --latest=false)
# Релиз версии общий для платформ (Android и Windows — тоже: Android всегда
# pre-release, Windows кладёт установщики и свой appcast последним и latest не
# трогает): кто первый, тот создаёт, остальные дописывают файлы. Тег должен уже
# быть (--verify-tag).
if gh release view "$TAG" --repo "$GITHUB_RELEASE_REPO" >/dev/null 2>&1 ||
  ! gh release create "$TAG" --repo "$GITHUB_RELEASE_REPO" --verify-tag "${FLAGS[@]}" \
    --title "Iperon $BUILD_NAME" --notes "Iperon $BUILD_NAME" "$DMG" "$OUT/Iperon.dmg"; then
  gh release upload "$TAG" --repo "$GITHUB_RELEASE_REPO" --clobber "$DMG" "$OUT/Iperon.dmg"
fi
# appcast — последним: клиенты увидят версию, только когда DMG уже лежит.
gh release upload "$TAG" --repo "$GITHUB_RELEASE_REPO" --clobber "$OUT/appcast-macos.xml"
# Релиз могли создать Android или Windows (оба — pre-release): latest / pre-release
# выставляем здесь, когда appcast уже лежит.
if [ "$RELEASE" = 1 ]; then
  # Выпуск по тегу: Windows-установщик в этот же релиз кладёт параллельный job
  # (_deploy_windows.yaml — собирается дольше). Ждём актив Iperon.exe, прежде чем
  # делать релиз latest: /windows/Iperon.exe nginx раздаёт из latest (кэш 5 минут),
  # иначе ссылка отвечает 404, пока Windows-сборка не догнала. Не дождались за 20
  # минут — переключаем с предупреждением: macOS-обновление не должно ждать.
  # WAIT_FOR_WINDOWS_INSTALLER=1 ставит workflow по тегу; ручной запуск macOS
  # без Windows его не задаёт.
  if [ "${WAIT_FOR_WINDOWS_INSTALLER:-}" = 1 ] && ! release_has_asset "$TAG" "appcast-windows.xml"; then
    echo "==> ждём Windows-установщик (appcast-windows.xml в релизе — установщики Windows кладёт раньше него) $TAG — до 20 минут"
    # Не дождались — всё равно latest: download.iperon.net/windows/Iperon.exe
    # отвечает 404, пока Windows-job не догрузит файлы в релиз.
    wait_for_release_asset "$TAG" "appcast-windows.xml" || true
  fi
  gh release edit "$TAG" --repo "$GITHUB_RELEASE_REPO" --prerelease=false --latest
else
  gh release edit "$TAG" --repo "$GITHUB_RELEASE_REPO" --prerelease --latest=false
fi

echo "==> готово: $DMG_URL"
