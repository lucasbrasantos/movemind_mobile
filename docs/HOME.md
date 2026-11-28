# Home — acolhimento e resumo diário

Home V2 de 23/10/2026. Plano vigente: [Home, vidro e metas alimentares](../design/HOME-NUTRITION-REFINEMENT-PLAN.md).
A primeira simplificação permanece registrada em [HOME-REDESIGN-PLAN.md](../design/HOME-REDESIGN-PLAN.md).

## Composição

Cabeçalho → Alimentação → Água/Sono → Registro rápido → inspiração → última refeição.
A frase de acolhimento é neutra: “Que tal cuidar de você hoje?”. A saudação usa o primeiro
nome de exibição, incluindo nome social; sem nome, mostra somente a saudação.
O horário civil de Brasília determina Bom dia (5h–11h59), Boa tarde (12h–17h59)
e Boa noite. Um timer na próxima faixa e a retomada do app atualizam o texto.
A data das métricas continua coordenada pela API; não existe seletor Hoje/Ontem.

- **Alimentação**, em âmbar: largura inteira, anel de kcal e três barras de macros,
  com consumo/meta e percentuais retornados pela API. Proteínas em verde,
  carboidratos disponíveis em ciano e gorduras em violeta, com tokens próprios.
  “Resumo parcial”, “Inclui estimativas” e nutrientes ausentes como `—` são preservados.
  Sem alvo, trilha neutra e “Sem meta definida”; “Definir metas” abre Perfil → Metas
  alimentares. Não calcula alvos nem calorias restantes. [Contrato e editor](NUTRITION-GOALS.md).
- **Água**, em azul/ciano: volume do dia, contagem e barra do período da meta.
- **Sono**, em violeta: duração total dos sonos encerrados no dia de Brasília e barra
  da meta aplicável. Um sono das 23h30 às 7h30 conta como 8 h no dia do despertar.
  Cochilos encerrados no mesmo dia entram no total.
- **Última refeição**: somente o item mais recente do dia exibido, com descrição,
  hora, kcal e foto privada opcional. Sem foto, representação neutra do domínio;
  sem refeição, o bloco é omitido. Toque abre o detalhe existente.

Saudação e acolhimento ficam à esquerda; dia da semana/data da API à direita quando
couberem, ou abaixo com texto ampliado. Água/Sono usam medição de largura útil,
cabeçalhos, métricas, escala e negrito, com estilos compactos do tema para caberem
lado a lado em celulares de 320/360dp com texto padrão. Não há limite fixo de
336dp: texto ampliado ou valores que não caibam promovem os cards para coluna.
`MetricText` mede escala/negrito e mantém número/unidade na mesma linha, sem cortar,
usar reticências ou reduzir fontes. Valores extremos permitem deslocar somente a
métrica horizontalmente e mantêm a leitura acessível completa. O anel e as barras
alimentares também passam a coluna antes de comprimir o conteúdo.
Cards preenchidos dedicam-se aos dados; tocar o corpo abre o módulo naquele dia.
A seção Registro rápido abre Água/Refeição/Sono pelos formulários existentes.
Somente resumos recebidos com zero registros mostram uma mensagem acolhedora e
“Fazer primeiro registro”. Erro/loading/atualização pendente conservam seus estados,
sem interpretar falha como vazio. Refeições existentes com nutrientes desconhecidos
continuam mostrando `—`, completude e estimativas. Nenhuma gravação direta de volume foi adicionada.

A Home não altera prioridades nem oculta um domínio por causa delas. O painel
“Um pouco de inspiração” usa fotos locais já existentes no projeto, com paginação
manual por gesto ou indicadores. É editorial, sem autoplay, ações externas, scores
ou informações de progresso demonstrativas. A última refeição real permanece independente.
A navegação pertence ao AppShell; sino/Insights preservam os avisos existentes.

## Navbar de vidro

`AppNavigationTheme` separa transparência, blur recortado e gradiente do Registrar
dos cards. `Scaffold.extendBody` permite o conteúdo passar atrás do painel; cada
aba adiciona o inset medido da barra ao final de sua rolagem. O Registrar é um
círculo de 64dp, projetado 20dp, inteiramente dentro da área real de toque. Os demais
controles têm feedback circular de 48dp; seleção conserva ícone/texto/indicador.
Alto contraste usa superfície opaca. Tooltips e semântica preservam os nomes se os
rótulos não couberem na escala selecionada. Avisos ficam acima da barra.

## Estado e data

| Componente | Responsabilidade |
| --- | --- |
| HomeStore | Identidade, prioridades e resumos de Água/Sono; isolamento por sessão |
| MealStore | Resumo alimentar global, rascunhos e operações de alimentação |
| HomeDashboardStore | Data coordenada, alinhamento dos domínios e última refeição independente |
| RecordsStore | Históricos e mutações; consultas históricas não substituem os resumos globais |
| DomainSurface | Superfície compartilhada efetivamente usada em Home e módulos |

