# Template — uma tela funcional em Dark + Light

Este é um modelo de autoria, não um prompt executável. Cada arquivo derivado deve
ser autossuficiente e substituir todos os campos entre colchetes.

## Regra de saída

Todo prompt derivado deve começar com uma instrução equivalente a esta:

> Gere exatamente duas telas de interface mobile Android independentes para a
> mesma tela funcional: uma Dark e uma Light, cada uma em seu próprio canvas.
> Entregue somente esses dois canvases, com arquitetura, conteúdo, componentes,
> ações e ordem idênticos. Não crie uma prancha comparativa, um mockup duplo ou
> uma única tela contendo os dois temas. Não gere variantes, assets isolados,
> component sheet, estado adicional, tablet, desktop ou terceira tela.

## Estrutura obrigatória

```text
PROMPT PARA COLAR NO STITCH

1. SAÍDA OBRIGATÓRIA
- Exatamente 2 telas mobile Android.
- Título exato do canvas Dark.
- Título exato do canvas Light.
- Cada tema em um canvas mobile independente.
- Não criar comparison board, device mockup duplo ou canvas único com os dois
  temas.
- Nenhuma outra tela ou variante.

2. REFERÊNCIA E PRODUTO
- Projeto e Home aprovada.
- Essência do MoveMind.
- Direção Vitalidade Imersiva.

3. OBJETIVO DA TELA
- Tarefa principal.
- Momento de uso.
- Resultado esperado.

4. ARQUITETURA COMPARTILHADA
- Ordem exata das seções.
- Componentes e ações.
- Textos e dados demonstrativos.
- Navegação e comportamento de voltar.

5. DARK
- Atmosfera, superfícies, contraste e adaptação das imagens.
- Cores semânticas e elevação.
- Glow/gradiente localizado, quando necessário.

6. LIGHT
- Atmosfera mineral clara, superfícies e contraste.
- Cores funcionais acessíveis.
- Profundidade sem depender de sombra ou branco sobre branco.

7. IMAGENS E ILUSTRAÇÕES
- Assunto, enquadramento e color grading.
- Incorporar os visuais às telas.
- Não gerar canvases contendo somente imagens.

8. INTERAÇÃO E MOTION
- Estados representados na tela.
- Pressed, loading, erro ou sucesso quando aplicável.
- Motion funcional de 150–300ms e reduced motion.
- Haptic somente quando útil.

9. ACESSIBILIDADE E FLUTTER
- 48dp, safe areas, contraste, escala de texto e ordem de leitura.
- Viabilidade com ThemeData, tokens, widgets nativos, SVG e WebP.

10. PROIBIÇÕES
- Lista de desvios específicos e anti-padrões globais.

11. VERIFICAÇÃO FINAL
- Confirmar internamente que existem somente os dois canvases pedidos.
- Confirmar paridade estrutural Dark/Light.
- Não incluir explicações, documentação ou telas auxiliares no canvas.
```

## Critério de compactação

O objetivo é reduzir a quantidade de prompts sem perder controle:

- Permitido: Dark + Light da mesma tela funcional no mesmo prompt.
- Não permitido: misturar telas funcionalmente diferentes apenas para economizar
  prompts.
- Fluxos com várias etapas, como alimentação, usam um prompt por etapa. Cada etapa
  gera seu próprio par Dark + Light.
