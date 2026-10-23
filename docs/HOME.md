# Home — resumo diário de Água, Sono e Alimentação

Implementação de 22/10/2026, baseada no
[plano aprovado](../design/HOME-REDESIGN-PLAN.md). Resultados automatizados,
inspeção no emulador e verificações manuais pendentes estão separados ao final.

## Composição e ações

A Home apresenta marca, saudação/data e três cards de largura inteira, na ordem
Água → Sono → Alimentação. Os três aparecem independentemente das prioridades
salvas. As prioridades do onboarding/Perfil continuam intactas; esta entrega
não grava preferências, favoritos nem uma nova ordenação de cards.

- **Água:** volume registrado no dia, contagem e anel do período de meta.
  **Registrar água** abre o editor existente. Tocar o corpo do card abre os
  registros de Água do dia mostrado.
- **Sono:** duração e contagem pela data de início do registro, com progresso
  linear quando houver um período aplicável. **Registrar sono** abre o editor;
  tocar o corpo abre os registros filtrados. Não representa a última noite,
  qualidade de sono ou um score de recuperação.
- **Alimentação:** kcal registradas, contagem de refeições e macros consumidos
  em gramas. **Registrar refeição** abre o fluxo real de foto/manual; o corpo
  abre a revisão das refeições daquele dia. Resumos parciais e estimativas
  permanecem identificados; nutriente ausente aparece indisponível.

O hero fotográfico, atalhos duplicados, card contextual e painel de Insights
foram retirados da composição principal. A navegação continua pertencendo ao
`AppShell`: Hoje/Registros/Perfil preservam estado e rolagem, e Registrar abre
o sheet existente. Insights da barra e Notificações continuam com popup de
indisponibilidade; nenhuma funcionalidade de notificações foi acrescentada.

## Dependências e estado

| Componente | Responsabilidade |
| --- | --- |
| `HomeService` | Leitura autenticada de identidade, prioridades e resumos Água/Sono pelos endpoints existentes |
| `HomeStore` | Estados independentes de identidade, prioridades, Água e Sono; snapshots, revisão e isolamento de sessão |
| `MealStore` | Propriedade do resumo alimentar, validação do payload/data e do ciclo de leitura; mantém o fluxo real e seus rascunhos |
| `HomeDashboardStore` | Coordena as leituras e a data única dos três cards; expõe somente resumos alinhados, loading e atualização |
| `HomePage` | Composição, refresh e navegação para os destinos existentes |
| `home_habit_cards.dart` / `MealHomeSummary` | Apresentação dos estados e métricas de cada domínio |

`AppProviders` injeta `HomeDashboardStore` com as mesmas instâncias de
`HomeStore`, `MealStore` e `AuthStore`. A coordenação não agrega nutrientes nem
calcula metas no cliente. Não foram criados banco, migration, endpoint ou
biblioteca de estado novos para esta Home.

`HomeStore.refresh({force})` consulta identidade, prioridades e Água em paralelo
e consulta Sono usando uma data explícita. O store mantém `status`/`data` como
adaptadores de compatibilidade; a composição atual usa os campos e erros por
domínio, sem bloquear Água/Sono por uma falha de identidade ou prioridades.

## Data de negócio e metas

O resumo de Água sem parâmetro de data fornece o dia escolhido pela API em
Brasília. Esse dia ancora os cards. Sono recebe `inicio` e `fim` iguais à data
validada; seu endpoint sem datas não é usado como substituto, pois retorna um
intervalo padrão.

Se Água falhar, uma data válida do resumo alimentar pode ancorar a consulta
`HomeStore.loadSleepForDate`. Um snapshot antigo de Água com falha não prevalece
sobre a nova data validada. Sem data válida, Sono permanece indisponível, sem
inventar o calendário a partir do fuso local do aparelho.

O resumo alimentar usa a data retornada pelo servidor. Quando necessário,
`MealStore.loadSummary({date, force})` relê o mesmo dia de Água. O dashboard não
exibe um resumo alimentar de outro dia durante esse alinhamento. O calendário
civil é representado por componentes UTC para evitar mudanças pelo fuso/DST do
aparelho; essa representação não transforma a data em um instante UTC.

Alvo, realizado, percentual e vigência vêm da API. Metas diárias, semanais e
mistas mantêm seus próprios períodos e totais. O valor principal de Água/Sono
é o registro daquele dia; o progresso pode abranger a semana e identifica seu
período. Referências padrão são identificadas quando aplicadas. O desenho do
progresso é limitado a 100%, enquanto o texto preserva o percentual retornado.

Sem período aplicável, a métrica continua visível e o progresso é omitido.
Períodos sobrepostos não levam à escolha arbitrária de uma meta. Não há
calorias/macros restantes nem metas nutricionais: esses contratos ainda não
existem no backend.

## Loading, erros e atualização

- O primeiro carregamento e a falha de um domínio são apresentados no próprio
  card. Um resumo alimentar indisponível não esconde Água/Sono.
