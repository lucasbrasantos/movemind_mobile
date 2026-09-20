# Prompt 08 — Análise da refeição Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para o estado de análise de uma refeição no MoveMind: uma Dark e uma Light, cada uma em seu próprio canvas. Não criar prancha comparativa, mockup duplo, variantes, resultados finais, outros estados, desktop, tablet, imagens isoladas ou terceira tela.

TÍTULOS EXATOS
1. CONCEITUAL — Análise da refeição — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Análise da refeição — Vitalidade Imersiva Light 01

REFERÊNCIA E RESPONSABILIDADE
Use todas as telas aprovadas anteriores como north star. Este estado aparece depois de Lucas fotografar uma refeição. A IA tenta identificar alimentos e quantidades; depois os candidatos serão associados às bases disponíveis e sempre revisados pelo usuário. A análise é indeterminada: não inventar porcentagem, duração, precisão ou certeza clínica.

ARQUITETURA COMPARTILHADA
1. App bar compacta com voltar ou cancelar e título “Analisando refeição”; sem bottom navigation.
2. Fotografia capturada da refeição em recorte editorial grande, com overlay funcional sutil que sugira regiões sendo observadas sem desenhar caixas clínicas ou visão computacional agressiva.
3. Indicador indeterminado integrado à imagem ou logo abaixo, expressivo e legível, sem número.
4. Título “Identificando os alimentos”.
5. Apoio “Estamos preparando sugestões para você revisar.”
6. Linha de status atual com ícone: “Analisando imagem”.
7. Próximas etapas apresentadas de forma discreta, não como concluídas: “Buscando correspondências” e “Preparando quantidades”.
8. Skeleton de duas ou três linhas que antecipe a futura lista de alimentos sem revelar nomes ou valores.
9. Ação secundária “Cancelar análise”, disponível e clara, sem competir com o status.
10. Microtexto “Nenhum item será registrado sem sua confirmação.”

DARK
Fundo #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1, azul #81B6FF, coral/âmbar controlado ligado à refeição e verde apenas para etapa futura concluída. Um único halo pode acompanhar o indicador. Não usar scanlines neon, grid futurista ou visual gamer.

LIGHT
Fundo #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, azul #1769AA, coral #B94C3D, âmbar #9A5600 e contorno #788CA3. Preserve a fotografia viva e profundidade tonal; skeleton precisa ser visível sem baixo contraste. Não inverter automaticamente o Dark.

MOTION E FEEDBACK
Indicador indeterminado e transição de status são as únicas animações contínuas permitidas. Microinterações em 150–300ms, imagem estável sem zoom infinito. Reduced motion mantém indicador acessível com fade ou pulso de baixa amplitude. Cancelar responde em 80–150ms e retorna à entrada. Não mostrar tela congelada.

ACESSIBILIDADE
Anunciar “Analisando refeição” ao leitor de tela e atualizar mensagens de status sem repetir excessivamente. Contraste 4.5:1, componentes 3:1, botão cancelar 48dp, safe areas, texto ampliável, skeleton marcado como conteúdo em carregamento e foto com descrição acessível. Cor não indica sozinha a etapa.

VIABILIDADE FLUTTER
Android 390×844dp, robusto 360–430dp. Viável com ThemeData, tokens, widgets nativos, indicador indeterminado, AnimatedSwitcher simples, SVG e WebP. Não depender de vídeo, 3D, Rive, Lottie, shader, scan effect ou biblioteca nova.

PROIBIÇÕES
Não mostrar 25%, 50%, contagem regressiva ou tempo estimado. Não exibir alimentos já identificados, calorias, macros, TBCA, TACO, Open Food Facts, confiança ou botão confirmar. Não criar resultado, erro, fallback, bottom navigation, várias telas, bento grid, visual clínico/gamer, glow dominante ou canvas além do par Análise Dark/Light.

VERIFICAÇÃO FINAL
Confirme exatamente dois canvases independentes, mesmo estado indeterminado, estrutura e textos, Dark e Light equivalentes, títulos exatos e nenhuma saída extra.
```

