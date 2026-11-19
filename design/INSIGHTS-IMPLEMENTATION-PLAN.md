# Insights — plano de implementação

## Referências aprovadas

- [Visão geral e detalhes de Alimentação](references/screens/insights/insights-alimentacao-dark.png)
- [Detalhes de Água e Sono](references/screens/insights/insights-agua-sono-dark.png)

São sete telas na referência Dark. Preservar composição, ordem de leitura, tipografia, cores e navegação das pranchas. Usar o tema efetivo do app, incluindo a paleta clara existente, sem uma composição separada. As pranchas ilustram o layout; os gráficos em execução devem posicionar os dados pelas escalas e horários reais.

## Experiência

| Tela | O que vai aparecer |
| --- | --- |
| Visão geral | Título Insights, seletor Hoje / 7 dias / 30 dias, datas e três cards com valor e cobertura. A barra compartilhada fica com Insights selecionado. |
| Alimentação, período | Seletor de nutrientes, média e cobertura da métrica selecionada, barras diárias, referência de meta quando aplicável, dia selecionado e principais fontes no período. Energia abre por padrão; a prancha ilustra Proteínas. Fibras e Sódio ficam em Mais nutrientes. |
| Alimentação, dia | Total da métrica selecionada, meta aplicável e indicação de estimativa ou parcialidade. Refeições agrupam horário, subtotal e contribuição por alimento. Atalho abre o histórico nesse dia. Em Hoje, a leitura começa pelas refeições. |
| Água, período | Média e cobertura, barras de volume registrado, referência da meta e ação de abrir o dia selecionado. |
| Água, dia | Total, meta aplicável, gráfico acumulado em degraus e registros com horário, volume e observações existentes. Hoje usa essa mesma composição. |
| Sono, período | Duração média, cobertura, faixas de início/fim num eixo compartilhado que atravessa a meia-noite e distribuição de como a pessoa acordou. |
| Sono, dia | Duração, datas e horários de início/fim, sensação ao acordar e observação quando informadas. Se houver várias sessões, mostrar cada uma em sua própria faixa; Hoje usa a mesma composição. |

`AppShell` acrescenta Insights aos destinos reais, com carregamento no primeiro acesso e preservação de seleção/rolagem na sessão. A Home recebe um componente simples **Ver evolução**, que abre a mesma aba. Os detalhes usam rotas protegidas sem barra inferior. Voltar conserva o filtro e o ponto selecionado. Usar `RecordReviewRequest` para abrir o histórico do domínio em um dia explícito sem sobrepor o filtro lembrado. No sono, o histórico recebe a data de início.

## Regras dos dados

- Proposta para fechar os presets: Hoje é o dia civil corrente de Brasília. 7 e 30 dias são as últimas janelas de dias completos, terminando ontem. A API devolve data de referência e limites inclusivos. Assim, a média do período não cai porque o dia corrente ainda está em andamento. Avançar a janela na retomada ou atualização após a virada do dia.
- Mostrar os dias sem registro com lacuna e contar cobertura por hábito e, em nutrição, por métrica. Média diária usa os dias com valor conhecido, identifica o denominador e informa parcialidade. Zero conhecido é um valor válido. Refeição com todos os campos preenchidos não prova que todas as refeições do dia foram registradas.
- Sono pertence à data de início, segundo o histórico atual. Somar sessões para a duração do dia, preservar cada intervalo no gráfico e contar avaliações informadas separadamente. A linha do tempo deve preservar horários fora da faixa noturna, expandindo ou rolando a escala quando necessário. Sensações sem avaliação ficam separadas das respostas.
- Água usa mL como base; no gráfico em degraus, somar apenas no horário do registro, usando ordem por hora e ID como desempate. Mostrar linha de meta diária única somente quando o alvo for constante. Se houver variação, mostrar o alvo aplicável no dia selecionado. Meta semanal aparece com o acumulado da semana a que se refere, sem dividir o alvo por sete para desenhar uma meta diária. Identificar referência padrão quando exibida.
- Alimentação agrega apenas refeições confirmadas e não excluídas e usa o snapshot de nutrientes consumidos do item. Preservar a distinção entre valor ausente, parcial, estimado e zero conhecido. Mostrar a meta vigente no dia; a linha de referência é opcional quando houver um alvo constante para a métrica selecionada. Usar `AlimentoId` para agrupar fontes do catálogo; para itens sem ID, propor agrupamento pelo nome normalizado, separado dos itens de catálogo. Ordenar pela contribuição conhecida e apresentar os valores como contribuição registrada.
- No intervalo de 30 dias, manter dados diários com rótulos de data espaçados ou rolagem quando necessário. No Sono, usar rolagem vertical com eixo de horários visível. Com poucos dados, exibir os registros disponíveis. Com falha, distinguir erro de ausência de registro e permitir nova tentativa.