- Gesto de atualização, retorno ao app e retry fazem novas leituras. Um snapshot
  da mesma conta/token/dia pode continuar visível com indicação de atualização
  ou falha posterior; não há cache persistente nem modo offline.
- Ao mudar conta, token ou dia, os snapshots incompatíveis são descartados.
  Respostas atrasadas de uma revisão anterior não restauram dados antigos.
- Virada de dia considera Brasília. Respostas iniciadas antes dessa virada não
  publicam novamente o dia anterior; nova leitura resolve a data pela API.
- Uma mutação já confirmada continua confirmada se a leitura posterior falhar.
  Retry atualiza o resumo por GET, sem reenviar o registro.
- Logout/401 preservam as proteções existentes de sessão e navegação. Falha em
  leitura ou apresentação da Home não cria uma nova sessão.

## Material e acessibilidade

`HomeSurface` fica em `features/home/widgets`, compartilhado pelos três cards.
Usa as paletas e os acentos semânticos existentes de `AppFeatureColors`, com
marca, Montserrat e Be Vietnam Pro preservadas. Os tokens de `AppGlass` em
`app/theme/app_tokens.dart` controlam blur, opacidade, borda e tinta discreta.
`AppNavigation` usa o mesmo acabamento sem duplicar a barra nas páginas.

O blur tem recorte no componente. Alto contraste usa superfície opaca sem blur.
Texto ampliado reorganiza os cards/macros e preserva a fonte escolhida; ações
mantêm alvos de pelo menos 48dp. Os desenhos decorativos não substituem os
rótulos, números ou percentuais acessíveis. A verificação manual com TalkBack
permanece separada dos testes automatizados.

## Validação da entrega

| Verificação | Estado registrado |
| --- | --- |
| Testes focados de dados/estado | 67 cenários incluídos na suíte aprovada |
| `flutter analyze --no-pub` | Sem apontamentos |
| Suíte Flutter completa | 639 aprovados, 1 ignorado (ensaio opt-in com API local) |
| Android profile e inspeção das capturas | Aprovado em emulator-5554 (Pixel_10_Pro), fixtures, 8 capturas Light/Dark 100%/200%, popup e rolagem |
| Build Android | `flutter build apk --release` aprovado; APK em `build/app/outputs/flutter-apk/app-release.apk` (72,2 MB) |
| TalkBack e aparelho físico | Validação manual ainda não confirmada |

Os testes de Home cobrem 320/360/390/430dp nos dois temas, texto 100%/200%,
alvos de 48dp, nomes acessíveis e redução de movimento. Também cobrem refeições
isoladas, vazio, falhas parciais, metas semanais/mistas/padrão, percentuais acima
de 100%, nutrientes ausentes/estimados, retorno dos editores, troca de conta,
401 e respostas atrasadas. Os testes existentes dos registros verificam o sono
que atravessa meia-noite e os formulários com teclado. Não houve execução do
ensaio opt-in que grava em API real nesta entrega.

Medição de rolagem em profile, antes das capturas (emulador, fonte 100%):

| Tema | Quadros | Build médio | Raster médio / p90 | Quadros além do orçamento de raster |
| --- | --- | --- | --- | --- |
| Dark | 282 | 0,835 ms | 9,014 / 15,207 ms | 20 |
| Light | 279 | 0,802 ms | 8,771 / 14,085 ms | 15 |

Não houve quadro acima do orçamento de build. Houve picos de rasterização;
esses números não comprovam fluidez em aparelho físico nem identificam,
isoladamente, o custo do blur. A conferência manual com TalkBack, aparência
no aparelho e a rodada conjunta de aprovação visual continuam pendentes.

Não interpretar os testes de fixtures como validação com contas, registros ou
API reais. Também não comprovam comportamento de iPhone. A validação em profile
mede o ambiente Android em que o teste for executado; não equivale a desempenho
de todos os aparelhos.

Para reproduzir o ensaio Android com dados sintéticos:

```powershell
flutter drive --profile --no-dds --driver test_driver/home_redesign_driver.dart --target integration_test/home_redesign_smoke_test.dart -d <serial>
```

O ensaio percorre os três cards, verifica o popup de Notificações e captura
topo/alimentação em Dark/Light com fonte 100%/200%. O driver salva PNGs e
`home-redesign-summary.json` em `build/home-qa`. A medição de rolagem ocorre antes
das capturas e precisa ser interpretada em profile. As imagens registram a
interface Flutter renderizada no Android, em 2x por `RepaintBoundary`, sem as
barras do sistema. A superfície nativa permanece intacta durante a medição;
as capturas da árvore renderizada são feitas depois. Esses artefatos ficam
fora do Git.

## Fora desta entrega

Hoje/Ontem selecionável, lista de recentes na Home, personalização dos três
cards, metas nutricionais, streak e score geral continuam como evoluções.
Autenticação, onboarding, editores e históricos existentes não foram redesenhados
em conjunto. A linguagem poderá ser expandida por fluxo após esta Home.
