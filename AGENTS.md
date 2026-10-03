# MoveMind Mobile - Orientações

## Estado atual

Aplicativo Flutter organizado por features, com Provider, http, flutter_dotenv,
flutter_secure_storage, shared_preferences e flutter_svg. Autenticação real pela API, persistência
segura de sessão, restauração inicial e logout já estão implementados.

Login, Startup, Sessão expirada e Home usam composições únicas Vitalidade Imersiva
em Dark e Light. A Home diária consulta prioridades e resumos reais de água/sono,
com loading, ausência de registros, falha e nova tentativa. A direção
visual está documentada em `design/stitch-prompts/`. A base global de temas
Sistema, Dark e Light, fontes locais e tokens está em `app/theme`; os demais
layouts e o seletor visual de tema ainda serão implementados.

Para conferir telas sem alterar autenticação, builds debug aceitam
`DEBUG_SCREENS=true` e `CURRENT_SCREEN=1` (Sessão expirada) ou `2` (Startup)
no `.env`. A prévia é acessada na Home autenticada e não entra em release.

## Organização

```text
lib/
  main.dart                 # inicialização do Flutter, ambiente e sessão
  app/
    app.dart                # MaterialApp e seleção da tela conforme sessão
    app_images.dart         # caminhos de imagens e variantes por tema
    app_providers.dart      # composição das dependências e providers globais
    app_provider.dart       # estado global de apresentação existente
    routes/                 # nomes de rotas e geração centralizada
    theme/                  # paletas, tipografia, controles e tokens visuais
  core/
    config/
    errors/
    http/
    storage/
  shared/
    widgets/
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
    startup/
      pages/
```

- Criar features por domínio ou fluxo; uma feature pode conter várias telas.
- Usar `data`, `models`, `providers`, `pages` e `widgets` conforme a necessidade.
  Não criar pastas vazias ou camadas `domain`/`presentation` sem justificativa.
- Novas páginas ficam na feature correspondente, nunca em `lib/pages` global.
- `app` compõe dependências e navegação. `core` contém infraestrutura e não deve
  depender de páginas ou features. O ApiClient recebe callbacks de sessão.
- Services encapsulam HTTP e conversão de DTOs. Providers controlam estado
  assíncrono, loading, erros e ações; widgets não criam serviços diretamente.
- Estado estritamente visual, como revelar senha, foco e animações, pode ficar
  no widget. Não duplicar regras de negócio do backend, exceto validação de UX.
- Preservar o contrato real de autenticação, armazenamento seguro e tratamento
  de 401. Não reintroduzir login mockado nem registrar tokens ou senhas.
- Configuração de ambiente fica em `core/config`; estilo visual fica no tema.
- Componentes exclusivos ficam em `features/<feature>/widgets`. Promover para
  `shared/widgets` quando houver reutilização real ou função transversal clara.
- Manter rotas centralizadas e preservar proteção de sessão e comportamento de
  voltar. Fluxos novos não podem contornar autenticação.

## Tema e consistência visual

No início de cada `build` que precisar do tema, declarar apenas as variáveis usadas:

```dart
final theme = Theme.of(context);
final scheme = theme.colorScheme;
final textTheme = theme.textTheme;
```

- Usar essas variáveis ao longo do build, evitando repetir `Theme.of(context)`.
- O tema é global para o aplicativo, mas a referência é obtida localmente no
  build. Não guardar ThemeData em singleton, variável estática ou initState:
  a interface precisa reagir a mudanças de tema e ao contexto mais próximo.
- Antes de criar uma tela, consultar o tema, tokens e componentes existentes.
- Usar `AppImages` para caminhos de imagens; selecionar variantes da marca pela
  luminosidade efetiva do tema, sem duplicar a composição da página.
- Usar o AppProvider para escolher o modo; a preferência é restaurada antes do
  primeiro frame e persistida separadamente da sessão. Logout não a apaga.
  Flags de disponibilidade são apenas de código. Desabilitar uma escolha manual
  não restringe as paletas usadas por Sistema; manter ao menos um modo habilitado.
- Os métodos de alteração retornam Future<bool>. Tratar falhas de persistência
  sem desfazer a escolha em memória nem bloquear a inicialização do aplicativo.
- Na implementação da fundação visual, centralizar cores semânticas, tipografia,
  espaçamentos, raios e durações em `app/theme`. Usar ThemeExtension para valores
  específicos do MoveMind que não se encaixem em ColorScheme/TextTheme.