## Etapas

1. **Backend e contrato.** Propor `GET /api/v1/me/insights/resumo?periodo=hoje|7d|30d` para os cards e `GET /api/v1/me/insights/{habito}?periodo=...` para séries e metas do domínio. O detalhe de um dia reutiliza as listagens já filtradas pela data, respeitando a paginação, ou usa uma projeção compacta dedicada se a listagem não for suficiente. Avaliar um parâmetro de métrica para a série alimentar, mantendo o detalhe diário com os snapshots das refeições. DTOs incluem datas civis, cobertura, valores, metas e sinais de qualidade aplicáveis. Consultar janelas em lote por usuário com os índices existentes, `AsNoTracking` e projeções, sem chamadas diárias em sequência. Reaproveitar `MetaPeriodo`, `CalculoNutricional` e a lógica de vigência de `MetaAlimentacaoService`. As consultas de Insights partem dos registros e metas existentes; a primeira versão não precisa de uma tabela de cache.
2. **Entrada e primeira entrega vertical.** Criar `lib/features/insights` com `InsightsService`, modelos e `InsightsStore`, montados por Provider e `ApiClient`. Ligar aba, cards, filtros e atalho da Home. Entregar primeiro Alimentação de ponta a ponta para validar o contrato e o caminho da série até o alimento. Reusar `DomainSurface`, `MetricText`, tokens de tema e componentes de feedback. Manter gráficos e layouts específicos dentro de Insights até haver outro uso real.
3. **Água e Sono.** Implementar os gráficos de volume e acumulado, os intervalos de sono e a navegação para o histórico. Usar widgets Flutter para os elementos interativos e semântica por dia/intervalo. Avaliar desenho sob medida para os eixos e faixas; adicionar biblioteca só se houver uma vantagem verificada. Preservar os filtros visitados ao retornar e dar feedback de carregamento e erro por consulta.
4. **Atualizações e acabamento.** Após gravação, edição, exclusão ou mudança de meta confirmada, invalidar as leituras afetadas. Edições que mudam a data afetam o dia de origem e o novo. Respostas antigas não substituem filtro, data ou sessão novos. Validar as sete composições com as pranchas, inclusive adaptação a texto ampliado e largura de 320/360 dp.

## Critérios para concluir

- O fluxo abre pela barra e pela Home. Selecionar um dia abre seu detalhe e permite conferir os registros no Histórico. Voltar mantém período e posição.
- Testes de backend cobrem dia civil, virada de meia-noite, várias sessões de sono, dias ausentes, metas variáveis, refeições excluídas e nutrientes parciais. As contribuições conhecidas batem com a série e o detalhe na precisão exibida.
- Testes mobile cobrem seleção e navegação, ausência versus erro e descarte de respostas após troca de filtro ou sessão. Rodar `flutter analyze --no-pub`, testes relacionados e verificações do backend. Validar separadamente com API de teste e emulador, incluindo legibilidade, acessibilidade e estados de carregamento, sem dados e erro.

Relatório por IA, convite de personalização do perfil e uma composição mais ilustrativa para os cards iniciais são etapas posteriores. O relatório poderá usar metas e objetivo como contexto, com decisões próprias sobre quais dados opcionais incluir.
