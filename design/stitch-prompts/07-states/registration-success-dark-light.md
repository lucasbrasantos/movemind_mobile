# Prompt 16 — Feedback de registro concluído Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para o feedback fundamental de sucesso após registrar água no MoveMind: uma Dark e uma Light, cada tema em seu próprio canvas. Não criar prancha comparativa, dois celulares no mesmo canvas, component sheet, desktop, tablet, imagens isoladas, variantes, outro tipo de registro ou terceira tela.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Registro concluído — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Registro concluído — Vitalidade Imersiva Light 01

REFERÊNCIA E OBJETIVO
Use a tela Registro de água e as Homes aprovadas como north star. Mostre o momento imediatamente após Lucas confirmar 250 ml. O feedback deve ser rápido, reconhecível e não interromper o fluxo com uma tela de celebração desnecessária. Preserve “Vitalidade Imersiva”, Montserrat em títulos/métricas e Be Vietnam Pro na interface.

ARQUITETURA IDÊNTICA NOS DOIS TEMAS
1. Manter a tela de Registro de água como contexto, já atualizada para “1,45 L de 2,5 L hoje”.
2. O botão de registro retorna ao estado normal ou se transforma temporariamente em confirmação sem permitir envio duplicado.
3. Exibir feedback transitório acessível na região inferior segura, acima da área gestual: snackbar/confirmation bar tonal com ícone de check, título “250 ml registrados” e apoio “Seu progresso de hoje foi atualizado.”
4. Ação opcional curta “Desfazer”, com área de toque 48dp e contraste suficiente. Não inventar histórico ou confirmação modal.
5. O progresso deve usar número, texto e mudança visual; não depender apenas de cor.
6. Uma microanimação funcional pode atualizar o arco de 1,2 L para 1,45 L. Nada de confete, medalha, streak, fogos ou pontuação.
7. Não exibir bottom navigation neste fluxo focado.

DARK
Fundo #050E1E; superfícies #071326–#102644; texto #DAE6FF/#98ACD1; sucesso em verde vital #66E48C acompanhado de check e texto; azul #81B6FF no progresso. A barra de confirmação deve ter superfície sólida/tonal e contraste seguro, sem vidro dominante ou glow espalhado.

LIGHT
Fundo #F3F7FC; superfícies #FFFFFF/#EAF1F8; texto #10213A/#52637A; sucesso acessível #187A47 acompanhado de check; azul #1769AA; contorno #788CA3. Não usar verde claro com texto branco de baixo contraste. Preservar profundidade sem sombra pesada e sem inversão automática do Dark.

ESTADOS E TEMPORIZAÇÃO
Feedback aparece após sucesso real, permanece tempo suficiente para leitura e pausa quando foco/TalkBack exigir. A ação “Desfazer” continua disponível durante esse período. Falha no registro deve usar outro padrão de erro, não coexistir nesta tela. Haptic leve de sucesso somente após confirmação persistida.

MOTION E REDUCED MOTION
Check em 150–220ms; progresso em 220–300ms; barra entra por deslocamento curto ou fade. Reduced motion usa atualização instantânea da métrica e fade curto, sem deslocamento. Nenhuma animação infinita.

ACESSIBILIDADE E FLUTTER
Android portrait 390×844dp, adaptável 360–430dp, safe areas e área gestual respeitadas. Touch targets 48dp, gaps 8dp, texto 4.5:1, componentes 3:1, anúncio semântico único “250 mililitros registrados”, foco acessível para “Desfazer” e texto ampliado sem corte. Viável com ThemeData, tokens, ScaffoldMessenger/SnackBar ou componente equivalente, Semantics, widgets nativos e SVG; sem nova biblioteca, 3D, vídeo, Rive, Lottie ou shader.

PROIBIÇÕES
Não criar tela full-screen de parabéns, modal bloqueante, confete, medalha, streak, culpa, logomark, emoji, glass/glow dominante, mais de um estado simultâneo ou qualquer canvas além do par solicitado.

VERIFICAÇÃO FINAL
Confirme exatamente dois canvases mobile independentes, Dark e Light, com a mesma tela de contexto, os mesmos dados atualizados, títulos exatos e feedback de sucesso equivalente e acessível.
```

