# MoveMind Mobile

Cliente Flutter do MoveMind, organizado por features. A base atual integra
login e sessão à API. O Login usa a direção Vitalidade Imersiva; as demais
telas do protótipo Stitch serão implementadas a partir dessa estrutura.

## Estrutura

```text
lib/
  main.dart
  app/
    app.dart
    app_providers.dart
    app_provider.dart
    routes/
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
      pages/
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
```

`10.0.2.2` referencia a máquina hospedeira no emulador Android. Em dispositivo
físico, configure o endereço acessível da API. HTTP sem TLS está liberado somente
no manifesto de debug do Android. O `.env` não é versionado e não deve conter
segredos de servidor; ele é incluído como asset do aplicativo.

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

1. O app apresenta carregamento enquanto verifica a sessão armazenada.
2. Um token local não expirado é validado em `GET /api/v1/auth/session`.
3. Sem sessão válida, apresenta o login por e-mail e senha.
4. O login usa `POST /api/v1/auth/login` e salva token/expiração com
   `flutter_secure_storage`.
5. O estado autenticado apresenta a Home inicial. Logout ou 401 autenticado
   encerram a sessão e limpam o armazenamento.

Os providers recebem dependências pela composição em `app/app_providers.dart`.
O cliente HTTP mantém callbacks para obter o token e invalidar a sessão, sem
importar a feature de autenticação.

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

Para os futuros controles de tema, usar `setThemeMode`, `cycleThemeMode`,
`setThemeModeEnabled` ou `toggleThemeModeEnabled`. Retornam `Future<bool>`:
`false` indica seleção/configuração recusada ou falha de gravação. Nesta última,
a escolha continua ativa em memória; chamar `setThemeMode` novamente permite
repetir a gravação. Escritas são sequenciais, inclusive em trocas rápidas.
Falha de leitura inicia com o padrão; valores inválidos/desabilitados são
corrigidos. Não há seletor visual nesta entrega.

A troca global dura 250ms e respeita redução de animações. Ícones das barras do
sistema acompanham o tema efetivo. O Login usa a mesma composição visual
Vitalidade Imersiva em Dark e Light; a Home ainda mantém o layout inicial.

Ao consumir o tema, usar variáveis locais no início do build, declarando somente
as necessárias:

```dart
final theme = Theme.of(context);
final scheme = theme.colorScheme;
final textTheme = theme.textTheme;
```

A referência local acompanha alterações do tema. Não armazenar o tema em uma
variável global estática nem obtê-lo apenas em initState.

Shells serão introduzidos conforme os layouts compartilhados forem definidos:

- `AuthShell` em `features/auth/widgets`: estrutura comum da autenticação.
- `AppShell` em `app/shell`: navegação das áreas autenticadas.
- Fluxos focados podem usar Scaffold/AppScaffold sem a navegação principal.

O `AppScaffold` existente fornece apenas AppBar e SafeArea. Não há shells visuais
novos nesta etapa. Placeholders sem uso de recuperação de senha e rota de teste
foram removidos; esses fluxos não fazem parte da autenticação implementada.

## Desenvolvimento das telas

Os prompts estão em [design/stitch-prompts](design/stitch-prompts/README.md);
prints e exports ficam em `design/references/screens` e
`design/references/figma-generated`, fora do bundle e da análise do app.
Para cada tela ou pequeno fluxo, comparar prints aprovadas, prompt, componentes
e contratos existentes; apresentar a proposta e implementar o escopo autorizado.
Usar tema e componentes comuns, extraindo padrões conforme a necessidade.
As regras permanentes estão em [AGENTS.md](AGENTS.md).

O Login usa a fotografia local `assets/images/drinking-water-1.png` e a variante
da marca apropriada ao tema. Os caminhos ficam centralizados em `lib/app/app_images.dart`;
o `pubspec.yaml` registra a pasta `assets/images/`. A fotografia atual tem 390×552px
e pode perder nitidez em telas de alta densidade; será revisada com a referência
visual. O layout é único para Dark e Light, sem seletor de tema nesta etapa.
Cadastro, recuperação de senha e login social exibidos na referência não
foram adicionados, pois não integram o fluxo real aprovado.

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
