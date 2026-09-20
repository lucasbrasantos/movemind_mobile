# Prompt 03 — Restauração de sessão Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para a inicialização e restauração de sessão do MoveMind: uma Dark e uma Light, cada uma em seu próprio canvas. Não crie prancha comparativa, mockup duplo, variante, estado adicional, desktop, tablet, imagens isoladas ou terceira tela.

TÍTULOS EXATOS
1. REAL — Restauração de sessão — Vitalidade Imersiva Dark 01
2. REAL — Restauração de sessão — Vitalidade Imersiva Light 01

REFERÊNCIA
Use as Homes e o Login aprovados do mesmo projeto como north star. Preserve tipografia, cores semânticas, formas, atmosfera e acabamento. Esta tela é uma transição real e curta entre abertura e destino autenticado; deve parecer parte do mesmo produto sem simular uma campanha ou onboarding.

OBJETIVO
Comunicar que o aplicativo está preparando a experiência e restaurando a sessão JWT já existente, de forma calma e confiável. Não mostrar detalhes técnicos, token, API, porcentagem inventada ou promessa de tempo.

ARQUITETURA COMPARTILHADA
1. Tela full-screen respeitando safe areas Android.
2. Wordmark tipográfico provisório “MoveMind” em posição estável.
3. Um único elemento visual central expressivo: composição abstrata orgânica de ciclos, continuidade e impulso, ou recorte fotográfico sutil de luz matinal. Evitar hero publicitário.
4. Indicador indeterminado curto e elegante, coerente com a linguagem de progress ring da Home, sem número e sem porcentagem.
5. Título “Preparando seu dia”.
6. Apoio “Restaurando sua sessão com segurança.”
7. Microtexto opcional “Isso leva só um instante.” apenas se não prometer duração exata.
8. Não exibir botões, campos, bottom navigation, cards de métricas ou ações de hábito.

DARK
Fundo navy próximo de #050E1E com profundidade tonal #071326–#102644, texto #DAE6FF/#98ACD1, indicador azul #81B6FF com acento verde vital localizado. Um halo atmosférico muito controlado pode acompanhar o indicador. Não usar preto puro, spinner neon ou vários glows.

LIGHT
Fundo mineral #F3F7FC, superfícies/arte #FFFFFF e #EAF1F8, texto #10213A/#52637A, indicador #1769AA com acento #187A47. Preserve volume por formas e camadas, sem branco sobre branco ou sombra pesada. Não inverter automaticamente o Dark.

ESTADOS PREVISTOS, SEM CANVASES EXTRAS
A futura implementação pode seguir para Home quando a sessão for válida ou Login quando não houver sessão. Erro recuperável/401 pertence a outro estado do produto e não deve ser mostrado nesta tela. O indicador é indeterminado e a interface não deve parecer congelada.

MOTION E ACESSIBILIDADE
Movimento funcional de 150–300ms, pulso ou rotação suave apenas no indicador de loading. Reduced motion troca o movimento por fade curto ou indicador estático com atualização de estado. Contraste 4.5:1, ordem de leitura lógica, elemento visual decorativo ignorado pelo leitor de tela e mensagem acessível anunciando “Restaurando sessão”. Nenhuma animação decorativa infinita além do loading estritamente necessário.

FORMATO E FLUTTER
Android portrait 390×844dp, robusto entre 360–430dp, safe areas e ampliação de texto. Viável com ThemeData, tokens, widgets nativos, SVG estático e animação simples; sem vídeo, 3D, Rive, Lottie, blur pesado, shader ou biblioteca nova.

PROIBIÇÕES
Não criar tela de splash genérica com logo gigante, porcentagem falsa, barra longa de progresso, formulário, tutorial, marketing, diagnóstico, bottom navigation, botão “Pular”, glass dominante, neon, bento grid ou qualquer tela além das duas restaurações solicitadas.

VERIFICAÇÃO FINAL
Confirme exatamente dois canvases mobile independentes, Dark e Light, mesma arquitetura e textos, títulos exatos, nenhum estado extra e nenhuma prancha comparativa.
```

