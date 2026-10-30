# Home responsiva, onboarding e metas guiadas — validação

Entrega de 26/10/2026, Android. Sem commits, push ou PR.

## Comportamento entregue

- Home mede conteúdo e escala para manter Alimentação inteira e Água/Sono em duas colunas em 320/360dp com fonte normal. Texto ampliado reorganiza os cards; número e unidade permanecem juntos.
- Onboarding preserva as quatro etapas e inclui Alimentação nas prioridades e nas metas. Escolher prioridade não cria metas nem oculta a Home.
- Onboarding e Perfil usam os mesmos três cards expansíveis, com rascunhos separados por fluxo e um card aberto por vez.
- Água/Sono oferecem presets diários editáveis, valor ampliado sem contorno de input, teclado e ajustes de 48dp. Configurações existentes prevalecem.
- Alimentação permite quatro metas manuais opcionais ou prévia de manutenção para adultos, calculada no backend. A prévia só preenche o rascunho após aceite; salvar permanece explícito.
- Dados adicionais do assistente são transitórios. Sessão/geração invalidam respostas antigas; gravação parcial confirmada não é repetida e gravação incerta exige consulta.

## Verificações automatizadas

| Área | Resultado / evidência |
| --- | --- |
| Backend Release | 261 aprovados, 19 opt-ins ignorados. Inclui os 26 novos testes do estimador. |
| Banco de teste | Migration oficial `20261026235128_PrioridadeAlimentacao` aplicada somente em `(localdb)\mssqllocaldb / movemind_temp1`, por conexão explícita. Teste SQL adicional aprovado: prioridades 1/2/3 aceitas e 4 recusada; transação revertida. |
| Flutter relacionado | 274 casos distintos cobertos. Última suíte: 273 aprovados e um caso cujo toque ocorreu fora da tela; corrigida a espera da rolagem no teste e os cinco cenários de acessibilidade passaram. Logs: `build/responsive-goals-regression-confirm.log` e `build/responsive-goals-accessibility-retry.log`. |
| Análise estática | `flutter analyze --no-pub`: sem problemas, log `build/responsive-goals-analyze-final.log`. |
| Postman | JSON, corpo e exemplo da nova sugestão conferidos; a prévia não altera variáveis de metas nem grava. |
| Android nativo/profile | Rodada inicial e confirmação aprovadas (dois casos de integração, mais teardown). 26 variantes de Home e 16 de onboarding/metas; 93 capturas. Log: `build/responsive-goals-android-confirm.log`. |
| APK Release | Aprovado, 72,9 MB. `build/app/outputs/flutter-apk/app-release.apk`; log `build/responsive-goals-release-recovered.log`. Lockfile preservado. |

Após o teste de integração, `--no-pub` manteve no registrador Java gerado um plugin exclusivo de testes e impediu a primeira compilação Release. A regeneração padrão com `flutter build apk --release` removeu esse plugin e concluiu o build; o SHA-256 do `pubspec.lock` permaneceu igual. Não houve ajuste de código de plugins nem atualização de versões.

Os testes verificam fronteiras de idade, atividade, unidades/arredondamento, alvos independentes, cancelamento, resposta antiga, preview sem gravação, servidor antigo, resposta alimentar inválida e recuperação parcial. A estimativa não altera o Perfil de Saúde nem recalcula os nutrientes consumidos.

## Escopo da rodada Android

Emulador `emulator-5554`, fixtures sintéticas e API simulada. Home em 320/360/390/430dp, claro/escuro, fonte normal e ampliada até 200%; etapas do onboarding, três prioridades, presets, prévia/aceite/salvamento e cards no Perfil. A Home em fonte normal exige Água/Sono na mesma linha. As capturas são de superfície Flutter, não de barras do sistema.

A resolução temporária foi restaurada para 1280×2856; densidade 480dpi e escala 1,0 preservadas.

A entrada de idade na fixture nativa foi atribuída ao controller após interferência do IME; os testes de widget usam entrada de texto. Isso não comprova digitação com teclado real. Semântica automatizada não comprova TalkBack falado.

A confirmação produziu 93 capturas em `build/responsive-goals-qa/`. O resultado e os tempos de profile ficam no `summary.json`; `round1-summary.json` preserva a rodada inicial. Não comparar esses números diretamente com a base de outubro sem controlar carga do host, resolução e coletor.

Profile nesta confirmação (coletor sem DDS, antes da compilação Release): escuro, 32 frames, build médio 21,944 ms / raster médio 272,107 ms; claro, 37 frames, build médio 12,841 ms / raster médio 246,422 ms. A rodada inicial também apresentou raster alto. Esses resultados não aprovam fluidez nem isolam o custo do vidro; a conferência física continua pendente.

## Conferências ainda manuais

- BV8800: largura lógica, densidade, escala real, teclado, safe areas, gestos e rolagem.
- TalkBack falado e foco com teclado real; conforto das métricas em valores extremos.
- Fluxo com API real e contas de teste, inclusive metas vigentes/agendadas e troca de conta no dispositivo.
- Fluidez em aparelho físico/profile: o emulador apresentou raster elevado e não permite afirmar ausência de regressão de desempenho.

Não foram alteradas configurações locais nem dependências. Publicar API/migration antes do mobile; servidor sem a sugestão conserva a configuração manual. Fórmula, parâmetros e fontes estão em [NUTRITION-GOALS.md](NUTRITION-GOALS.md) e no guia do backend.
