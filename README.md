# MoveMind Mobile

Erros, retomada da sessão durante indisponibilidade e confirmações temporárias:
[guia de feedback](docs/FEEDBACK.md).

Cliente Flutter do MoveMind, organizado por features. A base atual integra
login, sessão, onboarding, Home diária, Perfil e registros à API. Configurações controla
aparência e conta. A Home reúne Água, Sono e Alimentação em três cards compactos,
com material discreto em Dark/Light e a identidade visual do MoveMind preservada.

Android inclui cadastro, confirmação/recuperação por código e Google com vínculo
seguro à conta existente. Configuração, arquitetura e validação:
[guia de autenticação](docs/AUTH.md). O JSON Android com OAuth já foi conferido;
o usuário confirmou login Google real. A validação de envio SMTP e dos demais
cenários reais continua pendente. Autenticação continua obrigatória.

Alimentação integra foto/manual, análise real, revisão, confirmação, detalhe,
histórico, edição e exclusão: [guia do fluxo real](docs/MEALS.md).
A simulação separada continua disponível em Configurações → Conta, somente
em debug com `MEALS_PREVIEW_ENABLED=true`. Veja seu
[roteiro e limites](docs/MEALS-PREVIEW.md).

## Estrutura

```text
lib/
  main.dart
  app/
    app.dart
    app_providers.dart
    app_provider.dart
    debug/
    routes/
    shell/
    theme/
  core/
    config/
    errors/
    http/
    storage/
  features/
    auth/
      data/
      models/
      providers/
      pages/
    home/
      data/
      models/
      providers/
      pages/
      widgets/
    onboarding/
      data/
      providers/
      pages/
    profile/
      data/
      models/
      providers/
      pages/
      widgets/
    records/
      data/
      models/
      providers/
      pages/
      widgets/
    water/
      data/
      models/
      pages/
    sleep/
      data/
      models/
      pages/
    meals/
      data/
      models/
      providers/
      pages/
      widgets/
    startup/
      pages/
  shared/
    widgets/
  assets/
    images/
```

`app` compõe dependências, tema e rotas. `core` fornece infraestrutura.
Cada feature reúne seus serviços, modelos, estado e páginas. Componentes
reutilizáveis ficam em `shared/widgets`; componentes exclusivos ficam na feature.
As subpastas são criadas conforme a necessidade, sem camadas intermediárias
obrigatórias de `domain` ou `presentation`.

## Ambiente

Copie `.env.example` para `.env` e configure a URL acessível pelo dispositivo:

```env
APP_NAME=MoveMind
APP_DEBUG=true
API_BASE_URL=http://10.0.2.2:5013
API_TIMEOUT_SECONDS=15
DEBUG_SCREENS=false
CURRENT_SCREEN=1
MEALS_PREVIEW_ENABLED=false
ONBOARDING_ENABLED=true
ONBOARDING_FORCE=false
```

`10.0.2.2` referencia a máquina hospedeira no emulador Android. Em dispositivo
físico, configure o endereço acessível da API. HTTP sem TLS está liberado somente
no manifesto de debug do Android. O `.env` não é versionado e não deve conter
segredos de servidor; ele é incluído como asset do aplicativo.

Para executar em um iPhone pelo Windows, consulte
[iOS com xcross](docs/IOS-XCROSS.md): setup, perfil do VS Code, USB/hot reload,
acesso à API e limites da preparação Wi-Fi. O ensaio USB de 10/10 foi concluído;
Wi-Fi completo ainda não foi validado.

### Prévia de telas em desenvolvimento

