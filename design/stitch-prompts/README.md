# MoveMind — Prompts manuais para o Stitch

Esta pasta guarda os prompts oficiais de exploração visual do aplicativo mobile
MoveMind. Eles são escritos para uso manual no Stitch e não autorizam geração por
API, implementação Flutter ou criação no Figma.

## Rodada atual — alimentação V2.1

Em 20/10/2026, os Prompts 07–10 foram revisados para o contrato V2.1 e o novo
Prompt 10.1 acrescenta o detalhe da refeição. Para esta rodada, siga somente o
[guia de alimentação](04-meals/README.md): **07 → 08 → 09 → 10 → 10.1**.
São dez canvases principais, ainda aguardando geração/aprovação manual.

O projeto já possui o design system e o contexto das outras telas, conforme
alinhamento com o desenvolvedor. Reutilizá-los; não repetir os gates iniciais
nem regenerar outras jornadas para executar esta revisão. O inventário e os
gates gerais abaixo conservam a organização do pacote original.

## Projeto e referência visual

- Projeto: `MoveMind — Checkpoint Visual 02 — Home Imersiva`
- Project ID: `7650204592320953316`
- Link: <https://stitch.withgoogle.com/projects/7650204592320953316>
- Design system no Stitch: `assets/6905010665328868311`
- Âncora aprovada: `CONCEITUAL — Home diária dark — Vitalidade Imersiva 01`
- Screen ID da âncora: `e7999ae6238f49278402acfc1bbdef6d`

O projeto antigo `MoveMind - Estratégia de Experiência e UX` continua classificado
como teste. Ele pode inspirar apenas o nível de energia e riqueza visual, mas não
deve ser editado, apagado ou copiado literalmente.

## Estratégia de redução de prompts

O pacote usa um prompt por tela funcional ou por **grupo curto de até duas telas
diretamente relacionadas**.

- Prompts de uma tela funcional geram exatamente dois canvases mobile: Dark e
  Light.
- Prompts agrupados geram exatamente quatro canvases independentes: duas etapas
  funcionais, cada uma em Dark e Light.
- Dark e Light compartilham arquitetura, conteúdo, ações, ordem e prioridade;
  somente a expressão temática muda.
- A Home é a única exceção: a versão Dark já está aprovada, portanto o Prompt 01
  solicita somente a versão Light.
- Não agrupar fluxos distantes. Os grupos novos reúnem somente etapas adjacentes
  de onboarding, Perfil/Configurações ou pares de estados da mesma jornada.

Resultado planejado:

- 17 prompts executáveis, incluindo o novo Prompt 10.1.
- 1 prompt operacional adicional para organizar o canvas sem gerar telas.
- 43 telas solicitadas pelo inventário executável.
- 44 telas de interface previstas ao final quando somada a Home Dark já
  aprovada, desconsiderando assets auxiliares e versões históricas no canvas.
  Este total descreve o inventário completo; não significa gerar tudo novamente.

## Como usar

1. Abra o projeto oficial pelo link acima.
2. Confirme que está no projeto correto antes de colar qualquer texto.
3. Siga a ordem do [EXECUTION-GUIDE.md](EXECUTION-GUIDE.md).
4. Abra o arquivo correspondente, marcado como `PRONTO` no
   [INDEX.md](INDEX.md).
5. Copie somente o conteúdo dentro do bloco `PROMPT PARA COLAR NO STITCH`.
6. Envie o prompt uma única vez e aguarde a geração terminar.
7. Não solicite variantes nem correções automáticas antes da validação visual.
8. Confirme a quantidade de telas solicitada pelo prompt:
   - Prompt 01: exatamente 1 tela Light.
   - Prompts 02–10, 10.1 e 16: exatamente 2 telas, Dark + Light.
   - Prompts 11–15: exatamente 4 telas, dois pares Dark + Light.
   - Prompt 17: exatamente 0 novas telas; apenas reorganização do canvas.
9. Registre o resultado no índice antes de avançar para o próximo prompt.

O Stitch pode materializar fotografias ou ilustrações como assets auxiliares no
canvas. Esses registros não contam como telas de interface, mas o prompt sempre
pedirá que os visuais sejam incorporados às telas e não apresentados como telas
isoladas.

