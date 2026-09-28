#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

fail() {
  echo "Erro: $*" >&2
  exit 1
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || fail "Comando nao encontrado: $1"
}

require_file() {
  [[ -f "$1" ]] || fail "Arquivo nao encontrado: $1"
}

confirm() {
  local answer
  read -r -p "$1 [S/N] " answer
  [[ "$answer" =~ ^([sS]|[sS][iI][mM])$ ]]
}

get_env_value() {
  local name="$1"
  local env_path="$REPO_ROOT/.env"
  require_file "$env_path"
  awk -F= -v key="$name" \
    '$1 ~ "^[[:space:]]*" key "[[:space:]]*$" { print substr($0, index($0, "=") + 1); exit }' \
    "$env_path" |
    sed -E 's/[[:space:]]+#.*$//; s/^[[:space:]]+//; s/[[:space:]]+$//'
}

set_app_context() {
  APP_PATH="$REPO_ROOT"
  APP_FOLDER_NAME='movemind'
  PROJECT_LABEL='Movemind'
  TARGET='lib/main.dart'
  DISPLAY_NAME="$(get_env_value APP_NAME)"
  [[ -n "$DISPLAY_NAME" ]] || DISPLAY_NAME='Movemind'
}

read_version() {
  local line
  line="$(sed -nE 's/^version:[[:space:]]*([^[:space:]]+).*/\1/p' "$APP_PATH/pubspec.yaml" | head -n 1)"
  [[ "$line" =~ ^([0-9]+\.[0-9]+\.[0-9]+)(\+([0-9]+))?$ ]] || fail "Versao invalida no pubspec.yaml: $line"
  VERSION_MAIN="${BASH_REMATCH[1]}"
  VERSION_BUILD="${BASH_REMATCH[3]:-0}"
  VERSION_VALUE="$VERSION_MAIN+$VERSION_BUILD"
}

write_version() {
  local version="$1"
  local temp_path
  temp_path="$(mktemp)"
  sed -E "s/^version:[[:space:]]*.*/version: $version/" "$APP_PATH/pubspec.yaml" > "$temp_path"
  mv "$temp_path" "$APP_PATH/pubspec.yaml"
}

select_version() {
  read_version
  echo
  echo "Versao atual no pubspec.yaml: $VERSION_VALUE"
  echo '[1] Manter a versao atual'
  echo '[2] Incrementar major'
  echo '[3] Incrementar minor'
  echo '[4] Incrementar patch'
  echo '[5] Incrementar build'
  echo '[6] Informar versao manualmente'

  local choice
  local major minor patch manual
  read -r -p 'Escolha: ' choice
  IFS=. read -r major minor patch <<< "$VERSION_MAIN"

  case "$choice" in
    1) SELECTED_VERSION="$VERSION_VALUE" ;;
    2) SELECTED_VERSION="$((major + 1)).0.0+$((VERSION_BUILD + 1))" ;;
    3) SELECTED_VERSION="$major.$((minor + 1)).0+$((VERSION_BUILD + 1))" ;;
    4) SELECTED_VERSION="$major.$minor.$((patch + 1))+$((VERSION_BUILD + 1))" ;;
    5) SELECTED_VERSION="$VERSION_MAIN+$((VERSION_BUILD + 1))" ;;
    6)
      read -r -p 'Informe a versao (ex.: 1.2.3+45): ' manual
      [[ "$manual" =~ ^[0-9]+\.[0-9]+\.[0-9]+(\+[0-9]+)?$ ]] || fail 'Versao manual invalida.'
      [[ "$manual" == *+* ]] || manual="$manual+$VERSION_BUILD"
      SELECTED_VERSION="$manual"
      ;;
    *) fail 'Opcao de versao invalida.' ;;
  esac
}

save_selected_version() {
  read_version
  if [[ "$VERSION_VALUE" != "$SELECTED_VERSION" ]]; then
    write_version "$SELECTED_VERSION"
  fi
}

api_for_app() {
  API_BASE_URL="$(get_env_value API_BASE_URL)"
  [[ -n "$API_BASE_URL" ]] || fail 'API_BASE_URL nao foi configurada no .env.'
}

show_summary() {
  local platform="$1"
  local action="$2"
  local signing="${3:-}"
  echo
  echo 'Resumo'
  echo "  Aplicativo: $PROJECT_LABEL"
  echo "  Nome: $DISPLAY_NAME"
  echo "  Plataforma: $platform"
  echo "  Acao: $action"
  [[ -n "$signing" ]] && echo "  Assinatura: $signing"
  echo "  Versao: $SELECTED_VERSION"
  echo "  API: $API_BASE_URL"
}

publish_ipa() {
  local ipa_path="$1"
  local destination_directory="$REPO_ROOT/builds/ios/$APP_FOLDER_NAME"
  local date_stamp
  local destination_path
  local metadata_path

  mkdir -p "$destination_directory"
  date_stamp="$(date +%Y-%m-%d)"
  destination_path="$destination_directory/movemind-$date_stamp-v$SELECTED_VERSION.ipa"

  if [[ -e "$destination_path" ]] && ! confirm "O arquivo ja existe. Substituir $destination_path?"; then
    fail 'Operacao cancelada pelo usuario.'
  fi

  cp "$ipa_path" "$destination_path"
  metadata_path="$destination_path.metadata.json"
  cat > "$metadata_path" <<EOF
{
  "app": "$APP_FOLDER_NAME",
  "displayName": "$DISPLAY_NAME",
  "platform": "ios",
  "format": "ipa",
  "version": "$SELECTED_VERSION",
  "date": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "apiBaseUrl": "$API_BASE_URL",
  "gitCommit": "$(git -C "$REPO_ROOT" rev-parse --short HEAD 2>/dev/null || echo desconhecido)"
}
EOF

  echo
  echo 'Artefato salvo em:'
  echo "$destination_path"
  echo 'Metadados salvos em:'
  echo "$metadata_path"

  if confirm 'Abrir o Transporter agora?'; then
    open -a Transporter
  fi
}
