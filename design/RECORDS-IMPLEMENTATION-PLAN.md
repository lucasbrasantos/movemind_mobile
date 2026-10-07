# Água, Sono e Registros — guia de implementação

## Objetivo e estado

Escopo alinhado em 06/10/2026 e implementado em 07/10/2026: registro rápido,
formulários de Água/Sono e consulta com edição/exclusão discreta. O ambiente
da nuvem já está configurado; conferir os checkouts e serviços, sem repetir
o setup. Ler os AGENTS.md dos dois projetos antes de atuar.

Trabalhar em `lucas`, preservando `main` no mobile e `master` no backend.
Não fazer commit/push ou abrir PR sem autorização para esta entrega. Localizar
os caminhos reais na nuvem; diretórios Windows são apenas contexto.

## Referências e direção visual

- Prints: `design/references/screens/register/quick-register.png`, `agua.png`
  e `sono.png`.
- Prompts: `design/stitch-prompts/03-quick-records/register-hub-dark-light.md`,
  `water-dark-light.md` e `sleep-dark-light.md`.
- Processo: `design/SCREEN-IMPLEMENTATION-WORKFLOW.md`.
- Base: Home, Perfil, AppShell, `AppFeatureColors`, `TonalCard` e `TonalIcon`.

Preservar Vitalidade Imersiva, fontes/tokens atuais e uma composição Dark/Light.
Água usa o verde semântico; Sono, o azul atual, mesmo quando a referência antiga
mostrar outro acento. Usar `AppImages`; prints não entram no bundle.
Não copiar volumes, horários, metas, percentuais ou mensagens clínicas fictícias.
A foto específica do print não foi fornecida como asset. Após o retorno visual
do usuário, foi criado um asset editorial original para Água, sem copiar o print.
Imagem/anel central, atmosfera e disposição dos controles foram refinados nos
dois temas. Liquid Glass fica fora.
Não implementar Refeições, sensores, notificações, modo visitante ou dados offline.

## 1. Navegação e registro rápido

- **Registrar** abre um bottom sheet sobre a aba atual, sem trocar sua seleção.
  Água/Sono abrem rotas focadas protegidas após fechar o sheet; Voltar retorna
  à aba de origem, preservando estado/rolagem.
- Sheet com título, apoio, handle/fechar, SafeArea e altura/rolagem adaptáveis.
  Refeição/Mais, se mantidos, usam o popup de indisponibilidade existente;
  não deixar a ação não implementada de Refeição dominar as ações funcionais.
- **Registros** vira destino real do AppShell, carregado no primeiro acesso e
  com estado preservado, como Perfil. Voltar de Registros retorna a Hoje;
  Hoje/Perfil mantêm o comportamento atual. Insights permanece indisponível.
- Centralizar rotas; preservar autenticação/onboarding e descarte de
  páginas/dialogs após logout, 401 ou troca de token.

## 2. Registrar Água

- Manter a hierarquia aprovada no refinamento: fotografia compacta, anel real e
  volumes grandes. Em 390 dp/fonte padrão, a seleção começa na primeira tela;
  fontes ampliadas e telas menores usam rolagem sem reduzir o texto.
  No progresso real, distinguir referência diária,
  meta diária e semanal pela resposta da API, sem recalcular metas no Flutter.
- Presets **200, 250, 350, 500, 750 e 1.000 mL**, com volumes grandes e unidade
  explícita, sem associar o número à capacidade de um recipiente real.
- Grid com três colunas apenas quando couber; adaptar a duas pela largura e
  TextScaler. Seleção altera somente o rascunho/CTA (**Registrar 350 mL**),
  não envia POST. Reservar espaço estável para o indicador de seleção.
- Quantidade personalizada com teclado numérico e unidade visível. Validar
  volume positivo, sem inventar máximo ausente no contrato.
- **Agora** por padrão, com edição de data/hora retroativa. Em Agora, omitir
  `DataHoraRegistro` no POST para usar a hora de Brasília do envio no servidor,
  não a hora de abertura da página.
- Salvar por ação explícita, sem envio duplo. Após POST confirmado, oferecer
  **Desfazer** com DELETE somente do ID retornado. Não antecipar sucesso.

## 3. Registrar Sono

- Dois controles claros: **Dormiu** e **Acordou**, com hora e data. Atalhos
  Hoje/Ontem/Outra data e **Acordei agora** facilitam o preenchimento. Sugestões
  ficam visíveis como rascunho; não salvar horários do print automaticamente.
