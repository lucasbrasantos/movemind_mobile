# Prompt 11 — Onboarding: início e prioridades Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 4 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente QUATRO telas de interface mobile Android independentes para as duas primeiras etapas do onboarding conceitual do MoveMind. Cada etapa deve ter um canvas Dark e um canvas Light. Não crie uma prancha com vários celulares, comparison board, protótipo navegável, component sheet, tablet, desktop, imagens isoladas, variantes adicionais ou quinta tela.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Onboarding boas-vindas — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Onboarding boas-vindas — Vitalidade Imersiva Light 01
3. CONCEITUAL — Onboarding prioridades — Vitalidade Imersiva Dark 01
4. CONCEITUAL — Onboarding prioridades — Vitalidade Imersiva Light 01

REFERÊNCIA E IDENTIDADE
Use as Homes aprovadas do projeto como north star. O MoveMind é um guia diário de saúde, hábitos e performance para jovens e adultos digitalmente fluentes. A direção “Vitalidade Imersiva” combina health-tech cinematográfica, energia controlada, fotografia contextual, tipografia editorial e consulta rápida. Use Montserrat em títulos e Be Vietnam Pro em interface e corpo. O produto deve ser moderno, dinâmico, premium e humano, sem parecer hospital, academia hardcore, fintech ou app gamer.

CONTEXTO DO FLUXO
Este onboarding acontece após a autenticação e antes da primeira Home personalizada. Não criar cadastro, login social ou promessa clínica. As escolhas iniciais personalizam a experiência, mas podem ser alteradas depois. Não exibir a navegação principal nestas etapas.

TELA 1 E 2 — BOAS-VINDAS, MESMA ARQUITETURA EM DARK E LIGHT
1. Safe area e status bar Android.
2. Wordmark tipográfico provisório “MoveMind”, sem inventar logomark.
3. Indicador textual acessível “Etapa 1 de 4” acompanhado de barra de progresso curta; não depender apenas de cor.
4. Composição visual imersiva ocupando aproximadamente metade superior: jovem adulto em um ritual real de começo do dia, com luz natural, movimento sutil e elementos que sugiram água, sono, alimentação e organização sem parecer montagem publicitária. Pode combinar fotografia e formas abstratas orgânicas, sempre integradas à tela.
5. Título “Seu cuidado, no seu ritmo.”
6. Apoio “Organize hábitos, acompanhe seu dia e registre o que importa sem complicação.”
7. Três benefícios breves e escaneáveis com ícones vetoriais: “Registros rápidos”, “Visão do seu dia” e “Evolução com contexto”.
8. Botão principal “Começar”.
9. Microtexto discreto “Leva menos de 2 minutos.”
10. Não usar link “Pular” como elemento dominante nesta abertura; os dados opcionais das etapas seguintes devem oferecer sua própria saída clara.

TELA 3 E 4 — PRIORIDADES, MESMA ARQUITETURA EM DARK E LIGHT
1. App bar compacta com voltar e indicador “Etapa 2 de 4”.
2. Título “O que você quer acompanhar primeiro?”
3. Apoio “Escolha o que faz mais sentido agora. Você poderá mudar isso depois.”
4. Grupo multisseleção com cinco opções grandes e expressivas: “Hidratação”, “Sono”, “Alimentação”, “Movimento” e “Rotina”. Use ícones vetoriais consistentes e pequenas composições visuais diferentes dentro da mesma linguagem; não criar cinco cards idênticos em grade rígida.
5. Mostrar “Hidratação”, “Sono” e “Alimentação” selecionadas. Seleção deve usar contorno, check, tonalidade e texto; nunca somente cor.
6. Microtexto “Selecione pelo menos uma prioridade.”
7. Botão principal “Continuar”, habilitado.
8. Não usar ranking, pontuação, diagnóstico, streak ou linguagem de culpa.

DARK
Fundo navy próximo de #050E1E; superfícies #071326 a #102644; texto #DAE6FF/#98ACD1; azul #81B6FF; verde #66E48C; âmbar #FFB45B; violeta reservado a sono; coral reservado a alimentação. Use um único gradiente atmosférico na região visual e glow localizado, nunca espalhado pelos controles. Evite preto puro e excesso de transparência.

LIGHT
Fundo mineral #F3F7FC; superfícies #FFFFFF/#EAF1F8; texto #10213A/#52637A; contorno interativo #788CA3; foco #1769AA; verde #187A47; âmbar #9A5600; violeta #6952BA; coral #B94C3D. Preserve profundidade com recortes, tons e escala. Não transformar a tela em coleção de cards brancos nem inverter automaticamente o Dark.

FORMAS, IMAGENS E DENSIDADE
Use raio 24–28dp em área hero, 16–20dp em superfícies e 12–16dp em controles. Composição editorial e assimetria controlada, com uma hierarquia dominante por tela. Não gerar fotografias como canvases isolados. Evite fotografia stock sorridente, jaleco, hospital, anatomia, músculos em destaque, equipamento de academia, mascote ou ilustração infantil.

MOTION E HAPTICS
Entrada de conteúdo em 180–260ms, transição entre etapas em 220–300ms e resposta de seleção em 80–150ms. Haptic leve ao selecionar uma prioridade e ao avançar. Reduced motion substitui deslocamento e stagger por fade curto ou atualização instantânea. Nada de animação decorativa infinita.

ACESSIBILIDADE E FLUTTER
Android portrait 390×844dp, adaptável entre 360–430dp. Safe areas, rolagem quando necessária, touch targets de 48×48dp, intervalo mínimo de 8dp, contraste 4.5:1 para texto e 3:1 para controles, ordem TalkBack lógica, ampliação de texto sem ocultar CTA e estados que não dependam somente de cor. Viável futuramente com ThemeData, tokens semânticos, widgets nativos, SVG e WebP; sem vídeo, 3D, Rive, Lottie, shader ou nova arquitetura.

PROIBIÇÕES
Não inventar logomark, diagnóstico, dados clínicos, gamificação coerciva, bottom navigation, bento grid obrigatório, glass/glow/neon dominante, emojis, pills excessivas, textos de baixo contraste, dois celulares no mesmo canvas ou qualquer tela além das quatro solicitadas.

VERIFICAÇÃO FINAL
Confirme internamente exatamente quatro canvases mobile independentes: boas-vindas Dark, boas-vindas Light, prioridades Dark e prioridades Light. Dark e Light devem manter conteúdo, arquitetura e hierarquia equivalentes, com adaptação temática própria.
```
