# Registros — módulos individuais

Etapa 2 de 22/10/2026. A aba Registros é uma entrada para Água, Sono e Alimentação.
O menu não consulta históricos antecipadamente nem oferece módulos futuros indisponíveis.
Cada entrada abre uma rota protegida própria, sem repetir a barra inferior do AppShell.
Voltar retorna à origem (menu, Home ou editor que abriu uma consulta de recuperação).

## Páginas

| Domínio | Resumo de um dia | Histórico |
| --- | --- | --- |
| Água (azul/ciano) | Volume, quantidade e meta aplicável | Linha compacta com volume, hora, notas e ações |
| Sono (violeta) | Duração, quantidade e meta aplicável | Duração, início/fim com datas, qualidade opcional |
| Alimentação (âmbar) | kcal, macros, metas do dia e completude/estimativas | Nome, hora, kcal, foto opcional e detalhe |

Registrar abre os formulários existentes. Menus preservam Editar/Excluir e a exclusão
continua exigindo confirmação. O histórico de Sono usa a data de início por padrão.
Pelo card Sono da Home, a consulta temporária usa a data do despertar para filtrar,
ordenar e agrupar, com `porFimSono=true` na lista e no resumo. Duração e progresso
são fornecidos pelo servidor.

## Consultas e filtros

Cada módulo lembra **Hoje, 7 dias, 30 dias ou Personalizado**, sua consulta e rolagem
somente durante a sessão. Filtros relativos avançam ao retomar o app em outro dia de
Brasília; intervalos personalizados permanecem fixos. Uma escolha Personalizado igual a Hoje
continua identificada como Personalizado, pois não avança automaticamente. O intervalo é inclusivo.
Paginação, agrupamento por data e contagem total vêm dos endpoints existentes.

Em intervalos de mais de um dia, os três módulos mostram somente lista e total da API.
Não se soma uma página carregada para apresentá-la como total nutricional/hídrico/sono.
Também não se consulta um resumo diário para mostrá-lo como resumo de vários dias.

`RecordsFeed` guarda lista, paginação, período, rolagem e resumo daquele contexto.
O RecordsStore conserva um feed lembrado por domínio. Uma entrada pela Home abre um
feed temporário fixado no dia mostrado; seus filtros não sobrescrevem o feed do menu.
Consultas aninhadas de recuperação também possuem escopos próprios, descartados ao sair.
A rota legada `/records/review` encaminha à experiência do domínio correspondente.

As rotas atuais são `/records/water/history`, `/records/sleep/history` e
`/records/meals/history`. `RecordReviewRequest` transporta domínio/data quando a origem
exige um dia explícito. Sem argumento, a rota usa o estado lembrado do módulo.

## Resumos e atualizações

Os resumos históricos são próprios do feed: não escrevem em HomeStore/MealStore nem
substituem o resumo do editor de Água. Cada resposta precisa corresponder à sessão,
consulta e geração que a iniciou. Resultado com data divergente é rejeitado.
Loading/erro/retry do resumo e da lista são independentes; snapshots de outra data
são removidos ao trocar o filtro.

Gravações/exclusões confirmadas invalidam GETs antigos e atualizam os feeds visitados,
resumos afetados e Home/última refeição. Falha de leitura posterior informa atualização
pendente; tentar atualizar faz somente GET. Desfazer Água usa exclusivamente o ID
confirmado. Rascunhos e recuperação alimentar mantêm suas proteções existentes.

Troca de usuário/token ou logout limpa também filtros, rolagem e feeds temporários.
As rotas continuam passando pela proteção central de autenticação/onboarding.
Não há fila de gravação, sincronização offline, banco ou endpoint novo.

Fotos de refeições carregam sob demanda, isoladas por sessão, e não persistem URLs
assinadas. Sem foto, o histórico continua com os dados tipográficos. Uma foto ou resumo
indisponível não bloqueia o restante da lista.

Validação, limites e evidências: [HOME-MODULES-VALIDATION.md](HOME-MODULES-VALIDATION.md).

## Acessos de registro (28/10/2026)

O botão central abre Água, Refeição, Sono e Outros em menu radial adaptável.
Outros mostra os três registros no primeiro grupo e Atividade Física em um segundo,
com aviso de recurso futuro. Não foi criado fluxo físico simulado nem gravação nova.
O Registro rápido da Home e os estados vazios usam o mesmo encaminhamento de sessão
no AppShell. A aba de origem é preservada; resultado de uma sessão antiga é descartado.
