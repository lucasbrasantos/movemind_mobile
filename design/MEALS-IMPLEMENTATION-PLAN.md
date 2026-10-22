# Alimentação mobile: aderência dos protótipos e plano de implementação

Data de atualização: **21/10/2026**. Status: **Etapa 1 validada pelo usuário.
Etapa 2 implementada com fluxo real, revisão por item, catálogo/manual,
confirmação, detalhe, histórico, edição e exclusão. A validação HTTP/SQL real
passou no movemind_temp1; validação nativa é relatada separadamente no guia**.

Material de decisão: [galeria de referências](research/nutrition-v2.1/index.html)
e [relatório da pesquisa](research/nutrition-v2.1/README.md).

Uso atual: [fluxo real de alimentação](../docs/MEALS.md).
Histórico da prévia: [simulação separada](../docs/MEALS-PREVIEW.md).

## Sequência atual de validação

Esta sequência substitui a exigência anterior de regenerar/aprovar todas as
imagens antes de iniciar qualquer Flutter. As decisões de contrato abaixo
continuam válidas; o detalhamento completo é um roteiro posterior, não o escopo
imediato de implementação.

1. **Plano 1 — pesquisa:** 16 referências oficiais de seis apps e comparação com
   as cinco imagens em `design/references/screens/analiseNutricionalV2/`.
   Seleção recebida: R01 para câmera, R08 para foco da espera e R10 para
   nutrição nas etapas posteriores; preservada em `selected-references.md`.
2. **Plano 2 — primeiras telas:** Registrar e Análise em Dark/Light, com captura
   nativa e serviço simulado. O usuário aprovou a organização no aplicativo.
3. **Etapa 2 — fluxo completo:** rotas reais padrão, Provider/HTTP nutricional,
   multipart, rascunho seguro por usuário, prévia de edição histórica, revisão,
   catálogo/manual, detalhe, histórico e resumo diário implementados. A simulação
   permanece somente em Configurações → Conta (debug). Referências R01/R08
   orientam entrada/espera; R10 orienta energia/macros/tabela no detalhe.
4. **Validação final do usuário:** conferir o fluxo completo com sua conta e
   fotos reais. Captura/permissões, HEIC e retomada pelo SO têm verificação
   própria por plataforma; não presumir equivalência com testes de widgets.

A pesquisa não introduz câmera própria, telas novas em Flutter nem integração.
Ela distingue mockups de marketing, tutoriais, comportamento documentado e
propostas. A única referência externa de espera selecionada é uma analogia de
criação de plano do YAZIO, sem evidência de espera nutricional e sem autorização
para copiar seu percentual de progresso.

Referências do Stitch para esta rodada:
[Prompts de alimentação V2.1](stitch-prompts/04-meals/README.md).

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

## Decisões confirmadas e limites desta entrega

Alinhamento confirmado em 20/10:

- **Visual primeiro (revisado):** as cinco referências Dark foram recebidas.
  Usar a pesquisa para melhorar hierarquia e validar Registrar/Análise no
  Flutter simulado em Dark/Light. As outras telas serão refinadas depois;
  não é necessário regenerar o conjunto inteiro no Stitch.
- **Retomada completa do rascunho:** recuperar a análise e as correções feitas em
  alimentos, gramas e demais campos, por usuário, depois de fechar o aplicativo.
  Recuperar não confirma nem reenvia operações automaticamente.
- **Cadastro manual:** oferecer nutrientes opcionais por 100 g em seção
  inicialmente recolhida. Nome e gramas bastam para adicionar um item manual;
  sem nutrientes, apresentar o total como parcial.

O detalhe será reutilizado após confirmação e no histórico. A resolução continua
por item; captura/seletor nativos e normalização da imagem seguem como proposta
técnica a validar nos dispositivos. Não há decisão de produto pendente que
impeça iniciar a etapa visual depois da aprovação deste plano.

O roteiro completo abaixo prevê integrar o contrato atual. O Plano 2 atual é
uma prévia visual sem HTTP nutricional. Não inclui alterar Gemini, busca V2.1,
seeder ou migrations; implementar Open Food Facts, TACO ou estimativas ancoradas;
criar sincronização de registros offline, notificações push ou câmera própria.
Chaves de Gemini/Supabase permanecem exclusivamente no backend.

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
Persistir identificadores e alterações conforme a seção de rascunho abaixo.
Reinício recupera estado com GET; não reenvia POST automaticamente. Reprocessar
usa UUID próprio, diferente do upload e da confirmação, e respeita
`podeReprocessar`, `falha.tentarNovamenteEmUtc` e `Retry-After` quando presentes.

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