- Telas novas devem consumir os tokens e componentes definidos. Quando faltar
  um padrão recorrente, defini-lo centralmente no escopo da tela; não espalhar
  cores literais ou medidas repetidas. Medidas exclusivas de composição podem
  permanecer locais quando justificadas.
- Preservar identidade, conteúdo e ações entre claro e escuro. A expressão visual
  de cada tema deve seguir as referências aprovadas, sem inversão automática.
- Prever safe areas, teclado, rolagem, texto ampliado, foco, semântica acessível e
  alvos de toque de pelo menos 48dp. Tratar estados de loading, erro, vazio e
  sucesso conforme o fluxo. Evitar múltiplos envios.
- Referências UB/Cupons orientam organização e práticas; identidade e assets são
  próprios do MoveMind.

## Shells

Shell é a estrutura compartilhada por um grupo de telas, não uma nova camada de
negócio nem um componente obrigatório para toda página.

- `AuthShell`, quando necessário, fica em `features/auth/widgets`: estrutura
  comum de autenticação, marca, fundo e comportamento do formulário/teclado.
- `AppShell`, quando implementada a navegação autenticada, fica em `app/shell`:
  estrutura de destinos principais, barra de navegação e medidas dos seus insets.
- Fluxos focados, como registrar água, podem abrir uma rota sem a barra principal,
  usando Scaffold ou AppScaffold. Só criar outro shell se houver padrão recorrente.
- Evitar um shell por tela e um shell único com condicionais de todas as telas.
  A barra principal pertence ao AppShell; não duplicá-la em cada feature.
- O AppScaffold atual é apenas um wrapper de Scaffold com AppBar e SafeArea.
  AuthShell e AppShell ainda não foram implementados; surgirão com os protótipos.

A Home é o único destino autenticado com navegação visual nesta entrega. Seu
widget `HomeNavigation` mantém Hoje selecionado e explica os destinos pendentes
por popup, sem avisos de disponibilidade na tela. Perfil abre `home_profile_dialog`
para sair da conta ou acessar a prévia debug quando habilitada. O topo contém
logo e notificações; a atualização acontece por gesto, retry ou ao retomar o app.
Ao implementar outro destino principal real, mover a estrutura para um AppShell
compartilhado.

## Fluxo de implementação das telas

Para o processo enxuto e a organização das referências, consulte
[`design/SCREEN-IMPLEMENTATION-WORKFLOW.md`](design/SCREEN-IMPLEMENTATION-WORKFLOW.md).
Em telas simples já autorizadas, não exigir uma etapa formal de proposta;
esclarecer apenas decisões pendentes que possam mudar o resultado.

1. Ler a print aprovada, o prompt correspondente em `design/stitch-prompts` e o
   código atual. Analisar uma tela ou um pequeno fluxo relacionado, incluindo
   claro/escuro quando disponíveis.
2. Apresentar proposta proporcional à complexidade: feature, componentes a
   reutilizar/criar, estado, navegação, assets e contratos necessários.
3. Apontar divergências entre print e prompt e separar dados demonstrativos de
   dados reais. Validar contratos antes de integrar; não inventar funcionalidades.
4. Implementar o escopo autorizado. Uma autorização explícita já dada dispensa
   nova confirmação rotineira; esclarecer somente decisões realmente pendentes.
5. Validar código e comportamento; informar separadamente a validação visual em
   emulador/dispositivo. Atualizar documentação quando a estrutura mudar.

Fluxos prioritários: autenticação, onboarding, perfil/metas, Home diária, água,
sono, refeições, medicamentos/lembretes e insights. Criar estruturas conforme
cada fluxo for implementado, mantendo coerência com o TCC.

## Verificação e preservação do trabalho

- O fluxo acordado mantém `main` como branch principal do mobile e `master` no backend.
- Commits e pushes autorizados vão para `lucas`, preservando a branch principal.
- Abrir um pull request de `lucas` para `main` no mobile exige confirmação explícita do usuário.
- Consultar git status antes de editar e preservar alterações existentes.
- Não fazer commit automaticamente.
- Executar `flutter analyze --no-pub` após mudanças de código quando o ambiente
  estiver disponível, e testes relacionados a sessão, rotas e comportamento.
- Usar `flutter pub get` quando houver necessidade de resolver dependências;
  não atualizar dependências como efeito colateral de uma refatoração.
- Evitar testes que apenas reproduzem a estrutura visual. Conferir layout,
  teclado, temas e texto ampliado em emulador/dispositivo na etapa visual.
- Se uma ferramenta estiver bloqueada, informar a limitação e a validação pendente.
