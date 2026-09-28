#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/_ios_common.sh"

require_command flutter
set_app_context
require_file "$APP_PATH/ios/Runner.xcworkspace/contents.xcworkspacedata"
require_file "$APP_PATH/ios/Runner/GoogleService-Info.plist"

select_version
api_for_app
show_summary 'iOS' 'Build IPA para distribuicao' 'assinatura gerenciada pelo Xcode/Apple'

echo
echo 'O bundle id e as capabilities devem estar configurados no Xcode antes da execucao.'
echo 'A referencia do GoogleService-Info.plist deve estar incluida no target Runner.'

if ! confirm 'Continuar com o build iOS?'; then
  echo 'Operacao cancelada pelo usuario.'
  exit 0
fi

save_selected_version
cd "$APP_PATH"
flutter pub get
flutter build ipa --release -t "$TARGET"

IPA_PATH="$(find "$APP_PATH/build/ios/ipa" -maxdepth 1 -type f -name '*.ipa' -print -quit 2>/dev/null || true)"
[[ -n "$IPA_PATH" ]] || fail 'Nenhum arquivo IPA foi encontrado em build/ios/ipa.'
publish_ipa "$IPA_PATH"
