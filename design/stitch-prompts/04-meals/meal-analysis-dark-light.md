# Prompt 08 — Análise da refeição Dark + Light

Status: `PRONTO` — revisão V2.1 de 20/10/2026, aguardando geração/validação.

Saída esperada: exatamente 2 canvases mobile independentes, Dark + Light.

Referência do fluxo: 2 — envio, fila e processamento.

Copiar somente o bloco abaixo. Os títulos dos canvases identificam a revisão;
não exibir “CONCEITUAL” ou “V2.1” dentro da interface do aplicativo.

## PROMPT PARA COLAR NO STITCH

```text
Refatore a análise da refeição existente para o fluxo V2.1 do MoveMind. Entregue exatamente DUAS telas mobile independentes: uma Dark e uma Light, em canvases separados. Preserve outras etapas e versões antigas. Não gere resultado, erro, modal, desktop, tablet ou canvases adicionais.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Análise da refeição — Vitalidade Imersiva Dark V2.1
2. CONCEITUAL — Análise da refeição — Vitalidade Imersiva Light V2.1

IDENTIDADE E TEMAS
Continue no mesmo projeto MoveMind, com o design system e as telas aprovadas de Home, Registrar, Água e Sono. Preserve marca, ícones, proporções e componentes desse contexto; não redefina o design system nem altere outras jornadas.
Direção Vitalidade Imersiva: fotografia contextual, superfícies tonais, hierarquia editorial e ações claras. Montserrat em títulos/métricas; Be Vietnam Pro em rótulos, campos e corpo. Pouco efeito atmosférico, restrito à fotografia ou ao destaque principal.
Dark: navy #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1 e azul funcional #81B6FF. Light: fundo mineral #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, azul #1769AA e contorno interativo #788CA3. Coral/âmbar ligados à alimentação; verde acompanhado de texto/check quando houver confirmação. Use os tokens equivalentes já aprovados no projeto. Light tem profundidade própria, sem inversão automática do Dark. Evite pills em excesso, cards uniformes, glass/glow dominante e aparência clínica, gamer ou fitness agressiva.

OBJETIVO E ESTADO REPRESENTADO
A foto já foi recebida e está sendo processada. A pessoa precisa entender que o app está trabalhando, que pode sair e retomar e que nada será registrado automaticamente. Mostrar o momento “Identificando os alimentos”, com duração indeterminada.

ARQUITETURA IDÊNTICA NOS DOIS TEMAS
1. App bar compacta com voltar e “Analisando refeição”. Sem avatar ou ajuda sem destino.
2. Foto estável e reconhecível, em recorte editorial moderado. Para continuidade com revisão/detalhe, usar um prato de arroz branco, feijão e frango com molho. Não colocar pontos, caixas, alvos ou contornos sobre supostos ingredientes.
3. Indicador indeterminado discreto fora da fotografia; se linear, deixar explícito o movimento indeterminado, sem trecho preenchido que pareça percentual.
4. Título “Identificando os alimentos”.
5. Apoio “Estamos preparando os alimentos e as porções para você conferir.”
6. Uma única linha de status atual, com texto “Analisando a foto”. Não exibir cronograma de etapas concluídas ou previsão de tempo.
7. Área compacta em carregamento pode antecipar linhas de texto, sem nomes, números, fontes ou contagem. Skeleton não representa quantidade de alimentos detectados.
8. Mensagem útil “Pode sair desta tela. Você poderá retomar a análise pelo rascunho.” Isso significa recuperação no aplicativo, sem prometer notificação push.
9. Ação tonal “Continuar depois”, que sai preservando a análise; ação de menor destaque “Cancelar análise”, explicitamente distinta.
10. Nota “A refeição só será registrada depois da sua confirmação.”

ESTADOS E COMPORTAMENTO — NÃO GERAR OUTROS CANVASES
- Antes do recebimento: “Enviando foto”; depois: “Aguardando processamento”.
- Durante o processamento, o texto pode refletir a etapa real: “Identificando os alimentos”, “Buscando no catálogo”, “Conferindo as correspondências” ou “Estimando informações nutricionais”. Não marcar estimativa como etapa obrigatória de todos os pratos nem simular avanço por tempo.
- Ao terminar, abrir revisão com os itens disponíveis, mesmo quando só um deles precisar de correção.
- Voltar/“Continuar depois” preserva rascunho e não cancela. Cancelamento é explícito, aguarda confirmação do servidor e impede registrar resultado atrasado.
- Falha temporária: mensagem humana, por exemplo “O serviço de análise está indisponível agora”, com nova tentativa somente quando permitida e ação manual. Não exibir erro bruto, 503, quota, nome de modelo ou promessa de sucesso.
- Nova tentativa usa a foto já recebida quando disponível. Nunca disparar outra análise apenas porque o usuário reabriu a tela.
- Análise expirada ou cancelada tem explicação e caminhos de nova foto/manual; não continuar mostrando carregamento infinito.

ACESSIBILIDADE E VIABILIDADE
Viewport de referência 390×844dp, adaptável a 320–430dp em Android/iPhone, com safe areas, texto ampliável e alvos de toque de pelo menos 48×48dp. Contraste de texto normal 4.5:1 e controles 3:1; estado explicado por texto, não só cor. Conteúdo longo rola, sem encolher fontes para caber; rodapé fixo reserva espaço na lista e respeita teclado/área gestual.
Ícones vetoriais consistentes e fotos incorporadas à interface, sem assets em canvases separados. Controles nativos e componentes viáveis no Flutter atual. Movimento somente funcional, 150–300ms; reduced motion usa fade curto ou atualização imediata. Não exigir vídeo, 3D, scan effect, shaders ou bibliotecas de animação.

NÃO INCLUIR
“3 porções estimadas”, “detecções previstas”, alimentos parciais inventados, porcentagem, contagem regressiva, tempo restante, confiança, calorias, bounding boxes, scanlines ou botão de confirmação da refeição. Não anunciar leitura concluída antes do resultado real.

VERIFICAÇÃO FINAL
Exatamente dois canvases no mesmo estado. Foto sem marcações artificiais; processamento indeterminado; sair e cancelar são ações diferentes; texto em português; continuidade visual com Entrada, sem novas telas.
```

