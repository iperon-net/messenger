#!/usr/bin/env bash
# Версия и номер Windows-сборки в CI (.github/workflows/windows.yaml): из
# вводных ручного запуска, а без них — как у релизов, из последнего тега:
# 0.0.729 → 72901 (N×100+попытка, scripts/build_number.sh). С номером
# github.run_number dev-сборка видела бы каждый поставленный релиз как
# обновление: WinSparkle сравнивает sparkle:version appcast с номером сборки
# приложения, а следующий тег делает номер строго больше.
#
#   scripts/windows_build_version.sh [<build-name>] [<build-number>] [attempt]
# → «<версия> <номер>»
set -euo pipefail

BUILD_NAME="${1:-}"
BUILD_NUMBER="${2:-}"
ATTEMPT="${3:-${GITHUB_RUN_ATTEMPT:-1}}"

if [ -z "$BUILD_NAME" ]; then
  # Последний тег по версии, не git describe: у checkout глубиной 1 истории
  # между HEAD и тегом может не быть (теги приезжают с fetch-tags). Без
  # конвейера: git tag | head при сотнях тегов мог получить SIGPIPE, а с
  # pipefail это сбой скрипта.
  BUILD_NAME="$(git for-each-ref --count=1 --sort=-v:refname --format='%(refname:short)' 'refs/tags/v*')"
  BUILD_NAME="${BUILD_NAME#v}"
  if [ -z "$BUILD_NAME" ]; then
    echo "windows_build_version.sh: no v* tags in the checkout (fetch-tags: true)" >&2
    exit 1
  fi
fi
if [ -z "$BUILD_NUMBER" ]; then
  BUILD_NUMBER="$(scripts/build_number.sh "$BUILD_NAME" "$ATTEMPT")"
fi
echo "$BUILD_NAME $BUILD_NUMBER"