No editor manual, a seção `Informar nutrientes (opcional)` explica a base **por
100 g**, com unidades sempre visíveis. Campos iniciais: energia (kcal),
carboidratos disponíveis (g), proteínas (g), gorduras (g), fibras (g), sódio (mg)
e açúcares totais (g). Mapear para os códigos reais do backend, incluindo
`ENERGIA_KCAL`, `CARBOIDRATO_DISPONIVEL_G`, `PROTEINAS_G`, `GORDURAS_G`,
`FIBRAS_G`, `SODIO_MG` e `ACUCARES_G`. Aceitar vírgula decimal na interface;
campo em branco continua ausente, nunca zero. Se oferecido, `Traço` é uma opção
distinta, sem quantidade numérica. Não preencher nutrientes manuais em itens
TBCA/IA nem apresentar estimativa de IA como informação digitada pelo usuário.

Usar descrição inicial editável, como `Refeição`, quando não houver sugestão,
pois o contrato exige descrição. Categoria e observações continuam opcionais;
não acrescentar momento da refeição calculado pelo horário. Validações de UX
devem refletir os limites atuais: de 1 a 30 itens, gramas maiores que zero e até
100000 com até três casas decimais, descrição/categoria até 255 caracteres e
observações até 512.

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

## Rascunho local e retomada

Proposta de implementação: **um rascunho ativo por usuário**, de criação ou de
edição. Ao iniciar outro registro com alterações pendentes, oferecer `Retomar`
ou `Descartar e começar outro`, sem sobrescrever silenciosamente. Sair da tela
preserva o rascunho; descartar e cancelar a análise são ações distintas.

Criar armazenamento específico em `features/meals/data`, injetado na composição
do app, aproveitando `flutter_secure_storage` já existente. Usar JSON versionado
e limitado ao formulário; validar tamanho e leitura/gravação em Android/iOS.
Não adicionar banco local ou guardar dados da refeição em preferências simples.
O armazenamento de sessão continua responsável somente pela autenticação.

### Conteúdo e momento da persistência

- Vincular ao ID do usuário validado pela sessão. Guardar modo, data da última
  alteração, ID/expiração da análise e identificadores das operações em curso.
- Preservar descrição, data/hora civil de Brasília, categoria, observações,
  ordem e remoção dos itens, escolhas do catálogo, referências `AnaliseItemId`,
  gramas e dados manuais por 100 g. Preservar também texto de edição ainda
  inválido para não perder o que estava sendo digitado; validar antes da prévia.
- Em edição, guardar ID da refeição, `Versao` recebida e IDs dos itens existentes.
  Não transformar snapshots históricos em valores atuais do catálogo.
- Guardar nomes/dados mínimos de apresentação, sem duplicar catálogo completo,
  resultados brutos do provedor ou snapshots nutricionais extensos. Não persistir
  foto/base64, tokens nem URLs assinadas no rascunho. Depois do upload, a foto
  pode ser solicitada novamente ao backend autenticado.
- Salvar alterações continuamente com gravações serializadas; concluir a escrita
  ao sair/pausar quando o sistema permitir. Proteger também gravações locais
  contra mudança de usuário/geração. Falha de persistência mostra aviso de que a
  retomada pode não conter as últimas alterações, mantendo o rascunho em memória.
  Não depender apenas do callback de fechamento, que pode não acontecer.
- Antes de upload/confirmação, persistir o identificador da operação e, para
  confirmação, o payload congelado. Se essa gravação local falhar, manter o
  formulário e oferecer nova tentativa antes de iniciar a operação remota.

### Reconciliação com o servidor

1. Após restaurar e validar a sessão, carregar somente o rascunho daquele usuário
   e oferecer a retomada. Não abrir automaticamente telas antigas de outra sessão.
2. Havendo upload/confirmação sem resposta conclusiva, consultar primeiro a
   recuperação pelo UUID. Se a refeição já existe, abrir o detalhe; não enviar
   outro POST. Indisponibilidade da consulta mantém a operação indeterminada.
   Para reprocessamento, consultar o estado da análise pelo seu ID.
3. Consultar o estado atual da análise/refeição. O servidor decide se está
   confirmada, cancelada, expirada, excluída ou alterada por outro cliente.