- Android: entrada de hora por teclado com alternativa de relógio; iOS:
  seletor Cupertino. Usar controles Flutter, sem dependência ornamental nova.
- Permitir datas diferentes, meia-noite e cochilos. Mostrar duração estimada;
  a duração confirmada vem da API. Não exigir sempre uma noite nem impor um
  limite máximo de duração ausente no contrato.
- Qualidade opcional e inicialmente não selecionada, compatível com `1..5`:
  Muito cansado, Cansado, Regular, Bem, Renovado. Indicador estável e rótulos
  acessíveis; não depender só de emoji/cor. Observações opcionais, até 512
  caracteres. Remover “Ciclo completo”/“janela fisiológica ideal”.
- Tratar fim anterior/igual ao início, horário futuro e sobreposição com erro
  próximo ao formulário, preservando o rascunho para correção.

## 4. Consulta, edição e exclusão

Tela simples na aba Registros, coerente com Home/Perfil, sem gráficos iniciais.
Alternância Água/Sono; filtros Hoje, últimos 7 dias, últimos 30 dias e intervalo
personalizado, incluindo as duas datas.

- Agrupar por dia, mais recente primeiro. Água: volume/hora. Sono: início,
  fim, duração e qualidade quando preenchida. Agrupar Sono pela data de início,
  mesmo quando a pessoa acordou no dia seguinte.
- Paginar sem perder filtro/rolagem. Prever carga inicial, próxima página,
  vazio e falha com retry. Não apresentar soma da página carregada como total
  do intervalo; usar agregados reais compatíveis ou omitir o total.
  `TotalItens` pode informar a contagem real.
- Menu de três pontos discreto por registro com **Editar/Excluir**, semântica
  e alvo de 48 dp; não esconder apenas em gesto/pressionamento longo. Excluir
  pede confirmação identificando o registro. Bloquear operações simultâneas
  sobre o mesmo item.
- Editar reutiliza o formulário com valores reais, inclusive origem/observações
  não alteradas. Não criar outro registro nem gravar ao abrir. Cancelar preserva
  os dados. Esta exclusão é de registro, não de meta.

## 5. Backend e contratos

Conferidos localmente em 06/10/2026; reconfirmar na nuvem. O usuário autorizou
os ajustes necessários neste escopo.

| Domínio | Contratos atuais | Ajuste |
| --- | --- | --- |
| Água | `GET/POST /api/v1/me/registros/agua`, `DELETE /{id}`, `GET /resumo-diario?data=` | Adicionar `PUT /{id}` e intervalo na listagem. |
| Sono | `GET/POST /api/v1/me/registros/sono`, `PUT/DELETE /{id}`, `GET /resumo?inicio=&fim=` | Integrar e preservar validações. |
| Paginação | `Pagina`, `TamanhoPagina`, ordenação; resposta com itens/totais | Reutilizar e manter desempate estável por ID. |

- Água: acrescentar `AtualizarAsync` na interface/service/controller, seguindo
  Sono, com propriedade por usuário e 404 para ID ausente/de outra conta.
  Reutilizar DTO/validação de criação: volume positivo, data/hora, origem válida
  e observações até 512 caracteres. Preservar a tolerância atual de horário
  futuro. Na edição, enviar a data existente/alterada, nunca convertê-la
  automaticamente em Agora.
- Água: listagem aceita `Inicio`/`Fim` DateOnly. Sem filtro de data, manter
  hoje; `Data` continua consultando um dia. Novo intervalo exige ambos os
  limites e início <= fim; rejeitar mistura de `Data` com intervalo. Filtrar
  antes de contar/paginar, com início inclusivo e dia seguinte ao fim exclusivo.
  Preservar demais filtros/ordenação existentes.
- Sono: filtro pela data de início; manter proteção de sobreposição excluindo
  o próprio ID na edição. Intervalos apenas encostados continuam permitidos.
- Novos registros usam origem Manual (`1`). Conferir JSON, erros, nulabilidade
  e paginação com os DTOs reais, não apenas com o print.
- Datas de negócio são de Brasília; conferir `HorarioBrasilia` e timestamps
  sem offset/UTC/fuso do aparelho. Não usar `toLocal()` ou acrescentar `Z`
  cegamente. `PeriodoMeta`/`PeriodosMeta` são a fonte de verdade dos alvos,
  incluindo histórico, semanas domingo–sábado e vigências parciais.
