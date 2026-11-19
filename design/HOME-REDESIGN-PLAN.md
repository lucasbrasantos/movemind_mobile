# MoveMind — simplificação da Home e evolução visual do app

> Registro histórico da primeira simplificação. A composição atual evoluiu na
> [Etapa 2 — Home e módulos individuais](HOME-MODULES-IMPLEMENTATION-PLAN.md).


Data: 22/10/2026. Status: Home implementada; análise estática, testes, ensaio
Android profile e build Release concluídos. Validação manual no aparelho e
aprovação visual conjunta pendentes. O restante do app segue em outras entregas.

Este documento preserva o diagnóstico e as decisões do planejamento aprovado.
Após a aprovação, o usuário autorizou implementar a composição diretamente no
Flutter; mockups separados deixaram de ser condição para iniciar essa etapa.
Arquitetura efetiva e evidências da entrega: [docs/HOME.md](../docs/HOME.md).

## 1. Objetivo e decisões alinhadas

A Home deve permitir entender o dia e iniciar um registro com pouca leitura.
Água, Sono e Alimentação terão importância equilibrada, com desenho próprio
para cada domínio. A estrutura deve acomodar funcionalidades futuras sem
transformar a primeira tela em uma coleção crescente de painéis detalhados.

O usuário confirmou:

- Começar com o resumo equilibrado dos três domínios.
- Cada card terá uma característica visual própria.
- Reduzir fotografias e decorações, preservando marca e cores do MoveMind.
- Usar superfícies mais neutras e glassmorphism discreto.
- Planejar primeiro a Home; os demais fluxos serão aprimorados depois.

Proposta de produto: a Home responde **como está meu dia?**; Registros responde
**o que registrei?**; os formulários respondem **como adicionar ou corrigir?**.

## 2. O que as referências oferecem

As três imagens enviadas estão preservadas em
`references/screens/home-redesign/`. São referências de composição, não assets
para incluir no app. Seus números e dados são demonstrativos.

| Referência | Aproveitar | Não trazer automaticamente |
| --- | --- | --- |
| 01 — widgets e água | Um dado principal por módulo, progresso legível, identidade de cada domínio | Grade de muitos widgets, editor de widgets, atalhos que gravam volumes sem passar pelo fluxo existente, compartilhamento/relógio |
| 02 — resumo de saúde | Leitura vertical rápida, cartões compactos, rótulo + valor + unidade, detalhe acessado por toque | Indicadores de saúde que o MoveMind não coleta e uma lista extensa de categorias na primeira tela |
| 03 — painel nutricional | Números claros, superfícies escuras discretas, hierarquia entre resumo e recentes | Nutrição dominando toda a Home, calorias/macros restantes sem metas reais, três pequenos cards/anéis de macros, streak demonstrativo |

O principal ganho dessas referências vem da hierarquia, do espaço e da redução
de informação repetida. O vidro deve apoiar essa clareza.

## 3. Diagnóstico anterior à refatoração

Antes desta entrega, `lib/features/home/pages/home_page.dart` montava:
cabeçalho → hero fotográfico → atalhos → card contextual → resumo Água/Sono →
insight → resumo alimentar.

Problemas observados naquele diagnóstico:

1. O hero ocupa bastante espaço antes das métricas e possui ação que apenas
   rola até outro bloco da mesma tela.
2. Água/Sono repetem valores em atalhos e resumo; três caminhos conduzem ao
   mesmo resumo, com pouco ganho de informação.
3. Alimentação já está integrada, mas aparece após conteúdo editorial e ações
   indisponíveis.
4. `Mais` e `Insights` ocupam espaço mesmo sem funcionalidade concluída.
5. O vazio global considera Água/Sono, sem considerar uma refeição já registrada.
6. O refresh de Água/Sono limpa a composição inteira; Alimentação tem estado
   separado. Isso precisa ser tratado com uma apresentação coerente.

As imagens antigas em `references/screens/home/` são referências históricas.
Não representam uma captura atual do app executado. O plano anterior registra
a entrega antiga; a nova proposta substitui sua composição visual apenas para
esta evolução da Home.

## 4. Composição adotada

