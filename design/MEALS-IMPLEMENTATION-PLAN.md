# Alimentação mobile: aderência dos protótipos e plano de implementação

Data: **20/10/2026**. Status: **planejamento para validação; nenhuma tela ou
integração de alimentação implementada nesta etapa**.

## Objetivo e contrato de referência

Permitir fotografar, aguardar, conferir uma sugestão principal por alimento e
confirmar uma vez. Correções aparecem quando necessárias, preservando os itens
já resolvidos. A refeição só existe no histórico após confirmação do backend.

Fonte de verdade: backend V2.1, `docs/ALIMENTACAO-BACKEND.md`,
`docs/ALIMENTACAO-CORRELACAO-V2.1.md`, DTOs e controllers em
`movemind_backend/MoveMind`. No GitHub, consultar a branch `lucas` após publicação.
Os arquivos locais foram conferidos para este plano; protótipos/prompts não
ampliam o contrato.

Hoje existem TBCA, Manual e IAEstimada; unidades em gramas; nutrientes manuais
opcionais por 100 g; análise assíncrona; foto privada; prévia; confirmação
idempotente; histórico, detalhe, edição, exclusão e resumo diário. Open Food Facts,
TACO como fonte integrada e composição de receitas ancorada no catálogo não estão
disponíveis. Esta última tem plano futuro próprio no backend e não bloqueia o app.

## Inspeção das quatro referências

Inspeção visual de PNGs e comparação com prompts e contrato, sem app de alimentação
executável. Não mede contraste, alvo de toque ou comportamento de dispositivo.
As quatro imagens recebidas são Dark; a direção Light deve seguir o tema existente.

| Referência | O que preservar | O que ajustar antes de implementar |
|---|---|---|
| 1 — entrada | Foto/galeria principais, catálogo/manual acessíveis, revisão explícita | Reduzir hero em telas pequenas; retirar chips decorativos sem função e atalhos de perfil/ajuda sem destino definido; manter uma ação principal clara |
| 2 — análise | Foto estável, indicador indeterminado, etapas e cancelamento | Traduzir `Meal Analysis`; retirar `3 porções estimadas`, pontos sobre ingredientes e progresso que aparente percentual. Não recebemos bounding boxes, contagem parcial ou progresso numérico |
| 3 — revisão | Principal preenchido, gramas editáveis, adicionar/remover e CTA único | Traduzir `Meal Review`; trocar TACO pelas fontes reais; manter só g; criar ação explícita `Trocar`; reduzir controles +/-/lápis redundantes; mostrar preparo/descrição útil; não truncar instrução essencial; incluir data, categoria e observações |
| 3.2 — atenção | Mensagem humana, busca/manual/nova foto disponíveis | Corrigir topo sobreposto; resolver um item sem descartar o prato; diferenciar ausência de equivalente, estimativa válida, composição insuficiente e erro técnico; não rotular preparação desconhecida como estimativa concluída |

Os três campos precisam de significados diferentes:

- `fonteDados`: de onde vieram os nutrientes. TBCA não significa porção medida.
- `confianca` / `confiancaCorrelacao`: avaliações do modelo, opcionais e não
  calibradas como probabilidade de correção nutricional.
- `requerRevisao` e motivos: pendência concreta para resolver. Não inventar
  limiares de cor ou transformar confiança ausente em baixa confiança.

Não enviar o usuário automaticamente à tela 3.2 porque um item é `IAEstimada`.
Uma estimativa validada com porção pode estar pronta para confirmação, com origem
visível. Um prato pode conter os três desfechos ao mesmo tempo.

## Fluxo de navegação proposto

```mermaid
flowchart TD
    Q[Registrar / Refeição] --> E[1 Entrada]
    E --> F[Câmera ou seletor nativo de fotos]
    E --> B[Buscar no catálogo]
    E --> M[Adicionar manualmente]
    F --> P[2 Envio e processamento]
    P --> R[3 Revisar refeição]
    B --> R
    M --> R
    R --> T[Trocar / ajustar / resolver um item]
    T --> R
    R --> C[Confirmar e registrar]
    C --> D[4 Detalhe da refeição confirmada]
    H[Registros] --> D
    D --> A[Editar refeição]
    A --> D
```