4. Sobrepor ao resultado os ajustes locais ainda válidos, identificados pelos
   IDs, sem substituir gramas ou alimentos que o usuário corrigiu. Recalcular a
   prévia no servidor quando houver conexão; não exibir totais antigos como atuais.
5. Expiração ou reprocessamento podem invalidar referências de IA. O reprocessamento
   produz novos `AnaliseItemId`; não associar itens antigos somente pelo nome.
   Explicar o conflito e pedir resolução dos itens afetados, preservando os
   demais campos. Não converter estimativa expirada em item manual silenciosamente.

Se o app fechar antes de confirmar o upload e a recuperação não localizar a
análise, a foto original pode precisar ser selecionada novamente: seus bytes não
fazem parte do rascunho. Não prometer retomada de arquivo ainda não recebido pelo
servidor. Nova foto ou reprocessamento que substitua escolhas exige ação explícita.
Um reenvio com o mesmo UUID exige os mesmos bytes; selecionar/normalizar outra
imagem não garante isso. Após verificar a operação anterior, oferecer nova
seleção como nova operação explícita, sem reutilizar a chave com outro arquivo.

Um rascunho manual não expira só por completar 24 h; a validade da análise vem
do backend. Revalidar data e campos antes de registrar. Confirmação, descarte ou
logout explícito limpam o rascunho correspondente. Em 401, remover os dados da
interface e interromper operações; a cópia protegida só pode ser retomada após
nova autenticação do mesmo proprietário. Outro usuário não pode acessá-la.

Registrar localmente a conclusão da confirmação antes de limpar o rascunho,
conservando o recibo da operação se a limpeza falhar. Na próxima abertura,
consultar pelo UUID e abrir o registro existente. JSON local inválido/antigo deve
permitir descartar apenas o rascunho, sem derrubar login ou inicialização do app.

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

Enquanto a confirmação estiver indeterminada, não permitir editar/reconfirmar
um payload diferente sob a mesma chave. Resolver primeiro a operação anterior.
Erro do provedor também pode vir no campo `falha` de um GET de análise com HTTP
200; não depender apenas do status HTTP do aplicativo para apresentar a falha.

Regras de montagem dos itens:

- **TBCA:** enviar `AlimentoId` e gramas; nutrientes vêm do catálogo no servidor.
- **IAEstimada:** enviar `AnaliseId` da análise e `AnaliseItemId` do resultado,
  com gramas; não reenviar como nutrientes manuais os valores exibidos pela IA.
- **Manual:** enviar descrição, gramas e nutrientes opcionais por 100 g, sem
  `AlimentoId`. Origem do registro e fonte nutricional têm significados distintos.
- **Edição:** enviar snapshot completo dos itens finais, seus IDs existentes e
  `Versao`. Alterar somente gramas mantém a base histórica; trocar alimento
  permite ao servidor selecionar uma nova base.

O PUT de edição usa concorrência por `Versao`, não o UUID idempotente do POST.
Se a resposta se perder, consultar o detalhe e reconciliar a versão/conteúdo,
sem repetir PUT automaticamente. Conflito exige recarregar e revisar. A análise
não expõe essa mesma versão da refeição: não inventar campo/ETag no contrato.
DELETE com resposta perdida também exige verificar o recurso antes de afirmar
cancelamento/exclusão concluídos.

## Organização Flutter prevista

Criar `features/meals/{data,models,providers,pages,widgets}` conforme uso real:

- Services HTTP para análise e refeições, usando o `ApiClient`; acrescentar
  multipart preservando headers, sessão, ngrok e tratamento de 401. Definir
  timeout de upload por operação, sem ampliar os padrões de Água/Sono/auth nem
  aguardar Gemini no POST. Tratar 429 e o prazo de nova tentativa sem retry
  automático de mutações.
- Models explícitos dos contratos e mapeamento de estados; suportar opcionais e
  versões históricas sem fabricar valores ausentes. Separar datas técnicas UTC
  de datas civis de Brasília usadas nas refeições.
- Provider de análise/rascunho com controle de operação, polling, gerações e
  proprietário; persistência por um adaptador de armazenamento da feature.
  Estado visual de expansão/foco permanece no widget.
- Páginas de entrada, processamento, revisão e detalhe; sheets/editores para
  troca/manual, extraindo somente os componentes com reutilização real.
