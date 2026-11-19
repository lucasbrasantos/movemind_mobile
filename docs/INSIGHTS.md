# Insights no mobile

A aba **Insights** e o botão **Ver evolução** da Home abrem a mesma visão geral. A primeira consulta ocorre ao abrir a aba. O período inicial é **7 dias**. **Hoje** e **30 dias** usam os limites civis retornados pela API. Os três cards abrem os detalhes do hábito, partindo do período selecionado.

## Alimentação

- Abrir o card leva ao detalhe sem a barra inferior. O período inicial vem da visão geral, e a métrica inicial é Energia.
- Nos períodos de 7 e 30 dias, o gráfico mostra uma posição por dia. O traço indica ausência de refeição, o ponto indica refeição sem valor conhecido para o nutriente e a barra baixa indica zero conhecido. Em larguras menores ou 30 dias, é possível percorrer as datas horizontalmente.
- A linha de meta representa um alvo diário constante. Com metas variáveis, o alvo aplicável aparece na seleção do dia. A média indica o número de dias com valor informado e mantém os avisos de parcialidade e estimativas.
- Tocar numa data seleciona a barra e atualiza o botão do dia. O botão abre um detalhe com proteínas, energia ou o nutriente escolhido, por refeição e por alimento. Em **Hoje**, as refeições aparecem primeiro, sem o gráfico do período.
- A lista de fontes mostra as maiores contribuições retornadas pela API. O detalhe diário percorre as páginas do Histórico para buscar as refeições desse dia e preserva as contribuições dos itens gravados. **Ver refeições no histórico** abre uma consulta temporária e mantém o filtro lembrado do Histórico.

## Água

- Em **7 e 30 dias**, cada barra representa o volume conhecido de um dia. Um traço indica que não houve registro. A linha aparece quando todos os dias têm o mesmo alvo e o mesmo tipo de referência. Uma referência padrão tem rótulo próprio e fica fora da contagem de metas alcançadas.
- Metas diárias variáveis são exibidas junto à seleção do dia. Para uma meta semanal, o acumulado usa a semana retornada pela API. O gráfico diário não divide a meta semanal em sete partes.
- **Hoje** ou a seleção de um dia abre o volume acumulado em degraus. A linha sobe nos horários reais dos registros e termina no último registro. A lista abaixo explica cada aumento com horário, volume e observação.

## Sono

- Em **7 e 30 dias**, as faixas representam início e fim de cada sessão no eixo de horários do dia de início. A escala comporta períodos diurnos e sessões que atravessam a meia-noite. Uma data pode ter diversas faixas, e dias sem registro aparecem separados.
- A média usa dias com registro, pois um dia pode incluir cochilos além do sono noturno. A distribuição de como a pessoa acordou conta avaliações por sessão e separa as sessões sem avaliação.
- **Hoje** e o detalhe de um dia mostram duração, datas, horários, avaliação e observação de cada sessão. O Histórico abre pelo dia de início, inclusive quando o fim ocorre em outro dia.

## Integração

O `InsightsStore` mantém o período da aba e descarta leituras antigas após trocar o filtro ou a sessão. O detalhe mantém sua própria seleção enquanto está na pilha de navegação. A aba atualiza ao voltar a ficar ativa, ao retomar o app ou por gesto de atualização. Falhas de leitura oferecem nova tentativa.

O `InsightsService` usa `ApiClient` autenticado e os endpoints de [Insights do backend](../../movemind_backend/MoveMind/docs/INSIGHTS.md). No detalhe do dia, reutiliza as listagens dos três hábitos com início e fim iguais e percorre as páginas necessárias. Médias, séries e metas vêm do backend. O Flutter acumula os registros de água para desenhar os degraus e posiciona as faixas de sono pelos horários civis.

Referências visuais: [Insights e Alimentação em Dark](../design/references/screens/insights/insights-alimentacao-dark.png) e [Água e Sono em Dark](../design/references/screens/insights/insights-agua-sono-dark.png).
