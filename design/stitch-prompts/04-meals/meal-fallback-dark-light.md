# Prompt 10 — Baixa confiança e fallback Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para o estado de baixa confiança e fallback manual da refeição no MoveMind: uma Dark e uma Light, cada uma em seu próprio canvas. Não criar prancha comparativa, mockup duplo, variantes, teclado aberto, resultados de busca separados, desktop, tablet, imagens isoladas ou terceira tela.

TÍTULOS EXATOS
1. CONCEITUAL — Refeição com baixa confiança — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Refeição com baixa confiança — Vitalidade Imersiva Light 01

REFERÊNCIA E PRINCÍPIO
Use todas as telas anteriores como north star. Este estado aparece quando a imagem ou as bases não permitem uma correspondência confiável. A experiência deve ser transparente, não bloqueante e não culpabilizante. O usuário precisa entender a incerteza e escolher nova foto, busca ou cadastro manual.

OBJETIVO
Dar a Lucas caminhos claros para continuar sem apresentar estimativa incerta como verdade. Não registrar nada automaticamente.

ARQUITETURA COMPARTILHADA
1. App bar com voltar e título “Revise esta estimativa”; sem bottom navigation.
2. Foto capturada em recorte editorial compacto, incorporada à tela.
3. Estado de atenção humano com ícone vetorial, título “Não encontramos uma correspondência confiável”.
4. Apoio “A imagem pode representar uma preparação composta. Escolha como deseja continuar.”
5. Chip textual “Baixa confiança” acompanhado de ícone e explicação; nunca depender somente de âmbar/coral.
6. Candidato provisório em superfície discreta: “Preparação não identificada”, quantidade “—”, fonte “Estimativa por IA” e texto “Revise antes de usar”. Não mostrar nutrientes inventados.
7. Três caminhos claros, em ordem:
   - Primário: “Tirar nova foto”.
   - Secundário: “Buscar alimento”.
   - Terciário: “Adicionar manualmente”.
8. Campo de busca persistente pode aparecer recolhido/compacto com label “Buscar por nome ou produto” e ícone, mas sem resultados e sem teclado aberto.
9. Link discreto “Voltar à refeição”.
10. Nota “Nada será salvo sem sua confirmação.”

COMPORTAMENTO FUTURO, SEM TELAS EXTRAS
Nova foto retorna à câmera; busca permite encontrar correspondência em TBCA, TACO ou Open Food Facts; manual permite informar nome, quantidade e unidade. Se nenhuma base corresponder, “Estimativa por IA” deve permanecer explicitamente rotulada. Não abrir esses fluxos, modal, teclado ou lista de resultados nesta composição.

DARK
Fundo #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1, âmbar #FFB45B para atenção, coral controlado e azul #81B6FF para ações. Use um foco atmosférico discreto na foto ou aviso, sem alarmismo, vermelho dominante ou glow espalhado.

LIGHT
Fundo #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, âmbar #9A5600, coral #B94C3D, azul #1769AA e contorno #788CA3. Atenção deve ser legível e calma, não parecer erro crítico. Preservar profundidade sem sombra pesada ou branco uniforme.

IMAGEM, ICONOGRAFIA E TOM
Fotografia real da refeição integrada, sem canvas isolado. Montserrat em títulos, Be Vietnam Pro em interface. Ícones SVG arredondados, não emojis. Linguagem direta, responsável e sem termos técnicos como threshold, modelo, inferência ou acurácia.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, robusto 360–430dp, safe areas, touch targets 48dp, espaço 8dp, contraste 4.5:1, componentes 3:1, status anunciado por texto + ícone, labels persistentes, ordem TalkBack clara, ampliação de texto e teclado futuro sem ocultar ações. Viável com ThemeData, tokens, widgets nativos, TextFormField, botões tonais, SVG e WebP; sem vídeo, 3D, Rive, Lottie, shader ou nova arquitetura.

MOTION E FEEDBACK
Feedback de toque em 80–150ms; transição entre caminhos em 150–300ms; sem haptic de erro agressivo. Haptic leve apenas ao confirmar uma escolha. Reduced motion usa fades curtos. Nenhuma animação infinita.

PROIBIÇÕES
Não bloquear o usuário, não inventar nutriente, quantidade, fonte oficial ou confiança alta. Não usar diagnóstico, culpa, “falha da IA”, vermelho dominante, alerta assustador, classificação moral, registro automático, resultados de busca, modal, bottom navigation, bento grid, glass/glow dominante ou canvas além do par de baixa confiança Dark/Light.

VERIFICAÇÃO FINAL
Confirme exatamente dois canvases independentes, mesma mensagem, candidato provisório e três caminhos, Dark e Light equivalentes, títulos exatos e nenhuma tela adicional.
```