Uma coluna vertical com três cards de largura inteira. Isso permite números,
unidades e ações confortáveis no Android e deixa cada domínio ter sua composição
interna, sem uma grade rígida nem um grande hero disputando atenção.

```text
Marca discreta                         Hoje
Saudação curta / data

ÁGUA
Valor + unidade / meta do período      Anel ou recipiente
Ação contextual

SONO
Duração / contexto do registro         Lua e composição horizontal
Meta do período / ação contextual

ALIMENTAÇÃO
kcal registradas / quantidade de refeições
Proteínas · Carboidratos · Gorduras
Aviso de estimativas/parcial, quando necessário / ação contextual

[Evolução posterior] Últimos registros       Ver todos
Lista curta de eventos; histórico completo em Registros

Navegação compartilhada do AppShell
```

Na escala normal em 390 × 844dp, buscar colocar os três resumos antes de conteúdo
secundário. A altura será validada com os dados reais; não impor esse objetivo
reduzindo fontes nem cortando conteúdo com texto ampliado.

### Água: progresso e ação

- Número principal: volume registrado no dia.
- Expressão visual implementada: anel simples, sem animação de líquido contínua.
- Informação secundária: meta/progresso com o período correto.
- Acento semântico de Água já existente, refinado dentro dos tokens.
- Ação contextual abre o editor de Água; o acesso ao histórico abre os registros
  filtrados do domínio e do dia. Não adicionar POST direto de 250 mL nesta etapa.

### Sono: duração e tranquilidade

- Número principal: duração registrada, com unidade fácil de ler.
- Expressão própria: ícone de lua, duração e traço de progresso quando houver
  um período de meta aplicável. Não repetir o anel da Água.
- Acento semântico de Sono já existente, com contraste adequado por tema.
- Texto honesto sobre a data: o backend agrupa pela data de início do sono.
  Não chamar esse total de “última noite” nem criar score de qualidade/recuperação.
- Ação abre o editor de Sono; histórico mantém o filtro correto.

### Alimentação: total e composição

- Número principal: kcal registradas no dia e quantidade de refeições.
- Macros em uma linha/grupo legível, com adaptação para texto ampliado.
- Expressão própria: agrupamento tipográfico e acento alimentar. Sem três
  pequenos cards duplicando a mesma estrutura dos demais domínios.
- Mostrar “Resumo parcial” e “Inclui estimativas” quando o contrato exigir.
  Nutriente ausente aparece como indisponível, sem virar zero.
- Ação abre o fluxo real de refeição; histórico usa a revisão do dia existente.
- Sem anel de calorias restantes até existir meta nutricional no backend.

### O que deixa a Home principal

- Hero fotográfico grande e seu botão de rolagem.
- Card contextual repetindo o acesso ao resumo.
- Segundo resumo com os mesmos números já presentes nos cards.
- Cards `Mais` e `Insights` sem destino funcional.

O botão global Registrar continua abrindo o sheet compartilhado. As ações
contextuais levam diretamente ao domínio. O destino Insights da navegação foi
preservado com o popup existente, sem criar uma tela funcional.
Notificações não entram nesta implementação: se o sino permanecer no desenho,
mantém o comportamento atual de indisponibilidade.

## 5. Linguagem visual e glassmorphism

Os três cards compartilham tipografia, família de raios, espaçamento, bordas,
comportamento de toque e material. A diferença aparece na visualização do dado
e na composição interna de cada domínio. Evitar tanto três clones quanto três
miniaplicativos visualmente desconectados.

- Preservar marca, Montserrat/Be Vietnam Pro e o azul do MoveMind.
- Light: fundo mineral claro, cartões claros e contraste de texto firme.
- Dark: fundo profundo, cartões tonalizados e contornos suaves, sem brilho neon.
- Vidro sutil nos cards e/ou na navegação: transparência moderada, borda delicada
  e fundo calmo. O texto e os números permanecem sólidos.
- Se o mockup precisar de profundidade, usar uma área atmosférica discreta no
  fundo. Não distribuir fotografias e gradientes por todos os módulos.
- Priorizar um material que funcione sem blur. Acrescentar blur real somente
  nas regiões em que houver benefício visível e com recorte no componente.
