# Prompt 14 — Sessão expirada e Home carregando Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 4 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente QUATRO telas de interface mobile Android independentes para dois estados fundamentais do MoveMind: Sessão expirada e Home carregando, cada um em Dark e Light. Não gerar comparison board, prancha com vários celulares, component sheet, desktop, tablet, imagens isoladas, variações adicionais ou quinta tela.

TÍTULOS EXATOS DOS CANVASES
1. REAL — Sessão expirada — Vitalidade Imersiva Dark 01
2. REAL — Sessão expirada — Vitalidade Imersiva Light 01
3. CONCEITUAL — Home carregando — Vitalidade Imersiva Dark 01
4. CONCEITUAL — Home carregando — Vitalidade Imersiva Light 01

REFERÊNCIA
Use o Login e as Homes aprovadas como north star. Preserve “Vitalidade Imersiva”: health-tech moderna, expressiva, premium e humana, com Montserrat em títulos/métricas e Be Vietnam Pro na interface. Estados transitórios e de recuperação devem continuar parecendo parte do produto, mas priorizar clareza sobre decoração.

TELA 1 E 2 — SESSÃO EXPIRADA, ESTADO REAL
O aplicativo real usa JWT, restaura sessão, trata 401 e encerra a sessão quando necessário. Represente um estado focado após a credencial deixar de ser válida, sem expor detalhe técnico.
1. Safe area e fundo atmosférico discreto da identidade, sem bottom navigation.
2. Wordmark tipográfico “MoveMind”, sem inventar logomark.
3. Ícone vetorial expressivo de sessão/segurança, integrado a uma forma abstrata humana e não a um alerta clínico.
4. Título “Sua sessão terminou”.
5. Texto “Entre novamente para continuar de onde parou.”
6. Botão principal “Entrar novamente”.
7. Microtexto “Isso ajuda a manter sua conta protegida.”, sem promessa técnica exagerada.
8. Não inventar ação secundária, cadastro ou recuperação de senha neste estado.
9. Não mostrar erro 401, token, stack trace, culpa, pânico ou perda de dados.

TELA 3 E 4 — HOME CARREGANDO, ESTADO CONCEITUAL
Represente a estrutura da Home diária sendo carregada, preservando espaço e hierarquia para evitar saltos de layout.
1. Status bar e cabeçalho estrutural com saudação mascarada por skeleton; não usar dado fictício como se já estivesse carregado.
2. Skeleton do hero principal com recorte de imagem reservado, métrica principal e CTA em posições equivalentes à Home aprovada.
3. Skeleton das ações rápidas em ritmos e larguras variadas, sem formar grade genérica uniforme.
4. Skeleton de dois resumos do dia com espaço estável para água e sono.
5. Bottom navigation principal visível e estável com Hoje selecionado; ações ainda não disponíveis devem comunicar loading semanticamente.
6. Usar no máximo um indicador de atividade discreto acompanhado do texto acessível “Atualizando seu dia…”. Não depender de spinner isolado.
7. Não exibir porcentagem falsa, progresso inventado, erro simultâneo ou conteúdo real misturado ao skeleton.

DARK
Fundo #050E1E; superfícies #071326–#102644; texto #DAE6FF/#98ACD1; azul #81B6FF e verde #66E48C apenas onde necessários. Skeletons usam superfícies tonais com contraste perceptível, sem brilho neon. Um glow localizado pode existir na ilustração da sessão, não no skeleton inteiro.

LIGHT
Fundo #F3F7FC; superfícies #FFFFFF/#EAF1F8; texto #10213A/#52637A; contorno #788CA3 e foco #1769AA. Skeletons devem ser distinguíveis do fundo sem baixo contraste nem sombras pesadas. Preserve a atmosfera com recorte e tons, não por inversão automática.

MOTION E REDUÇÃO DE MOVIMENTO
Sessão: entrada curta em 180–240ms e CTA em 80–150ms. Loading: shimmer sutil e lento somente nas áreas skeleton, sem flashes; reduced motion remove shimmer e mantém blocos estáticos com indicador textual. Nenhum loop decorativo fora do feedback necessário. Haptic leve apenas ao acionar “Entrar novamente”.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, robusto entre 360–430dp, safe areas e texto ampliado. Touch targets 48dp, gaps 8dp, contraste 4.5:1, componentes 3:1, foco visível, ordem TalkBack lógica e anúncio de carregamento sem repetir continuamente. Estrutura viável com ThemeData, tokens, Semantics, widgets nativos, SVG e WebP; sem 3D, vídeo, Rive, Lottie, shader ou biblioteca nova.

PROIBIÇÕES
Não gerar login adicional, stack trace, código HTTP, modal flutuando sobre celular duplicado, ilustração infantil, spinner sozinho no centro, porcentagem falsa, skeleton piscante, logomark, emoji, glass/glow dominante ou qualquer canvas além dos quatro solicitados.

VERIFICAÇÃO FINAL
Confirme exatamente quatro canvases independentes: Sessão expirada Dark/Light e Home carregando Dark/Light, com arquitetura equivalente entre temas e títulos exatos.
```
