#!/bin/sh
# Подготовка и раздача харнесса обновления для тестового ноутбука (план 39,
# шаг 17). Файлы идут на ноутбук по HTTP с этой станции, сервер — до остановки
# (Ctrl-C); после работы сценария ноутбука остановить.
#
#   sh scripts/windows_laptop/updater-serve.sh
#
#   1. собирает харнессы (harness/build.sh) в /tmp/iperon-updater-serve;
#   2. подписывает updater-target.exe ключом станции
#      (scripts/windows_sign_update.sh) и пишет appcast-test.xml (верная
#      подпись) и appcast-bad.xml (испорченная — WinSparkle не должна
#      ставить такой файл);
#   3. раздаёт каталог на <адрес станции>:8766 — сценарий ноутбука
#      scripts/windows_laptop/check-updater.ps1 принимает этот адрес.
set -eu
cd "$(dirname "$0")/../.."

OUT=${OUT:-/tmp/iperon-updater-serve}
HOST_IP=${HOST_IP:-$(ipconfig getifaddr en0)}
PORT=${PORT:-8766}

# Каталог очищается целиком: только свой под /tmp — пустой или чужой путь
# (OUT=/ или OUT=~) удалил бы не то.
case "$OUT" in
  /tmp/iperon-*) ;;
  *) echo "updater-serve.sh: OUT must be under /tmp/iperon-*, got '$OUT'" >&2; exit 2 ;;
esac
[ -d "$OUT" ] && [ -L "$OUT" ] && { echo "updater-serve.sh: $OUT is a symlink: refusing" >&2; exit 2; }
rm -rf "$OUT"
sh scripts/windows_laptop/harness/build.sh "$OUT" >/dev/null
# Подпись — уже после strip (build.sh).
SIGNATURE="$(scripts/windows_sign_update.sh "$OUT/updater-target.exe")"
python3 - "$OUT" "$HOST_IP" "$PORT" "$SIGNATURE" <<'EOF'
import sys

out, host, port, signature = sys.argv[1:5]
item = '''    <item>
      <title>0.0.2</title>
      <pubDate>Fri, 02 Jan 2027 05:00:00 +0000</pubDate>
      <sparkle:version>200</sparkle:version>
      <sparkle:shortVersionString>0.0.2</sparkle:shortVersionString>
      <enclosure url="http://{host}:{port}/updater-target.exe" length="{length}" type="application/octet-stream" sparkle:os="windows-x64" sparkle:edSignature="{signature}"/>
    </item>
'''.format(host=host, port=port,
            length=len(open(f'{out}/updater-target.exe', 'rb').read()),
            signature=signature)
header = '''<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Iperon (harness)</title>
'''
# Последний знак подписи заменён — файл с такой подписью ставиться не должен.
bad = signature[:-4] + ('AAAA' if not signature.endswith('AAAA') else 'BBBB')
assert bad != signature
bad_item = item.replace(signature, bad)
assert bad_item != item
for name, body in (('appcast-test.xml', item), ('appcast-bad.xml', bad_item)):
    open(f'{out}/{name}', 'w', encoding='utf-8').write(header + body + '  </channel>\n</rss>\n')
EOF
echo "serving $OUT on http://$HOST_IP:$PORT (Ctrl-C to stop)"
exec python3 -m http.server "$PORT" --bind "$HOST_IP" --directory "$OUT"