Água sem data fornece o dia do servidor. Se falhar, uma data validada de Alimentação
pode ancorar Sono. Sono é consultado com `inicio`/`fim` explícitos e `porFimSono=true`.
Sem referência válida, permanece indisponível. Alimentação é relida com data explícita quando necessário.
Todos os resumos publicados pertencem à mesma sessão/token/dia.

Metas diárias, semanais e mistas conservam vigência, realizado e percentual da API.
Somente o desenho é limitado a 100%; o percentual textual permanece real. Sem período
aplicável, não se inventa progresso ou meta diária a partir de uma meta semanal.

A última refeição usa o endpoint de histórico existente, `pagina=1`, `tamanhoPagina=1`,
`ordenarPor=dataHoraRegistro`, `direcao=desc` e início/fim iguais ao dia coordenado.
Resultados com dia divergente são descartados. Uma falha dessa leitura não bloqueia
os resumos. Retry da última refeição executa somente essa consulta.

## Atualização, fotos e sessão

Loading, vazio, erro e retry permanecem independentes. Refresh mantém somente snapshots
em memória da mesma sessão/dia, com indicação de atualização. Mudança de conta/token/data
limpa dados incompatíveis; respostas atrasadas não os restauram. Gravações confirmadas
invalidam leituras afetadas e o estado da última refeição. Falhas posteriores preservam
a confirmação e oferecem atualização por leitura, sem repetir gravações.

Fotos são solicitadas quando o item entra na área visível. Thumbnails têm tamanho de
decode limitado; as URLs assinadas ficam apenas na memória e podem ser renovadas enquanto
visíveis. Troca de sessão/ID invalida carregamentos antigos. Erro da foto oferece retry,
sem impedir o acesso ao detalhe. O SDK Firebase não participa dessas fotos.

## Visual e acessibilidade

`AppFeatureColors` define Água, Sono e Alimentação explicitamente. DomainSurface em
`shared/widgets` usa AppGlass (blur recortado, tinta/opacidade e borda discretas).
As superfícies sem sobreposição são agrupadas por página para reduzir o trabalho dos
filtros; a barra principal fica fora do grupo. Alto contraste troca por superfície opaca sem blur. Marca, Montserrat, Be Vietnam Pro,
paletas Light/Dark, espaçamentos e raios existentes são preservados.

Texto ampliado reorganiza o mosaico/macros. Alvos de ações têm pelo menos 48dp;
semântica e redução de movimento são verificadas automaticamente quando aplicáveis.
TalkBack falado e avaliação em aparelho físico são verificações manuais distintas.

## Validação desta etapa

Evidências da Home V2: [HOME-V2-VALIDATION.md](HOME-V2-VALIDATION.md).
A composição anterior permanece em [HOME-MODULES-VALIDATION.md](HOME-MODULES-VALIDATION.md),
sem transformar resultados antigos em evidência do novo material.
Não interpretar testes com fixtures como acesso à API, Firebase ou contas reais.
O ensaio Android usa dados sintéticos e não grava no backend/banco.

Para reproduzir:

```powershell
flutter analyze --no-pub
flutter drive --profile --no-dds --driver test_driver/home_v2_driver.dart --target integration_test/home_v2_smoke_test.dart -d <serial>
flutter build apk --release
```

O emulador deve oferecer pelo menos 430dp de largura para a matriz completa do ensaio.
O driver salva capturas Flutter 2x (sem barras do sistema) e `homev2-summary.json`
em `build/homev2-qa`. As medições de rolagem ocorrem antes das capturas.

## Próximas entregas

Foguinho, notificações, checklist de metas do dia e
reformulação dos demais formulários não fazem parte desta etapa.

## Refinamento responsivo e metas guiadas (26/10/2026)

O anel alimentar compacto mede conteúdo e metas; barras ficam ao lado quando
couberem. As escalas escolhidas pelo usuário são preservadas. Água/Sono compartilham
parâmetros compactos de espaçamento, padding e tipografia, sem cortar métricas.
Metas podem ser configuradas pelo onboarding ou Perfil, com prévia explícita.
Plano/retomada: [metas guiadas](../design/RESPONSIVE-ONBOARDING-GOALS-PLAN.md).

## Refinamento de 28/10/2026

A primeira linha da data usa a mesma baseline da saudação, com fallback em coluna
quando necessário. Registro rápido mede rótulos/escala para distribuir três, duas
ou uma opção por linha. O painel editorial mede a altura de todos os textos,
inclusive negrito e escala, antes de dimensionar suas páginas.

Registrar abre o menu radial ancorado no controle real de 64dp. O arco é substituído
por uma composição rolável das mesmas opções quando altura/escala impedirem o toque
seguro. Fundo modal, foco, voltar Android, toque fora e controle central fecham o menu.
Outros abre o sheet agrupado; Atividade Física exibe aviso de funcionalidade futura.
A rota só é aberta após fechar o radial e confirmar que a sessão ainda é a mesma.
Rascunhos, proteção de 401 e feedback após gravação permanecem nos fluxos existentes.

Retomada e evidências: [ONBOARDING-HOME-POLISH-PROGRESS.md](../design/ONBOARDING-HOME-POLISH-PROGRESS.md).
