# Prompt 05 — Registro de água Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para o registro rápido de Água no MoveMind: uma Dark e uma Light, cada uma em seu próprio canvas. Não gerar prancha comparativa, mockup duplo, variantes, outros estados, desktop, tablet, imagens isoladas ou terceira tela.

TÍTULOS EXATOS
1. CONCEITUAL — Registro de água — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Registro de água — Vitalidade Imersiva Light 01

REFERÊNCIA
Use as Homes aprovadas e o Hub Registrar como north star. Esta tela é um fluxo focado aberto a partir de Água. Deve manter a direção health-tech cinematográfica “Vitalidade Imersiva”, com profundidade, assimetria controlada e consulta rápida, sem copiar literalmente a Home ou virar dashboard clínico.

OBJETIVO
Registrar água em poucos toques, permitir quantidade personalizada e mostrar contexto do dia sem julgamento. Dados demonstrativos coerentes com Lucas: consumo atual 1,2 L, meta 2,5 L e seleção atual de 250 ml.

ARQUITETURA COMPARTILHADA
1. App bar compacta com voltar, título “Registrar água” e nenhuma bottom navigation.
2. Hero de hidratação com anel/arco expressivo mostrando “1,2 L” e apoio “de 2,5 L hoje”. Usar progresso aproximado de 48%, acompanhado por texto; não depender apenas de cor.
3. Momento visual contextual integrado: fotografia editorial pequena ou composição de água em movimento, copo e luz natural. Não usar garrafa 3D ou ilustração infantil.
4. Pergunta “Quanto você bebeu?”.
5. Opções rápidas grandes: 250 ml, 350 ml e 500 ml. Deixar 250 ml selecionado por contorno, ícone/check e cor.
6. Ação secundária “Outra quantidade” que revela conceitualmente um campo numérico, mas não criar outro canvas. Na tela principal, pode mostrar um campo compacto vazio com unidade “ml” se couber sem poluir.
7. Horário discreto e editável “Agora, 08:15”.
8. Botão primário fixo ou bem alcançável “Registrar 250 ml”.
9. Microtexto não julgador “Você pode ajustar a quantidade antes de salvar.”

ESTADOS PREVISTOS, SEM TELAS EXTRAS
Pressed, selected, disabled e loading do botão; quantidade inválida com erro inline; confirmação futura por snackbar “Água registrada”. Não representar erro e loading ao mesmo tempo na tela principal. Impedir múltiplos envios durante loading.

DARK
Fundo #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1, água/progresso em verde vital #66E48C com azul #81B6FF. Glow localizado somente no anel ou reflexo da imagem. Use tons e contornos para separar opções; evite preto puro, vidro espalhado ou neon.

LIGHT
Fundo #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, verde funcional #187A47, azul #1769AA, contorno interativo #788CA3 e foco #1769AA. Água pode usar azuis claros decorativos com texto escuro. Preserve profundidade por recorte e tons, não por sombra pesada ou cards brancos uniformes.

IMAGEM, FORMAS E TIPOGRAFIA
Montserrat em métrica e título; Be Vietnam Pro no restante. Hero 24–28dp, cards 16–20dp, controles 12–16dp. Use ícones SVG consistentes, não emoji nem ligatura de fonte. No máximo um momento fotográfico; incorporá-lo à tela, não criar asset como canvas.

MOTION E HAPTICS
Seleção responde em 80–150ms; progresso atualiza em 220–300ms; haptic leve ao selecionar quantidade e após confirmação, sem repetição excessiva. Reduced motion usa atualização instantânea ou fade curto.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, robusto entre 360–430dp, safe areas e teclado numérico sem ocultar CTA. Touch targets 48dp, intervalos 8dp, contraste 4.5:1, componentes 3:1, labels e unidades sempre visíveis, ordem TalkBack lógica, cor acompanhada de texto/check e ampliação de texto. Viável com ThemeData, tokens, widgets nativos, CircularProgressIndicator customizado simples, TextFormField e SVG/WebP; sem 3D, Rive, Lottie, shader ou biblioteca nova.

PROIBIÇÕES
Não criar histórico, ranking, streak, medalha, culpa, conselho médico, cálculo clínico, bottom navigation, várias telas, modal separado, bento grid, emojis, glass/glow dominante ou qualquer canvas além do par Água Dark/Light.

VERIFICAÇÃO FINAL
Confirme dois canvases mobile independentes, mesma estrutura e dados, Dark e Light adaptados de forma equivalente, títulos exatos e nenhuma saída extra.
```

