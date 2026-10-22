# Prompt 09 — Revisão da refeição Dark + Light

Status: `PRONTO` — revisão V2.1 de 20/10/2026, aguardando geração/validação.

Saída esperada: exatamente 2 canvases mobile independentes, Dark + Light.

Referência do fluxo: 3 — principal preenchido e confirmação única.

Copiar somente o bloco abaixo. Os títulos dos canvases identificam a revisão;
não exibir “CONCEITUAL” ou “V2.1” dentro da interface do aplicativo.

## PROMPT PARA COLAR NO STITCH

```text
Refatore a revisão da refeição existente para o fluxo V2.1 do MoveMind. Entregue exatamente DUAS telas mobile independentes: uma Dark e uma Light, em canvases separados. Preserve as demais etapas e versões antigas. Não abrir modais, alternativas ou teclado; não gerar detalhe final, desktop, tablet ou outros canvases.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Revisão da refeição — Vitalidade Imersiva Dark V2.1
2. CONCEITUAL — Revisão da refeição — Vitalidade Imersiva Light V2.1

IDENTIDADE E TEMAS
Continue no mesmo projeto MoveMind, com o design system e as telas aprovadas de Home, Registrar, Água e Sono. Preserve marca, ícones, proporções e componentes desse contexto; não redefina o design system nem altere outras jornadas.
Direção Vitalidade Imersiva: fotografia contextual, superfícies tonais, hierarquia editorial e ações claras. Montserrat em títulos/métricas; Be Vietnam Pro em rótulos, campos e corpo. Pouco efeito atmosférico, restrito à fotografia ou ao destaque principal.
Dark: navy #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1 e azul funcional #81B6FF. Light: fundo mineral #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, azul #1769AA e contorno interativo #788CA3. Coral/âmbar ligados à alimentação; verde acompanhado de texto/check quando houver confirmação. Use os tokens equivalentes já aprovados no projeto. Light tem profundidade própria, sem inversão automática do Dark. Evite pills em excesso, cards uniformes, glass/glow dominante e aparência clínica, gamer ou fitness agressiva.

OBJETIVO E VERDADE DO PRODUTO
A pessoa fotografou e recebeu uma escolha principal por alimento, já preenchida. No caminho comum, confere e toca uma vez em “Confirmar e registrar”. “Trocar” é opcional; não obrigar a escolher entre cinco candidatos ou confirmar cada item.
As fontes atuais são TBCA, Estimativa por IA e Manual. A origem nutricional não informa se a porção foi pesada. Uma estimativa válida pode estar pronta para registrar; não usar IA como sinônimo de pendência. Confiança do modelo não é garantia de precisão nutricional.

ARQUITETURA IDÊNTICA NOS DOIS TEMAS
1. App bar “Revisar refeição”, com voltar; sem avatar, ajuda genérica ou bottom navigation.
2. Header editorial compacto, com miniatura do mesmo prato de arroz/feijão/frango da análise. Título “Confira sua refeição” e apoio “Se estiver tudo certo, é só confirmar.” Sem banner “DETECÇÃO IA”.
3. Descrição editável “Refeição”, data/hora civil “20 out · 12:30”, categoria opcional demonstrativa “Prato com arroz, feijão e frango” e seção recolhida “Observações”. Não sugerir “Almoço” automaticamente pelo horário.
4. Lista com três alimentos principais já selecionados, todos válidos neste exemplo:
   - “Arroz branco” — descrição “Cozido, sem óleo” — fonte “TBCA” — campo “Porção” com 120 e unidade fixa g.
   - “Feijão carioca” — descrição “Cozido, com caldo” — fonte “TBCA” — porção 90 g.
   - “Frango com molho” — descrição “Preparação estimada pela foto” — fonte “Estimativa por IA” — porção 150 g.
5. Cada item mostra ação textual “Trocar” e remoção acessível, com campo de gramas simples e unidade persistente. Sem botões +/−/lápis competindo com o mesmo campo, sem unidades alternativas, IDs ou códigos TBCA na leitura principal. Sem “Confirmado” em cada linha antes de registrar a refeição.
6. Próximo da estimativa, explicação breve sob demanda: “Os nutrientes deste item foram estimados por IA.” Não sugerir que foram calculados a partir do abacate/frango da TBCA ou de uma receita cadastrada.
7. “Adicionar alimento” visível e secundário, para busca ou cadastro manual.
8. Resumo compacto “Resumo nutricional” com energia 520 kcal, carboidratos 55 g, proteínas 39 g e gorduras 16 g. São valores exclusivamente demonstrativos deste protótipo, repetidos no detalhe; não alegar consulta real ao banco. Nota visível “Inclui estimativa por IA”. Não mostrar meta, score, progresso ou avaliação moral.
9. Rodapé com única ação dominante “Confirmar e registrar”. Apoio discreto “Confira principalmente as porções.” Lista deve rolar sem ficar atrás do botão.

CORREÇÕES E ESTADOS — NÃO GERAR VARIANTES
- “Trocar” abre resolução de somente aquele item: até cinco alternativas sob demanda, seguidas de busca no catálogo. Cada alternativa precisa de nome e preparo/descrição discriminantes; se útil, comparar nutrientes por 100 g. Nunca apresentar cinco linhas indistinguíveis diferenciadas só por ID.
- Item com porção ausente: campo vazio e “Informe a porção em gramas”; não preencher zero.
- Item não resolvido: “Precisamos identificar este alimento”, com “Resolver”. Só essa linha recebe atenção; os demais permanecem preenchidos. Confirmação só fica disponível depois de resolver ou remover explicitamente a pendência.
- Item manual sem nutrientes: nome/gramas válidos permitem registrar, mas resumo deve dizer “Resumo parcial” e “Alguns itens não têm nutrientes informados”. Ausência não vira 0. Traço tem rótulo próprio, e não valor zero.
- Editar atualiza uma prévia única da refeição, com estado “Atualizando valores…”. Falha da prévia preserva os campos; não exibir totais antigos como atuais.
- Carregando confirmação: “Registrando…”, sem segundo envio. Resposta incerta oferece “Verificar registro”, preservando o rascunho. Sucesso abre o detalhe real da refeição.
- Voltar preserva ajustes. Trocar a foto não é um atalho de destaque: iniciar outra análise exige ação explícita, pois pode substituir as escolhas.

ACESSIBILIDADE E VIABILIDADE
Viewport de referência 390×844dp, adaptável a 320–430dp em Android/iPhone, com safe areas, texto ampliável e alvos de toque de pelo menos 48×48dp. Contraste de texto normal 4.5:1 e controles 3:1; estado explicado por texto, não só cor. Conteúdo longo rola, sem encolher fontes para caber; rodapé fixo reserva espaço na lista e respeita teclado/área gestual.
Ícones vetoriais consistentes e fotos incorporadas à interface, sem assets em canvases separados. Controles nativos e componentes viáveis no Flutter atual. Movimento somente funcional, 150–300ms; reduced motion usa fade curto ou atualização imediata. Não exigir vídeo, 3D, scan effect, shaders ou bibliotecas de animação.

NÃO INCLUIR
TACO, Open Food Facts, score saudável, percentual de certeza, alta/média correspondência inventada, seleção obrigatória de candidatos, registro automático, check de registro concluído por item, escolha de colher/xícara/unidade, foto incompatível com os alimentos ou informações essenciais truncadas.

VERIFICAÇÃO FINAL
Somente dois canvases, mesmos três itens e valores. TBCA e estimativa válida coexistem sem desviar o prato; porções e “Trocar” são claros; confirmar exige um único toque no caminho válido; detalhe/alternativas não aparecem nesta captura.
```

