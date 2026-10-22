# Guia de execução manual no Stitch

## Revisão atual — alimentação V2.1

Para a rodada de 20/10/2026, use o [guia específico de alimentação](04-meals/README.md)
e execute **07 → 08 → 09 → 10 → 10.1**, um par Dark/Light por vez.
O design system e as outras telas já existentes são contexto; não é necessário
reiniciar a sequência geral abaixo. As novas referências aguardam sua geração
e aprovação, antes da implementação Flutter.

## Sequência do pacote original

Você já possui a tela:

`CONCEITUAL — Home diária dark — Vitalidade Imersiva 01`

Ela é a âncora visual aprovada. Não a edite e não a regenere.

## Antes de começar

1. Abra o projeto oficial:
   <https://stitch.withgoogle.com/projects/7650204592320953316>
2. Confirme o título `MoveMind — Checkpoint Visual 02 — Home Imersiva`.
3. Mantenha a Home Dark aprovada no canvas.
4. Se o Stitch permitir anexar ou selecionar uma referência, selecione primeiro a
   Home Dark aprovada e, depois do Prompt 01, selecione também a Home Light
   aprovada nas gerações seguintes.
5. Copie somente o texto dentro de `PROMPT PARA COLAR NO STITCH`.
6. Envie um prompt por vez e aguarde a conclusão. Não clique novamente enquanto
   a geração estiver processando.

## Ordem exata

### 1. Home Light

Arquivo: [`01-home/home-light.md`](01-home/home-light.md)

Resultado esperado: exatamente uma nova tela Light. Compare-a com a Home Dark.
Se ela não parecer o mesmo produto, pare e revise antes de seguir.

### 2. Login

Arquivo:
[`02-auth-session/login-dark-light.md`](02-auth-session/login-dark-light.md)

Resultado esperado: exatamente duas telas independentes, Login Dark e Login
Light.

### 3. Restauração de sessão

Arquivo:
[`02-auth-session/session-restore-dark-light.md`](02-auth-session/session-restore-dark-light.md)

Resultado esperado: exatamente duas telas independentes, Restauração Dark e
Restauração Light.

### 4. Hub Registrar

Arquivo:
[`03-quick-records/register-hub-dark-light.md`](03-quick-records/register-hub-dark-light.md)

Resultado esperado: exatamente duas telas independentes mostrando o mesmo bottom
sheet de registro rápido em Dark e Light.

### 5. Registro de água

Arquivo:
[`03-quick-records/water-dark-light.md`](03-quick-records/water-dark-light.md)

Resultado esperado: exatamente duas telas independentes de Água, Dark e Light.

### 6. Registro de sono

Arquivo:
[`03-quick-records/sleep-dark-light.md`](03-quick-records/sleep-dark-light.md)

Resultado esperado: exatamente duas telas independentes de Sono, Dark e Light.

### 7. Entrada da refeição

Arquivo:
[`04-meals/meal-entry-dark-light.md`](04-meals/meal-entry-dark-light.md)

Resultado esperado: exatamente duas telas independentes com câmera como caminho
rápido, entrada manual como alternativa e retomada do rascunho.

### 8. Análise da refeição

Arquivo:
[`04-meals/meal-analysis-dark-light.md`](04-meals/meal-analysis-dark-light.md)

Resultado esperado: exatamente duas telas independentes do processamento em
andamento, sem porcentagem ou contagem falsa, com sair/retomar distinto de cancelar.

### 9. Revisão da refeição

Arquivo:
[`04-meals/meal-review-dark-light.md`](04-meals/meal-review-dark-light.md)

Resultado esperado: exatamente duas telas independentes com um principal
preenchido por alimento, gramas e fontes reais; troca sob demanda e confirmação
única. Estimativa válida não exige desviar o prato inteiro.

### 10. Resolver um alimento — referência 3.2

Arquivo:
[`04-meals/meal-fallback-dark-light.md`](04-meals/meal-fallback-dark-light.md)

