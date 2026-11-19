# Alimentação — prévia de Registrar e Análise

Rodada do Plano 2, em 20/10/2026. **Captura real; processamento simulado.**
Em 21/10, o fluxo definitivo foi integrado separadamente: [guia real](MEALS.md).
O objetivo é validar a organização visual e o comportamento das duas primeiras
telas antes de implementar Revisão e integrar os endpoints nutricionais.

## Como abrir

1. Na raiz mobile, mantenha sua configuração atual de `.env` e acrescente:

   ```dotenv
   MEALS_PREVIEW_ENABLED=true
   ```

2. Execute `flutter pub get` após receber esta alteração e faça uma nova execução
   do app. O plugin tem código nativo: hot reload sozinho não instala câmera/galeria.
3. Use um build **debug**, entre com sua conta normalmente e conclua o onboarding,
   caso necessário. A autenticação e a Home continuam usando o backend existente.
4. Abra **Perfil → Configurações → Conta → Simulação de alimentação**.
5. Fotografe ou escolha uma imagem. Confira a foto e toque **Analisar foto**.

Desabilitada, ausente ou em release/profile, a flag mantém o aviso de
indisponibilidade desta prévia. O fluxo normal de Refeição usa a API real,
independentemente desta flag. Não depende de `DEBUG_SCREENS`/`CURRENT_SCREEN`.
O bloqueio limita o acesso à prévia; não remove o plugin do binário.

O lockfile desta entrega foi resolvido com Flutter **3.47.0 / Dart 3.13.0**.
Não houve atualização do SDK nem atualização intencional de dependências existentes.
Foram acrescentados `image_picker`, `camera` e seus adaptadores/dependências necessários.

