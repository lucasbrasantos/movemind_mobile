# Prompt 04 — Hub Registrar Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes mostrando o Hub Registrar do MoveMind aberto: uma Dark e uma Light, cada uma em seu próprio canvas. Não criar uma prancha com dois celulares, variantes, component sheet, estados extras, desktop, tablet, imagens isoladas ou terceira tela.

TÍTULOS EXATOS
1. CONCEITUAL — Hub Registrar — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Hub Registrar — Vitalidade Imersiva Light 01

REFERÊNCIA E PRODUTO
Use as Homes aprovadas do mesmo projeto como referência obrigatória. O Hub Registrar é acionado pelo botão central da navegação e deve aparecer como bottom sheet modal sobre a Home correspondente. Preserve o fundo da Home reconhecível, mas visualmente subordinado por scrim. Em qualquer divergência, a linguagem das Homes prevalece.

MoveMind é uma health-tech jovem, expressiva, cinematográfica, premium e não clínica. Use Montserrat para títulos e Be Vietnam Pro para interface. O registro precisa ser alcançável rapidamente, com uma mão, sem transformar o sheet em menu genérico.

ARQUITETURA IDÊNTICA NOS DOIS TEMAS
1. Home correspondente ao tema visível ao fundo, sem redesenhá-la; aplicar scrim suficiente para isolar o sheet.
2. Bottom sheet ocupando aproximadamente metade inferior da tela, respeitando a área gestual Android.
3. Handle discreto e botão de fechar vetorial com área tocável de 48dp.
4. Título “O que você quer registrar?”.
5. Apoio “Escolha uma ação rápida para agora.”
6. Quatro ações principais, com hierarquia e ritmo variados, mas sem bento forçado:
   - “Água” — verde vital, microtexto “Registro em poucos toques”.
   - “Refeição” — coral/âmbar, maior ênfase contextual, microtexto “Foto rápida ou manual”.
   - “Sono” — violeta, microtexto “Como foi sua noite?”.
   - “Mais” — azul/neutro, microtexto “Outros registros”.
7. Refeição pode ter selo textual discreto “Mais rápido com foto”, sem badge chamativo de IA.
8. Nenhuma bottom navigation adicional dentro do sheet; a barra da Home fica subordinada ao scrim.

COMPOSIÇÃO
Use ícones vetoriais arredondados e pequenas formas/ilustrações abstratas ligadas a água, composição de alimento, órbita do sono e adição. Não usar fotografias grandes no sheet. Cada ação precisa de rótulo e microtexto, área mínima 48dp e separação mínima 8dp. Variar tamanho ou orientação de uma ação principal, mas manter leitura vertical clara e sem grade uniforme.

DARK
Home Dark ao fundo, scrim preto/navy entre 48% e 64%, sheet em superfície elevada #0D203A/#102644, texto #DAE6FF/#98ACD1. Azul #81B6FF, verde #66E48C, âmbar #FFB45B, violeta acessível e coral controlado. Separar ações por tons e contornos, não por glow generalizado. Glass somente se localizado no handle/header e com fallback opaco.

LIGHT
Home Light ao fundo, scrim escuro suficiente para foco, sheet #FFFFFF sobre fundo mineral, blocos #EAF1F8 e tons semânticos suaves. Texto #10213A/#52637A, contorno interativo #788CA3, azul #1769AA, verde #187A47, âmbar #9A5600, violeta #6952BA e coral #B94C3D. Manter profundidade sem sombra pesada e não inverter automaticamente o Dark.

INTERAÇÃO E MOTION
Sheet entra de baixo em 220–300ms com ease-out; fecha mais rápido com ease-in. Ações respondem em 80–150ms sem deslocar layout. Haptic leve ao escolher uma categoria. Foco deve ficar preso logicamente no modal; fechar e gesto de voltar retornam à Home. Reduced motion substitui deslocamento por fade curto. Não usar animação decorativa infinita.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, adaptável 360–430dp, safe area inferior, contraste 4.5:1 para texto, 3:1 para componentes, cor nunca como único indicador, ordem de leitura título→ações→fechar, rótulos acessíveis e TalkBack. Viável com showModalBottomSheet, ThemeData, tokens semânticos, widgets nativos e SVG; sem vídeo, 3D, Rive, Lottie, shader ou nova arquitetura.

PROIBIÇÕES
Não criar uma página cheia independente sem o contexto modal, não criar quatro telas de registro, não abrir câmera, água ou sono, não usar emojis, menu hambúrguer, cards idênticos, bento obrigatório, glass/glow/neon dominante, linguagem clínica, streak, ranking, culpa ou qualquer canvas além dos dois hubs pedidos.

VERIFICAÇÃO FINAL
Confirme exatamente dois canvases independentes, cada um contendo uma Home correspondente e um único bottom sheet aberto, com paridade estrutural Dark/Light e títulos exatos.
```

