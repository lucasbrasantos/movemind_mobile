# Insights no mobile

A aba **Insights** e o botão **Ver evolução** da Home abrem a mesma visão geral. A primeira consulta ocorre ao abrir a aba. O período inicial é **7 dias**. **Hoje** e **30 dias** usam os limites civis retornados pela API. Os três cards abrem os detalhes do hábito, partindo do período selecionado.

## Recomendações

A seção **Recomendações** resume os últimos sete dias completos e mostra uma sugestão de Água, Sono e Alimentação, com atalhos para os gráficos do período. A leitura vem de `GET /api/v1/me/insights/recomendacoes`, separado dos filtros de Evolução. **Gerar relatório personalizado** aparece desabilitado com **Em breve**.

O resumo dispõe os hábitos em linhas separadas. Cada card destaca o fato retornado pela API, quando disponível, e apresenta a ação como título. Ilustrações incluídas como assets locais:

- Água — [Water Bottle Drink](https://www.svgrepo.com/svg/422971/water-bottle-drink), erix subyarko, via SVG Repo, [CC BY](https://www.svgrepo.com/page/licensing/#attribution-cc-by). Enquadramento e cor adaptados.
- Sono — [Person Sleeping in Bedroom at Night](https://freesvg.org/person-sleeping-in-bedroom-at-night), publicdomainvectors.org, via Free SVG, CC0.
- Alimentação — [Fresh Vegetable Salad in a Bowl](https://freesvg.org/fresh-vegetable-salad-in-a-bowl), publicdomainvectors.org, via Free SVG, CC0.

As sugestões podem indicar quanto acrescentar em uma pausa, quanto antecipar o horário de dormir ou quanto falta acrescentar de proteína em uma refeição. Quando faltam dados ou uma meta aplicável, o card propõe um próximo registro ou a definição de uma meta. O atalho de Alimentação abre diretamente o gráfico de Proteínas.

## Alimentação

- Abrir o card leva ao detalhe sem a barra inferior. O período inicial vem da visão geral, e a métrica inicial é Energia.
- Nos períodos de 7 e 30 dias, o gráfico mostra uma posição por dia e os valores acima das barras. A seleção também destaca o valor. O traço indica ausência de refeição, o ponto indica refeição sem valor conhecido para o nutriente e a barra baixa indica zero conhecido. Quando as datas não cabem, o gráfico mostra a instrução de deslizar e a barra de rolagem.
- A linha de meta representa um alvo diário constante. Com metas variáveis, o alvo aplicável aparece na seleção do dia. A média indica o número de dias com valor informado e mantém os avisos de parcialidade e estimativas.
- Tocar numa data seleciona a barra e atualiza o botão do dia. O botão abre um detalhe com proteínas, energia ou o nutriente escolhido, por refeição e por alimento. Em **Hoje**, as refeições aparecem primeiro, sem o gráfico do período.
- A lista de fontes mostra as maiores contribuições retornadas pela API. O detalhe diário percorre as páginas do Histórico para buscar as refeições desse dia e preserva as contribuições dos itens gravados. **Ver refeições no histórico** abre uma consulta temporária e mantém o filtro lembrado do Histórico.

## Água

- Em **7 e 30 dias**, cada barra representa o volume conhecido de um dia. Um traço indica que não houve registro. A linha aparece quando todos os dias têm o mesmo alvo e o mesmo tipo de referência. Uma referência padrão tem rótulo próprio e fica fora da contagem de metas alcançadas.
- Metas diárias variáveis são exibidas junto à seleção do dia. Para uma meta semanal, o acumulado usa a semana retornada pela API. O gráfico diário não divide a meta semanal em sete partes.
- Os gráficos de Água mostram a escala lateral em litros. **Hoje** ou **Ver detalhes do dia** abre o volume acumulado em degraus. A linha sobe nos horários reais dos registros, marca os pontos de consumo e termina no último registro. Os rótulos de acumulado se adaptam ao espaço disponível. A lista abaixo mostra os horários, volumes e observações.

## Sono

- Em **7 e 30 dias**, as faixas representam o início e o fim de cada sessão e mostram os horários dentro da barra quando há espaço. O gráfico abre com foco na noite e distingue **00h Mesmo dia** de **00h Dia seguinte**, com uma linha e sombra após a virada. As datas ficam visíveis ao deslizar. **Ver todo o eixo** enquadra a faixa completa de horários. Ao selecionar um dia, o quadro abaixo mostra os horários, a duração e a avaliação de cada sessão.
- A média usa dias com registro, pois um dia pode incluir cochilos além do sono noturno. A distribuição de como a pessoa acordou conta avaliações por sessão e separa as sessões sem avaliação.
- **Hoje** e o detalhe de um dia mostram duração, datas, horários, avaliação e observação de cada sessão. O Histórico abre pelo dia de início, inclusive quando o fim ocorre em outro dia.

## Integração

O `InsightsStore` mantém o período da aba e descarta leituras antigas após trocar o filtro ou a sessão. O detalhe mantém sua própria seleção enquanto está na pilha de navegação. A aba atualiza ao voltar a ficar ativa, ao retomar o app ou por gesto de atualização. Falhas de leitura oferecem nova tentativa.

O `InsightsService` usa `ApiClient` autenticado e os endpoints de [Insights do backend](../../movemind_backend/MoveMind/docs/INSIGHTS.md). No detalhe do dia, reutiliza as listagens dos três hábitos com início e fim iguais e percorre as páginas necessárias. Médias, séries e metas vêm do backend. O Flutter acumula os registros de água para desenhar os degraus e posiciona as faixas de sono pelos horários civis.

Referências visuais: [Insights e Alimentação em Dark](../design/references/screens/insights/insights-alimentacao-dark.png) e [Água e Sono em Dark](../design/references/screens/insights/insights-agua-sono-dark.png).
