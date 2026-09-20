# Prompt 06 — Registro de sono Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para o registro matinal de Sono no MoveMind: uma Dark e uma Light, cada uma em seu próprio canvas. Não gerar prancha comparativa, mockup duplo, variantes, outros estados, desktop, tablet, imagens isoladas ou terceira tela.

TÍTULOS EXATOS
1. CONCEITUAL — Registro de sono — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Registro de sono — Vitalidade Imersiva Light 01

REFERÊNCIA E OBJETIVO
Use as Homes, o Hub Registrar e Água aprovados como north star. Criar um fluxo curto para Lucas registrar a noite ao acordar, sem julgamento, score clínico ou excesso de formulário. A tela deve responder rapidamente: quando dormiu, quando acordou, quanto tempo dormiu e como percebeu a noite.

ARQUITETURA COMPARTILHADA
1. App bar compacta com voltar, título “Como foi sua noite?” e sem bottom navigation.
2. Hero orgânico de sono/recuperação com órbita, arco ou ciclo expressivo e métrica central “7h20”. Apoio “Duração estimada”.
3. Dois controles de horário claramente editáveis:
   - “Dormiu” — 23:10, “Ontem”.
   - “Acordou” — 06:30, “Hoje”.
4. Conexão visual entre os horários que sugira ciclo, sem depender só de cor.
5. Seção opcional “Como você acordou?” com quatro opções textuais acessíveis: Renovado, Bem, Cansado, Muito cansado. Deixar “Bem” selecionado com cor, contorno e check.
6. Campo opcional compacto “Observação”, não obrigatório e sem teclado aberto na composição principal.
7. Botão primário “Registrar sono”.
8. Microtexto “Você pode ajustar os horários antes de salvar.”

ESTADOS PREVISTOS, SEM TELAS EXTRAS
Time picker futuro, selected, pressed, loading e erro inline em horários inválidos ou sobrepostos. Confirmação futura por snackbar “Sono registrado”. Não mostrar picker, erro ou snackbar como canvases separados e não simular diagnóstico.

DARK
Fundo navy #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1, violeta de recuperação com azul #81B6FF e pequeno acento quente de amanhecer. Gradiente atmosférico somente no hero; glow localizado na órbita/métrica. Evitar preto puro, estrelas infantis e neon espalhado.

LIGHT
Fundo mineral #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, violeta funcional #6952BA, azul #1769AA, contorno interativo #788CA3. Traduzir a atmosfera para amanhecer claro com sombras azuladas e luz quente sutil. Não transformar em formulário branco genérico nem inverter automaticamente o Dark.

ARTE E COMPOSIÇÃO
Use uma composição abstrata orgânica de ciclo circadiano, ondas suaves ou fotografia editorial discreta de luz entrando no quarto, sem pessoa dormindo em pose stock. Incorporar à tela e não criar canvas isolado. Montserrat em “7h20” e títulos; Be Vietnam Pro nos controles. Composição vertical variada, sem bento ou cards iguais.

MOTION E HAPTICS
Arco revela a duração em 220–300ms; horários e seleção respondem em 80–150ms; haptic leve na confirmação. Reduced motion remove órbita/paralaxe e usa fade curto. Nenhuma animação decorativa infinita.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, robusto 360–430dp, safe areas, touch targets 48dp, espaço 8dp, contraste 4.5:1, componentes 3:1, textos e ícones além da cor, rótulos explícitos, leitura TalkBack coerente e ampliação de texto. Viável com ThemeData, tokens, widgets nativos, time picker Material, chips de seleção, SVG/WebP; sem vídeo, 3D, Rive, Lottie, shader ou nova arquitetura.

PROIBIÇÕES
Não criar score de saúde, diagnóstico, recomendação médica, cronômetro de sono, despertador, histórico, ranking, streak, culpa, emoji de lua, bottom navigation, picker separado, bento grid, glass/glow dominante ou qualquer canvas além do par Sono Dark/Light.

VERIFICAÇÃO FINAL
Confirme exatamente dois canvases independentes, Dark e Light, mesma arquitetura, horários e estado selecionado, títulos exatos e nenhuma tela adicional.
```