Fluxo focado sem barra inferior, preservando a origem Hoje/Registros/Perfil. O
QuickRecordSheet fecha antes da rota; voltar respeita rascunho/operação em curso.
Ajuda, se necessária, é explicação local; não criar destino genérico sem contrato.

### 1. Entrada e imagem

- Usar seletor/câmera nativos inicialmente, sem construir viewfinder próprio.
- Tratar cancelamento do seletor, permissão negada/restrita, indisponibilidade e
  alternativa manual. Foto escolhida ainda pode ser substituída antes do upload.
- Definir normalização no cliente para fotos modernas: proposta inicial JPEG com
  orientação correta e maior lado até 2048 px, qualidade ajustável e limite final
  de 5 MiB. Validar qualidade e memória em iPhone/Android antes de fechar valores.
- Não enviar HEIC como se fosse JPEG. Conferir bytes, MIME, dimensões e formatos
  aceitos (JPEG/PNG/WebP); evitar registrar foto, EXIF, token ou URL assinada em logs.
- Escolher dependências de captura/normalização após verificar suporte e versões
  no momento da implementação; não atualizar plugins existentes por efeito colateral.

### 2. Envio, fila e processamento

Criar UUID antes do POST multipart. Usar estado de envio local seguido dos estados
reais da API. Polling consulta GET; não repete upload nem inferência Gemini.

| Estado do backend | Apresentação/ação |
|---|---|
| RecebendoImagem | Enviando foto; resposta incerta exige recuperar pelo UUID |
| Pendente | Foto recebida, aguardando processamento |
| Processando | Etapa traduzida: identificação, catálogo, correlação ou estimativa |
| AguardandoConfirmacao | Abrir revisão, inclusive quando resultado é parcial |
| Confirmada | Abrir refeição vinculada, sem nova confirmação |
| Falhou | Mensagem segura e reprocessamento explícito quando permitido |
| Cancelada / Expirada | Explicar e oferecer nova análise ou registro manual |

Não inventar porcentagem, tempo restante, regiões detectadas ou quantidade de
alimentos enquanto a API não os disponibilizar. `etapaProcessamento` orienta o
texto atual; ausência em respostas antigas recebe mensagem genérica.

Consultar aproximadamente a cada 2 s, sem GETs sobrepostos; suspender polling
fora de tela/em background e retomar com GET. Descartar respostas de outra sessão.
Guardar identificadores mínimos de operação por proprietário para recuperação,
sem persistir imagens/URLs assinadas como fila offline. Reinício recupera estado,
não reenvia POST automaticamente.

Cancelar envia DELETE e consulta o estado se a resposta se perder; apenas sair
da tela não comprova cancelamento. Voltar pode oferecer continuar ou cancelar,
preservando o rascunho. Uma substituição de foto cria nova análise/UUID explícitos.

### 3. Revisão principal e resolução por item

Header compacto: foto, descrição editável, data/hora civil, categoria opcional
e observações recolhíveis. Usar sugestões do servidor como preenchimento, sem
recalcular categoria ou confiança no cliente.

Cada linha mostra nome compreensível, preparo/descrição discriminante, fonte e
porção em g. Nome/preparo devem distinguir variantes sem exigir interpretar IDs
ou códigos TBCA. O detalhe técnico da fonte pode ficar sob demanda.

| Resultado por item | Interface proposta |
|---|---|
| Principal TBCA, gramas presentes | Preenchido, ação discreta `Trocar` e campo de gramas |
| Estimativa IA concluída, gramas presentes | Preenchido, `Estimativa por IA`, informação de limites e opção de trocar |
| Gramas ausentes | Campo vazio com instrução objetiva; não preencher zero |
| Identidade/composição insuficiente | `Precisamos identificar este alimento`, com busca/manual/remover |
| Estimativa desabilitada, insuficiente ou falhou | Explicação específica; manter os demais itens e oferecer correção |
| Falha técnica no catálogo/correlação | Aviso recuperável e ação permitida pela API; não dizer que o alimento não existe |

