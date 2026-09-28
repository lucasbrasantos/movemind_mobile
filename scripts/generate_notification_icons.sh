#!/usr/bin/env bash

set -euo pipefail

APP_PATH="${1:?Informe o caminho do projeto Flutter como argumento.}"
SOURCE_PATH="$APP_PATH/assets/app_icon/app_icon_monochrome.png"
RESOURCE_ROOT="$APP_PATH/android/app/src/main/res"

if [[ ! -f "$SOURCE_PATH" ]]; then
  echo "Icone monocromatico nao encontrado: $SOURCE_PATH" >&2
  exit 1
fi

if ! command -v sips >/dev/null 2>&1; then
  echo 'O comando sips nao foi encontrado. Ele faz parte do macOS.' >&2
  exit 1
fi

TARGET_DIRECTORIES=(drawable-mdpi drawable-hdpi drawable-xhdpi drawable-xxhdpi drawable-xxxhdpi)
TARGET_SIZES=(24 36 48 72 96)

for index in "${!TARGET_DIRECTORIES[@]}"; do
  directory="${TARGET_DIRECTORIES[$index]}"
  size="${TARGET_SIZES[$index]}"
  output_path="$RESOURCE_ROOT/$directory/ic_notification.png"

  mkdir -p "$RESOURCE_ROOT/$directory"
  sips -z "$size" "$size" "$SOURCE_PATH" --out "$output_path" >/dev/null
  echo "  $directory: ${size}x${size} -> $output_path"
done