Resultado esperado: exatamente duas telas independentes com editor de somente
um item no modo Manual, sem descartar os demais; nutrientes opcionais recolhidos,
base por 100 g e acesso ao modo Catálogo.

### 10.1. Detalhe da refeição — nova referência 4

Arquivo:
[`04-meals/meal-detail-dark-light.md`](04-meals/meal-detail-dark-light.md)

Resultado esperado: exatamente duas telas independentes de refeição confirmada,
com foto, resumo, fontes e ações de editar/excluir. É o mesmo detalhe usado após
confirmação e pelo histórico. Não é uma tela bloqueante de parabéns.

### 11. Onboarding — boas-vindas e prioridades

Arquivo:
[`05-onboarding/onboarding-start-priorities-dark-light.md`](05-onboarding/onboarding-start-priorities-dark-light.md)

Resultado esperado: exatamente quatro telas independentes: Boas-vindas Dark e
Light, seguidas por Prioridades Dark e Light.

### 12. Onboarding — perfil de saúde e metas

Arquivo:
[`05-onboarding/onboarding-health-goals-dark-light.md`](05-onboarding/onboarding-health-goals-dark-light.md)

Resultado esperado: exatamente quatro telas independentes: Perfil de saúde Dark
e Light, seguidas por Metas iniciais Dark e Light. Conferir que os campos se
limitam ao contrato real e que somente Água e Sono aparecem como metas atuais.

### 13. Perfil e configurações

Arquivo:
[`06-profile/profile-settings-dark-light.md`](06-profile/profile-settings-dark-light.md)

Resultado esperado: exatamente quatro telas independentes: Perfil Dark e Light,
seguidas por Configurações Dark e Light. O seletor deve mostrar Sistema, Claro e
Escuro, com Sistema selecionado por padrão.

### 14. Sessão expirada e Home carregando

Arquivo:
[`07-states/session-expired-home-loading-dark-light.md`](07-states/session-expired-home-loading-dark-light.md)

Resultado esperado: exatamente quatro telas independentes: Sessão expirada Dark
e Light, seguidas por Home carregando Dark e Light. Não aceitar erro técnico,
spinner isolado ou porcentagem falsa.

### 15. Home primeiro dia e erro recuperável

Arquivo:
[`07-states/home-empty-error-dark-light.md`](07-states/home-empty-error-dark-light.md)

Resultado esperado: exatamente quatro telas independentes: primeiro dia Dark e
Light, seguidas por erro recuperável Dark e Light. A estrutura e as ações úteis
da Home devem continuar reconhecíveis.

### 16. Feedback de registro concluído

Arquivo:
[`07-states/registration-success-dark-light.md`](07-states/registration-success-dark-light.md)

Resultado esperado: exatamente duas telas independentes, Dark e Light, mostrando
o registro de 250 ml confirmado de forma contextual e não bloqueante.

### 17. Organização final do canvas

Arquivo: [`ORGANIZE-CANVAS.md`](ORGANIZE-CANVAS.md)

Execute somente quando todas as telas desejadas já estiverem geradas. O resultado
esperado é reorganizar os canvases atuais por fluxo, mantendo Dark acima de Light
e criando zero novas telas. Se o Stitch gerar qualquer interface nova, use Undo
imediatamente; a operação não deve redesenhar, excluir ou duplicar conteúdo.

## Conferência após cada prompt

- O número de telas de interface corresponde ao solicitado?
- Nos prompts agrupados, existem quatro canvases independentes em vez de uma
  prancha com quatro celulares?
- Dark e Light são canvases separados, não dois celulares dentro de uma prancha?
- A estrutura e o conteúdo são equivalentes entre os temas?
- A direção continua reconhecível como `Vitalidade Imersiva`?
- Não surgiram visual gamer, clínico, academia agressiva ou dashboard genérico?
- Não há texto cortado, ação sem rótulo ou conteúdo atrás da safe area?
- O Stitch pode criar assets auxiliares de imagem; eles não contam como telas de
  interface.

Se qualquer resposta for negativa, não execute o próximo prompt. Registre o que
divergiu e refine apenas a etapa atual.