- Medir o custo em Android no modo profile; a aparência de vidro não justifica
  perda de fluidez. A documentação do Flutter alerta para o custo de blur e
  recomenda limitar a área filtrada: [BackdropFilter](https://api.flutter.dev/flutter/widgets/BackdropFilter-class.html).

O material implementado usa `HomeSurface` nos três cards e `AppGlass` no tema,
com o mesmo acabamento na `AppNavigation`. O alto contraste usa superfície opaca
sem blur. Os parâmetros estão centralizados; a conferência visual e de custo
em Android está em andamento, sem ampliar esse material para todos os fluxos.

## 6. Dados e limites reais

| Informação | Situação | Consequência para o desenho |
| --- | --- | --- |
| Água, meta e percentual | Já disponíveis | Exibir o percentual da API; identificar meta diária/semanal/mista |
| Sono e meta do período | Já disponíveis | Não confundir início do registro com a noite que terminou hoje |
| kcal/macros consumidos | Já disponíveis | Exibir totais, estimativas e completude |
| Meta/restante nutricional | Não implementados | Exige decisão de negócio e backend antes de usar anéis/restantes |
| Refeições recentes e foto | Listagem e endpoint privado disponíveis | Integrar lista limitada depois; carregar somente fotos visíveis |
| Feed misto de registros | Listagens individuais disponíveis | Nova composição mobile e leitura paginada limitada; não existe feed único pronto |
| Hoje/Ontem | APIs aceitam datas | Serviço/estado mobile precisam coordenar data e respostas; fica para incremento posterior |
| Prioridades | Apenas Água/Sono | Não interpretar Alimentação como prioridade persistida nem inventar favoritos |
| Score geral, streak e insights | Sem contrato de resumo correspondente | Fora desta etapa |

Política implementada nesta Home: os três domínios aparecem, sem reordenação
automática. Isso substitui a política anterior de ocultar Água/Sono não selecionados.
As prioridades salvas permanecem intactas no backend, no onboarding e no Perfil;
personalização de visibilidade/ordem dos três cards fica para etapa própria.

A primeira composição não exige mudar o banco nem criar um endpoint novo.
Ampliar funcionalidades nutricionais/personalização será outro escopo.

## 7. Refatoração técnica delimitada

Preservar autenticação, onboarding, ApiClient, Provider, rotas protegidas,
rascunhos, históricos e o AppShell com suas abas e posição de rolagem.

- `features/home/pages/home_page.dart`: compor a nova sequência; remover os
  blocos redundantes de sua composição, sem manter o layout antigo oculto.
- `features/home/widgets`: componentes próprios para Água, Sono e cabeçalho.
- `features/meals/widgets/meal_home_summary.dart`: adaptar o resumo alimentar à
  nova linguagem, mantendo a propriedade dos dados em MealStore.
- `app/theme`: aproveitar tokens e AppFeatureColors; acrescentar somente os
  parâmetros de superfície/material que forem efetivamente usados.
- Superfície comum inicialmente no escopo que a utiliza. Promover a shared
  quando a Home e outro fluxo realmente compartilharem o componente.
- `HomeStore`/modelos: apresentar os três domínios e corrigir o vazio global.
  Não mover regras de meta/nutrição para o cliente.
- `HomeDashboardStore`: implementação efetiva da coordenação entre `HomeStore`
  e `MealStore`, com publicação dos três resumos somente quando alinhados à data.
  É injetado por `AppProviders`; a propriedade de cada domínio permanece no
  store correspondente.
- `AppNavigation`: acabamento do material sem duplicar a barra nas páginas.
- Não criar motor de widgets, configuração remota, nova biblioteca de estado
  ou arquitetura genérica para acomodar funcionalidades ainda inexistentes.

Estados e atualização:

- Loading inicial, vazio e erro por domínio, com retry de leitura.
- Data de negócio coerente nos três cards, inclusive ao atravessar meia-noite.
  Hoje vem do calendário de Brasília/contratos atuais, não do fuso do aparelho.
- A consulta de Sono usa a data retornada por Água. O endpoint Sono
  sem datas retorna um intervalo padrão, não necessariamente só hoje: não usar
  essa chamada como atalho para isolar erros. Se Água falhar, a data validada do
  resumo alimentar ancora `loadSleepForDate`; um snapshot antigo com erro não
  prevalece. Alimentação pode ser relida com data explícita para o alinhamento.
- Refresh suave mantém snapshot em memória da mesma sessão/dia com estado
  explícito de atualização; não prometer cache offline ou sincronização.
- Falha em Alimentação não deve esconder Água/Sono; evoluir o isolamento dos
  demais estados preservando as dependências reais de data e identidade.
- Resposta de outro usuário, token, dia ou revisão não pode publicar dados.
- Mutação confirmada seguida de falha na leitura continua confirmada; retry
  executa GET, sem repetir a gravação.

## 8. Etapas e acompanhamento da entrega

| Etapa | Entrega | Estado |
| --- | --- | --- |
| 1 — composição | Três cards Dark/Light no Flutter conforme o plano aprovado | Implementada; mockup separado não é etapa bloqueante |
| 2 — material | HomeSurface/AppGlass nos cards e na navegação | Implementado; conferência visual/performance em andamento |
| 3 — Home funcional | Três resumos reais, ações existentes, vazio e datas coordenados | Implementada; regressão em validação |
| 4 — acabamento e validação | Layout adaptativo, estados por domínio e atualização coerente | Testes focados de dados: 65 passaram; demais resultados em docs/HOME.md |
| 5 — expansão | Recentes limitados e, se houver necessidade validada, Hoje/Ontem | Fora da entrega atual |

Validar em 320/360/390/430dp, texto ampliado até 200%, teclado nos fluxos de
destino, TalkBack, safe areas, toque de pelo menos 48dp, contraste e redução de
movimento. Não depender só de cor para distinguir domínio ou estado.

Casos fundamentais: apenas refeição registrada; zero registros; um domínio
indisponível; nutrientes ausentes/estimados; meta semanal/mista; percentual acima
de 100%; sono atravessando meia-noite; troca de conta; 401; retorno dos editores;
resposta antiga após refresh; rolagem preservada ao alternar abas.

Na validação: executar `flutter analyze --no-pub`, testes de Home/MealStore,
rotas e sessão afetados e build Android. A verificação visual/performance em
emulador e aparelho deve ser relatada separadamente. O resultado consolidado
será registrado em [docs/HOME.md](../docs/HOME.md); não presumir aprovação dos
checks ainda em andamento nem validação manual de TalkBack/aparelho físico.

## 9. Evolução do restante do app

1. Home define a nova densidade, material e hierarquia dos números.
2. Registros e revisões do dia adotam a mesma legibilidade, preservando filtros,
   paginação, edição/exclusão e a distinção entre dado e estimativa.
3. Editores Água/Sono e fluxo real de Alimentação recebem a linguagem aprovada,
   mantendo formulários e proteções das gravações.
4. Perfil/Configurações organizam conteúdo e ações com os mesmos padrões.
5. Onboarding e autenticação recebem acabamento coerente por último, preservando
   o fluxo recém-validado de cadastro/Google e seus estados.

Cada etapa é uma entrega independente. Notificações, medicamentos, novas metas,
pontuações e personalização entram como funcionalidades próprias quando tiverem
contratos. A Home deve ganhar módulos úteis conforme existirem, sem placeholders
ocupando espaço para funcionalidades futuras.

## 10. Base conferida e limite da implementação

O diagnóstico original conferiu HomePage, HomeStore, HomeService, HomeSummary,
MealHomeSummary, MealStore, AppShell/AppNavigation, tema/tokens, DTOs de resumos,
serviços Água/Sono/Alimentação e prioridades do backend. `home-2.png` é a referência
histórica e não representa a composição nova em execução.

A implementação acrescenta HomeDashboardStore e a nova composição Flutter,
com material e estados documentados em [docs/HOME.md](../docs/HOME.md). Mantém
API/banco, autenticação, onboarding, rascunhos e destinos existentes. Não altera
configurações de ambiente nem implementa iPhone/notificações. A análise estática,
639 testes (mais um opt-in ignorado) e o ensaio em emulador profile passaram.
Resultados, capturas e limites estão no guia da Home. A conferência de TalkBack,
aparelho físico e a rodada conjunta de aprovação visual continuam pendentes;
as próximas evoluções do restante do app são entregas independentes.
