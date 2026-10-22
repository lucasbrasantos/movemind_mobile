# Prompt 10.1 — Detalhe da refeição Dark + Light

Status: `PRONTO` — revisão V2.1 de 20/10/2026, aguardando geração/validação.

Saída esperada: exatamente 2 canvases mobile independentes, Dark + Light.

Referência do fluxo: 4 — refeição confirmada; nova referência.

Copiar somente o bloco abaixo. Os títulos dos canvases identificam a revisão;
não exibir “CONCEITUAL” ou “V2.1” dentro da interface do aplicativo.

## PROMPT PARA COLAR NO STITCH

```text
Crie o detalhe final da refeição no fluxo V2.1 do MoveMind, seguindo o design system e as revisões de alimentação já existentes neste projeto. Entregue exatamente DUAS telas mobile independentes: uma Dark e uma Light, em canvases separados. Esta é uma tela de consulta do registro real, reutilizada depois de confirmar e ao abrir Registros. Não criar tela de parabéns, edição aberta, modal, histórico, desktop, tablet ou outros canvases.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Detalhe da refeição — Vitalidade Imersiva Dark V2.1
2. CONCEITUAL — Detalhe da refeição — Vitalidade Imersiva Light V2.1

IDENTIDADE E TEMAS
Continue no mesmo projeto MoveMind, com o design system e as telas aprovadas de Home, Registrar, Água e Sono. Preserve marca, ícones, proporções e componentes desse contexto; não redefina o design system nem altere outras jornadas.
Direção Vitalidade Imersiva: fotografia contextual, superfícies tonais, hierarquia editorial e ações claras. Montserrat em títulos/métricas; Be Vietnam Pro em rótulos, campos e corpo. Pouco efeito atmosférico, restrito à fotografia ou ao destaque principal.
Dark: navy #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1 e azul funcional #81B6FF. Light: fundo mineral #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, azul #1769AA e contorno interativo #788CA3. Coral/âmbar ligados à alimentação; verde acompanhado de texto/check quando houver confirmação. Use os tokens equivalentes já aprovados no projeto. Light tem profundidade própria, sem inversão automática do Dark. Evite pills em excesso, cards uniformes, glass/glow dominante e aparência clínica, gamer ou fitness agressiva.

OBJETIVO E ESTADO REPRESENTADO
A confirmação foi concluída e a refeição foi registrada. A pessoa consegue consultar o que comeu, os valores e suas fontes, com acesso a editar/excluir. Usar a mesma refeição demonstrativa da revisão: arroz branco 120 g, feijão carioca 90 g e frango com molho 150 g. Não alterar números/alimentos entre revisão e detalhe.

ARQUITETURA IDÊNTICA NOS DOIS TEMAS
1. App bar compacta com voltar e título “Refeição”. Voltar respeita a origem; não exibir bottom navigation neste fluxo focado.
2. Feedback discreto de chegada “Refeição registrada”, com check e texto, sem ocupar a tela. Ele aparece só após confirmação; ao consultar pelo histórico, não reaparece como nova gravação.
3. Header editorial com a mesma foto do prato de arroz, feijão e frango, data/hora “20 out · 12:30”, descrição “Refeição” e categoria “Prato com arroz, feijão e frango”. Foto em altura moderada; informação prioritária não fica perdida abaixo de um hero gigante.
4. Observações demonstrativas “Molho preparado em casa”, com hierarquia secundária; quando ausentes, a seção simplesmente não aparece.
5. Resumo nutricional de leitura rápida: 520 kcal, carboidratos 55 g, proteínas 39 g e gorduras 16 g. Valores ilustrativos de protótipo, os mesmos da revisão; não alegar cálculo real ou recomendação de consumo.
6. Nota acessível junto ao resumo “Inclui estimativa por IA”. Ela explica procedência sem alarmismo e sem afirmar que todos os valores vieram da TBCA.
7. Lista de alimentos somente leitura, com porção consumida e fonte:
   - “Arroz branco” — “Cozido, sem óleo” — 120 g — TBCA.
   - “Feijão carioca” — “Cozido, com caldo” — 90 g — TBCA.
   - “Frango com molho” — “Preparação estimada pela foto” — 150 g — Estimativa por IA.
8. Expansão “Ver nutrientes” para fibras, sódio e demais valores disponíveis, com unidade e origem. A leitura principal mostra a quantidade consumida; base por 100 g, quando útil no detalhe técnico, é explicitamente rotulada e não se mistura ao total da porção.
9. Ação secundária clara “Editar refeição”. “Excluir refeição” tem menor destaque e confirmação posterior, sem aparência de erro permanente. Não repetir o botão “Confirmar e registrar”, pois já foi registrado.

VARIAÇÕES E COMPORTAMENTO — NÃO GERAR OUTROS CANVASES
- Manual sem nutrientes: fonte “Manual”, valores ausentes com “—”; resumo “Resumo parcial” com explicação “Alguns itens não têm nutrientes informados”. Não completar nutrientes com zeros ou IA automaticamente.
- Zero informado aparece como 0; traço é exibido como “Traço”; ausência continua “—”. Estimativa, dado parcial e alimento manual são conceitos distintos.
- Só exibir dados nutricionais retornados pelo registro. Não redesenhar total atual com base em uma busca nova do catálogo; edições de gramas preservam a base histórica no servidor.
- Editar abre rascunho protegido; quantidade pode ser ajustada, alimento pode ser trocado e conflito com outra edição exige atualização. Não editar campos nesta captura de detalhe.
- Foto indisponível usa placeholder calmo com nova tentativa, sem ocultar a refeição. O acesso à foto é privado e temporário, mas não mostrar bucket, URL, caminho, Supabase ou credenciais na interface.
- Excluir pede confirmação explícita e só sai do detalhe quando o servidor confirmar. Falha posterior ao salvar não significa que o registro foi perdido.
- Registro manual sem foto usa composição tonal compacta, sem inventar fotografia de refeição consumida.

ACESSIBILIDADE E VIABILIDADE
Viewport de referência 390×844dp, adaptável a 320–430dp em Android/iPhone, com safe areas, texto ampliável e alvos de toque de pelo menos 48×48dp. Contraste de texto normal 4.5:1 e controles 3:1; estado explicado por texto, não só cor. Conteúdo longo rola, sem encolher fontes para caber; rodapé fixo reserva espaço na lista e respeita teclado/área gestual.
Ícones vetoriais consistentes e fotos incorporadas à interface, sem assets em canvases separados. Controles nativos e componentes viáveis no Flutter atual. Movimento somente funcional, 150–300ms; reduced motion usa fade curto ou atualização imediata. Não exigir vídeo, 3D, scan effect, shaders ou bibliotecas de animação.

NÃO INCLUIR
TACO, Open Food Facts, semáforo saudável/não saudável, score de dieta, meta de calorias, diagnóstico, progresso, confete, tela bloqueante de sucesso, percentuais de precisão, controles de edição na lista ou exposição de detalhes internos dos provedores.

VERIFICAÇÃO FINAL
Exatamente dois canvases, conteúdo/ações equivalentes e coerentes com a revisão. Detalhe útil depois de registrar e no histórico; foto e fontes claras; nutrientes consumidos compreensíveis; editar/excluir disponíveis sem competir com a leitura.
```
