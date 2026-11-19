# Fundação visual — MoveMind Vitalidade Imersiva

Status: direção Dark aprovada; expressão Light pendente do Gate 1.

Este documento orienta a escrita dos prompts. Ele não deve ser colado sozinho no
Stitch e não substitui um design system definitivo no Figma.

## Produto

MoveMind é um guia diário de saúde, hábitos e performance pessoal para jovens e
adultos de aproximadamente 17 a 30 anos, familiarizados com tecnologia.

Posicionamento controlado:

- Health-tech: 35%.
- Fitness e performance: 25%.
- Wellness: 20%.
- Produtividade: 20%.

Não é prontuário, hospital, academia hardcore, jogo competitivo ou aplicativo que
culpabiliza o usuário.

## Personalidade

- Rápida.
- Fácil de usar.
- Moderna.
- Dinâmica.
- Imersiva.
- Premium pela precisão e pelo acabamento.
- Humana e não julgadora.

Promessa emocional:

> Eu entendo meu momento, registro o que importa rapidamente e reconheço o meu
> próximo passo possível.

## Direção aprovada

`Vitalidade Imersiva` combina health-tech cinematográfica com consulta rápida,
fotografia contextual, contraste editorial e cores semânticas vivas. A interface
deve possuir energia visual sem perder organização, legibilidade ou viabilidade
futura em Flutter.

Características obrigatórias:

- Composição editorial e assimetria controlada.
- Variação de ritmo e escala; não usar cards uniformes em toda a tela.
- Duas ou três oportunidades visuais significativas por tela longa, quando o
  conteúdo justificar.
- Fotografia ligada a rituais reais: manhã, hidratação, alimentação, descanso e
  movimento cotidiano.
- Um gradiente atmosférico ou glow localizado por região de destaque, nunca em
  todos os componentes.
- Glass apenas de forma localizada, com fallback visual opaco e contraste seguro.
- Informação importante disponível antes da decoração.

## Temas

### Dark aprovado

- Fundo profundo: navy próximo de `#050E1E`.
- Superfícies tonais: `#071326`, `#0A1A30`, `#0D203A` e `#102644`.
- Texto principal: azul-branco próximo de `#DAE6FF`.
- Texto secundário: azul acinzentado próximo de `#98ACD1`.
- Azul principal: família de `#67A9FF` a `#81B6FF`.
- Verde vital: família de `#66E48C`.
- Âmbar: família de `#FFB45B`.
- Violeta: reservado para sono e recuperação.
- Coral: reservado para alimentação e destaques quentes.

Nunca usar preto puro como atmosfera dominante.

### Light proposto para validação

- Fundo mineral frio: `#F3F7FC`.
- Superfície principal: `#FFFFFF`.
- Superfície sutil: `#EAF1F8`.
- Superfície elevada: branco com borda ou sombra neutra muito discreta.
- Texto principal: `#10213A`.
- Texto secundário: `#52637A`.
- Divisor ou contorno decorativo não essencial: `#CBD8E6`.
- Contorno interativo: `#788CA3` ou tom mais escuro que atinja 3:1 contra a
  superfície.
- Foco ativo: `#1769AA`.
- Azul funcional acessível: `#1769AA`.
- Verde funcional acessível: `#187A47`.
- Âmbar funcional acessível: `#9A5600`.
- Violeta funcional acessível: `#6952BA`.
- Coral funcional acessível: `#B94C3D`.

O contorno decorativo não deve delimitar campos, botões ou estados essenciais.
Controles interativos usam `#788CA3` ou tom mais escuro, e foco ativo usa
`#1769AA`. O azul elétrico `#67A9FF` pode permanecer em áreas decorativas,
ilustrações ou containers, mas não como texto pequeno diretamente sobre branco.
A expressão Light precisa manter profundidade por superfícies, recortes de imagem
e contraste de escala; não deve ser uma coleção de cards brancos em fundo branco.

## Tipografia

- Títulos, hero e métricas: Montserrat, pesos 600–700.
- Corpo, rótulos, botões e navegação: Be Vietnam Pro, pesos 400–600.
- Métricas usam algarismos tabulares quando disponíveis.
- Corpo funcional: equivalente mínimo de 14sp.
- Metadados de 12sp somente quando não essenciais.
- Evitar caixa alta prolongada e texto condensado em controles.

## Espaçamento, forma e elevação

- Escala base: 4, 8, 12, 16, 24, 32 e 48dp.
- Referência mobile: Android portrait, viewport 390 × 844dp.
- Faixa de adaptação prioritária: 360–430dp.
- Hero: raio de 24–28dp.
- Cards: raio de 16–20dp.
- Controles: raio de 12–16dp.
- Alvo de toque: mínimo 48 × 48dp.
- Distância mínima entre alvos independentes: 8dp.
- Profundidade preferencial: diferenças tonais e bordas discretas.
- No máximo três níveis de elevação visíveis na mesma tela.