## Gates

### Gate 1 — Home Light

A Home Light deve ser validada antes da produção dos demais prompts. Ela precisa
provar que `Vitalidade Imersiva` funciona em fundo claro sem virar template branco,
sem perder profundidade e sem ser uma inversão automática do Dark.

### Gate 2 — Par funcional Dark + Light

Cada prompt posterior deve resultar em duas telas equivalentes:

- Mesma arquitetura e conteúdo.
- Mesmas ações e ordem de leitura.
- Mesmos componentes e estados representados.
- Atmosfera adaptada independentemente para cada tema.
- Contraste e estados acessíveis nos dois temas.

### Gate 3 — Fluxo prioritário completo

O pacote termina quando autenticação, sessão, registro rápido, água, sono e fluxo
assistido de alimentação estiverem visualmente coerentes.

### Gate 4 — Escalabilidade da experiência

Onboarding, Perfil e estados fundamentais devem reutilizar a mesma identidade e
os mesmos padrões de acessibilidade sem empobrecer a atmosfera. Cada prompt
agrupado deve produzir canvases independentes e preservar a continuidade entre
as duas etapas relacionadas.

## Arquivos

- [INDEX.md](INDEX.md): inventário, ordem e status dos prompts.
- [EXECUTION-GUIDE.md](EXECUTION-GUIDE.md): sequência exata de uso e conferência.
- [vitalidade-imersiva.md](00-foundation/vitalidade-imersiva.md): fonte de
  verdade visual e de experiência.
- [paired-screen-template.md](00-foundation/paired-screen-template.md): padrão
  obrigatório para prompts que geram Dark + Light.
- [home-light.md](01-home/home-light.md): Prompt 01 executável.
- [login-dark-light.md](02-auth-session/login-dark-light.md): Prompt 02.
- [session-restore-dark-light.md](02-auth-session/session-restore-dark-light.md):
  Prompt 03.
- [register-hub-dark-light.md](03-quick-records/register-hub-dark-light.md):
  Prompt 04.
- [water-dark-light.md](03-quick-records/water-dark-light.md): Prompt 05.
- [sleep-dark-light.md](03-quick-records/sleep-dark-light.md): Prompt 06.
- [meal-entry-dark-light.md](04-meals/meal-entry-dark-light.md): Prompt 07.
- [meal-analysis-dark-light.md](04-meals/meal-analysis-dark-light.md): Prompt 08.
- [meal-review-dark-light.md](04-meals/meal-review-dark-light.md): Prompt 09.
- [meal-fallback-dark-light.md](04-meals/meal-fallback-dark-light.md): Prompt 10,
  resolução de um alimento (referência 3.2).
- [meal-detail-dark-light.md](04-meals/meal-detail-dark-light.md): Prompt 10.1,
  detalhe da refeição confirmada.
- [guia de alimentação V2.1](04-meals/README.md): ordem e conferência desta rodada.
- [onboarding-start-priorities-dark-light.md](05-onboarding/onboarding-start-priorities-dark-light.md):
  Prompt 11.
- [onboarding-health-goals-dark-light.md](05-onboarding/onboarding-health-goals-dark-light.md):
  Prompt 12.
- [profile-settings-dark-light.md](06-profile/profile-settings-dark-light.md):
  Prompt 13.
- [session-expired-home-loading-dark-light.md](07-states/session-expired-home-loading-dark-light.md):
  Prompt 14.
- [home-empty-error-dark-light.md](07-states/home-empty-error-dark-light.md):
  Prompt 15.
- [registration-success-dark-light.md](07-states/registration-success-dark-light.md):
  Prompt 16.
- [ORGANIZE-CANVAS.md](ORGANIZE-CANVAS.md): Prompt operacional 17, usado
  somente depois de todas as gerações.

## Estados do índice

- `BLOQUEADO`: depende de um gate anterior.
- `PENDENTE`: planejado, mas ainda não escrito.
- `PRONTO`: revisado e pronto para colar no Stitch.
- `GERADO`: executado no Stitch, aguardando avaliação.
- `APROVADO`: resultado aceito como referência.
- `REVISAR`: precisa de um novo prompt ou ajuste deliberado.
