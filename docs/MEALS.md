# Alimentação — fluxo real V2.1

Etapa 2 do fluxo alimentar implementada em Flutter, mantendo a prévia simulada separada. A API é a
fonte de verdade para identificação, correspondências e cálculos nutricionais.

A Home V2 apresenta metas alimentares diárias opcionais e percentuais calculados
no servidor. A configuração está em Perfil → Metas → Alimentação, descrita em
[NUTRITION-GOALS.md](NUTRITION-GOALS.md). Não altera cálculos, snapshots, fotos,
rascunhos ou recuperação de refeições; falha após salvar metas repete somente GET.

Erros e confirmações seguem o [padrão compartilhado](FEEDBACK.md). Recuperação
aceita ausência somente em envelope reconhecido e código específico:
`meal_not_found`, `meal_request_not_found`, `meal_analysis_not_found` ou
`meal_analysis_request_not_found`, conforme a consulta. Um 404 genérico ou de
servidor antigo conserva a operação pendente, sem autorizar reenvio automático.

## Como avaliar

1. Suba o backend e o banco de desenvolvimento. A migration existente deve estar
   aplicada e o catálogo já importado. Esta entrega não importa dados.
2. Configure `API_BASE_URL` no `.env` do mobile. As chaves Gemini/Supabase ficam
   exclusivamente no backend. `MEALS_UPLOAD_TIMEOUT_SECONDS=90` é opcional.
3. Abra **Home → Alimentação → Registrar refeição**, **Registrar → Refeição** ou
   **Registros → Alimentação → Registrar**. Todos usam a mesma entrada protegida pela sessão.
4. Fotografe/escolha uma foto, confira e toque **Analisar foto**. A captura usa
   o sensor nativo na tela do MoveMind; a galeria usa o seletor do sistema.
   O aviso explica o uso da IA do Google Gemini e dá acesso à Política de
   Privacidade. **Enviar foto** inicia o envio. Voltar preserva a foto selecionada.
   O envio termina antes do Gemini. **Continuar depois** deixa a análise em
   andamento enquanto você usa outras telas do MoveMind.
5. Confira a sugestão principal e os gramas de cada alimento. **Trocar** abre as
   alternativas persistidas e a busca. Um alimento pendente não bloqueia a edição
   dos demais; resolva-o ou remova-o explicitamente antes de confirmar.
6. **Adicionar manualmente** também permite registrar sem IA. Nome e gramas são
   obrigatórios. Nutrientes opcionais são **por 100 g**; vazio, zero e traço têm
   significados distintos. Nenhum alimento global é criado por esse caminho.
7. Confira a prévia do servidor e **Confirmar e registrar**. O detalhe mostra
   energia, macros em gramas, tabela nutricional e fonte por alimento. Resumo
   parcial não transforma informação ausente em zero.
8. Abra **Registros → Alimentação**, consulte períodos e o detalhe compartilhado.
   Edite a porção e confira a prévia histórica; depois exclua com confirmação.

O detalhe também abre imediatamente após uma confirmação recuperada por UUID.
As barras comparativas do detalhe usam os macros em gramas; na Home V2, as barras
comparam consumo conhecido aos alvos opcionais definidos em Metas, com percentuais
calculados pelo servidor. Estimativas permanecem identificadas como IA, nunca como dados TBCA.

## Organização

- `models/nutrition_models.dart`: contratos de leitura, formulário textual e
  JSON versionado do rascunho. Não agrega nem calcula nutrientes no cliente.
- `data/meal_service.dart`: catálogo, análise, alternativas, fotos, prévias,
  confirmação/recuperação, histórico, edição, exclusão e resumo diário.
- `data/meal_photo_normalizer.dart`: JPEG orientado, sem recorte/ampliação,
  lado maior até 2048 px, qualidade inicial 85, até 5 MiB e remoção de EXIF.
  Arquivos que não decodificam/convertem geram erro controlado.
- `data/meal_camera_service.dart`, `providers/meal_camera_store.dart` e
  `pages/meal_camera_page.dart`: captura com o plugin oficial `camera`, escolhendo
  a lente traseira por direção (sem assumir ID/ordem). Fecha o sensor ao sair,
  suspender ou trocar a sessão e o reabre ao retornar. Somente foto, sem áudio.
  A lente traseira é fixa: se estiver indisponível, oferece galeria em vez de
  abrir a frontal. Cancelamento/falha preservam a foto anterior.