- PUT/filtros não exigem schema novo. Se surgir necessidade real adicional,
  ajustar entidades/mapeamento antes e gerar migration só pelo tooling EF Core,
  nunca manualmente; não implantar em banco de produção nesta entrega.
- Gerar **nova coleção Postman completa e importável** em `movemind/postman`,
  preservando as antigas, sem credenciais. Localizar/criar o diretório
  equivalente na nuvem e informar o artefato, sem presumir que integra os
  dois repositórios Git.

## 6. Estado, salvamento e consistência

- Organizar features de Água/Sono e a composição do histórico pelos padrões
  atuais, sem camadas vazias. Services cuidam de HTTP/DTO; stores de loading,
  rascunhos, erros, filtros, paginação e mutações. Widgets não criam services.
- Reutilizar ApiClient e callbacks de sessão. Isolar dados por usuário/token;
  descartar respostas após logout/troca de conta. Não registrar dados pessoais,
  tokens ou senhas em logs.
- POST/PUT/DELETE confirmados invalidam a listagem e forçam nova leitura da
  Home, inclusive ao alterar/excluir registros antigos ou mudar a data. GET
  iniciado antes da mutação não pode sobrescrever os resultados atualizados.
- Gravação confirmada + GET falho: avisar **registro salvo, atualização
  pendente**; retry faz só GET, não repete gravação. DELETE/Desfazer também
  distinguem operação confirmada de falha posterior de atualização.
- Timeout/perda de resposta de POST: não repetir automaticamente, pois pode
  ter sido salvo. Mostrar resultado não confirmado e oferecer consulta do
  histórico antes de novo envio. Não prometer idempotência sem contrato.

## 7. Validação e entrega

Testar o essencial na estrutura simples existente:

- API: isolamento por usuário, PUT de Água, filtros/paginação, validações de
  volume/datas, edição de Sono sem falsa sobreposição, exclusão e efeito nos
  resumos. Cobrir meia-noite e alteração de data/semana.
- Flutter: presets/customizado, envio único, datas/duração/qualidade opcional,
  salvar/editar/excluir/Desfazer/cancelar, filtros/paginação, vazio/falha,
  rascunho, timeout, GET pós-gravação e resposta antiga descartada.
- Navegação: aba preservada ao registrar/editar, Voltar, logout/401/troca de
  conta descartando rotas, dialogs e dados anteriores.
- Dark/Light em 320/360/390 dp, texto 1,0/1,2/1,8 e negrito, teclado,
  SafeArea, foco, semântica, 48 dp e redução de movimento. Medir largura
  lógica/TextScaler; não reduzir fontes globalmente/desabilitar acessibilidade.
- Build/testes do backend; `flutter analyze --no-pub`, testes completos e
  build Android debug. `flutter pub get` só se necessário, sem atualizar
  dependências incidentalmente. Conferir Postman e `git diff --check`.
- Separar análise/testes, prévias de widgets, QA em aparelho/emulador e iOS.
  Atualizar AGENTS/README quando estrutura/fluxo mudar. Não fazer commit/push
  automaticamente; informar limitações e alterações de cada repositório.

## Validação da implementação

Consultar [RECORDS-VALIDATION-REPORT.md](RECORDS-VALIDATION-REPORT.md) para resultados,
artefatos e limitações de dispositivo/iOS. Os seis passos foram implementados
na `lucas`, sem commit/push/PR ou migrations.

## Prompt de planejamento na nuvem

```text
Objetivo: planejar registro rápido, Água, Sono e consulta de registros do MoveMind.

Contexto: o ambiente já está configurado. Leia os AGENTS.md dos dois projetos,
design/RECORDS-IMPLEMENTATION-PLAN.md, os prints em
design/references/screens/register/ e os prompts Stitch indicados. Confira
AppShell, Home/Perfil e os contratos reais. Editar/excluir discretamente e
os ajustes necessários no backend estão aprovados no escopo.

Restrições: trabalhar em lucas, preservar main/master e alterações locais.
Uma composição Dark/Light, tokens atuais, sem dados fictícios ou cálculos de
metas no Flutter. Não repetir setup, fazer commit/push ou abrir PR.
Nesta primeira etapa, não implementar código nem aplicar migrations.

Done when: apresentar plano enxuto por etapas, com contratos, navegação,
componentes reutilizáveis, falhas de salvamento e validação. Perguntar só
sobre novas decisões materiais e aguardar aprovação do plano para implementar.
```
