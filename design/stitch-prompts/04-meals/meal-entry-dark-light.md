# Prompt 07 — Entrada da refeição Dark + Light

Status: `PRONTO` — revisão V2.1 de 20/10/2026, aguardando geração/validação.

Saída esperada: exatamente 2 canvases mobile independentes, Dark + Light.

Referência do fluxo: 1 — entrada; inclui retomada de rascunho.

Copiar somente o bloco abaixo. Os títulos dos canvases identificam a revisão;
não exibir “CONCEITUAL” ou “V2.1” dentro da interface do aplicativo.

## PROMPT PARA COLAR NO STITCH

```text
Refatore a entrada da refeição existente para o fluxo V2.1 do MoveMind. Entregue exatamente DUAS telas mobile independentes: uma Dark e uma Light, em canvases separados. Trabalhe somente nesta etapa, preservando as outras telas e as versões antigas. Não gere prancha comparativa, câmera aberta, desktop, tablet, variantes ou telas adicionais.

TÍTULOS EXATOS DOS CANVASES
1. CONCEITUAL — Entrada da refeição — Vitalidade Imersiva Dark V2.1
2. CONCEITUAL — Entrada da refeição — Vitalidade Imersiva Light V2.1

IDENTIDADE E TEMAS
Continue no mesmo projeto MoveMind, com o design system e as telas aprovadas de Home, Registrar, Água e Sono. Preserve marca, ícones, proporções e componentes desse contexto; não redefina o design system nem altere outras jornadas.
Direção Vitalidade Imersiva: fotografia contextual, superfícies tonais, hierarquia editorial e ações claras. Montserrat em títulos/métricas; Be Vietnam Pro em rótulos, campos e corpo. Pouco efeito atmosférico, restrito à fotografia ou ao destaque principal.
Dark: navy #050E1E, superfícies #071326–#102644, texto #DAE6FF/#98ACD1 e azul funcional #81B6FF. Light: fundo mineral #F3F7FC, superfícies #FFFFFF/#EAF1F8, texto #10213A/#52637A, azul #1769AA e contorno interativo #788CA3. Coral/âmbar ligados à alimentação; verde acompanhado de texto/check quando houver confirmação. Use os tokens equivalentes já aprovados no projeto. Light tem profundidade própria, sem inversão automática do Dark. Evite pills em excesso, cards uniformes, glass/glow dominante e aparência clínica, gamer ou fitness agressiva.

OBJETIVO E ESTADO REPRESENTADO
A pessoa abriu Registrar → Refeição para registrar em poucos toques. Foto é o caminho principal; galeria, catálogo e cadastro manual permanecem claros. A análise prepara alimentos/porções para revisão, sem salvar a refeição automaticamente.
Nesta captura existe um rascunho anterior do mesmo usuário. Mostrar retomada sem impedir o acesso aos outros caminhos. Não há análise nova em andamento.

ARQUITETURA IDÊNTICA NOS DOIS TEMAS
1. App bar simples: voltar e “Registrar refeição”. Sem avatar, ajuda genérica ou barra inferior.
2. Faixa compacta e tonal de rascunho, próxima ao topo: “Você tem uma refeição em rascunho”, apoio “Seus alimentos e ajustes estão guardados”, ação principal dessa faixa “Continuar rascunho” e ação discreta “Descartar”. Nada de card gigante ou modal aberto.
3. Fotografia editorial de refeição cotidiana em recorte compacto. Preservar o caráter imersivo da referência, reduzindo a altura para manter a ação de câmera visível na primeira dobra. A foto é ilustrativa, não um registro já analisado. Sem chips decorativos como “Ritmo alimentar” ou “Refeição consciente”.
4. Título “Registre do seu jeito” e apoio curto “Fotografe sua refeição e confira os alimentos antes de registrar.”
5. Única ação dominante da tela: “Fotografar refeição”, ícone de câmera e apoio “Você confirma antes de registrar”.
6. Ação secundária “Escolher da galeria”.
7. Caminhos manuais visíveis com menor ênfase: “Buscar no catálogo” e “Adicionar manualmente”. Ícones com rótulos completos, sem chips redundantes como “Digitar”.
8. Nota breve “A foto ajuda a estimar alimentos e porções.” Não colocar calorias, confiança, fontes ou resultados nesta entrada.

INTERAÇÕES E OUTROS ESTADOS — DESCREVER, NÃO GERAR
- Sem rascunho, a faixa some e o conteúdo sobe; não deixar um espaço vazio.
- “Continuar rascunho” recupera análise e ajustes; isso não registra a refeição.
- Começar outro registro com rascunho exige escolher entre continuar ou descartar; não sobrescrever silenciosamente.
- Câmera/galeria usam a interface nativa. Cancelar a seleção mantém esta tela. Permissão negada oferece orientação e mantém galeria/manual; não desenhar permissões do sistema.
- Depois de escolher a foto, o fluxo segue para envio/análise. Não construir câmera própria nem prévia com resultado fictício.

ACESSIBILIDADE E VIABILIDADE
Viewport de referência 390×844dp, adaptável a 320–430dp em Android/iPhone, com safe areas, texto ampliável e alvos de toque de pelo menos 48×48dp. Contraste de texto normal 4.5:1 e controles 3:1; estado explicado por texto, não só cor. Conteúdo longo rola, sem encolher fontes para caber; rodapé fixo reserva espaço na lista e respeita teclado/área gestual.
Ícones vetoriais consistentes e fotos incorporadas à interface, sem assets em canvases separados. Controles nativos e componentes viáveis no Flutter atual. Movimento somente funcional, 150–300ms; reduced motion usa fade curto ou atualização imediata. Não exigir vídeo, 3D, scan effect, shaders ou bibliotecas de animação.

NÃO INCLUIR
Macros, placares, ranking, diagnóstico, classificação saudável/não saudável, tempo prometido, percentual de precisão, assinatura de provedor, tela de câmera, modal aberto ou bottom navigation. Não transformar os caminhos manuais em abas de destinos principais.

VERIFICAÇÃO FINAL
Somente dois canvases, com conteúdo e ações equivalentes. Rascunho é retomável; câmera é a ação dominante; busca/manual ficam fáceis de encontrar. Marca preservada, sem texto cortado ou ação oculta atrás da safe area.
```

