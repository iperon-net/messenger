#!/usr/bin/env bash
# Подпись установщика Windows для WinSparkle (docs/plans/39-windows-client.md,
# шаг 17): EdDSA (ed25519) подпись файла — значение атрибута
# sparkle:edSignature записи appcast. Его сверяет WinSparkle с открытым ключом
# сборки (windows/runner/app_updater.cpp); файл с чужой подписью не ставится.
# Формат тот же, что у Sparkle (sign_update) и winsparkle-tool sign.
#
# Приватный ключ — 32-байтовый seed в base64: в CI секрет
# WINSPARKLE_ED_PRIVATE_KEY, на станции — ~/.iperon-secrets/WINSPARKLE_ED_PRIVATE_KEY.
#
#   scripts/windows_sign_update.sh <файл>
# → base64 (88 знаков); неправильный ключ — ошибка, а не подпись
set -euo pipefail

FILE="${1:?usage: $0 <file>}"
# Открытый ключ сборки: с ним сверяется выведенный из seed. Пустой или чужой
# секрет падает здесь, а не обновлением, которое не поставится у клиентов.
PUBLIC_KEY="K0fHQs86p4PRf6TTG1NRzM+kFMozrGy68ghRQpDXC1g="

if [ -n "${WINSPARKLE_ED_PRIVATE_KEY:-}" ]; then
  SEED_B64="$WINSPARKLE_ED_PRIVATE_KEY"
elif [ -f "$HOME/.iperon-secrets/WINSPARKLE_ED_PRIVATE_KEY" ]; then
  SEED_B64="$(tr -d '\r\n' < "$HOME/.iperon-secrets/WINSPARKLE_ED_PRIVATE_KEY")"
else
  echo "windows_sign_update.sh: WINSPARKLE_ED_PRIVATE_KEY is not set and ~/.iperon-secrets has no key" >&2
  exit 1
fi
SEED_B64="${SEED_B64%%[$'\r\n']*}"

SEED_HEX="$(python3 -I -c 'import base64, sys
seed = base64.b64decode(sys.argv[1], validate=True)
sys.exit("windows_sign_update.sh: the private key is not a 32-byte seed in base64") if len(seed) != 32 else print(seed.hex())' "$SEED_B64")"

# PKCS#8 Ed25519: версия 0, алгоритм 1.3.101.112, ключ — seed.
KEY_PEM="$(python3 -I -c 'import sys; sys.stdout.buffer.write(bytes.fromhex(sys.argv[1]))' "302e020100300506032b657004220420$SEED_HEX" |
  openssl pkey -inform DER -outform PEM)"

# Открытый ключ — последние 32 байта SubjectPublicKeyInfo.
DERIVED="$(printf '%s' "$KEY_PEM" | openssl pkey -pubout -outform DER 2>/dev/null | tail -c 32 | openssl base64 -A)"
if [ "$DERIVED" != "$PUBLIC_KEY" ]; then
  echo "windows_sign_update.sh: the private key does not match the public key of the build (derived $DERIVED)" >&2
  exit 1
fi

printf '%s' "$KEY_PEM" | openssl pkeyutl -sign -inkey /dev/stdin -rawin -in "$FILE" | openssl base64 -A
echo
