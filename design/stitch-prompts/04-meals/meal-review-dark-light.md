# Prompt 09 — Revisão da refeição Dark + Light

Status: `PRONTO`  
Saída esperada: exatamente 2 telas mobile independentes

## PROMPT PARA COLAR NO STITCH

```text
Gere exatamente DUAS telas de interface mobile Android independentes para revisar e confirmar uma refeição no MoveMind: uma Dark e uma Light, cada uma em seu próprio canvas. Não criar prancha comparativa, mockup duplo, variantes, telas de detalhe, modais abertos, desktop, tablet, imagens isoladas ou terceira tela.

TÍTULOS EXATOS
1. CONCEITUAL — Revisão da refeição — Vitalidade Imersiva Dark 01
2. CONCEITUAL — Revisão da refeição — Vitalidade Imersiva Light 01

REFERÊNCIA E PRINCÍPIO
Use as telas anteriores como north star. Esta etapa recebe candidatos da análise por imagem e exige confirmação humana. Fonte nutricional, confiança, quantidade e unidade devem ser compreensíveis e editáveis. TBCA e TACO representam correspondências em bases oficiais; Open Food Facts é fallback de produto; “Estimativa por IA” é estimativa e nunca deve parecer fonte oficial ou certeza clínica.

OBJETIVO
Permitir que Lucas revise rapidamente o que foi identificado, corrija quantidades, remova ou adicione itens e só então confirme o registro.

ARQUITETURA COMPARTILHADA
1. App bar com voltar e título “Revise sua refeição”; sem bottom navigation.
2. Thumbnail da foto capturada integrada a um header editorial compacto.
3. Título “Confira antes de salvar”.
4. Apoio “Ajuste alimentos e quantidades quando necessário.”
5. Lista vertical editável, com ritmo variado e não uma tabela apertada:
   - “Arroz integral” — 120 g — chip “TBCA” — texto “Alta correspondência”.
   - “Feijão carioca” — 90 g — chip “TACO” — texto “Alta correspondência”.
   - “Frango grelhado” — 150 g — chip “TBCA” — texto “Correspondência média · revise”.
6. Cada item possui editar quantidade, alterar unidade e remover, com ícones vetoriais e rótulos acessíveis. Confiança usa texto + ícone, nunca só cor.
7. Ação visível “Adicionar alimento”.
8. Resumo estimado discreto “Resumo da refeição”, mostrando energia e poucos macronutrientes apenas como síntese informativa, acompanhado de “Valores estimados conforme os itens revisados”. Não enfatizar calorias como score.
9. CTA principal “Confirmar e registrar”.
10. Ação secundária “Voltar à foto”.
11. Nota: “Você mantém o controle do que será salvo.”

ESTADOS PREVISTOS, SEM TELAS EXTRAS
Editar abre futuro bottom sheet/campo numérico; remover exige confirmação somente quando necessário; loading desabilita CTA e mostra “Registrando…”; sucesso futuro por snackbar. Não criar esses estados como canvases e não mostrar modal aberto na composição principal.

DARK
Fundo #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1. Azul #81B6FF para ações, verde #66E48C para confirmação, âmbar #FFB45B para “revise”, coral para alimentação e contornos visíveis. Glow apenas no CTA ou fotografia, não nos chips e linhas.

LIGHT
Fundo #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, azul #1769AA, verde #187A47, âmbar #9A5600, coral #B94C3D e contorno #788CA3. Chips têm fill suave e texto acessível. Manter profundidade editorial sem sombra pesada ou cards brancos repetitivos.

COMPOSIÇÃO E TIPOGRAFIA
Montserrat em título e resumo; Be Vietnam Pro em itens e controles. Lista rolável com CTA protegido da área gestual e inset inferior. Foto única incorporada ao header; não criar asset isolado. Ícones SVG consistentes, não emojis. Evitar tabela, bento ou excesso de pills.

ACESSIBILIDADE E FLUTTER
Android 390×844dp, adaptável 360–430dp, touch 48dp, espaços 8dp, contraste 4.5:1, componentes 3:1, labels explícitas, campos com unidade, ordem TalkBack foto→itens→resumo→CTA, ampliação de texto e cor nunca sozinha. Viável com ThemeData, tokens, ListView, cards tonais, chips semânticos, TextFormField/bottom sheet nativo, SVG e WebP; sem vídeo, 3D, Rive, Lottie, shader ou arquitetura nova.

MOTION E HAPTICS
Edição e expansão em 150–300ms, feedback de toque 80–150ms, haptic leve apenas ao confirmar o registro. Reduced motion usa fades curtos. Nada de celebração exagerada ou animação infinita.

PROIBIÇÕES
Não classificar alimento como bom/ruim, não mostrar diagnóstico, dieta prescrita, score, culpa, precisão falsa, confirmação automática, fonte “IA” como oficial ou item sem possibilidade de edição. Não criar modal, resultado de sucesso, histórico, bottom navigation, grid denso, glow dominante ou qualquer canvas além do par Revisão Dark/Light.

VERIFICAÇÃO FINAL
Confirme exatamente dois canvases independentes, mesmos três itens, fontes, confiança, quantidades e ações, temas adaptados, títulos exatos e nenhuma tela adicional.
```