`Trocar` carrega até cinco alternativas persistidas somente ao abrir; depois,
permite busca paginada no catálogo. Mostrar nome, preparo/descrição e comparação
por 100 g quando útil. Não obrigar a navegar por cinco candidatos no fluxo comum.
Sem alternativas não significa catálogo vazio: a busca manual continua disponível.

Resolver o item em sheet/rota focada e retornar ao mesmo rascunho. Uma tela inteira
no estilo 3.2 só é necessária quando não há item resolvido. Para foto sem alimentos,
oferecer nova foto, catálogo ou manual sem exibir um candidato fictício.

Remover é explícito e pode ter desfazer local. Não excluir pendências do payload
silenciosamente. Manual exige descrição e gramas; nutrientes são opcionais por
100 g e só nesse tipo. Escolher TBCA envia ID; IA envia referência do item validado.

Resumo consome `/previa`, com debounce após edição e descarte de respostas antigas.
Não fazer chamada por item ou a cada tecla. Exibir estado de atualização e falha
da prévia sem apagar escolhas. Identificar total parcial, estimativas, zero, traço
e ausência. Não fazer soma nutricional substituindo a regra do servidor.

O CTA único `Confirmar e registrar` exige itens explicitamente resolvidos, gramas
válidas e nenhuma gravação em curso. A prévia não grava; a confirmação recalcula
no servidor. Ao voltar da troca de alimento, não registrar automaticamente.

### 4. Nova tela: refeição confirmada

Criar referência Dark/Light antes de implementar. Usar o mesmo detalhe na chegada
da confirmação e ao abrir o histórico, com feedback breve de sucesso na primeira.

- Foto privada, descrição, data/hora, categoria e observações.
- Resumo de energia/macros e lista dos itens com porção/fonte, sem classificação
  moral ou score saudável. Fibras, sódio e demais nutrientes ficam em expansão.
- Avisos de estimativas e dados incompletos próximos ao resumo afetado; `—` para
  ausência, zero somente quando a API informar zero e rótulo próprio para traço.
- Ações `Editar` e `Excluir` discretas; exclusão confirmada. Gramas editadas usam
  a base histórica; troca de alimento é uma nova seleção de base no servidor.
- URL de foto temporária deve poder ser renovada pelo endpoint autenticado;
  não gravar URL assinada no registro nem torná-la pública para exibir a imagem.

Não criar uma tela estática de sucesso que desaparece sem permitir consultar o
registro. O detalhe é o recibo real da confirmação e destino reutilizável.

## Contratos e recuperação de operações

Base: `/api/v1/me/registros/refeicoes`, com JWT e `ResponseObject`.

| Operação | Endpoints relevantes |
|---|---|
| Upload/estado/recuperação | `POST /analises`, `GET /analises/{id}`, `GET /analises/requisicoes/{uuid}` |
| Foto/alternativas | `GET /analises/{id}/foto`, `GET /analises/{id}/alimentos/{itemId}/alternativas` |
| Reprocessar/cancelar | `POST /analises/{id}/reprocessar`, `DELETE /analises/{id}` |
| Catálogo | `GET /api/v1/alimentos`, `GET /api/v1/alimentos/{id}` |
| Prévia/confirmar | `POST /previa`, `POST` na base |
| Recuperar confirmação | `GET /requisicoes/{uuid}` |
| Histórico/detalhe/edição/exclusão | `GET` na base, `GET /{id}`, `PUT /{id}`, `DELETE /{id}` |
| Foto/resumo | `GET /{id}/foto`, `GET /resumo-diario` |