No iPhone, use o procedimento existente em [IOS-XCROSS.md](IOS-XCROSS.md).
As descrições de câmera e fotos estão no Info.plist, sem microfone, conforme a
[documentação oficial do plugin](https://pub.dev/packages/image_picker). A captura
usa `camera` diretamente na tela protegida do MoveMind, priorizando a lente traseira;
`image_picker` abre o seletor da galeria. No Android, apenas permissão de câmera,
sem microfone ou permissão ampla de armazenamento. A correção e a limitação do
intent de câmera do Android estão no [guia real](MEALS.md#câmera-no-android-e-emulador).
Em Windows, a galeria abre o seletor de arquivos; câmera desktop não foi incluída.

## Roteiro para avaliar o visual

1. Confira a entrada em Dark e Light usando Configurações → Aparência. A mesma
   composição se adapta ao tema; não é preciso escolher uma variante da tela.
2. Abra a câmera e cancele: a tela e a seleção anterior permanecem.
3. Escolha uma foto: ela aparece inteira, sem recorte do conteúdo selecionado.
   A tela volta ao topo para permitir a conferência. A imagem editorial inicial
   é apenas ilustrativa e não é enviada automaticamente para análise.
4. Inicie a análise e observe o indicador, as mensagens e a continuidade da foto.
   Não há porcentagem, tempo restante ou resultados nutricionais inventados.
5. Use **Continuar depois** ou voltar. Abra novamente Registrar → Refeição e
   use **Continuar** na faixa de rascunho: isso consulta a mesma execução.
6. Teste **Cancelar análise**, primeiro mantendo e depois confirmando. A tela
   só apresenta cancelamento após o adaptador confirmar a operação.
7. Volte ao registro e descarte o rascunho. Teste os demais cenários no menu do
   canto superior direito. A troca fica bloqueada enquanto houver análise;
   descarte o rascunho para selecionar outro cenário.
8. Aumente a fonte do sistema e gire o dispositivo. Conteúdo longo deve rolar;
   nenhuma fonte é reduzida para encaixar. Com movimento reduzido, o indicador
   passa a uma ampulheta estática e as transições são imediatas.

## Cenários disponíveis

| Menu de teste | Comportamento |
|---|---|
| Sucesso | Preparação → fila → identificação → catálogo → correlação → conclusão. |
| Com estimativa | Acrescenta a etapa opcional de estimativa antes da conclusão. |
| Espera prolongada | Mantém a fila por mais tempo; permite sair, retomar e cancelar. |
| Falha e nova tentativa | Apresenta falha recuperável. **Tentar novamente** reutiliza foto/ID e conclui com sucesso. |
| Expiração | Encerra a execução e orienta começar uma nova análise. |

Os tempos são apenas dados do adaptador simulado. Não medem nem representam a
latência do backend/Gemini e não serão usados para determinar etapas de produção.
A conclusão fica nesta mesma tela: **Análise concluída**, com explicação de que
a revisão virá na próxima rodada. Não há alimentos detectados nesta prévia.
Busca e cadastro manual explicam sua indisponibilidade por diálogo ao toque.

## Estado, sessão e limites

- Um rascunho existe **somente em memória**, por sessão autenticada. Sair da tela
  preserva foto/análise; encerrar o processo, fazer logout ou trocar o token os descarta.
- Após interrupção da captura pelo Android, o retorno perdido é consumido somente
  para informar que será necessária outra seleção. Não reutilizamos caminhos de
  um processo/usuário anterior. Não são apagadas fotos originais da galeria.
- Trocar uma foto com análise pede confirmação. A seleção anterior só é substituída
  após uma nova imagem válida; cancelar o seletor ou falhar preserva o rascunho.
- A prévia usa arquivos temporários do plugin. A persistência completa de imagem
  e ajustes por usuário permanece no plano da integração futura.
- Não há upload, chamada nutricional HTTP, Supabase, Gemini, persistência de
  refeição, atualização de resumos ou promessa de notificação push.
- As opções de tamanho/qualidade do picker não garantem JPEG ou um limite de bytes.
  A normalização de transporte e a validação com HEIC/fotos reais serão fechadas
  na integração; imagem ilegível nesta prévia oferece nova seleção.

## Estrutura para a próxima rodada

`features/meals` reúne modelos, serviços, Provider, páginas e widgets exclusivos.
`MealPhotoPicker` encapsula o plugin e a validação por decodificação do conteúdo.
`MealAnalysisService` define iniciar, consultar, cancelar e reprocessar; apenas
`SimulatedMealAnalysisService` está implementado. A composição fica em `app`.

`MealFlowStore` guarda o rascunho e controla operações. Consulta a cada dois
segundos enquanto a análise estiver visível e o app em primeiro plano, sem
consultas simultâneas. O tempo decorrido é consultado no serviço simulado ao
retornar; isso não depende de um temporizador trabalhando em background.
Resultados de operações anteriores são descartados após cancelamento,
substituição, descarte ou troca de sessão. A seleção do QuickRecordSheet usa
`QuickRecordAction`; `RecordHabit` continua restrito a Água/Sono.

Não existe adaptador HTTP nutricional nesta entrega. Na integração, os tempos
simulados serão substituídos pelos estados/etapas devolvidos pela API. Estado de
análise concluída continua diferente de refeição confirmada.

## Referências e validação

Validação realizada nesta entrega:

- `flutter analyze --no-pub`: **sem problemas**.
- `flutter test --no-pub`: **498 testes passaram**, incluindo 46 novos casos
  de estado, fotos, telas, rotas e integração com o shell.
- `flutter build apk --debug --no-pub`: **APK compilado com sucesso**.
- Capturas dos widgets foram inspecionadas em Dark/Light, incluindo texto ampliado.
- `flutter devices --machine`: somente Windows e navegadores disponíveis;
  nenhum Android ou iPhone conectado para testar captura/permissões reais.

Favoritas recebidas: **R01 — câmera YAZIO**, **R08 — espera YAZIO, somente como
analogia de foco visual**, **R10 — resumo Cal AI para Revisão/Detalhe futuros**.
Ver [seleção preservada](../design/research/nutrition-v2.1/selected-references.md)
e [galeria](../design/research/nutrition-v2.1/index.html). A identidade, as fontes,
o acento editorial e os assets são os do MoveMind; capturas externas ficam fora
do bundle Flutter. A análise de UX seguiu UI/UX Pro Max.

Os testes cobrem estado, concorrência, isolamento de sessão, adaptador de fotos,
proteção de rotas e navegação pelo shell, além de layouts Dark/Light a 320, 390,
430 dp, paisagem 844 × 390 e texto em escala 2.0. Capturas opcionais são geradas
em `build/meals-preview` (ignorado pelo Git):

```powershell
$env:MEALS_RENDER_DIR = Join-Path (Get-Location) 'build\meals-preview'
flutter test --no-pub test/meal_pages_test.dart
```

Essas capturas são renderizações de widget tests, não screenshots de iPhone ou
Android em execução. A captura real, permissões/HEIC e acessibilidade com
VoiceOver/TalkBack precisam de conferência em dispositivo. A validação visual
do usuário encerra a Etapa 1; Revisão, resolução e Detalhe ficam para depois.

Backend e configurações locais existentes foram preservados. Esta rodada não
realizou commit ou push.