## Ícones e imagens

- Ícones vetoriais, arredondados e consistentes.
- Outline em repouso e filled para seleção no mesmo nível de hierarquia.
- Tamanho visual normal de 24dp dentro de área tocável de 48dp.
- Não usar emoji ou texto de ligatura como ícone.
- Usar apenas o wordmark tipográfico provisório `MoveMind`; não inventar logomark.
- Imagens devem possuir recorte, tratamento e função editorial definidos.
- Evitar músculos, equipamentos de academia como protagonista, hospital, jaleco,
  anatomia clínica, mascote e fotografia stock genérica.

## Motion e haptics

- Intensidade média e funcional.
- Resposta inicial ao toque: 80–150ms.
- Microinterações e transições: 150–300ms.
- Entrada com ease-out e saída com ease-in.
- Haptic leve em confirmação ou marco útil.
- Nada de animação decorativa infinita.
- Reduced motion substitui deslocamento, stagger e paralaxe por fades curtos ou
  atualização instantânea.

## Navegação

Estrutura principal aprovada:

- Hoje.
- Registros.
- Registrar — ação central.
- Insights.
- Perfil.

A navegação usa no máximo cinco destinos com ícone e rótulo. Login, onboarding e
fluxos focados não exibem a navegação principal quando ela distrair da tarefa.

## Persona e dados demonstrativos

`Lucas` é a persona de demonstração. Os dados existem apenas para manter
continuidade visual e não representam recomendação médica:

- Água consumida: `1,2 L` de meta demonstrativa de `2,5 L`.
- Sono: `7h20`.
- Progresso diário: `64%`.
- Ações essenciais: `3 de 5`.

Não inventar idade, diagnóstico, medicamento, condição clínica ou dado sensível
se a tela não exigir explicitamente essa informação.

## Alimentação assistida — contrato V2.1

Revisão de 20/10/2026; os gates iniciais de tema deste documento são históricos.
Nesta rodada, preservar o design system e as telas aprovadas no projeto atual.
Instruções práticas no [guia de alimentação](../04-meals/README.md).

- Câmera é o caminho rápido; galeria, catálogo e manual permanecem disponíveis.
- Análise é assíncrona e indeterminada; sem porcentagem, marcação na foto ou
  contagem de porções que a API não forneceu.
- Retomar análise e ajustes do rascunho por usuário; sair não significa cancelar.
- Exibir um alimento principal preenchido, com porção em gramas. Alternativas só
  ao pedir `Trocar`, distinguíveis por nome, preparo e descrição.
- Fontes atuais: `TBCA`, `Manual` e `Estimativa por IA`. TACO/Open Food Facts
  não estão integrados e não devem ser desenhados como fontes disponíveis.
- Estimativa válida pode ser confirmada com os demais itens. Pendência é por
  item, sem transformar o prato inteiro em estado de baixa confiança.
- Fonte nutricional, confiança do modelo e porção estimada são informações
  diferentes. Confiança não é editável nem percentual de precisão nutricional.
- Manual aceita nome, gramas e nutrientes opcionais por 100 g em seção
  recolhida; ausência produz total parcial, nunca zero.
- Usuário revisa e confirma uma vez; resultado só aparece no histórico após
  gravação real. Nada parece diagnóstico, certeza clínica ou julgamento moral.
- O detalhe da refeição é reutilizável após confirmação e pelo histórico, com
  foto privada e ações de editar/excluir.

## Acessibilidade e implementação futura

- Texto normal com contraste mínimo de 4.5:1.
- Elementos grandes e componentes gráficos com contraste mínimo de 3:1.
- Estados nunca dependem somente de cor.
- Imagens e ícones significativos exigem rótulos acessíveis.
- Ordem de leitura segue a ordem visual.
- Suportar ampliação de texto sem ocultar ações essenciais.
- Respeitar status bar, recortes e área gestual Android.
- Conteúdo rolável precisa de inset para barras fixas.
- A direção deve ser realizável com ThemeData, tokens semânticos, widgets nativos,
  SVG estático e imagens WebP otimizadas.
- Não depender de vídeo, 3D, shader customizado, Rive, Lottie ou nova arquitetura.

## Anti-padrões

Não gerar:

- Template genérico de dashboard ou wellness.
- Bento grid obrigatório.
- Glassmorphism, glow, neon ou gradiente dominante.
- Cards iguais formando uma grade monótona.
- Excesso de pills, sombras ou transparências.
- Visual clínico, hospitalar, fintech, gamer ou academia hardcore.
- Streak coercivo, ranking, medalhas, conquistas ou mensagens de culpa.
- Números clínicos, falsa precisão ou classificação moral de alimentos.
- Animação sem função.
- Light como simples inversão do Dark.
- Dark com preto puro e elementos luminosos espalhados.