- Rotas protegidas em `app/routes`, composição em `app_providers`, tokens de
  `app/theme` e caminhos em `AppImages`. Não criar serviço diretamente no widget.
- Reutilizar `FocusedEditorFrame`, controles civis e comportamento de sessão/
  mutação dos registros. Estender histórico de Refeições sem alterar Água/Sono.
  Atualizar resumos reais após mutação; não inventar cartão/calculadora de meta.

## Ordem de implementação proposta

### Etapa 1 — Referências no Stitch e aprovação visual

Atualizar os prompts existentes em `design/stitch-prompts/04-meals` sem criar
versões concorrentes; criar o prompt do novo detalhe. Usar Vitalidade Imersiva,
marca e tokens existentes, textos em português e dados ilustrativos coerentes
com o contrato atual. Manter as quatro imagens antigas como referência histórica.

Produzir as cinco composições em Dark e Light:

| Referência | Conteúdo a aprovar |
|---|---|
| 1 — entrada | Foto como ação principal, galeria, busca/manual e retomada de rascunho |
| 2 — processamento | Envio/fila/etapa indeterminada, sair preservando, cancelamento e erro recuperável |
| 3 — revisão | Prato misto, principal preenchido, gramas, fonte, total parcial, metadados e CTA único |
| 3.2 — resolução do item | Troca/busca/manual, nutrientes opcionais recolhidos e item pendente sem descartar o prato |
| 4 — detalhe final | Foto, nutrientes, fontes, estimativas, dados incompletos, editar/excluir e chegada após confirmação |

Entregar dez capturas principais, com variações/anotações dos sheets, estados
vazios e erros necessários. Não criar uma tela inteira por status HTTP. Revisar
hierarquia, texto ampliado, teclado, acessibilidade e equivalência entre temas.
**Aprovação dessas referências é necessária antes de começar as telas Flutter.**

### Etapa 2 — Contratos, persistência e infraestrutura

Criar models, services, suporte multipart e armazenamento do rascunho/recibos,
composição e rotas protegidas. Definir captura/normalização e permissões após
conferir dependências oficiais. Não refatorar a infraestrutura inteira do app.

Aceite: parsing dos três tipos de item, erros e campos opcionais; isolamento por
sessão; retomada com ajustes; UUID/payload duráveis; testes de timeout/401/429
sem regressão dos endpoints existentes. Guardar e restaurar datas civis sem Z.

### Etapa 3 — Caminho manual/catálogo até o detalhe

Implementar entrada, busca paginada, editor manual com seção opcional, revisão,
prévia agregada, confirmação e detalhe. Rascunho e recuperação entram desde este
caminho, validando a gravação sem depender da IA.

Aceite: manual sem nutrientes registra com total parcial; seleção TBCA usa a
base do servidor; uma confirmação cria uma refeição; resposta perdida recupera
o mesmo registro. Busca/preview descartam respostas antigas e não carregam todo
o catálogo. Atualização de totais nunca apaga o formulário.

### Etapa 4 — Captura e análise assíncrona

Integrar câmera/galeria, normalização, upload, polling, foto privada, recuperação,
cancelamento, expiração e reprocessamento explícito. Compartilhar o rascunho e a
infraestrutura já implementados; não construir um segundo fluxo de confirmação.

Aceite: 202 inicia consulta; background pausa polling; retomada usa GET; nenhuma
segunda inferência automática por timeout. Fotos modernas e HEIC convertido são
verificados em Android/iPhone, inclusive cancelamento de permissões/seletor.

### Etapa 5 — Revisão quase automática e pendências por item

Preencher principal TBCA/estimativa válida, preservar identificação dos itens,
carregar alternativas só ao tocar `Trocar` e permitir busca/manual/remoção. Usar
a referência 3.2 como resolução focada. Gramas ausentes e resultado parcial
recebem instrução objetiva, mantendo os demais alimentos.

Aceite: prato TBCA, prato estimado e prato misto chegam ao mesmo CTA de registro;
uma pendência bloqueia a confirmação até ser resolvida/removida explicitamente,
sem desviar ou apagar os itens válidos. Retomada preserva trocas e quantidades.

### Etapa 6 — Registros, edição e exclusão

Estender modelos/store/filtros de Registros para refeições e integrar histórico
paginado, detalhe compartilhado, edição com versão e exclusão. Consultar o
resumo diário pelo endpoint existente e atualizar consultas afetadas após mutação,
seguindo a invalidação de Registros/Home. Não criar metas ou score nutricional.

