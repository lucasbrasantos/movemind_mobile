# Insights no mobile

A aba **Insights** e o botão **Ver evolução** da Home abrem a mesma visão geral. A primeira consulta ocorre ao abrir a aba. O período inicial é **7 dias**; **Hoje** e **30 dias** usam os limites civis retornados pela API. Os cards de Água e Sono já mostram as médias reais. Os detalhes desses hábitos são a próxima etapa.

## Alimentação

- Abrir o card leva ao detalhe sem a barra inferior. O período inicial vem da visão geral, e a métrica inicial é Energia.
- Nos períodos de 7 e 30 dias, o gráfico mostra uma posição por dia. O traço indica ausência de refeição, o ponto indica refeição sem valor conhecido para o nutriente e a barra baixa indica zero conhecido. Em larguras menores ou 30 dias, é possível percorrer as datas horizontalmente.
- A linha de meta representa um alvo diário constante. Com metas variáveis, o alvo aplicável aparece na seleção do dia. A média indica o número de dias com valor informado e mantém os avisos de parcialidade e estimativas.
- Tocar numa data seleciona a barra e atualiza o botão do dia. O botão abre um detalhe com proteínas, energia ou o nutriente escolhido, por refeição e por alimento. Em **Hoje**, as refeições aparecem primeiro, sem o gráfico do período.
- A lista de fontes mostra as maiores contribuições retornadas pela API. O detalhe diário percorre as páginas do Histórico para buscar as refeições desse dia e preserva as contribuições dos itens gravados. **Ver refeições no histórico** abre uma consulta temporária e mantém o filtro lembrado do Histórico.

## Integração

O `InsightsStore` mantém o período da aba e descarta leituras antigas após trocar o filtro ou a sessão. O detalhe mantém sua própria seleção enquanto está na pilha de navegação. A aba atualiza ao voltar a ficar ativa, ao retomar o app ou por gesto de atualização. Falhas de leitura oferecem nova tentativa.

O `InsightsService` usa `ApiClient` autenticado e os endpoints de [Insights do backend](../../movemind_backend/MoveMind/docs/INSIGHTS.md). Para o dia, reutiliza `MealService.list` com início e fim iguais. Cálculos e metas do resumo, gráfico e fontes vêm do backend. O Flutter formata os valores e posiciona os elementos do gráfico.

Referência visual: [Insights e Alimentação em Dark](../design/references/screens/insights/insights-alimentacao-dark.png).
