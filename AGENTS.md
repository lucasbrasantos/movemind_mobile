# MoveMind Mobile - Orientações

## Estado atual

Aplicativo Flutter organizado por features, com Provider, http, flutter_dotenv,
flutter_secure_storage, shared_preferences e flutter_svg. Autenticação real pela API, persistência
segura de sessão, restauração inicial e logout já estão implementados.

Erros e confirmações seguem `docs/FEEDBACK.md`: ApiClient classifica origem e
preserva `code`, `payload`, `Retry-After` e `X-Request-ID`; services usam
`decodeObject/decodePayload`, providers usam FailureMessages. Não mostrar
respostas técnicas/HTML. `initializationFailed` mantém credenciais sem liberar
rotas e oferece retry/login explícito. `AppFeedback` centraliza avisos temporários
com `persist: false`; pendências continuam na tela. Recuperação alimentar exige
404 reconhecido e código da consulta, nunca apenas o status.

Cadastro por e-mail/senha, confirmação/recuperação por código e Google Android
estão em `features/auth`, com `AuthStore` e `AuthFlowPage` centralizando etapas.
`AuthShell` compartilha a composição do login. Vínculo Google exige prova recente
da conta existente; Firebase não substitui a sessão MoveMind. Configurações →
Conta → Métodos de acesso consulta senha/Google. Guia e pendências externas:
`docs/AUTH.md`. Notificações e implementação iPhone ficam para outra entrega.

Login, Startup e Sessão expirada usam composições únicas Vitalidade Imersiva
em Dark e Light. A Home diária usa saudação personalizada por Brasília, Alimentação
em largura inteira, mosaico adaptável Água/Sono e última refeição do dia, com material
discreto e a marca/cores preservadas. `HomeDashboardStore`
coordena `HomeStore`/`MealStore`, data da API e estados independentes. Prioridades
salvas não ocultam cards nem são alteradas pela Home. Guia: `docs/HOME.md`;
plano vigente: `design/HOME-NUTRITION-REFINEMENT-PLAN.md`. A primeira Home fica
registrada em `design/HOME-REDESIGN-PLAN.md`. Perfil e Configurações
integram identidade, saúde, prioridades, metas e aparência; os editores reutilizam
controles do onboarding. Água/Sono têm cadastro/edição focados, e Registros consulta
módulos individuais com filtros, paginação e exclusão confirmada (`docs/RECORDS.md`). A direção
visual está documentada em `design/stitch-prompts/`. A base global de temas
Sistema, Dark e Light, fontes locais e tokens está em `app/theme`; o seletor
visual de aparência está em Configurações.

