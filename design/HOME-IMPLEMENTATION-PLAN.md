# Home diaria — guia da implementacao

## Objetivo e referencias

Substituir a Home provisoria por uma Home diaria em uma unica composicao Flutter
para Dark e Light, alimentada por dados reais da API. Preservar autenticacao,
onboarding, rotas protegidas e preferencia de tema. Este documento e um handoff;
as cinco capturas em `design/references/screens/home/` sao referencias, nao assets
do aplicativo.

- `home-1.png` e `home-2.png`: duas composicoes Dark do estado com dados. A
  recomendacao inicial e usar `home-2.png` como base funcional (acoes e resumo
  mais legiveis), aproveitando de `home-1.png` apenas detalhes visuais que nao
  mudem a arquitetura. Confirmar essa escolha com o usuario antes de codificar.
- `home-first-access.png`: estado sem registros.
- `home-loading-state.png`: estado de carregamento.
- `home-offline-mode.png`: referencia para falha de atualizacao, nao autorizacao
  para salvar registros offline ou afirmar uma ultima sincronizacao inexistente.
- `design/stitch-prompts/01-home/home-light.md` e
  `design/stitch-prompts/07-states/home-empty-error-dark-light.md`: direcao
  conceitual. Em divergencias, alinhar com o usuario antes de mudar regras.
- A foto do hero ja existe em `assets/images/drinking-water-1.png` e seu caminho
  deve ser centralizado em `AppImages`. Conferir se a resolucao atende ao recorte.

## Dados e regras

O backend e a fonte de verdade para regras, metas, datas e percentuais. Conferir
os DTOs e o envelope HTTP atuais antes de criar modelos no Flutter.

- `GET /api/v1/me/prioridades` retorna `tipos` (`agua`, `sono`). Prioridades
  selecionadas devem aparecer no resumo da Home; ordenar/destacar essas
  features. Uma prioridade nao cria meta. Para conta antiga sem prioridades,
  definir com o usuario um fallback visivel em vez de esconder toda a Home.
- `GET /api/v1/me/registros/agua/resumo-diario?data=...` informa consumo e
  `periodoMeta` (inicio, fim, periodicidade, alvo, realizado, percentual,
  indicador de meta configurada/padrao). Valores de agua estao em mL; converter
  apenas para apresentacao. Nao rotular meta semanal ou mista como diaria.
- `GET /api/v1/me/registros/sono/resumo?inicio=...&fim=...` informa sono e
  `periodosMeta`; valores de periodo estao em minutos. Registros de sono sao
  associados pela API a data de inicio. Respeitar o periodo e nao inventar uma
  meta diaria quando a API a retorna nula.
- As metas padrao e a proporcionalidade de vigencias ja sao calculadas na API.
  Nao recalcular alvo, percentual, semana domingo–sabado ou fallback no mobile.
- Os chips de **preferencias de uso** do perfil estao salvos, mas ainda nao tem
  regras de comportamento. Nao usa-los como prioridades nem fazer inferencias
  sobre lembretes ou horario. Definir essas regras numa etapa especifica.
- Os numeros e textos demonstrativos dos prints (64%, 3 de 5 acoes, 1,2 L,
  2,5 L, 7h20, nome Lucas) nao sao dados reais. O progresso geral do hero
  requer uma definicao de negocio/contrato antes de ser exibido.

## Sequencia enxuta

1. Validar com o usuario a composicao-base e quais acoes da primeira entrega
   realmente terao destino. Refeicoes, notificacoes, Insights e destinos da
   barra inferior ainda nao possuem fluxo mobile concluido; nao deixar botoes
   que aparentem funcionar sem acao. Registrar rapido de agua pode usar a API
   existente, mas exige definir a UX da acao nesta etapa.
2. Integrar um service e um provider da feature Home aos endpoints de
   prioridades e resumos, usando `ApiClient`, o token e o tratamento de 401
   existentes. Testar troca de conta, refresh e carregamentos concorrentes.
3. Compor header, hero, cards e resumo com os tokens atuais em Dark/Light.
   Criar `AppShell` somente para uma estrutura de navegacao realmente
   compartilhada. Deixar Liquid Glass da navegacao/AppBar para acabamento
   especifico, com contraste e desempenho verificados.
