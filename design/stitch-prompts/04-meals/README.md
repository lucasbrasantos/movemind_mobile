# Alimentação V2.1 — guia dos prompts para o Stitch

Rodada de **20/10/2026**. Status: prompts prontos; geração e aprovação visual
ainda pendentes. Não há telas Flutter de alimentação implementadas por esta entrega.

## Como executar esta rodada

1. Abra o mesmo projeto do Stitch em que já estão o design system e as telas do
   MoveMind. A referência cadastrada no repositório é
   [MoveMind — Checkpoint Visual 02 — Home Imersiva](https://stitch.withgoogle.com/projects/7650204592320953316).
2. Mantenha o design system e as telas aprovadas como contexto. Quando possível,
   selecione também a referência antiga correspondente à etapa que será revisada.
   Não refaça Home, autenticação, Água/Sono ou a identidade do produto.
3. Abra um arquivo da lista abaixo e copie **somente o bloco**
   `PROMPT PARA COLAR NO STITCH`. Cada bloco é autossuficiente; não é necessário
   reenviar toda a fundação ou o plano de implementação.
4. Envie um prompt por vez. Confira o resultado e refine essa etapa no próprio
   Stitch antes de passar à seguinte, conforme sua preferência.
5. Cada prompt pede **dois canvases separados**, Dark e Light, e títulos com
   `V2.1` para distinguir a revisão das referências antigas. Esses identificadores
   não aparecem dentro da interface. Preserve as versões anteriores.
6. Ao concluir, retorne com as capturas para comparar visual, fluxo e contrato.
   Aprovação das imagens precede a implementação Flutter.

## Ordem de envio

| Ordem desta rodada | Arquivo | Referência | O que precisa ficar claro |
|---:|---|---|---|
| 1 | [Prompt 07 — Entrada](meal-entry-dark-light.md) | 1 | Câmera principal, galeria/manual e faixa de retomada do rascunho |
| 2 | [Prompt 08 — Análise](meal-analysis-dark-light.md) | 2 | Processamento indeterminado; continuar depois é diferente de cancelar |
| 3 | [Prompt 09 — Revisão](meal-review-dark-light.md) | 3 | Principal preenchido, gramas, fontes e uma confirmação para o prato |
| 4 | [Prompt 10 — Resolver alimento](meal-fallback-dark-light.md) | 3.2 | Editor de um item no modo Manual, com nutrientes opcionais recolhidos |
| 5 | [Prompt 10.1 — Detalhe](meal-detail-dark-light.md) | 4, nova | Refeição registrada, foto, nutrientes, itens, editar/excluir |

A saída principal desta rodada é **10 canvases**, cinco composições × dois temas.
O número 10.1 insere o novo detalhe após a alimentação, preservando os números dos
demais prompts. O arquivo com `fallback` no nome foi mantido para preservar links;
seu conteúdo agora resolve um item, substituindo a antiga finalidade de desviar
todo o prato por baixa confiança.

Os outros prompts e a organização do canvas não precisam ser executados agora.
O [guia geral](../EXECUTION-GUIDE.md) conserva a sequência completa do pacote.

## Cenas demonstrativas e variações

- **Entrada:** mostra um rascunho existente para validar a retomada. Na variante
  sem rascunho, a faixa desaparece.
- **Análise:** mostra a identificação em andamento; não exibe resultados parciais,
  quantidade de alimentos, marcações na foto ou porcentagem.
- **Revisão/detalhe:** usam arroz 120 g e feijão 90 g com fonte TBCA, e frango com
  molho 150 g como estimativa de IA válida. Nenhum desses itens está pendente.
- **Resolução 3.2:** é um cenário alternativo, em que a composição de um molho não
  foi identificada. A pessoa escolheu Manual e digitou nome/gramas. Não é a tela
  seguinte obrigatória da revisão anterior.
- **Valores de protótipo:** 520 kcal, 55 g de carboidratos, 39 g de proteínas e
  16 g de gorduras são exemplos visuais, não resultado validado do backend.
  Preservar coerência entre revisão e detalhe; no app, os valores virão da API.

Os blocos descrevem estados adicionais sem solicitar novas telas automaticamente.
Ao refinar no Stitch, também vale conferir o modo Catálogo da resolução, a seção
manual expandida, um item com gramas ausentes e um resumo parcial. Refine um
estado por vez, sem criar uma prancha que misture todos os casos.

## Conferência antes de devolver as imagens

- [ ] Dois canvases independentes por prompt, com ações/conteúdo equivalentes.
- [ ] Identidade do MoveMind preservada; nenhum fluxo de outra área foi refeito.
- [ ] Português, títulos legíveis, sem sobreposição de avatar/ajuda/miniaturas.
- [ ] Câmera visível na primeira dobra, sem hero ou decoração tomando a tela.
- [ ] Sair da análise preserva o rascunho; cancelar é uma ação distinta.
- [ ] Uma sugestão principal por alimento; alternativas só ao pedir troca.
- [ ] Variantes do catálogo distinguíveis por preparo/descrição, além do nome.
- [ ] Estimativa válida não é tratada como erro ou pendência obrigatória.
- [ ] Item pendente pode ser resolvido sem apagar o restante do prato.
- [ ] Manual oferece nutrientes recolhidos por 100 g; omitir valores resulta em
      resumo parcial, não zeros.
- [ ] Somente gramas; sem TACO/Open Food Facts ou porcentagem de precisão.
- [ ] Foto e alimentos coerentes; quantidades/valores iguais na revisão e detalhe.
- [ ] Texto ampliado e teclado não ocultam campos/ações; CTA respeita safe areas.
- [ ] Detalhe reutilizável após confirmação e pelo histórico, sem novo botão de
      registrar ou tela bloqueante de parabéns.

As dez capturas principais não comprovam interação, acessibilidade ou execução
em dispositivo. Quando um estado não estiver visível, registrá-lo como pendente
de conferência, sem presumir aprovação.

## Onde guardar a próxima revisão

As quatro imagens atuais em `design/references/screens/nutritionalAnalysis` são
históricas e continuam preservadas. As novas referências aprovadas devem ficar
nessa área de design, com nomes que distingam etapa, tema e versão; não adicionar
ao bundle do aplicativo. Os canvases ainda não foram gerados por esta entrega.

Contrato, persistência de rascunho e sequência Flutter:
[plano de implementação](../../MEALS-IMPLEMENTATION-PLAN.md).