Em 08/10/2026, o backend de alimentação foi implementado com foto privada
Supabase, fila SQL, identificação Gemini, catálogo TBCA, revisão/confirmação e
histórico nutricional. O `movemind_temp1` recebeu 5.869 alimentos. Contratos e
exemplos estão no [guia do backend](https://github.com/lucasbrasantos/movemind_backend/blob/lucas/docs/ALIMENTACAO-BACKEND.md)
e na coleção `postman/` daquele repositório. O fluxo mobile real está descrito
em `docs/MEALS.md`; a simulação separada não chama esses endpoints. Consultar
o contrato real antes de evoluir esse fluxo.
Medidas são em gramas; nutrientes manuais são opcionais por 100 g. Sugestões
persistidas não se atualizam após importar mais alimentos: um novo teste exige
novo upload/UUID. Chaves dos provedores ficam somente no servidor.

Em 20/10, o plano de alimentação em `design/MEALS-IMPLEMENTATION-PLAN.md` compara
as cinco referências Dark com o backend V2.1. Principal TBCA, estimativa válida
e revisão necessária são estados por item; não desviar todo o prato por baixa
confiança nem apresentar fonte TACO/Open Food Facts ainda não implementada.
Registrar/Análise da Etapa 1 foram validadas pelo usuário. A Etapa 2 conecta
Home/Registrar/Registros à API real, com revisão por item, catálogo/manual,
prévia, confirmação recuperável, detalhe, edição histórica e exclusão.
`MealStore` controla o fluxo real e um rascunho protegido por usuário.
Logout explícito limpa o rascunho; expiração de sessão permite retomada protegida.
`MealFlowStore` continua apenas na simulação de Configurações → Conta,
sob `MEALS_PREVIEW_ENABLED=true` exclusivamente em debug.
Guia real: `docs/MEALS.md`; guia da simulação: `docs/MEALS-PREVIEW.md`.
O setup iPhone/Windows, validado por USB em 10/10, está em `docs/IOS-XCROSS.md`;
Wi-Fi completo permanece pendente. Configurações de IDE não carregam credenciais.

Para conferir telas sem alterar autenticação, builds debug aceitam
`DEBUG_SCREENS=true` e `CURRENT_SCREEN=1` (Sessão expirada) ou `2` (Startup)
no `.env`. A prévia é acessada em Perfil → Configurações → Conta e não entra em release.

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
    shell/                  # Hoje/Registros/Perfil e barra compacta compartilhada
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
      widgets/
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
    records/                # histórico, store compartilhado, sheet e controles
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
    meals/                  # fluxo real, captura e simulação debug separada
      data/
      models/
      providers/
      pages/
      widgets/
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

- `AuthShell` fica em `features/auth/widgets`: estrutura
  comum de autenticação, marca, fundo e comportamento do formulário/teclado.
- `AppShell`, quando implementada a navegação autenticada, fica em `app/shell`:
  estrutura de destinos principais, barra de navegação e medidas dos seus insets.
- Fluxos focados, como registrar água, podem abrir uma rota sem a barra principal,
  usando Scaffold ou AppScaffold. Só criar outro shell se houver padrão recorrente.
- Evitar um shell por tela e um shell único com condicionais de todas as telas.
  A barra principal pertence ao AppShell; não duplicá-la em cada feature.
- O AppScaffold atual é apenas um wrapper de Scaffold com AppBar e SafeArea.
  AppShell estrutura Hoje/Registros/Perfil; AuthShell é reutilizado por login,
  cadastro, confirmação, recuperação e complemento de nome Google.

O `AppShell` em `app/shell` possui a única `AppNavigation` de vidro. Hoje,
Registros e Perfil têm seleção real e preservam estado/rolagem; os dois últimos carregam
no primeiro acesso. Tocar Hoje já selecionado leva ao topo; voltar de Registros
ou Perfil retorna à Home.
Configurações e os três editores são rotas protegidas sem barra inferior, que
retornam ao Perfil. Logout/prévia debug ficam em Conta, em Configurações.
Logout/401 e troca de token descartam também rotas e dialogs da sessão anterior.

Perfil usa `ProfileService`/`ProfileStore` com contratos distintos de GET/PUT.
Saúde envia o snapshot completo; metas vigentes/agendadas vêm da classificação
da API e cada PUT altera um hábito. Não ajustar datas históricas silenciosamente
nos editores do Perfil. Rascunhos não compartilham o estado do onboarding.
Um PUT confirmado seguido de falha de leitura mostra um aviso de atualização,
sem indicar que a gravação falhou; a nova tentativa realiza somente GET.
Salvar força uma nova consulta da Home, descartando GETs iniciados antes do PUT.
Não adicionar cálculo de metas, gravação offline ou campos cadastrais sem contrato.

Registrar abre o menu radial do AppShell; Outros abre `QuickRecordSheet`; ambos fecham antes da rota focada
Água/Sono e volta à origem. `RecordsStore` compartilha histórico/operações e usa
`WaterService`/`SleepService` com ApiClient. Respostas de outra sessão/token são
descartadas. Após mutação confirmada, invalidar GETs anteriores, reler histórico
visitado e forçar Home. Falha posterior de leitura não desfaz a confirmação;
retry executa somente GET. POST não confirmado oferece consulta acima do rascunho,
sem reenvio automático. Desfazer Água exclui apenas o ID confirmado.

Registros é um menu de Água/Sono/Alimentação. Cada módulo abre rota própria sem barra
inferior e preserva filtro/rolagem em um RecordsFeed por domínio. Uma consulta aberta
pela Home ou recuperação usa feed temporário, sem alterar o filtro lembrado. Resumos
históricos ficam no feed e não substituem HomeStore/MealStore. Em períodos com mais de
um dia, mostrar lista/contagem da API, omitindo o resumo diário. DomainSurface só foi
promovida a shared após reutilização real. Fotos privadas carregam na área visível,
com proteção por sessão, sem persistir URLs assinadas.

`FocusedEditorFrame` em shared/widgets atende os editores de Perfil/Água/Sono;
`ProfileEditorFrame` mantém a compatibilidade dos editores existentes. Datas de
registros usam componentes civis de Brasília, representados em objetos UTC para
não sofrerem DST do aparelho; isso não as torna instantes UTC. Serializar sem Z,
preservando o timestamp original se não editado. Duração confirmada e períodos
são retornados pela API. Localizações Flutter pt-BR cobrem seletores nativos.

Fotografia editorial de Água é um asset original em `AppImages.waterEditorial`.
Anel do editor de Água usa percentual da API; órbita do editor de Sono é
decorativa, sem meta/score. Na Home, Água/Sono usam progresso linear do
período real, sem criar score ou chamar o total de última noite. O anel é alimentar.
Texto ampliado reorganiza o conteúdo, sem reduzir a fonte escolhida.

Notificações, Privacidade e destinos pendentes da barra explicam a
indisponibilidade por popup ao toque, sem switches nem rótulos na composição.
O topo da Home contém logo, saudação/data e notificações; atualiza por gesto,
retry ou retomada. Home e módulos usam `DomainSurface` em shared e `AppGlass`, com blur recortado
e superfície opaca em alto contraste. `AppFeatureColors.meal` preserva o âmbar
em Home, menu, histórico e seleção de registro. Outras telas mantêm os controles tonais.

Home V2 usa Água azul/ciano, Sono violeta e Alimentação âmbar. Proteína, carboidrato
e gordura têm tokens próprios. O verde institucional continua em ColorScheme.tertiary.
`MetricText` não divide número/unidade nem reduz a escala; conteúdo extremo tem
rolagem horizontal localizada. O mosaico mede valores, fontes, escala e negrito.
`AppNavigationTheme` separa vidro da navegação dos cards; `extendBody` e padding
final por aba preservam a área sob a barra. Registrar64dp projeta20dp com alvo real.

`NutritionGoalsStore` e `FoodGoalsEditorPage` tratam quatro metas diárias opcionais,
vigência e versão do agregado. Contrato em `docs/NUTRITION-GOALS.md`. Não forçar esse
recurso no GoalInput/MetaHabito legados; o onboarding usa o recurso alimentar próprio. PUT exige os quatro campos
explícitos (null remove); não repetir gravação incerta/conflitante automaticamente.
Refresh após confirmação altera somente leituras, preserva refeições/fotos/rascunho,
filtros/rolagem e última refeição. Percentuais alimentares vêm do servidor.

Água fornece o dia civil da API. Se falhar, Sono pode usar a data validada do
resumo alimentar; não consultar Sono sem datas como substituto, pois o endpoint
retorna um intervalo padrão. O dashboard só publica resumos alinhados ao mesmo
dia. Metas/percentuais vêm do backend e mantêm período e referências padrão;
sem período aplicável, mostrar a métrica sem inventar progresso. Nutrição mostra
totais/estimativas/completude, sem calorias restantes ou metas ainda inexistentes.
Refresh preserva snapshots somente na mesma sessão/dia e informa atualização ou
falha posterior; mudança de conta/token/dia descarta dados e respostas antigas.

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


## Metas guiadas (26/10)

Onboarding e Perfil usam cards expansíveis com rascunhos separados. Água/Sono
oferecem presets diários (2 L/8 h iniciais), sem gravação automática ou alteração
de metas semanais/datas históricas. Alimentação participa das prioridades e pode
ser configurada manualmente ou por prévia autenticada de manutenção Henry 2005.
O cálculo fica no backend. `NutritionSuggestionStore` é transitório por formulário;
idade/parâmetro/atividade não pertencem ao cadastro nem ao armazenamento local.
`OnboardingStore` protege sessão/geração e reconcilia gravações incertas por GET,
sem repetir PUT confirmado. Nova sessão recebe nova pilha de onboarding.
Home mede valores/cabeçalhos para o mosaico compacto em 320/360dp, preservando
escala e fallback em coluna. Ver docs/NUTRITION-GOALS.md e o plano de retomada
em design/RESPONSIVE-ONBOARDING-GOALS-PLAN.md. Não adicionar novos nutrientes,
foguinho ou comportamento iPhone nesta entrega.

## Refinamento de onboarding e registro (28/10)

OnboardingWelcome mantém Começar fora da rolagem e adapta a imagem à altura real;
texto ampliado pode rolar o conteúdo. HealthFields compartilha sugestões de objetivo,
preferências visuais e campos multilinha com o Perfil, preservando os IDs/contratos.
GoalAccordionCard distingue Selecionada no rascunho de Ativa/Agendada persistida.
Na Home, cards preenchidos não repetem Registrar; somente vazio comprovado oferece
primeiro registro. HomeQuickRegister e o radial usam AppShell para abrir os mesmos
fluxos, com guarda de sessão e prevenção de abertura simultânea. Menu radial mede o
controle no Overlay do Navigator; escala/altura restritas usam composição acessível.
HomeInspiration tem imagens locais, paginação manual e altura medida; não é fonte de
recomendações personalizadas nem altera dados. Atividade Física é somente aviso futuro.