Aceite: edição de gramas preserva base histórica; troca usa nova base; conflito
não sobrescreve outro cliente; URL privada renova; exclusão confirmada remove do
histórico. Erro no GET após gravação não pede outro POST/PUT. Água/Sono continuam
funcionando e a navegação retorna à aba de origem.

### Etapa 7 — Validação integrada e documentação

Executar análise estática e testes de comportamento, validar o ciclo contra a API
e conferir as composições em Android/iPhone. Atualizar guias, checklist de testes
e estado da feature, registrando resultados e limitações reais de cada ambiente.

Aceite: matriz abaixo verificada, sem credenciais no mobile, sem POST automático
na retomada e sem diferenças funcionais entre temas. Commit/push somente com
autorização do usuário. A aprovação deste plano inicia a etapa 1; a aprovação
visual libera as etapas Flutter na sequência.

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

### Cenários essenciais de comportamento

| Cenário | Resultado esperado |
|---|---|
| Arroz/feijão com principal TBCA e porções | Revisão preenchida, uma confirmação e detalhe real |
| Torrada estimada válida + abacate TBCA | Fontes distintas visíveis; ambos prontos sem correção obrigatória por ser IA |
| Dois itens válidos e um desconhecido | Corrigir/remover só o desconhecido; preservar os demais |
| Manual sem nutrientes / campos vazios / traço | Total parcial, ausências preservadas e traço distinto de zero |
| Fechar após trocar alimento e editar gramas | Retomar escolhas, campos e ordem após validar o mesmo usuário |
| Fechar durante upload/confirmação | Consultar UUID antes de qualquer novo envio; não duplicar |
| 429/503/timeout de provedor | Explicação e ação permitida; manual continua disponível, sem inferência automática |
| Análise expira ou é reprocessada durante o rascunho | Resolver referências inválidas, sem anexar IA antiga por semelhança de nome |
| Logout, 401, troca de usuário ou resposta tardia | Nenhum dado/operação da sessão anterior aparece na nova sessão |
| PUT concorrente ou resposta de edição perdida | GET e reconciliação; não repetir PUT nem atualizar base histórica silenciosamente |
| Foto assinada expira / falha de atualização após salvar | Renovar foto / repetir apenas GET; registro confirmado permanece reconhecido |
| Falha ou corrupção do armazenamento do rascunho | Aviso e recuperação/descarte local; sem derrubar autenticação |

Testes automatizados devem cobrir parsing, montagem de payload, transições,
persistência, idempotência, concorrência, sessão e navegação relevantes. Evitar
testes que apenas reproduzem a árvore visual. Executar `flutter analyze --no-pub`
e testes de regressão relacionados; verificação visual e câmera/permissões exigem
execução própria nos dispositivos. Novas dependências exigem `flutter pub get`,
sem atualização geral do projeto.

Histórico: a revisão inicial consolidou os critérios, recebeu cinco imagens do
Stitch e acrescentou a galeria comparativa sem alterar a aplicação naquela
rodada. A validação da pesquisa está em `research/nutrition-v2.1/VALIDATION.md`.
Depois, Registrar/Análise foram implementadas e aprovadas pelo usuário.
A Etapa 2 agora implementa o fluxo real e seus testes; resultados e limitações
atuais estão em [MEALS.md](../docs/MEALS.md). A normalização passou em três
testes nativos no emulador Android; HEIC/iPhone e interação de câmera/galeria
continuam dependentes da avaliação por plataforma.

### Ajuste de captura e UI — 21/10/2026

Após a validação inicial, o usuário aprovou a captura e solicitou uma interface
semelhante à R01/YAZIO: câmera em tela cheia, máscara translúcida, cantos de
moldura, captura circular grande, galeria, flash e ajuda. A marca e o acento de
alimentação do MoveMind foram mantidos. A traseira é fixa, selecionada pela direção
da lente; sem traseira, a alternativa é a galeria. A moldura é apenas visual.

Essa decisão evolui o escopo inicial de usar o aplicativo externo, sem viewfinder
próprio. A nova captura usa o plugin oficial camera, compartilhado pelo fluxo real
e pela simulação protegida. O backend e a normalização não foram alterados.
A captura com a traseira virtual foi validada no Android; iPhone/HEIC e câmera/flash
físicos permanecem pendentes. Evidências: [MEALS-VALIDATION.md](../docs/MEALS-VALIDATION.md).