4. Tratar loading, primeiro dia sem registros, falha de rede/5xx e retry. O
   primeiro dia depende dos registros, nao do marcador de onboarding. A
   ausencia de dados nao e erro. Sem cache local, a falha de rede mostra
   indisponibilidade e retry; nao apresentar dados antigos como sincronizados.
5. Fechar as acoes autorizadas e a navegacao real, mantendo debug preview e
   logout acessiveis. Evitar expandir a API apenas para reproduzir mockups.

## Pronto quando

- Hidratação/Sono priorizados aparecem conforme a conta e os valores vêm dos
  resumos reais; metas diarias, semanais, mistas e padrao têm rotulos corretos.
- Empty/loading/erro/retry, 401 e troca de conta nao misturam dados ou revelam
  telas protegidas. Sem porcentagem falsa ou promessas de offline inexistentes.
- Uma composicao compartilhada por Dark e Light, em 360 e 390 dp, com safe area,
  texto ampliado,
  semantica, alvos >=48 dp e reducao de movimento.
- `flutter analyze --no-pub`, testes comportamentais e build Android debug
  passam. Conferencia visual em dispositivo e iOS sao reportadas separadamente.

## Entrega alinhada e implementada

O alinhamento aprovado adotou `home-2.png` como composição principal, com apoio
visual de `home-1.png`, somente resumos e nenhum formulário de registro nesta
entrega. Os destinos ainda pendentes abrem o aviso **Ainda não implementado**
ao toque, sem etiquetas de disponibilidade na tela. Água/Sono e o CTA do hero
levam ao resumo dentro da Home; Hoje leva ao início da página. Sem prioridades salvas,
Água/Sono aparecem como sugestões explícitas, sem alterar a conta.

`HomeService`, modelos tipados e `HomeStore` estão em `features/home`. O provider
usa a sessão existente, evita refresh simultâneo e descarta dados/respostas ao
sair, expirar a sessão ou trocar de conta. `/api/v1/me` fornece o nome real da
conta, inclusive na restauração de sessão. O dia da Home vem do resumo de água
sem data; Sono usa esse mesmo dia no pedido. Essa leitura de água ocorre mesmo
em contas que priorizam só Sono, mas seu card e resumo ficam ausentes.
O tratamento de 401 do `ApiClient` confere o token enviado contra o atual antes
de expirar a sessão, impedindo que uma resposta da conta anterior encerre a nova.

Os períodos de meta e percentuais vêm diretamente dos DTOs, com conversão apenas
para apresentação. Sono informa a associação pela data de início. A ausência
de registros usa as contagens dos hábitos visíveis. Refresh remove os valores
anteriores; falha exibe indisponibilidade/retry, sem sincronização ou cache
anunciado. Dispensar o aviso preserva uma ação de nova tentativa. Atualização
por gesto, nova tentativa e ao retomar o app usa a mesma integração.

A composição consome tema, fontes, assets e tokens existentes, com acentos de
água/sono, safe areas, rolagem e redução de movimento. Texto ampliado adapta
cards e barra inferior; os destinos preservam rótulos semânticos e tooltips.
O widget de navegação permanece na feature até existir outro destino real que
justifique um AppShell. O topo contém apenas logo e notificações; Perfil abre
um modal temporário com saída da conta, fechamento e prévia debug quando
habilitada. A navegação compacta usa fontes de 12 sp, ícones de 22 dp e alvos
de toque de pelo menos 48 dp, preservando safe area, semântica e tooltips.

### Verificação desta entrega — 2026-10-02

- Checkout mobile inclui `370424c`; ambos os repositórios estão disponíveis.
- `flutter analyze --no-pub`: sem apontamentos.
- `flutter test --no-pub --concurrency=2`: 157 testes aprovados, incluindo 36
  novos testes de integração/estado da Home e comportamento da página. A suíte
  mantém cobertura de autenticação, onboarding, tema e proteção de rotas.
- `flutter build apk --debug --no-pub`: aprovado; APK em
  `build/app/outputs/flutter-apk/app-debug.apk`.
