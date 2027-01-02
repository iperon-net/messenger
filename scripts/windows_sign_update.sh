#!/usr/bin/env bash
# Подпись установщика Windows для WinSparkle (docs/plans/39-windows-client.md,
# шаг 17): EdDSA (ed25519) подпись файла — значение атрибута
# sparkle:edSignature записи appcast. Его сверяет WinSparkle с открытым ключом
# сборки (windows/runner/app_updater.cpp); файл с чужой подписью не ставится.
# Формат тот же, что у Sparkle (sign_update) и winsparkle-tool sign.
#
# Приватный ключ — 32-байтовый seed в base64: в CI — файл WINSPARKLE_ED_KEY_FILE
# (workflow пишет туда секрет WINSPARKLE_ED_PRIVATE_KEY), на станции —
# ~/.iperon-secrets/WINSPARKLE_ED_PRIVATE_KEY (или та же переменная окружения).
# Работает и в Git Bash на раннере Windows: только openssl и базовые утилиты.
#
#   scripts/windows_sign_update.sh <файл>
# → base64 (88 знаков); неправильный ключ — ошибка, а не подпись
set -euo pipefail

FILE="${1:?usage: $0 <file>}"
# Открытый ключ сборки: с ним сверяется выведенный из seed. Пустой или чужой
# секрет падает здесь, а не обновлением, которое не поставится у клиентов.
PUBLIC_KEY="K0fHQs86p4PRf6TTG1NRzM+kFMozrGy68ghRQpDXC1g="

if [ -n "${WINSPARKLE_ED_KEY_FILE:-}" ]; then
  SEED_B64="$(tr -d '[:space:]' < "$WINSPARKLE_ED_KEY_FILE")"
elif [ -n "${WINSPARKLE_ED_PRIVATE_KEY:-}" ]; then
  SEED_B64="$WINSPARKLE_ED_PRIVATE_KEY"
elif [ -f "$HOME/.iperon-secrets/WINSPARKLE_ED_PRIVATE_KEY" ]; then
  SEED_B64="$(tr -d '\r\n' < "$HOME/.iperon-secrets/WINSPARKLE_ED_PRIVATE_KEY")"
else
  echo "windows_sign_update.sh: WINSPARKLE_ED_KEY_FILE / WINSPARKLE_ED_PRIVATE_KEY are not set and ~/.iperon-secrets has no key" >&2
  exit 1
fi
SEED_B64="$(printf '%s' "$SEED_B64" | tr -d '[:space:]')"
# 32 байта в base64 — 43 знака алфавита и «=»; что-то другое — не seed.
if ! [[ "$SEED_B64" =~ ^[A-Za-z0-9+/]{43}=$ ]]; then
  echo "windows_sign_update.sh: the private key is not a 32-byte seed in base64" >&2
  exit 1
fi
SEED_HEX="$(printf '%s' "$SEED_B64" | base64 -d | od -An -v -tx1 | tr -d ' \n')"

# PKCS#8 Ed25519: версия 0, алгоритм 1.3.101.112, ключ — seed. DER собираем
# escape-последовательностью printf — на раннере Windows нет python3.
hex="302e020100300506032b657004220420$SEED_HEX"
der=""
for ((i = 0; i < ${#hex}; i += 2)); do der+="\x${hex:i:2}"; done
KEY_PEM="$(printf "$der" | openssl pkey -inform DER -outform PEM)"

# Открытый ключ — последние 32 байта SubjectPublicKeyInfo.
DERIVED="$(printf '%s' "$KEY_PEM" | openssl pkey -pubout -outform DER 2>/dev/null | tail -c 32 | openssl base64 -A)"
if [ "$DERIVED" != "$PUBLIC_KEY" ]; then
  echo "windows_sign_update.sh: the private key does not match the public key of the build (derived $DERIVED)" >&2
  exit 1
fi

# Ключ — временным файлом: /dev/stdin mingw-openssl не открывает.
KEY_FILE="$(mktemp)"
trap 'rm -f "$KEY_FILE"' EXIT
printf '%s' "$KEY_PEM" > "$KEY_FILE"
openssl pkeyutl -sign -inkey "$KEY_FILE" -rawin -in "$FILE" | openssl base64 -A
echo
