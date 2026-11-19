# Prompt 02 — Login Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para o Login real do MoveMind: uma Dark e uma Light, cada tema em seu próprio canvas. Não crie uma única prancha contendo dois celulares, comparison board, variantes, estados adicionais, component sheet, tablet, desktop, imagens isoladas ou terceira tela.

TÍTULOS EXATOS DOS CANVASES
1. REAL — Login — Vitalidade Imersiva Dark 01
2. REAL — Login — Vitalidade Imersiva Light 01

REFERÊNCIAS E PRECEDÊNCIA
No mesmo projeto existem as Homes aprovadas do MoveMind em Dark e Light. Use-as como north star de identidade, tipografia, formas, profundidade, imagens, cores semânticas e acabamento. Em qualquer conflito, prevalece a linguagem das Homes aprovadas. O Login deve parecer a entrada do mesmo aplicativo, não um produto paralelo.

PRODUTO E DIREÇÃO
MoveMind é um guia diário de saúde, hábitos e performance para jovens e adultos digitalmente fluentes. A direção “Vitalidade Imersiva” é uma health-tech cinematográfica, expressiva, moderna, premium e humana. Use Montserrat em títulos e Be Vietnam Pro em interface e corpo. Preserve assimetria controlada, fotografia contextual, superfícies tonais e um único foco atmosférico. Não parecer hospital, academia hardcore, fintech ou app gamer.

OBJETIVO FUNCIONAL
Permitir autenticação real por e-mail/senha e Google com baixa fricção. O login contém E-mail, Senha, revelar/ocultar senha, Entrar, Criar conta, Esqueci minha senha e Continuar com Google. Cadastro, confirmação e recuperação por código reutilizam a composição, conforme docs/AUTH.md. Não inventar biometria, outros provedores, termos ou links não implementados.

ARQUITETURA IDÊNTICA NOS DOIS TEMAS
1. Safe area e status bar Android.
2. Wordmark tipográfico provisório “MoveMind”, sem inventar logomark.
3. Momento visual editorial compacto no topo ou integrado ao fundo: uma pessoa jovem iniciando uma rotina real de manhã ou uma composição abstrata orgânica de movimento e continuidade. A imagem não pode empurrar o formulário para fora da primeira dobra.
4. Título “Bem-vindo de volta”.
5. Apoio “Entre para continuar seu ritmo.”
6. Campo persistente “E-mail”, com exemplo preenchido “lucas@email.com”, ícone vetorial de e-mail e teclado adequado.
7. Campo persistente “Senha”, valor mascarado, ícone vetorial e controle acessível para mostrar ou ocultar.
8. Botão principal “Entrar”, largura confortável, estado normal habilitado.
9. Microtexto seguro e discreto “Seus dados permanecem protegidos.”, sem promessa técnica exagerada.
10. Não exibir bottom navigation nesta tela.

ESTADOS DO COMPONENTE, SEM TELAS EXTRAS
O design deve deixar previsto, sem criar novos canvases: validação ao sair do campo; erro abaixo do campo relacionado; erro geral recuperável próximo ao botão; botão desabilitado com spinner e rótulo “Entrando…” durante envio; prevenção de múltiplos toques; foco visível; pressed e disabled distinguíveis por mais que cor. Não represente todos os estados simultaneamente na tela principal.

DARK
Use fundo navy profundo próximo de #050E1E, superfícies #071326 a #102644, texto principal #DAE6FF, secundário #98ACD1, azul principal #67A9FF/#81B6FF e pequenos acentos verde ou âmbar somente na arte. Evite preto puro. Um gradiente atmosférico pode unir a imagem ao fundo; glow apenas no foco principal ou botão, nunca nos campos todos. Campos devem ter contraste, contorno e preenchimento próprios.

LIGHT
Use fundo mineral #F3F7FC, superfície #FFFFFF, superfície sutil #EAF1F8, texto #10213A/#52637A, contorno interativo #788CA3 e foco #1769AA. Preserve recortes de imagem, contraste de escala e profundidade sem criar coleção de cards brancos. O azul elétrico pode aparecer na arte ou container, mas texto pequeno precisa de azul acessível. Não inverter automaticamente o Dark.

IMAGEM E COMPOSIÇÃO
Use no máximo um momento visual relevante. Trate a imagem como parte da composição, não como banner publicitário. Não gere a fotografia como canvas separado. Evite stock sorridente, corpo musculoso, equipamento de academia, jaleco, hospital, mascote ou ilustração infantil.

ACESSIBILIDADE E FLUTTER
Android portrait 390×844dp, adaptável entre 360–430dp. Alvos de toque mínimos 48×48dp, espaço mínimo de 8dp, labels persistentes, contraste 4.5:1 para texto comum, 3:1 para controles, ordem de leitura lógica, suporte a ampliação de texto e teclado sem ocultar o botão. Use ícones vetoriais consistentes, nunca emoji ou ligatura textual. Prever Semantics/TalkBack. Viável futuramente com ThemeData, tokens semânticos, TextFormField, widgets nativos, SVG e WebP; sem vídeo, 3D, Rive, Lottie, shader ou nova arquitetura.

MOTION
Feedback de toque em 80–150ms; foco, entrada e loading em 150–300ms; haptic leve somente após autenticação confirmada; reduced motion usa fades curtos ou mudança instantânea. Nada de animação decorativa infinita.

PROIBIÇÕES
Preservar o escopo de autenticação de docs/AUTH.md: cadastro, confirmação, recuperação e Google no Android. Não gerar Apple/Facebook, bottom navigation, diagnóstico, gamificação, bento grid, glass dominante, neon, sombras dramáticas, campos pill ou texto de baixo contraste. A restrição anterior a login exclusivo por senha foi substituída pela entrega de 22/10/2026.

VERIFICAÇÃO FINAL
Confirme internamente que existem exatamente dois canvases mobile independentes, um Dark e um Light, com estrutura e conteúdo idênticos, títulos exatos e nenhuma saída adicional.
```

