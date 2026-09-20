# Índice de prompts — MoveMind Vitalidade Imersiva

## Estado atual

- Direção Dark aprovada: `Vitalidade Imersiva`.
- Home Dark aprovada e preservada no projeto oficial.
- Home Light é o próximo gate.
- Todos os prompts estão escritos e revisados, mas devem ser executados na ordem
  do guia. Não avançar quando o resultado anterior divergir.

## Inventário

| Ordem | Arquivo planejado | Saída solicitada | Classificação | Status |
|---:|---|---|---|---|
| 01 | [`01-home/home-light.md`](01-home/home-light.md) | Home Light, 1 tela | CONCEITUAL | PRONTO |
| 02 | [`02-auth-session/login-dark-light.md`](02-auth-session/login-dark-light.md) | Login Dark + Light, 2 telas | REAL | PRONTO |
| 03 | [`02-auth-session/session-restore-dark-light.md`](02-auth-session/session-restore-dark-light.md) | Restauração Dark + Light, 2 telas | REAL | PRONTO |
| 04 | [`03-quick-records/register-hub-dark-light.md`](03-quick-records/register-hub-dark-light.md) | Hub Registrar Dark + Light, 2 telas | CONCEITUAL | PRONTO |
| 05 | [`03-quick-records/water-dark-light.md`](03-quick-records/water-dark-light.md) | Água Dark + Light, 2 telas | CONCEITUAL | PRONTO |
| 06 | [`03-quick-records/sleep-dark-light.md`](03-quick-records/sleep-dark-light.md) | Sono Dark + Light, 2 telas | CONCEITUAL | PRONTO |
| 07 | [`04-meals/meal-entry-dark-light.md`](04-meals/meal-entry-dark-light.md) | Entrada da refeição Dark + Light, 2 telas | CONCEITUAL | PRONTO |
| 08 | [`04-meals/meal-analysis-dark-light.md`](04-meals/meal-analysis-dark-light.md) | Análise da refeição Dark + Light, 2 telas | CONCEITUAL | PRONTO |
| 09 | [`04-meals/meal-review-dark-light.md`](04-meals/meal-review-dark-light.md) | Revisão da refeição Dark + Light, 2 telas | CONCEITUAL | PRONTO |
| 10 | [`04-meals/meal-fallback-dark-light.md`](04-meals/meal-fallback-dark-light.md) | Baixa confiança/manual Dark + Light, 2 telas | CONCEITUAL | PRONTO |
| 11 | [`05-onboarding/onboarding-start-priorities-dark-light.md`](05-onboarding/onboarding-start-priorities-dark-light.md) | Boas-vindas + Prioridades Dark/Light, 4 telas | CONCEITUAL | PRONTO |
| 12 | [`05-onboarding/onboarding-health-goals-dark-light.md`](05-onboarding/onboarding-health-goals-dark-light.md) | Perfil de saúde + Metas Dark/Light, 4 telas | CONCEITUAL | PRONTO |
| 13 | [`06-profile/profile-settings-dark-light.md`](06-profile/profile-settings-dark-light.md) | Perfil + Configurações Dark/Light, 4 telas | CONCEITUAL | PRONTO |
| 14 | [`07-states/session-expired-home-loading-dark-light.md`](07-states/session-expired-home-loading-dark-light.md) | Sessão expirada + Home carregando Dark/Light, 4 telas | REAL + CONCEITUAL | PRONTO |
| 15 | [`07-states/home-empty-error-dark-light.md`](07-states/home-empty-error-dark-light.md) | Home primeiro dia + Erro recuperável Dark/Light, 4 telas | CONCEITUAL | PRONTO |
| 16 | [`07-states/registration-success-dark-light.md`](07-states/registration-success-dark-light.md) | Registro concluído Dark + Light, 2 telas | CONCEITUAL | PRONTO |
| 17 | [`ORGANIZE-CANVAS.md`](ORGANIZE-CANVAS.md) | Reorganizar telas existentes, 0 telas novas | OPERAÇÃO DE CANVAS | PRONTO |

Os prefixos `REAL` e `CONCEITUAL` aparecem apenas no título do canvas. Eles não
devem aparecer dentro da interface do aplicativo.

## Ordem de execução

1. Executar somente o Prompt 01.
2. Validar paridade com a Home Dark.
3. Se aprovado, registrar a fundação como `Vitalidade Imersiva v1`.
4. Executar o Prompt 02.
5. Continuar um prompt por vez na ordem do
   [guia de execução](EXECUTION-GUIDE.md), validando o par Dark + Light antes do
   próximo.

## Critérios de aprovação da Home Light

- [ ] É reconhecível como o mesmo produto da Home Dark.
- [ ] Preserva estrutura, ações e prioridade da primeira dobra.
- [ ] Mantém profundidade, imagens e energia visual em tema claro.
- [ ] Não parece dashboard genérico, hospital ou aplicativo fitness agressivo.
- [ ] Não é uma inversão automática do Dark.
- [ ] Texto comum atinge contraste mínimo de 4.5:1.
- [ ] Controles e elementos grandes atingem contraste mínimo de 3:1.
- [ ] Alvos de toque possuem no mínimo 48 × 48dp.
- [ ] Cor não é o único indicador de estado.
- [ ] Header, navegação e conteúdo respeitam safe areas.
- [ ] A composição permanece viável com widgets e tokens Flutter.
- [ ] O Stitch gerou exatamente uma nova tela de interface.

## Registro de execução

| Data | Prompt | Resultado | Screen IDs | Decisão |
|---|---|---|---|---|
| — | 01 — Home Light | Não executado | — | Aguardando |
| — | 02 — Login | Não executado | — | Aguardando Prompt 01 |
| — | 03 — Restauração | Não executado | — | Aguardando Prompt 02 |
| — | 04 — Hub Registrar | Não executado | — | Aguardando Prompt 03 |
| — | 05 — Água | Não executado | — | Aguardando Prompt 04 |
| — | 06 — Sono | Não executado | — | Aguardando Prompt 05 |
| — | 07 — Entrada da refeição | Não executado | — | Aguardando Prompt 06 |
| — | 08 — Análise da refeição | Não executado | — | Aguardando Prompt 07 |
| — | 09 — Revisão da refeição | Não executado | — | Aguardando Prompt 08 |
| — | 10 — Baixa confiança | Não executado | — | Aguardando Prompt 09 |
| — | 11 — Onboarding início/prioridades | Não executado | — | Aguardando Prompt 10 |
| — | 12 — Onboarding perfil/metas | Não executado | — | Aguardando Prompt 11 |
| — | 13 — Perfil/configurações | Não executado | — | Aguardando Prompt 12 |
| — | 14 — Sessão expirada/loading | Não executado | — | Aguardando Prompt 13 |
| — | 15 — Primeiro dia/erro | Não executado | — | Aguardando Prompt 14 |
| — | 16 — Registro concluído | Não executado | — | Aguardando Prompt 15 |
| — | 17 — Organização do canvas | Não executado | — | Executar somente após todas as telas |
