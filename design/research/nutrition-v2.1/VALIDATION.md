# Validação da galeria

Registro da execução concluída em **20/10/2026, 21:08 (Brasília)**.
Nenhum teste adicional foi executado após a orientação do usuário para finalizar.

## Ambiente e resultado

- Playwright com Microsoft Edge 155.0.4283.62, em modo headless no Windows.
- Abertura direta por `file://`, sem servidor ou build.
- **12 verificações passaram**, sem erros JavaScript de página registrados.
- Imagens verificadas com requisições HTTP/HTTPS bloqueadas, confirmando a leitura local das 21 referências.
- Script reproduzível: [qa/gallery.spec.cjs](qa/gallery.spec.cjs). Resultados JSON e capturas locais ficam ignorados pelo Git.

## Verificações realizadas

1. Curadoria inicial, IDs únicos, seis aplicativos e caminhos locais.
2. Combinação dos filtros e recuperação do estado sem resultados.
3. Persistência de favoritas após recarga e exportação apenas das selecionadas.
4. Preservação do foco ao remover uma favorita na lista filtrada.
5. Comparação entre filtros, incluindo MoveMind, com limite de duas referências.
6. Ampliação, contenção do teclado no diálogo e retorno do foco ao fechar com Escape.
7. Decodificação das 21 imagens sem rede.
8. Persistência do tema e ausência de transbordamento horizontal nas dimensões avaliadas.
9. Preferência por movimento reduzido e ampliação de texto.
10. Falha de imagem sem perda da análise e do link da fonte.
11. Seleção e exportação utilizáveis quando o armazenamento é bloqueado.
12. Inicialização preservada quando os dados armazenados estão corrompidos.

Viewports avaliadas: **320 × 740, 390 × 844, 768 × 1024, 844 × 390 e 1440 × 1000**.
Também foram realizados checks de sintaxe JavaScript e `git diff --check` durante a implementação.

## Limites

Essas verificações não substituem uso em iPhone/Android físicos, Safari ou leitores
de tela. O teste de texto ampliado não equivale a uma validação completa de Dynamic
Type, e não foi realizada auditoria integral de conformidade WCAG. Algumas capturas
foram inspecionadas visualmente; não se afirma revisão visual exaustiva de todas as
combinações de tema, viewport e estado.

As fontes públicas foram consultadas durante a pesquisa. Não foram instalados nem
testados os aplicativos concorrentes. Capturas estáticas não comprovam interação,
animação, precisão nutricional ou desempenho. A referência de espera do YAZIO é
uma analogia de criação de plano, explicitamente identificada na galeria.

Não houve alteração de código Flutter ou backend; portanto, esta entrega não
executou suas suítes. Não foram feitos commits ou pushes.
