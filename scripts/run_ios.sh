#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/_ios_common.sh"

require_command flutter
set_app_context
require_file "$APP_PATH/ios/Runner.xcworkspace/contents.xcworkspacedata"
require_file "$APP_PATH/ios/Runner/GoogleService-Info.plist"

read_version
SELECTED_VERSION="$VERSION_VALUE"
api_for_app
show_summary 'iOS' 'run debug' 'assinatura de desenvolvimento gerenciada pelo Xcode'

echo
echo 'O dispositivo iOS deve estar conectado e confiável no Mac.'
echo 'O bundle id, as capabilities e o GoogleService-Info.plist devem estar configurados no target Runner.'

if ! confirm 'Iniciar o aplicativo?'; then
  echo 'Operacao cancelada pelo usuario.'
  exit 0
fi

cd "$APP_PATH"
flutter pub get
flutter run -t "$TARGET"
