# Prompt 15 — Home vazia e erro recuperável Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 4 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente QUATRO telas de interface mobile Android independentes para dois estados fundamentais da Home diária do MoveMind: Primeiro dia sem registros e Erro recuperável de atualização, cada um em Dark e Light. Não criar prancha comparativa, vários celulares no mesmo canvas, component sheet, desktop, tablet, imagens isoladas, variantes adicionais ou quinta tela.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Home primeiro dia — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Home primeiro dia — Vitalidade Imersiva Light 01
3. CONCEITUAL — Home erro recuperável — Vitalidade Imersiva Dark 01
4. CONCEITUAL — Home erro recuperável — Vitalidade Imersiva Light 01

REFERÊNCIA
Use as Homes aprovadas como north star e mantenha sua arquitetura principal, navegação e identidade. A direção “Vitalidade Imersiva” é health-tech cinematográfica, dinâmica, premium e humana. Montserrat em títulos/métricas, Be Vietnam Pro em corpo/controles. Estados vazios e de erro devem orientar a próxima ação sem empobrecer a tela ou culpabilizar Lucas.

TELA 1 E 2 — PRIMEIRO DIA SEM REGISTROS
1. Header com saudação “Bom dia, Lucas” e data curta, respeitando safe area.
2. Hero editorial adaptado ao primeiro uso: imagem contextual de começo de rotina e título “Seu dia começa com um registro.”
3. Apoio “Adicione o que fizer sentido agora. O MoveMind organiza o restante com você.”
4. CTA principal “Fazer primeiro registro”.
5. Ações rápidas visíveis e utilizáveis: Água, Sono e Refeição, com iconografia consistente e composição variada. Não esconder toda a utilidade por falta de histórico.
6. Área de resumos com estado vazio contextual: “Ainda sem registros hoje” e orientação breve “Escolha uma ação rápida para começar.” Não usar zeros gigantes, gráfico vazio ou porcentagem 0% como julgamento.
7. Pequena ilustração ou forma orgânica que responda à atmosfera da Home, sem mascote e sem ocupar a tela inteira.
8. Bottom navigation Hoje, Registros, Registrar, Insights e Perfil; Hoje selecionado.

TELA 3 E 4 — ERRO RECUPERÁVEL DE ATUALIZAÇÃO
1. Preservar header, estrutura e bottom navigation da Home para manter contexto.
2. Banner tonal acessível próximo do topo com ícone, título “Não foi possível atualizar seu dia” e texto “Confira sua conexão e tente novamente.”
3. Botão “Tentar novamente” dentro ou logo após o banner, com área de toque adequada.
4. Manter ações rápidas visíveis. Se uma ação exigir conexão, indicar indisponibilidade com rótulo e ícone; não prometer salvamento offline nem perda de dados.
5. Nas áreas sem dados confiáveis, usar estado neutro “Dados temporariamente indisponíveis”, sem números inventados ou skeleton simultâneo.
6. Permitir dispensar o banner com botão rotulado, sem remover o acesso a “Tentar novamente”.
7. Não usar tela vazia total, alerta vermelho dominante, linguagem de culpa, stack trace ou código técnico.

DARK
Fundo #050E1E; superfícies #071326–#102644; texto #DAE6FF/#98ACD1; azul #81B6FF; verde #66E48C; âmbar #FFB45B para atenção recuperável. Coral somente se indispensável, nunca como atmosfera inteira de erro. Um glow localizado pode existir no hero do primeiro dia; não aplicar ao banner.

LIGHT
Fundo #F3F7FC; superfícies #FFFFFF/#EAF1F8; texto #10213A/#52637A; contorno #788CA3; foco #1769AA; âmbar funcional #9A5600. O banner precisa de texto escuro e contraste acessível. Preserve profundidade por recortes e tons; não criar pilha de cards brancos nem inverter o Dark.

MOTION E HAPTICS
Entrada do estado vazio em 180–260ms, sem celebração exagerada. Erro aparece por fade curto; retry responde em 80–150ms e usa loading no próprio botão, impedindo toques duplicados. Haptic leve no retry e sucesso posterior, não no aparecimento do erro. Reduced motion remove deslocamentos e usa atualização instantânea ou fade curto.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, adaptável 360–430dp, safe areas e inset da navegação. Touch targets 48dp, gaps 8dp, contraste 4.5:1, componentes 3:1, estados com ícone+título+texto, foco visível, TalkBack e ampliação de texto sem ocultar ações. Viável com ThemeData, tokens semânticos, Scaffold, banners/cards nativos, SVG e WebP; sem nova arquitetura, 3D, vídeo, Rive, Lottie ou shader.

PROIBIÇÕES
Não gerar diagnóstico, culpa, streak, ranking, zero humilhante, alerta vermelho em tela inteira, erro técnico, promessa de offline, logomark, emojis, bento grid obrigatório, glass/glow dominante ou qualquer tela além das quatro solicitadas.

VERIFICAÇÃO FINAL
Confirme exatamente quatro canvases independentes: Home primeiro dia Dark/Light e Home erro recuperável Dark/Light. Preservar paridade funcional, títulos exatos e a mesma identidade das Homes aprovadas.
```

