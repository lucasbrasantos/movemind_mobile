# Prompt 07 — Entrada da refeição Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para a entrada de uma refeição no MoveMind: uma Dark e uma Light, cada uma em seu próprio canvas. Não criar prancha comparativa, mockup duplo, variantes, visual da câmera aberto, estados extras, desktop, tablet, imagens isoladas ou terceira tela.

TÍTULOS EXATOS
1. CONCEITUAL — Entrada da refeição — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Entrada da refeição — Vitalidade Imersiva Light 01

REFERÊNCIA E CONTEXTO
Use as Homes, o Hub Registrar, Água e Sono aprovados como north star. Esta tela é aberta após escolher “Refeição”. MoveMind é uma health-tech jovem e expressiva; a câmera é o caminho rápido recomendado, mas busca e cadastro manual permanecem visíveis. A IA identifica candidatos e o usuário sempre revisa antes de salvar. Nada deve parecer diagnóstico, certeza clínica ou julgamento moral do alimento.

OBJETIVO
Permitir que Lucas escolha como registrar sua refeição em poucos segundos, entendendo que a foto será analisada e confirmada antes do registro.

ARQUITETURA COMPARTILHADA
1. App bar compacta com voltar e título “Registrar refeição”; sem bottom navigation.
2. Hero visual assimétrico e cinematográfico com fotografia editorial de uma refeição cotidiana equilibrada, vista de cima ou em ângulo humano, recortada organicamente. Evitar stock publicitário e perfeição irreal.
3. Título principal “Registre do seu jeito”.
4. Apoio “Use uma foto para começar mais rápido ou adicione os alimentos manualmente.”
5. Ação primária dominante “Fotografar refeição”, com ícone vetorial de câmera, microtexto “Você revisa tudo antes de salvar” e área visual rica, sem simular câmera aberta.
6. Ação secundária “Escolher da galeria”, visualmente distinta, mas menor.
7. Separador textual acessível “ou”.
8. Ação manual “Buscar alimento”, com ícone vetorial de busca.
9. Ação manual secundária “Adicionar manualmente”.
10. Nota discreta com ícone informativo: “A identificação por imagem pode conter estimativas.”
11. Nenhum resumo nutricional, resultado, confiança ou fonte nesta etapa.

DARK
Fundo #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1. Refeição usa coral/âmbar controlado com azul #81B6FF; verde apenas como apoio. Um gradiente atmosférico pode integrar a fotografia e um glow muito localizado pode enfatizar a câmera. Não usar preto puro ou iluminação neon de restaurante.

LIGHT
Fundo #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, coral #B94C3D, âmbar #9A5600, azul #1769AA e contorno #788CA3. Color grading claro com sombras frias e luz quente natural. Preserve profundidade por recortes e tons; não criar cards brancos uniformes nem inverter o Dark.

IMAGEM E IDENTIDADE
Use uma única fotografia relevante, incorporada ao hero. Alimentos reais e reconhecíveis, composição cotidiana e diversidade cultural sem prometer identificação exata. Não gerar a fotografia em canvas separado. Montserrat em títulos; Be Vietnam Pro em interface. Ícones SVG arredondados e consistentes, nunca emoji ou ligatura textual.

INTERAÇÃO E ESTADOS, SEM TELAS EXTRAS
Pressed em 80–150ms; permissão de câmera/galeria será tratada pelo sistema no futuro e não deve aparecer agora. Se a permissão falhar, o app oferecerá tentar novamente e manterá as alternativas manuais, mas não crie canvas de permissão ou erro. Haptic leve ao escolher câmera. Reduced motion usa fade curto.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, adaptável 360–430dp, safe areas, touch targets 48dp, espaço 8dp, contraste 4.5:1, componentes 3:1, todas as ações com rótulo textual, ordem TalkBack clara e ampliação de texto. Viável com ThemeData, tokens, widgets nativos, image_picker/câmera somente se futuramente justificado, SVG e WebP; o visual não deve exigir vídeo, 3D, Rive, Lottie, shader ou nova arquitetura.

PROIBIÇÕES
Não abrir viewfinder, não mostrar análise, resultados, macros, calorias, fontes, confiança, diagnóstico ou “alimento saudável/não saudável”. Não criar login, Home, bottom sheet, bottom navigation, bento grid, glass/glow dominante, badge chamativo “IA”, emojis ou qualquer canvas além do par de Entrada Dark/Light.

VERIFICAÇÃO FINAL
Confirme exatamente dois canvases independentes, mesma arquitetura e textos, Dark e Light adaptados, câmera claramente principal, manual claramente disponível, títulos exatos e nenhuma tela extra.
```