Defina `DEBUG_SCREENS=true` no `.env` para mostrar **Visualizar tela de teste**
em Perfil → Configurações → Conta, após login. `CURRENT_SCREEN=1` mostra Sessão
expirada; `CURRENT_SCREEN=2` mostra Startup. Outros números exibem uma instrução
de configuração. A prévia não expira nem limpa a sessão: “Entrar novamente”
fecha apenas a prévia. Ela também pode ser fechada pelo botão superior ou pelo
gesto de voltar. Reinicie o app após alterar o `.env`; hot reload não recarrega
esse asset. O botão e a rota só existem em builds debug, mesmo se a flag for
ativada por engano em release.

### Desenvolvimento com ngrok

Com a API MoveMind executando no perfil `Development` (HTTPS `7077`, HTTP
`5013`), abra um túnel em outro terminal, usando seu domínio atribuído:

```powershell
ngrok http https://localhost:7077 --host-header=localhost:7077 --url=https://seu-dominio.ngrok-free.dev
```

Defina `API_BASE_URL=https://seu-dominio.ngrok-free.dev` no `.env`. O comando
fica comentado nesse arquivo e no `.env.example`; não é executado pelo app.
Após mudar a URL, reinicie o aplicativo para recarregar o ambiente.

O `ApiClient` inclui `ngrok-skip-browser-warning: true` em GET/POST/PUT/DELETE
para subdomínios de `ngrok-free.dev`, `ngrok-free.app`, `ngrok.dev`, `ngrok.app`
e `ngrok.io`, preservando os headers JSON/Bearer. Isso evita a página de aviso
do ngrok, conforme sua [documentação](https://ngrok.com/docs/pricing-limits/free-plan-limits).
URLs normais não recebem esse header. Não há mudança nos services de features.

O túnel deve apontar para o backend MoveMind, não para a UB. Ao reutilizar o
mesmo domínio entre projetos, confira qual backend ele está expondo. O `.env`
continua fora do Git; não copie authtokens do ngrok para o app. O ngrok deve
estar instalado e autenticado na máquina, sem desativar a validação TLS no app.

## Autenticação atual

1. A Startup aparece por pelo menos 400 ms após o primeiro frame, enquanto a
   sessão é verificada sem atrasar a requisição.
2. Um token local não expirado é validado em `GET /api/v1/auth/session`.
3. Sem sessão armazenada, apresenta o login por e-mail e senha. Token local
   vencido, sessão negada pela API ou 401 autenticado exibem Sessão expirada;
   “Entrar novamente” leva ao Login sem retornar à área protegida.
4. O login usa `POST /api/v1/auth/login` e salva token/expiração com
   `flutter_secure_storage`.
5. A primeira entrada autenticada por conta/instalacao apresenta as quatro
   etapas do onboarding antes da Home. Prioridades sao obrigatorias no fluxo;
   perfil e metas podem ser preenchidos depois, sem gravar dados ficticios.
   A conclusao e armazenada por ID de usuario no aparelho, separadamente do
   token, e permanece apos logout. Limpar os dados do app reinicia o fluxo.
6. O estado autenticado apresenta Hoje/Registros/Perfil no AppShell. Logout em
   Configurações → Conta, após confirmação, vai ao Login. Falhas temporárias
   na validação preservam as credenciais, bloqueiam as rotas protegidas e
   oferecem nova tentativa ou retorno explícito ao Login (`initializationFailed`).

`ONBOARDING_ENABLED=false` ignora o fluxo. `ONBOARDING_FORCE=true` ignora o
marcador local somente em build debug, uma vez por nova entrada autenticada ou
abertura do app. Reinicie apos editar `.env`. O backend precisa estar atualizado
com a migration de prioridades/preferencias antes de usar o novo fluxo.
As preferências de uso e prioridades não ocultam cards da Home. Água, Sono e
Alimentação têm cards expansíveis compartilhados entre onboarding e Perfil,
com rascunhos separados e salvamento explícito. Água oferece presets diários
1,5/2/2,5 L e Sono 7/8/9 h; configurações existentes prevalecem. Os valores
ampliados usam controles sem contorno de input. Unidade, periodicidade e vigência
continuam disponíveis em **Período e vigência**. Metas avançadas de Água/Sono
preservam periodicidade 1=diária, 2=semanal; semanas cobrem domingo a sábado.

Alimentação oferece quatro campos opcionais ou estimativa guiada de manutenção
para adultos, calculada na API e aplicada somente ao aceitar a prévia e salvar.
Dados adicionais do assistente são transitórios. Guia: [NUTRITION-GOALS.md](docs/NUTRITION-GOALS.md).
Água usa ciano, Sono violeta e Alimentação âmbar; o verde institucional permanece
separado. Efeitos nos controles de configuração são decorativos, sem progresso.
O material da Home e da navegação está em [HOME.md](docs/HOME.md).
Evidências e verificações manuais pendentes desta entrega estão em
[RESPONSIVE-GOALS-VALIDATION.md](docs/RESPONSIVE-GOALS-VALIDATION.md).

O cabeçalho do onboarding usa somente a logomark na variante do tema. Em telas
estreitas ou com fonte ampliada, textos de apoio aproveitam a largura do card
e os campos de peso/altura passam a uma coluna quando necessário. Chips são
compactos e mantêm o mesmo espaço ao selecionar, sem deslocar os demais itens.

Os providers recebem dependências pela composição em `app/app_providers.dart`.
O cliente HTTP mantém callbacks para obter o token e invalidar a sessão, sem
importar a feature de autenticação.

## Home diária

Evoluída conforme [Home V2 — vidro e metas alimentares](design/HOME-NUTRITION-REFINEMENT-PLAN.md),
com arquitetura e contratos em [HOME.md](docs/HOME.md). As evidências da etapa
anterior estão preservadas em `docs/HOME-MODULES-VALIDATION.md`; não comprovam
automaticamente a nova composição. TalkBack e revisão no aparelho continuam
distintos da validação automatizada. O plano anterior da Home permanece como
registro histórico e não define a composição atual.

A Home apresenta saudação personalizada, Alimentação em largura inteira, mosaico
adaptável Água/Sono e última refeição do dia. Não há hero fotográfico, atalhos repetidos
ou painel de Insights na página. Água e Sono usam barras;
Alimentação reúne anel de kcal e barras de macros consumidos/metas opcionais,
com indicação de resumo parcial/estimativas. As ações abrem os editores e
registros existentes. Prioridades salvas não ocultam os cards nem são alteradas.

`HomeDashboardStore`, injetado em `AppProviders`, coordena `HomeStore` e
`MealStore`. Água fornece o dia da API; se falhar, a data validada de Alimentação
pode ancorar Sono. Os três resumos exibidos pertencem ao mesmo dia. Sono mantém
a associação pela data de início; metas diárias/semanais/mistas preservam
período, realizado e percentual do servidor. Metas nutricionais são diárias,
manuais e opcionais, em [Perfil → Metas → Alimentação](docs/NUTRITION-GOALS.md).
Os percentuais alimentares também vêm do servidor, sem cálculo de alvos pelo perfil.

Loading, vazio, erro e retry são tratados por domínio. Atualizar pode preservar
o snapshot da mesma sessão/dia com aviso; troca de conta/dia e respostas antigas
não restauram métricas incompatíveis. A Home atualiza por gesto, retry e retorno
ao app, sem cache persistente nem gravação offline.

`DomainSurface` nos cards e os parâmetros de `AppGlass` dão o acabamento
translúcido compartilhado com a navegação;
alto contraste usa superfície opaca sem blur. Marca, paletas, fontes, escala
de texto e barra única do `AppShell` continuam preservadas. Notificações e
Insights da barra mantêm o popup de indisponibilidade.

## Perfil e Configurações

O [guia de implementação](design/PROFILE-IMPLEMENTATION-PLAN.md) registra as
referências, contratos e validações. Perfil carrega no primeiro acesso e usa
identidade real de `GET /api/v1/me`, avatar de iniciais e estado baseado na
existência dos dados de saúde. Metas vigentes/agendadas, unidades, periodicidades
e datas vêm da API; não há percentuais de completude nem estatísticas fictícias.

Os editores focados de **Dados de saúde e preferências**, **Prioridades** e
**Metas** têm rascunhos independentes, salvar explícito e cancelamento com
confirmação de descarte. Reutilizam os campos e controles do onboarding sem
reabrir o assistente nem alterar seu marcador. Saúde envia todos os campos do
snapshot, inclusive os não editados. Metas alteram somente um hábito, preservam
o outro e exigem início explícito ao editar uma vigência histórica. Não há
exclusão de meta, edição cadastral ou foto sem contrato.

`ProfileService` diferencia wrappers de GET e respostas diretas de PUT.
`ProfileStore` descarta respostas de outra conta/token e impede envios duplicados.
Se a API confirma o PUT e a leitura seguinte falha, informa **Alterações salvas**
com aviso de atualização; retry realiza somente GET. Salvar atualiza Perfil e
força a leitura da Home, invalidando consultas anteriores à gravação.

Configurações oferece Sistema → Escuro → Claro usando o `AppProvider` existente,
mostra apenas escolhas habilitadas e permite repetir uma persistência falha sem
desfazer o tema em memória. Conta tem identidade em leitura, logout confirmado
e prévia debug conforme configuração. A Política de Privacidade pode ser
consultada no login, em Configurações e no aviso antes do envio de uma foto de
refeição. Na versão de teste, responsável e contato de privacidade estão em
definição. Configurações/editores são rotas protegidas sem barra inferior;
voltar retorna ao Perfil. Logout/401 fecham rotas e dialogs.

## Água, Sono e Registros

O [guia](design/RECORDS-IMPLEMENTATION-PLAN.md) e o
[relatório de validação](design/RECORDS-VALIDATION-REPORT.md) documentam a entrega.
Registrar abre um menu radial sobre a aba atual; Outros abre o sheet agrupado;
formulários são rotas protegidas sem barra inferior. Registros carrega no primeiro
acesso e conserva filtros/rolagem. Refeição usa o fluxo real descrito em
[MEALS.md](docs/MEALS.md).

Água oferece seis volumes (200/250/350/500/750/1.000 mL), quantidade personalizada,
data/hora retroativa e observações opcionais. Agora omite a data no POST para usar
o horário de Brasília do servidor. A fotografia editorial original e o anel
azul/ciano seguem os tokens atuais; alvo, realizado, percentual e vigência vêm da API.
Uma meta semanal mostra seu próprio período, sem conversão em meta diária.

Sono oferece horários/datas explícitos, atalhos, cinco qualidades opcionais e
observações de até 512 caracteres. A órbita é decorativa; a duração no rascunho
é estimada e a confirmada é retornada pelo servidor. Os horários são mostrados
lado a lado quando cabem; texto ampliado reorganiza os controles. Seletores
Material/Cupertino usam localizações pt-BR do SDK, sem pacote ornamental.

Registros é um menu de Água/Sono/Alimentação. Cada módulo tem página própria sem
barra inferior, filtro/rolagem lembrados na sessão e resumo diário isolado da Home.
Consultas abertas pela Home têm escopo separado. Para vários dias, exibe somente lista
e total retornado pela API. O [guia atual](docs/RECORDS.md) detalha esses comportamentos.
Cada histórico filtra Hoje/7 dias/30 dias/personalizado inclusivo,
agrupa pela data de início (inclusive Sono) e pagina com contagem real da API.
Cada item tem menu discreto Editar/Excluir. Edição preserva origem/notas/valores
não alterados; cancelar não grava. Exclusão identifica o registro e exige
confirmação. Desfazer Água usa DELETE do ID confirmado pelo POST.

`RecordsStore` isola usuário/token, bloqueia envios simultâneos por registro e
descarta respostas antigas. POST/PUT/DELETE confirmados invalidam consultas
anteriores, atualizam o histórico visitado e forçam leitura da Home. Uma leitura
posterior falha mostra atualização pendente; retry realiza apenas GET. POST com
resposta perdida mantém o rascunho e oferece consulta do histórico antes de novo
envio explícito. Não há fila, cache persistente ou registro offline.

Datas são componentes civis de Brasília: objetos UTC servem como representação
independente do fuso/DST do aparelho, e o JSON não acrescenta Z. Timestamps
originais não editados preservam a precisão recebida do backend.

A nova coleção Postman completa fica fora dos dois repositórios, no diretório
Cloud `/workspace/movemind/postman`, conforme o guia. Exportá-la separadamente;
não contém credenciais. Nenhuma migration foi necessária nesta entrega.

## Tema e shells

A base Vitalidade Imersiva está em `lib/app/theme`: paletas explícitas Dark e
Light, Material 3, Montserrat para títulos, Be Vietnam Pro para corpo/interface
e tokens de espaços, raios e durações. As fontes locais e suas licenças OFL
ficam em `assets/fonts`; as licenças também são incluídas no bundle e registradas
no catálogo de licenças do Flutter. O acabamento Light será refinado com sua referência.

O `AppProvider` oferece Sistema → Dark → Light, com Sistema como padrão.
`main.dart` restaura a preferência antes de `runApp`. O armazenamento
`SharedPreferencesAsync` usa a chave `movemind_theme_mode`, separada da sessão;
logout não apaga essa escolha. Sistema acompanha o celular; modos manuais
prevalecem sobre ele. Splash e ícones de launcher continuam seguindo sua
configuração nativa, independente da preferência interna.

As flags `systemEnabled`, `darkEnabled` e `lightEnabled` são configuradas em
`createAppProvider`, não são persistidas e controlam as escolhas disponíveis.
Desabilitar Dark/Light manual não restringe a paleta usada por Sistema. Pelo
menos um modo deve permanecer habilitado; ao remover a escolha atual, o
provider seleciona e salva o primeiro disponível na ordem acima.

Configurações usa `setThemeMode`; para outros controles, usar `setThemeMode`, `cycleThemeMode`,
`setThemeModeEnabled` ou `toggleThemeModeEnabled`. Retornam `Future<bool>`:
`false` indica seleção/configuração recusada ou falha de gravação. Nesta última,
a escolha continua ativa em memória; chamar `setThemeMode` novamente permite
repetir a gravação. Escritas são sequenciais, inclusive em trocas rápidas.
Falha de leitura inicia com o padrão; valores inválidos/desabilitados são
corrigidos. O seletor visual fica em Configurações.

A troca global dura 250ms e respeita redução de animações. Ícones das barras do
sistema acompanham o tema efetivo. O Login usa a mesma composição visual
Vitalidade Imersiva em Dark e Light; a Home compartilha uma composição entre os
dois temas, com acentos semânticos de água e sono.

Ao consumir o tema, usar variáveis locais no início do build, declarando somente
as necessárias:

```dart
final theme = Theme.of(context);
final scheme = theme.colorScheme;
final textTheme = theme.textTheme;
```

A referência local acompanha alterações do tema. Não armazenar o tema em uma
variável global estática nem obtê-lo apenas em initState.

As estruturas compartilhadas seguem a reutilização de cada fluxo:

- `AuthShell` em `features/auth/widgets`: estrutura compartilhada dos fluxos de
  autenticação implementados.
- `AppShell` em `app/shell`: navegação implementada de Hoje/Registros/Perfil.
- Fluxos focados podem usar Scaffold/AppScaffold sem a navegação principal.

O `AppScaffold` existente fornece apenas AppBar e SafeArea. As rotas públicas
de autenticação usam o fluxo real documentado em [AUTH.md](docs/AUTH.md).

## Desenvolvimento das telas

O fluxo de versionamento mantém `main` como principal no mobile, `master` no
backend e `lucas` para desenvolvimento nos dois repositórios. Alterações
autorizadas são publicadas em `lucas`; um PR para a respectiva branch principal
só é aberto após confirmação explícita do usuário.

Os prompts estão em [design/stitch-prompts](design/stitch-prompts/README.md);
prints e exports ficam em `design/references/screens` e
`design/references/figma-generated`, fora do bundle e da análise do app.
Para cada tela ou pequeno fluxo, comparar prints aprovadas, prompt, componentes
e contratos existentes; apresentar a proposta e implementar o escopo autorizado.
Usar tema e componentes comuns, extraindo padrões conforme a necessidade.
As regras permanentes estão em [AGENTS.md](AGENTS.md).

O fluxo de Água, Sono e Registros está implementado conforme o
[plano](design/RECORDS-IMPLEMENTATION-PLAN.md) e o
[relatório de validação](design/RECORDS-VALIDATION-REPORT.md): registro rápido,
cadastros e consulta com edição/exclusão discreta.

Em 08/10/2026, o backend de alimentação está implementado e validado: foto
privada no Supabase, análise Gemini em fila, candidatos TBCA, revisão,
confirmação, edição, histórico e resumo diário. O banco de teste `movemind_temp1`
recebeu 5.869 alimentos. Contratos e exemplos estão no
[guia do backend](https://github.com/lucasbrasantos/movemind_backend/blob/lucas/docs/ALIMENTACAO-BACKEND.md)
e no [Postman](https://github.com/lucasbrasantos/movemind_backend/tree/lucas/postman).
O backend V2.1 acrescenta busca indexada em lote, principal pré-selecionado e
estimativa opcional, com decisões por item. O
[plano mobile de alimentação](design/MEALS-IMPLEMENTATION-PLAN.md), de 20/10,
registra as referências Dark e o contrato. A integração real e a normalização
de fotos estão implementadas, conforme [MEALS.md](docs/MEALS.md); a Home
atual apresenta seu resumo alimentar junto de Água/Sono. Open Food Facts
permanece fora do contrato implementado. Chaves Gemini/Supabase pertencem
exclusivamente ao servidor e não devem entrar no `.env` mobile.

O Login usa a fotografia local `assets/images/drinking-water-1.png` e a variante
da marca apropriada ao tema. Os caminhos ficam centralizados em `lib/app/app_images.dart`;
o `pubspec.yaml` registra a pasta `assets/images/`. A fotografia atual tem 390×552px
e pode perder nitidez em telas de alta densidade; será revisada com a referência
visual. O layout do Login é único para Dark e Light; o seletor fica em Configurações.
Cadastro, confirmação/recuperação por código e Google Android já fazem parte
do fluxo real, conforme [AUTH.md](docs/AUTH.md).

A Startup usa o logomark e `assets/images/water-molecule.png` como arte
decorativa com pulso suave, além de um indicador indeterminado. Com redução de
movimento, arte e indicador ficam estáticos.
Sessão expirada usa uma ilustração vetorial construída em Flutter e uma única
ação real. Ambas compartilham a composição entre Dark e Light; splash e ícones
nativos continuam seguindo a aparência do sistema.

No Login, a foto continua atrás do início do card e desvanece gradualmente.
Os controles do efeito estão no início de `login_page.dart`:
`_formOverlap` sobe o card sobre a foto (reduzido automaticamente em espaços
apertados), `_photoFadeIntoForm` prolonga a foto atrás dele, `scrimAlphas`
controla quanto o fundo cobre a imagem (menor = foto mais visível) e os
`stops` do gradiente definem onde a transição acelera. O valor intermediário
`0.55` é o ajuste visual atual; diminuir esse ponto antecipa a transição e
aumentá-lo a desloca para mais perto do fim da foto.

## Validação

Com dependências resolvidas:

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
```

Execute `flutter pub get` no primeiro setup ou após alterações de dependências.
Análise e testes não substituem validação visual e funcional em dispositivo ou
emulador, especialmente para teclado, safe areas e ampliação de texto.

Para exportar prévias da Home diretamente dos widgets Flutter, com dados de teste:

```bash
HOME_RENDER_DIR="$PWD/builds/home-previews" flutter test --no-pub test/home_page_test.dart
```

A exportação gera somente `home-dark-full.png` e `home-light-full.png`, em
390 dp, com a página completa. Os testes também verificam 320/360/390/430 dp, texto
ampliado, estados e acessibilidade. Os arquivos ficam fora do Git. Essas imagens
usam dados de teste e não representam execução no aparelho nem dados de produção.

O ensaio Android em profile tem roteiro e resultados separados em
[HOME.md](docs/HOME.md). Seu driver salva capturas Dark/Light com fonte 100%/200%
e o resumo de performance em `build/home-qa`, usando fixtures sem API real.

Para exportar Perfil (com AppShell), Configurações e os três editores:

```bash
PROFILE_RENDER_DIR="$PWD/builds/profile-previews" flutter test --no-pub test/profile_page_test.dart test/settings_page_test.dart test/profile_editors_test.dart
```

São geradas somente capturas full Dark/Light. Na entrega de Perfil em
03/10/2026, análise Flutter e **345 testes** passaram; o build Android debug foi
gerado. A matriz de widgets cobre 320/360/390 dp, fontes 1,0/1,2/1,8, teclado,
redução de movimento e alvos de 48 dp. Validação em aparelho/emulador e iOS não
foi realizada naquele fechamento. Posteriormente, em 10/10, houve execução em
iPhone por USB com xcross no Windows, documentada em [IOS-XCROSS.md](docs/IOS-XCROSS.md).
Isso não substitui a validação futura de cada novo fluxo no aparelho.

Para exportar as prévias de Água/Sono/Registrar/Registros:

```bash
RECORDS_RENDER_DIR="$PWD/builds/records-previews" flutter test --no-pub test/record_editors_test.dart test/records_shell_test.dart test/records_page_test.dart
```

São capturas full Dark/Light com dados de teste. A prévia `sleep-create-*` mostra
um rascunho preenchido por escolha explícita; o app não abre com esses horários.
O asset `assets/images/water-editorial.png` foi gerado originalmente para esta
composição; a imagem de referência/protótipo não integra o bundle.

Na entrega de Registros em 07/10/2026, análise sem problemas, **452 testes Flutter**,
**17 testes backend** e build Android debug passaram. A matriz inclui o sheet
de registro rápido e os seletores Material/Cupertino. Ver o relatório para
limitações de prévias, API/SQL, Postman, aparelho/emulador e iOS.
# Alimentação real V2.1

O fluxo **Home/Registrar → foto ou manual → análise → revisão → confirmação →
detalhe → histórico/edição/exclusão** está integrado à API. Consulte
[MEALS.md](docs/MEALS.md) para configuração, rascunho protegido e roteiro de teste.
`MEALS_PREVIEW_ENABLED` libera somente a simulação em Configurações → Conta,
em debug; não condiciona o fluxo real.

### Refinamento de onboarding e Home — 28/10/2026

Abertura compacta com Começar fora da rolagem, sugestões editáveis de objetivos,
preferências com imagens e seleção explícita das metas recolhidas. Estados vazios
convidam ao primeiro registro; cards preenchidos concentram os dados. Registro
rápido, menu radial adaptável e painel editorial manual preservam os fluxos existentes.
[Retomada e verificações](design/ONBOARDING-HOME-POLISH-PROGRESS.md).

[Evidências e limites da entrega de 28/10](docs/ONBOARDING-HOME-POLISH-VALIDATION.md).