- `data/meal_draft_storage.dart`: adaptador do `flutter_secure_storage`, chaves
  por proprietário e gravações serializadas. Não usa a chave da sessão.
- `providers/meal_store.dart`: fluxo real, polling, prévia e operações duráveis.
- `pages/meal_register_page.dart`, `meal_processing_page.dart`,
  `meal_review_page.dart`, `meal_catalog_page.dart`, `meal_manual_page.dart`,
  `meal_detail_page.dart`: rotas focadas, sem barra principal.
- `widgets/nutrition_widgets.dart`: composição, fontes, tabela/barras e foto
  privada renovável; `meal_home_summary.dart`: resumo diário independente.
- `RecordsStore`: histórico individual de Alimentação, filtros/rolagem por domínio e
  resumos históricos isolados. Consulte [RECORDS.md](RECORDS.md). A [Home](HOME.md)
  consulta somente a última refeição do dia (página de um item), sem carregar o histórico.
  Miniaturas privadas carregam na área visível, sem persistir URLs assinadas.

### Câmera no Android e emulador

`image_picker` continua responsável pela galeria. Sua preferência de câmera
traseira não é garantida no Android: o aplicativo externo pode ignorar o parâmetro,
conforme a [documentação oficial](https://pub.dev/documentation/image_picker/latest/image_picker/ImagePicker/pickImage.html).
No Pixel 10 Pro usado na reprodução, o app externo abriu a frontal `emulated`
(animação verde); a traseira já estava em `virtualscene`. A configuração do AVD
foi preservada. A captura interna seleciona a traseira diretamente e compartilha
a mesma validação/normalização posterior do fluxo real e da simulação.

Após receber a dependência nova, execute `flutter pub get` e reinicie o app com
um build completo; hot reload não instala plugins/permissões. Android solicita
apenas câmera; permissões de microfone e armazenamento amplo são removidas do
manifest final. O iOS mantém as descrições existentes de câmera/fotos.

A interface usa a câmera em tela cheia, máscara externa translúcida, cantos de
enquadramento, marca MoveMind e captura circular em destaque. A moldura é apenas
orientação visual, sem recorte no arquivo. Galeria e flash são ações secundárias;
a ajuda contém orientações de luz/enquadramento. Galeria libera o sensor antes
de abrir o seletor e o reabre caso a seleção seja cancelada. Não há troca para
frontal. A falta de flash não impede a foto. Os controles se reorganizam na
paisagem e respeitam safe areas, fontes ampliadas e a sessão protegida.

## Rascunho e operações incertas

Há um rascunho ativo por usuário. Persistem textos ainda inválidos, ordem,
escolhas, edição manual em andamento, análise, versão e payload da operação.
Não são persistidos imagem/base64, tokens, URLs assinadas ou catálogo completo.
Uma foto não recebida pelo servidor pode exigir nova seleção após reinício.

O UUID é persistido **antes** do upload/confirmação. Em timeout, a interface
congela a operação e oferece **Consultar estado**. Não há reenvio automático.
Uma tentativa explícita consulta antes o servidor e preserva UUID/conteúdo.
Se essa consulta falhar, não reenvia. PUT compara conteúdo/versão; versão
divergente oferece abertura da versão atual, com descarte confirmado dos ajustes.
DELETE com resposta perdida consulta o recurso; 404 confirma a remoção.

O recibo local precede a limpeza do rascunho. Falha de armazenamento mantém o
formulário em memória e impede uma nova mutação sem identificação persistida.
Falhas de leitura posteriores à gravação não repetem o POST/PUT/DELETE.

Logout explícito apaga o rascunho do proprietário; expiração de sessão esconde
os dados e preserva a retomada protegida após autenticação da mesma conta.
Respostas de sessão anterior não voltam a preencher a interface. IDs de itens
de uma nova análise não são associados a resultados antigos pelo nome.

## Aviso de análise pronta

**Perfil → Configurações → Notificações → Análises nutricionais prontas** vem
ligado por padrão e guarda a preferência neste aparelho. Ao selecionar uma foto,
a tela de registro explica o aviso quando a opção está ativa. Assim que a API
indica que a análise está pronta para revisão, um banner com som aparece dentro
do MoveMind. Tocar nele abre a revisão do rascunho correspondente.
No Android, o aviso também aparece em **Notificações → Recebidas**. Um toque no
banner marca a notificação como lida e a mantém na lista até **Limpar lidas**.
Nos detalhes do aviso, **Revisar refeição** abre a análise enquanto ela aguarda
confirmação. Após o registro, **Ver refeição registrada** abre o detalhe da
refeição correspondente. O app consulta o estado antes de abrir o destino e
preserva outros rascunhos em andamento.

Em primeiro plano, o app consulta a análise pendente a cada dois segundos, sem
sobrepor consultas. Com o aviso ligado, o acompanhamento continua em outras telas
e consultas temporariamente indisponíveis aguardam `Retry-After` ou 15 segundos.
Ao voltar ao app, o acompanhamento é retomado. Desligar o aviso limita o polling
à tela de análise. O som do Android respeita o volume, o silencioso e o modo Não
Perturbe. O banner é local e associado à sessão e ao resultado aplicado no rascunho.

Falhas HTTP e falhas de análise dentro de HTTP 200 são apresentadas separadamente.
Reprocessamento é explícito e respeita `podeReprocessar` e `Retry-After`/prazo.

## Contrato novo no backend

`POST /api/v1/me/registros/refeicoes/{id}/previa` recebe o mesmo snapshot do PUT,
com `versao`. Autoriza proprietário, valida IDs e usa a base nutricional histórica.
Retorna `RefeicaoPreviaResponseDTO`, sem gravar. Versão antiga retorna 409.
Não houve migration. A coleção Postman contém o exemplo **04b**.

Na edição, IDs permanecem. Nutrientes manuais omitidos preservam a base;
`nutrientesManuaisPor100g: []` a limpa. Trocar alimento carrega uma nova base.
Fotos confirmadas são mantidas; sua substituição não faz parte do contrato.

## Simulação

`MEALS_PREVIEW_ENABLED=true` habilita **Perfil → Configurações → Conta → Simulação
de alimentação**, somente em debug. Rotas `/debug/meals` e
`/debug/meals/analysis`. Os cenários de teste e IDs simulados não são usados nas
rotas reais. Os arquivos da Etapa 1 e [seu guia](MEALS-PREVIEW.md) permanecem
para a prévia, sem persistência nem HTTP nutricional.

## Verificação reproduzível

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
```

Os testes novos cobrem estado, multipart/Bearer/ngrok, origem nutricional,
idempotência/recuperação, rascunho, sessão, prévia obsoleta, conflito, navegação,
formulário manual, busca e layouts de 320–430 dp/paisagem/texto 2×.

Capturas renderizadas com dados controlados podem ser geradas com:

```powershell
$env:MEALS_STAGE2_RENDER_DIR='build/meals-stage2/screens'
flutter test --no-pub test/meal_real_pages_test.dart
```

O teste `meal_live_api_test.dart` é opt-in: só habilite
`MOVEMIND_MEALS_E2E=true` **após conferir que a API usa movemind_temp1**.
Recebe email/senha em `MOVEMIND_E2E_EMAIL`/`MOVEMIND_E2E_PASSWORD` e URL opcional
em `MOVEMIND_E2E_URL`. Não grave credenciais em scripts versionados.
O teste usa a imagem de exemplo já existente e exclui a refeição criada no final.
Evidência sanitizada em `build/meals-stage2/live-api.json` (fora do Git).

O ciclo HTTP real passou no ambiente local. Os três testes de integração em
Android 17/API 37 (emulador) também passaram: compressão da foto real em JPEG
até 2048 px/5 MiB, remoção de EXIF, PNG sem ampliação, rotação EXIF de 90° e
imagem inválida. Comando: `flutter test integration_test/meal_photo_native_test.dart -d emulator-5554`.

Câmera/galeria e suas permissões por interação nativa, HEIC no iPhone e retomada
após encerramento pelo SO ainda precisam de validação manual em Android/iPhone.
Não havia iPhone conectado. Capturas de widget e build Android não comprovam
esses comportamentos em aparelho.

Sem commit ou push automático.
