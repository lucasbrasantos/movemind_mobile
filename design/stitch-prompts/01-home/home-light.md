# Prompt 01 — Home diária Light

Status: `PRONTO`  
Saída esperada: exatamente 1 tela mobile Light  
Pré-requisito: manter intacta a Home Dark aprovada

## Como usar

No projeto `MoveMind — Checkpoint Visual 02 — Home Imersiva`, selecione ou anexe a
Home Dark existente como referência visual sempre que o Stitch oferecer esse
recurso. Depois copie integralmente apenas o bloco abaixo. O prompt também é
autossuficiente como fallback quando a interface não permitir anexar a referência.

## PROMPT PARA COLAR NO STITCH

```text
Crie exatamente UMA única tela de interface mobile Android em tema LIGHT para o aplicativo MoveMind. Não gere a versão Dark, porque ela já existe e está aprovada. Não edite, substitua ou duplique a Home Dark existente. Não gere variantes, estados separados, component sheet, tablet, desktop, documentação, imagens isoladas ou qualquer segunda tela.

TÍTULO EXATO DO CANVAS
CONCEITUAL — Home diária light — Vitalidade Imersiva 01

REFERÊNCIA OBRIGATÓRIA
No mesmo projeto existe a tela aprovada “CONCEITUAL — Home diária dark — Vitalidade Imersiva 01”. Use-a como north star de identidade, arquitetura da informação, ritmo editorial, riqueza visual e personalidade. Preserve a mesma Home funcional e adapte-a cuidadosamente ao tema Light. Não faça uma simples inversão automática de cores e não redesenhe a arquitetura.

REGRA DE PRECEDÊNCIA
Se qualquer detalhe deste texto divergir da Home Dark aprovada, prevalecem a arquitetura, proporções, componentes, ações e ordem da Home Dark. Este prompt existe para adaptar o tema, definir a atmosfera Light e completar somente informações ausentes; ele não autoriza reinterpretar o layout aprovado.

PRODUTO
MoveMind é um guia diário de saúde, hábitos e performance pessoal para jovens e adultos de aproximadamente 17 a 30 anos, familiarizados com tecnologia. Seu posicionamento combina health-tech 35%, fitness/performance 25%, wellness 20% e produtividade 20%. A experiência deve ser rápida, fácil de usar, moderna, dinâmica, imersiva, premium e humana. Não deve parecer prontuário, hospital, academia hardcore, fintech, jogo competitivo ou aplicativo que culpa o usuário.

DIREÇÃO VISUAL — VITALIDADE IMERSIVA LIGHT
Crie uma health-tech cinematográfica e expressiva em tema claro. A tela deve manter a energia, profundidade, fotografia contextual, contraste editorial e assimetria controlada da Home Dark aprovada, mas reinterpretados para uma atmosfera matinal clara, sofisticada e vital.

Use como direção preliminar:
- Fundo mineral frio #F3F7FC, nunca branco puro em toda a tela.
- Superfície principal #FFFFFF.
- Superfície sutil azul-mineral #EAF1F8.
- Texto principal #10213A.
- Texto secundário #52637A.
- Divisores e contornos decorativos não essenciais #CBD8E6.
- Contornos interativos #788CA3 ou tom mais escuro que atinja contraste mínimo de 3:1 contra a superfície.
- Foco ativo #1769AA.
- Azul funcional acessível #1769AA.
- Verde funcional acessível #187A47.
- Âmbar funcional acessível #9A5600.
- Violeta funcional acessível #6952BA.
- Coral funcional acessível #B94C3D.
- O azul elétrico #67A9FF pode aparecer em ilustrações, progressos ou áreas decorativas, mas não como texto pequeno diretamente sobre branco.

A paleta deve ser aplicada por função semântica, não como arco-íris decorativo. O contorno decorativo claro não deve delimitar campos, botões ou estados essenciais; use o contorno interativo ou o foco ativo nesses casos. Crie pelo menos três níveis perceptíveis de superfície por tonalidade, recorte, borda discreta ou elevação suave. Não use uma coleção monótona de cards brancos com sombras. Use no máximo um gradiente atmosférico e um glow muito localizado na região principal. Glass é permitido apenas como detalhe localizado com contraste seguro.

TIPOGRAFIA E FORMA
- Montserrat em títulos, hero e métricas, pesos 600–700.
- Be Vietnam Pro em corpo, rótulos, botões e navegação, pesos 400–600.
- Métricas com números grandes e algarismos tabulares quando disponíveis.
- Hero com raio entre 24 e 28dp.
- Cards entre 16 e 20dp.
- Controles entre 12 e 16dp.
- Ritmo de espaçamento baseado em 4 e 8dp.
- Não transformar todos os controles em pills.

FORMATO E RESPONSIVIDADE
- Android portrait.
- Viewport de referência 390 × 844dp.
- Layout robusto entre 360 e 430dp.
- Uma única tela vertical rolável, com primeira dobra funcional.
- Respeitar status bar, recortes, área gestual e inset da navegação inferior.
- Não esconder conteúdo atrás de elementos fixos.

ARQUITETURA OBRIGATÓRIA — PRESERVAR A HOME DARK

1. HEADER COMPACTO
- Wordmark tipográfico provisório “MoveMind”, sem inventar logomark.
- Saudação “Bom dia, Lucas”.
- Data curta “Hoje, 12 de agosto”.
- Acesso discreto a notificações com ícone vetorial e rótulo acessível.
- O header deve parecer leve e integrado, sem virar uma app bar genérica.

2. HERO CINEMATOGRÁFICO DE MOMENTUM
- Manter um hero visualmente dominante, mas sem ocupar toda a primeira dobra.
- Fotografia contextual de uma manhã real: uma pessoa jovem começando o dia em ambiente contemporâneo, preparando água ou uma refeição simples.
- Color grading com sombras azuladas, luz natural clara e pequenos highlights quentes e humanos.
- Evitar fotografia stock sorridente ou estética publicitária.
- Overlay ou recorte deve garantir contraste sem escurecer a tela inteira.
- Título: “Seu ritmo começa agora”.
- Progresso do dia: 64%, apresentado em ring ou arco expressivo.
- Apoio: “3 de 5 ações essenciais”.
- CTA: “Continuar manhã”.
- Usar somente um foco luminoso localizado no progresso ou CTA.
- Não usar streak, ranking, medalha, conquista ou linguagem culpabilizante.

3. AÇÕES RÁPIDAS
Apresentar quatro ações inequívocas, visíveis na primeira dobra ou imediatamente abaixo dela. Variar sutilmente escala, recorte ou composição para criar ritmo, sem formar bento grid forçado:
- Água: verde vital, dado “1,2 L”, ação rápida clara.
- Refeição: coral ou âmbar, indicação “Foto rápida” e alternativa perceptível “Manual”.
- Sono: violeta, dado “7h20”.
- Mais: azul ou superfície neutra elevada.

Cada ação precisa de ícone vetorial arredondado, rótulo textual e área tocável mínima de 48 × 48dp. Não usar emoji nem palavras de ligatura como ícones.

4. PRÓXIMA AÇÃO CONTEXTUAL
- Bloco visual separado dos atalhos, com composição editorial própria.
- Título: “Complete seu primeiro copo”.
- Texto curto relacionado à manhã.
- Ação: “Registrar 250 ml”.
- Incorporar uma imagem pequena e elegante de água, copo ou jarra, com luz natural e fundo azul-mineral.
- Evitar repetir exatamente o mesmo formato dos cards de ação rápida.

5. RESUMO DE HOJE
Criar uma síntese escaneável e não clínica:
- Água: “1,2 L de 2,5 L”.
- Sono: “7h20”.
- Alimentação: número discreto de registros do dia.
- Usar números grandes, rótulos claros e cores semânticas acompanhadas de texto ou ícone.
- Não criar dashboard denso, gráficos complexos ou falsa precisão.

6. INSIGHT VISUAL
- Bloco editorial com uma segunda oportunidade visual: fotografia contextual menor ou composição abstrata orgânica ligada a ciclos, continuidade e evolução.
- Título: “Um passo de cada vez”.
- Texto: “Dias consistentes começam com registros simples”.
- Ação secundária: “Ver insights”.
- O bloco deve adicionar atmosfera e narrativa, sem parecer propaganda, masterclass ou card promocional.

7. NAVEGAÇÃO INFERIOR
- Exatamente cinco itens: Hoje, Registros, Registrar, Insights e Perfil.
- Hoje ativo com ícone filled e rótulo.
- Demais itens com ícones outline e rótulos legíveis.
- Registrar como ação central elevada e distinta, sem glow exagerado.
- Manter a barra dentro da safe area e garantir que ela não cubra o conteúdo.
- Usar ícones SVG ou vetoriais consistentes, nunca emojis ou ligaturas de fonte.

IMAGENS E ILUSTRAÇÕES
Use duas ou três oportunidades visuais significativas no total: fotografia principal no hero, imagem menor de hidratação e opcionalmente arte abstrata no insight. Incorpore os visuais diretamente à Home. Não gere canvases separados contendo somente fotografias ou ilustrações. As imagens devem retratar rituais cotidianos autênticos. Não usar corpo musculoso, equipamento de academia como protagonista, hospital, jaleco, anatomia, mascote ou cartoon infantil.

INTERAÇÃO, MOTION E HAPTICS
A tela estática deve sugerir implementação futura com motion funcional médio:
- Feedback visual de toque em 80–150ms.
- Microinterações e transições entre 150–300ms.
- Revelação única do progresso e mudanças de estado com ease-out.
- Haptic leve somente ao confirmar um registro ou marco útil.
- Reduced motion deve substituir deslocamentos e paralaxe por fades curtos ou mudança instantânea.
- Não representar animação decorativa infinita.

ACESSIBILIDADE
- Contraste mínimo de 4.5:1 para texto comum.
- Contraste mínimo de 3:1 para texto grande e componentes gráficos.
- Texto funcional equivalente a pelo menos 14sp.
- Metadados de 12sp somente quando não essenciais.
- Alvos de toque mínimos de 48 × 48dp e pelo menos 8dp entre ações independentes.
- Cor nunca é o único indicador.
- Ordem de leitura acessível deve acompanhar a ordem visual.
- Layout preparado para ampliação de texto sem truncar ações essenciais.
- Ícones e imagens significativos precisam de rótulos acessíveis na futura implementação.

VIABILIDADE FUTURA EM FLUTTER
A composição deve ser realizável com ThemeData, tokens semânticos, widgets nativos, SVG estático e imagens WebP otimizadas. Não depender de vídeo, 3D, Rive, Lottie, shader customizado, blur pesado, nova arquitetura ou biblioteca ainda não justificada.

PROIBIÇÕES
- Não gerar nenhuma versão Dark.
- Não modificar a Home Dark existente.
- Não gerar mais de uma tela de interface.
- Não gerar assets visuais como telas separadas.
- Não gerar onboarding, login, detalhes, modal, bottom sheet, loading, vazio ou erro.
- Não usar lorem ipsum.
- Não usar template genérico, bento grid obrigatório ou cards uniformes.
- Não usar aparência hospitalar, clínica, fintech, gamer ou academia hardcore.
- Não usar glassmorphism, glow, neon, transparência, gradiente ou sombra de forma dominante.
- Não criar Light como simples inversão do Dark.
- Não remover fotografia, assimetria, profundidade ou riqueza visual para tornar o tema claro.

VERIFICAÇÃO FINAL OBRIGATÓRIA
Antes de concluir, confirme internamente que o resultado contém exatamente um canvas mobile Light com o título solicitado, que a Home Dark existente permaneceu intacta, que a arquitetura corresponde à referência aprovada e que nenhuma tela ou variante adicional foi criada.
```
