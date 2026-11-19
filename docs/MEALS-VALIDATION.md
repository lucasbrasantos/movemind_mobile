# Alimentação Etapa 2 — verificação da entrega

Data: 21/10/2026. Escopo: integração mobile real de alimentação V2.1 e prévia
de edição histórica no backend. Sem commit/push, scraping ou importação.

| Verificação | Resultado |
|---|---|
| `flutter analyze --no-pub` | Sem problemas |
| Suíte Flutter após a correção dos providers da câmera | 563 passaram; 1 teste HTTP real opt-in ignorado nesta execução |
| Android nativo no emulador | 3 passaram, Android 17/API 37 |
| Build Android debug | APK gerado; plugin emite aviso sobre migração futura de KGP |
| `dotnet build MoveMind.sln -c Release --no-restore` | Sucesso, 0 erros/avisos |
| Suíte xUnit com SQL habilitado | 180 passaram; 1 teste de provedor opt-in ignorado |
| Teste HTTP real do cliente Dart | Passou em execução separada com Gemini/Supabase |
| Banco antes/depois | `movemind_temp1`, 5.869 alimentos; sem nova importação |
| Limpeza do ciclo HTTP | Refeição de teste excluída e foto sem limpeza pendente |

## Complemento — câmera e enquadramento (21/10)

Após a entrega inicial, a captura externa foi substituída pelo plugin oficial
`camera`: traseira fixa por direção da lente, sem assumir ID/ordem do sensor.
A composição foi ajustada à referência R01/YAZIO indicada pelo usuário: prévia
em tela cheia, máscara translúcida, cantos marcados, captura circular, galeria,
flash e dicas. A foto completa continua sendo normalizada, sem recorte pela moldura.

- Testes focados: **32 passaram**, cobrindo seleção da lente, permissão negada,
  pausa/retomada, captura única, descarte após logout, galeria/cancelamento/erro,
  flash indisponível e origem correta da foto. Widgets exercitam a rota nomeada
  protegida e seu retorno tipado em Dark/Light, 320/430 dp e paisagem, texto 2×.
- Teste nativo no Pixel 10 Pro Android 17/API 37: traseira `virtualscene`,
  liberação/reabertura e captura real retornando à rota de origem; JPEG
  decodificável após normalização. Sem chamada a Gemini, API ou SQL.
- Captura inspecionada: `build/camera-validation/meal-camera-rear.png`, gerada
  pelo emulador; não é uma tela conceitual nem usa foto de concorrente.
- Manifest final Android: somente câmera para a captura, sem microfone ou
  armazenamento amplo. Galeria continua via `image_picker`.

### Correção da composição global — 21/10

O teste nativo anterior montava seus próprios providers e não exercitava
`AppProviders`. Ao abrir pela aplicação normal, a câmera falhava com
`ProviderNotFoundException<MealPhotoPicker>`: faltava registrar esse service no
escopo global. O seletor agora é registrado uma vez e injetado no fluxo real,
na simulação e na rota da câmera.

Dois testes de regressão montam `AppProviders` de produção, com a prévia ligada
e desligada, substituindo apenas o hardware da câmera. Nenhum provider de seletor
é declarado pelo teste. Ambos reproduziram a exceção antes da correção e depois
abriram a tela e retornaram a foto pela rota protegida. Testes focados: **34 passaram**.
A alteração é somente Dart; após receber a correção, use **hot restart** e abra
novamente Fotografar refeição. Não é necessário reinstalar o aplicativo.

Para repetir o teste visual, conceda a permissão de câmera no dispositivo e use:

```powershell
flutter drive --no-pub --keep-app-running --driver=test_driver/meal_camera_driver.dart --target=integration_test/meal_camera_native_test.dart -d emulator-5554
```

O `--keep-app-running` é necessário: o padrão de `flutter drive` desinstala o
app ao terminar. Nas primeiras tentativas desta validação, esse comportamento
removeu os dados locais da instalação do emulador. O build normal foi restaurado;
será necessário autenticar novamente. Nenhum dado remoto foi alterado.
As evidências de imagem/log ficam em `build/`, fora do Git.

A suíte Flutter acrescenta 42 casos em `meal_real_store_test.dart`,
`meal_http_test.dart` e `meal_real_pages_test.dart`. Mantém a cobertura anterior
de autenticação, sessão, onboarding, perfil, Água/Sono, shell e prévia simulada.
As dependências do fluxo real foram explicitamente injetadas nos testes antigos,
sem chamadas HTTP reais acidentais.

## Limite de cada evidência

- **Estado/HTTP:** idempotência, payload congelado, recuperação de POST/PUT,
  exclusão incerta, sessão/resultado atrasado, persistência, revisão parcial,
  troca por ID, prazo de reprocessamento, multipart/Bearer/ngrok e Retry-After.
- **Widgets:** fluxo manual até detalhe, catálogo/modal, layouts Dark/Light,
  revisão com pendência isolada, 320–430 dp, paisagem e texto 2×. As capturas
  usam dados controlados, não respostas reais do Gemini.
- **Plugin Android:** foto grande → JPEG até 2048 px/5 MiB; EXIF removido;
  PNG 120×80 sem ampliação; JPEG com orientação EXIF 6 corrigido para 80×120;
  arquivo inválido rejeitado; limpeza somente dos arquivos criados pelo módulo.
- **Backend/SQL:** prévia histórica sem rastreamento/gravação, isolamento de
  proprietário, versão, IDs dos itens, distinção preservar/limpar manual e
  igualdade dos totais da prévia com o PUT. Inclui a suíte SQL existente.
- **HTTP real:** imagem de fixture → fila → IA → principal/estimativa → prévia →
  confirmação repetida com mesmo UUID → recuperação → histórico → prévia de
  edição sem alterar versão → PUT → conflito 409 → resumo → exclusão 404.

O teste real criou a análise 1160/refeição 1079 apenas no banco de testes. Uma
leitura SQL posterior confirmou `Excluida=1`, `LimpezaFotoPendente=0` e o catálogo
inalterado. IDs são evidência desta execução, não valores de configuração.

Os primeiros testes SQL receberam uma variável de conexão herdada vazia.
A suíte passou após definir explicitamente `MOVEMIND_SQL_CONNECTION` para o
LocalDB/movemind_temp1. Não houve ajuste no banco principal.

## Evidências locais e reprodução

Arquivos temporários ficam fora do Git em `build/meals-stage2/`, além dos logs
`build/stage2-*.log`, `build/meal-native-tests.log` e `build/meal-live-api.log`.
As oito capturas estão em `build/meals-stage2/screens/`.
O APK normal do app fica em `build/app/outputs/flutter-apk/app-debug.apk`.

O roteiro e os comandos estão em [MEALS.md](MEALS.md). O teste real usa
credenciais em variáveis de processo, sem gravá-las em arquivos de evidência.
Configurações locais existentes foram preservadas.

## Validação que depende de interação/dispositivo

Câmera e galeria em aparelhos físicos, suas permissões e cancelamento manual,
HEIC no iPhone, orientação de fotos variadas e restauração após encerramento
pelo SO ainda precisam da conferência em Android/iPhone. Não havia iPhone
conectado. Os testes do emulador validam o compressor e a captura com a traseira
virtual; não comprovam câmera/flash físicos. Precisão nutricional/visual da IA
não é comprovada por este ciclo.

O próximo passo é a avaliação do usuário no fluxo definitivo. Melhorias da
correlação Gemini/TBCA e composição estimada continuam em seu plano futuro.