- Leituras do novo `HomeService` contra a API/SQL Server isolados: login, usuário,
  prioridades, água, sono, identidade, datas/períodos e proteção sem token (401)
  conferidos. Nenhum registro, meta ou prioridade foi alterado nesse teste.
- Prévias de widgets inspecionadas com dados de teste: Dark/Light, 360/390 dp,
  texto 1,0/1,8 e estados de loading, vazio e falha. Alvos de toque e rótulos
  foram verificados por testes de acessibilidade. Essa etapa não equivale à
  conferência visual em emulador/dispositivo, que permanece pendente.
- iOS não foi compilado/executado: o ambiente Linux não dispõe de Xcode.
- Backend, configurações locais, dependências e lockfiles preservados. Nenhum
  commit ou push da implementação foi feito na entrega inicial de 2026-10-02.

### Verificação dos ajustes da Home — 2026-10-03

- `flutter analyze --no-pub`: sem apontamentos.
- `flutter test --no-pub --concurrency=2`: 159 testes aprovados. Inclui atualização
  por gesto durante carregamento e com pedidos concorrentes, falha/retry, modal
  de Perfil, cancelamento, logout, 401, prévia debug e proteção de rotas, além da
  cobertura existente de prioridades, períodos de meta, autenticação, onboarding
  e temas.
- Layout e acessibilidade da Home e do modal conferidos por testes de widgets
  em Dark/Light, 360/390 dp e texto 1,0/1,8. Alvos de toque >=48 dp e rótulos
  acessíveis aprovados; essa validação não equivale à execução em dispositivo.
- `HOME_RENDER_DIR` exporta somente `home-dark-full.png` e `home-light-full.png`
  em 390 dp. Capturas inspecionadas e enviadas nos emails de cada etapa, sempre
  com dados de teste identificados, sem representar dados reais da conta.
- Validação visual em emulador/aparelho continua pendente. iOS não foi
  compilado/executado: o ambiente Linux não dispõe de Xcode.
- APK e ngrok foram dispensados pelo usuário nesta rodada; o build Android debug
  da entrega inicial não foi repetido para estes ajustes.
- A preparação e os ajustes têm commits separados publicados na `lucas`.
  Mobile mantém `main` e backend mantém `master`; abrir PR exige confirmação.

## Ambiente do Codex Cloud

Os repositorios sao independentes: `movemind_mobile` e `movemind_backend`
(a solucao .NET fica em `MoveMind/` no repositorio backend). Selecionar ambos
no ambiente Cloud e confirmar o commit/branch carregado. Commits locais nao
aparecem no Cloud ate o usuario executar `git push`.

- O mobile inclui `.env` como asset, mas esse arquivo e ignorado pelo Git.
  Criar uma copia temporaria de `.env.example` no ambiente de build e ajustar
  `API_BASE_URL` para um endereco **acessivel do lugar onde o cliente roda**.
  `10.0.2.2:5013` e apenas para emulador Android; `localhost` so serve quando
  cliente e API compartilham o mesmo host/container. Nunca gravar segredos na
  `.env` do app nem commitar a copia temporaria.
- A API usa .NET 8, SQL Server, JWT e aplica migrations/seed ao iniciar. Build
  e testes que nao usam banco podem rodar sem SQL Server. Para testes HTTP reais,
  usar banco descartavel/isolado com conexao e chave JWT de desenvolvimento;
  nao apontar migrations automaticas a um banco pessoal/produtivo. Nao e
  necessario exportar o banco local se a tarefa for apenas UI com mocks.
- O ambiente precisa de Flutter/Dart e .NET SDK 8 para verificar ambos os
  projetos. Verificar disponibilidade de Android SDK antes de exigir APK;
  ausencia de emulador nao prova falha do layout. Configurar acesso de rede
  somente para dependencias/servicos realmente necessarios.

Para abrir o trabalho no chat Cloud: "Leia `design/HOME-IMPLEMENTATION-PLAN.md`
e os AGENTS.md dos dois repositorios. Antes de editar, confirme a composicao
base da Home e os destinos das acoes ainda nao implementadas. Depois implemente
por etapas, usando prioridades e resumos reais da API, valide e reporte o que
ficou pendente de dispositivo/iOS."
