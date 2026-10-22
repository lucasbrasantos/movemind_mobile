# Prompt 10 — Resolver um alimento Dark + Light

Status: `PRONTO` — revisão V2.1 de 20/10/2026, aguardando geração/validação.

Saída esperada: exatamente 2 canvases mobile independentes, Dark + Light.

Referência do fluxo: 3.2 — resolução por item; editor manual aberto.

Copiar somente o bloco abaixo. Os títulos dos canvases identificam a revisão;
não exibir “CONCEITUAL” ou “V2.1” dentro da interface do aplicativo.

## PROMPT PARA COLAR NO STITCH

```text
Refatore a antiga tela de “baixa confiança” para a resolução de UM alimento no fluxo V2.1 do MoveMind. Entregue exatamente DUAS telas mobile independentes, uma Dark e uma Light, cada uma com o mesmo editor de item aberto sobre a revisão da refeição. Cada canvas contém um único viewport; não desenhar revisão e editor lado a lado. Preserve as versões antigas e os demais fluxos. Não gerar outros estados, teclado, desktop, tablet ou canvases extras.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Resolver alimento — Vitalidade Imersiva Dark V2.1
2. CONCEITUAL — Resolver alimento — Vitalidade Imersiva Light V2.1

IDENTIDADE E TEMAS
Continue no mesmo projeto MoveMind, com o design system e as telas aprovadas de Home, Registrar, Água e Sono. Preserve marca, ícones, proporções e componentes desse contexto; não redefina o design system nem altere outras jornadas.
Direção Vitalidade Imersiva: fotografia contextual, superfícies tonais, hierarquia editorial e ações claras. Montserrat em títulos/métricas; Be Vietnam Pro em rótulos, campos e corpo. Pouco efeito atmosférico, restrito à fotografia ou ao destaque principal.
Dark: navy #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1 e azul funcional #81B6FF. Light: fundo mineral #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, azul #1769AA e contorno interativo #788CA3. Coral/âmbar ligados à alimentação; verde acompanhado de texto/check quando houver confirmação. Use os tokens equivalentes já aprovados no projeto. Light tem profundidade própria, sem inversão automática do Dark. Evite pills em excesso, cards uniformes, glass/glow dominante e aparência clínica, gamer ou fitness agressiva.

OBJETIVO E CENÁRIO
A análise produziu alimentos válidos, mas não identificou suficientemente a composição de um molho. A pessoa abriu esse item e escolheu preenchê-lo manualmente. Os demais alimentos e quantidades continuam preservados.
Este é um estado alternativo por item, não uma etapa obrigatória de todo prato e não um aviso geral de “baixa confiança”. Não apresentar preparação desconhecida como estimativa de IA concluída.

COMPOSIÇÃO IDÊNTICA NOS DOIS TEMAS
1. Contexto discreto da tela “Revisar refeição” ao fundo, com itens já preenchidos. Aplicar scrim acessível; sem sobreposição de títulos/avatar/miniaturas. Fundo não é interativo enquanto o editor estiver aberto.
2. Um único sheet alto, tonal e rolável, com cabeçalho “Identificar alimento” e fechar com alvo de 48dp. A composição deve ser viável como editor focado quando o texto/teclado exigir mais altura.
3. Mensagem contextual curta: “Falta identificar este molho”. Apoio “Os outros alimentos estão mantidos.” Não usar vermelho de falha crítica ou fotografia gigante.
4. Seletor de modo “Catálogo” / “Manual”, com “Manual” selecionado nesta captura.
5. Campo com label persistente “Nome do alimento”, preenchido pelo usuário com “Molho caseiro”. Campo numérico “Porção”, valor digitado 15 e unidade fixa g. São dados manuais demonstrativos, não uma identificação feita pela IA.
6. Seção recolhida “Informar nutrientes (opcional)”, com chevron e apoio visível “Valores por 100 g”. Não abrir sete campos na captura principal.
7. Explicação breve, próxima dessa seção: “Sem esses valores, o resumo nutricional ficará parcial.” Não usar linguagem técnica ou sugerir preenchimento obrigatório.
8. Única ação dominante do editor: “Usar este alimento”. Isso adiciona/resolve o item no rascunho e retorna à revisão; NÃO registra a refeição.
9. Ação discreta “Remover este item”. Fechar retorna sem aplicar alterações desse editor. Descarte não remove os outros alimentos.
10. Não mostrar um segundo botão “Confirmar e registrar” ativo no fundo, competindo com o editor.

COMO OS OUTROS MODOS FUNCIONAM — NÃO GERAR CANVASES ADICIONAIS
- Abrir a seção nutricional revela energia (kcal), carboidratos disponíveis (g), proteínas (g), gorduras (g), fibras (g), sódio (mg) e açúcares totais (g), todos opcionais e por 100 g, com labels/unidades persistentes. Campos vazios não viram zero. A seção rola sem esconder a ação no teclado. Se houver opção avançada de traço, ela é distinta de quantidade numérica.
- Selecionar “Catálogo” substitui o formulário manual pela busca; não empilhar formulário e resultados ao mesmo tempo.
- Ao trocar item com alternativas, mostrar primeiro até cinco opções sugeridas, com nome, preparo e descrição discriminante; depois permitir pesquisar. Exemplo de distinção: “Arroz branco — cozido, sem óleo” versus “Arroz branco — cozido, com óleo”. Fonte TBCA e comparação por 100 g podem ajudar sob demanda; IDs/códigos não são critério de escolha.
- Tocar uma opção a seleciona para este item; “Usar este alimento” aplica a escolha local. Não exigir cinco passos de confirmação. Manter gramas já corrigidas, a menos que o usuário as altere.
- Sem alternativa adequada: busca/manual continuam disponíveis. Busca sem resultado não significa que a análise falhou; erro técnico mostra ação de tentar a consulta novamente.
- Estimativa por IA válida já fica pronta na revisão. Não abrir este editor só porque sua fonte é IA ou porque uma confiança está ausente.
- Para item com gramas ausentes, pedir somente a porção quando a identidade já estiver resolvida.
- Nova foto é alternativa global quando a imagem inteira não ajuda, com aviso de substituição; não torná-la o botão principal deste editor.

ACESSIBILIDADE E VIABILIDADE
Viewport de referência 390×844dp, adaptável a 320–430dp em Android/iPhone, com safe areas, texto ampliável e alvos de toque de pelo menos 48×48dp. Contraste de texto normal 4.5:1 e controles 3:1; estado explicado por texto, não só cor. Conteúdo longo rola, sem encolher fontes para caber; rodapé fixo reserva espaço na lista e respeita teclado/área gestual.
Ícones vetoriais consistentes e fotos incorporadas à interface, sem assets em canvases separados. Controles nativos e componentes viáveis no Flutter atual. Movimento somente funcional, 150–300ms; reduced motion usa fade curto ou atualização imediata. Não exigir vídeo, 3D, scan effect, shaders ou bibliotecas de animação.

NÃO INCLUIR
TACO, Open Food Facts, fonte IA em alimento digitado manualmente, nutrientes inferidos do nada, “Preparação não identificada” marcada como estimativa pronta, porcentagem de certeza, bloqueio do prato inteiro, desaparecimento de itens válidos, avatar/help sobrepostos ou confirmação automática.

VERIFICAÇÃO FINAL
Somente dois canvases, editor Manual equivalente em ambos. Nome e gramas claros; nutrientes opcionais recolhidos e base 100 g explícita; seleção de modo Catálogo disponível; “Usar este alimento” resolve apenas o rascunho. O restante da refeição continua reconhecível e preservado.
```

