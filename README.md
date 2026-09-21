# MoveMind Mobile

Cliente Flutter do MoveMind, organizado por features. A base atual integra
login e sessão à API; as telas do protótipo Stitch serão implementadas a partir
dessa estrutura.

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
API_BASE_URL=http://10.0.2.2:7077
API_TIMEOUT_SECONDS=15
```

`10.0.2.2` referencia a máquina hospedeira no emulador Android. Em dispositivo
físico, configure o endereço acessível da API. HTTP sem TLS está liberado somente
no manifesto de debug do Android. O `.env` não é versionado e não deve conter
segredos de servidor; ele é incluído como asset do aplicativo.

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

O tema atual foi preservado durante a reorganização. A fundação visual
Vitalidade Imersiva, as fontes, os tokens de medidas e os temas claro/escuro
serão implementados na etapa visual.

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

As referências estão em [design/stitch-prompts](design/stitch-prompts/README.md).
Para cada tela ou pequeno fluxo, comparar prints aprovadas, prompt, componentes
e contratos existentes; apresentar a proposta e implementar o escopo autorizado.
Usar tema e componentes comuns, extraindo padrões conforme a necessidade.
As regras permanentes estão em [AGENTS.md](AGENTS.md).

## Validação

Com dependências resolvidas:

```powershell
flutter analyze --no-pub
flutter test --no-pub
```

Execute `flutter pub get` no primeiro setup ou após alterações de dependências.
Análise e testes não substituem validação visual e funcional em dispositivo ou
emulador, especialmente para teclado, safe areas e ampliação de texto.
