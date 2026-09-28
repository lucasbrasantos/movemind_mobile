#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/_ios_common.sh"

require_command flutter
require_command dart
set_app_context
require_file "$APP_PATH/flutter_launcher_icons.yaml"
require_file "$APP_PATH/flutter_native_splash.yaml"
api_for_app
read_version

echo
echo 'Resumo'
echo "  Aplicativo: $PROJECT_LABEL"
echo "  Nome: $DISPLAY_NAME"
echo '  Plataforma: Android/iOS'
echo '  Acao: Gerar icones e splash nativos'
echo "  Versao: $VERSION_VALUE"
echo
echo 'Este script altera os assets nativos do projeto Android e iOS.'
echo 'Execute-o somente depois de finalizar e revisar assets/app_icon e assets/app_splash.'

if ! confirm 'Gerar os assets agora?'; then
  echo 'Operacao cancelada pelo usuario.'
  exit 0
fi

cd "$APP_PATH"
flutter pub get
bash "$SCRIPT_DIR/generate_notification_icons.sh" "$APP_PATH"
dart run flutter_launcher_icons -f flutter_launcher_icons.yaml
dart run flutter_native_splash:create --path flutter_native_splash.yaml

echo
echo 'Geracao de icones e splash concluida.'