Perda de resposta de upload/confirmação não significa falha de gravação. Congelar
UUID e conteúdo, consultar recuperação e só oferecer reenvio explícito idêntico
quando necessário. Não gerar outro UUID automaticamente nem alterar data/itens no
reenvio. Se houver 409, consultar estado/versão antes de orientar nova ação.
`falha`, `podeReprocessar` e prazo do provedor controlam a tentativa; não repetir
chamadas a Gemini por timer. Uma falha posterior ao POST confirmado exige GET de
atualização, não nova gravação. 401 usa a proteção de sessão existente.

## Organização Flutter prevista

Criar `features/meals/{data,models,providers,pages,widgets}` conforme uso real:

- Services HTTP para análise e refeições, usando o `ApiClient`; acrescentar
  multipart preservando headers, sessão, timeout, ngrok e tratamento de 401.
- Models explícitos dos contratos e mapeamento de estados; suportar opcionais e
  versões históricas sem fabricar valores ausentes.
- Provider de análise/rascunho com controle de operação, polling, gerações e
  proprietário. Estado visual de expansão/foco permanece no widget.
- Páginas de entrada, processamento, revisão e detalhe; sheets/editores para
  troca/manual, extraindo somente os componentes com reutilização real.
- Rotas protegidas em `app/routes`, composição em `app_providers`, tokens de
  `app/theme` e caminhos em `AppImages`. Não criar serviço diretamente no widget.
- Reutilizar `FocusedEditorFrame`, controles civis e comportamento de sessão/
  mutação dos registros. Estender histórico de Refeições sem alterar Água/Sono.
  Atualizar resumos reais após mutação; não inventar cartão/calculadora de meta.

## Ordem de implementação proposta

1. **Fechar a revisão visual e o novo detalhe.** Atualizar prompts/variantes para
   o contrato atual; aprovar Light/Dark e os três casos por item. Os prompts
   antigos permanecem históricos até essa revisão.
2. **Contratos e infraestrutura mobile.** Models, multipart, services e testes de
   parsing/sessão/recuperação. Definir captura, normalização e permissões nativas.
3. **Caminho manual/catálogo e detalhe.** Rascunho, busca, gramas, prévia,
   confirmação e visualização final, validando a base sem depender do Gemini.
4. **Foto e processamento assíncrono.** Entrada, upload, polling, recuperação,
   cancelamento, expiração e reprocessamento permitido.
5. **Revisão quase automática.** Principal pré-preenchido, estimativa válida,
   pendência por item, troca sob demanda e confirmação única do prato misto.
6. **Histórico, edição e fechamento.** Integrar Registros, resumo diário e
   atualização após mutação; validar edição histórica, foto privada e exclusão.

## Critérios de aceite

- Foto → espera → revisão preenchida → um toque para registrar no caminho comum.
- Prato TBCA, prato estimado, prato misto e item insuficientemente reconhecido;
  diferenças de origem são visíveis sem expor detalhes técnicos desnecessários.
- Zero alimentos, falta de porção, manual sem nutrientes, totais parciais e traços.
- 429/503/timeout, perda de resposta, recuperação por UUID, sessão trocada/401,
  cancelamento concorrente, análise expirada, retomada e resposta tardia.
- JPEG/PNG/WebP válidos, HEIC convertido corretamente, arquivo inválido, foto
  grande, seletor cancelado e permissões; testar uso de memória e qualidade.
- Dark/Light, 320–430 dp, fontes ampliadas, teclado, safe areas, redução de
  movimento, leitores de tela e alvos de toque de pelo menos 48 dp.
- Testes relevantes de models/services/providers/rotas; análise Flutter e
  validação funcional/visual em Android e iPhone separadamente. Não apresentar
  PNGs ou testes de widgets como execução real no dispositivo.

Decisões a validar ao aprovar este plano: manter o detalhe como tela final
reutilizável; resolver atenção por item em vez de desviar todo o prato; usar
captura/seletor nativo; e o alvo inicial de normalização da imagem. Não há pedido
de implementar essas telas nesta etapa de organização e planejamento.
