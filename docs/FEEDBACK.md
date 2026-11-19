# Erros e confirmações — Etapa 1

O app mantém erros acionáveis no formulário, card ou operação e usa avisos
temporários para resultados. A etapa não altera o desenho da Home, a organização
dos históricos, o banco, as dependências ou as configurações locais.

## Infraestrutura e mensagens

`ApiClient` gera um UUID `X-Request-ID` por chamada e conserva o identificador
válido retornado pela API. `ApiResponse` e `ApiException` preservam contexto HTTP
seguro, status, cabeçalhos, `code` e `payload`. `Retry-After` aceita segundos ou
data HTTP. Um 429 bloqueia chamadas para o mesmo método/rota até o prazo, sem
repetição automática; o bloqueio em memória é descartado na troca de token.

| Origem | Significado |
| --- | --- |
| `api` | Envelope MoveMind reconhecido, inclusive falha de negócio em 2xx |
| `transport` | Conexão recusada, TLS, transporte ou timeout |
| `unexpectedResponse` | HTML, resposta intermediária, envelope ou DTO inválido |
| `local` | Validação local, armazenamento ou espera antes da próxima chamada |

Services usam `decodeObject/decodePayload` para conservar o contexto em falhas
de DTO. `FailureMessages` considera categoria e operação. Não mostrar `title`,
`detail`, HTML, URLs, exceções ou mensagens de códigos desconhecidos.
Mensagens de negócio previstas e envelopes legados reconhecidos continuam
legíveis, sem servirem como prova de ausência de uma entidade.

`ApiDiagnosticLogger` é substituível; o logger padrão só funciona em debug.
Registra método, rota sanitizada, servidor, duração, status, origem, categoria,
código e ID. Não recebe corpos, query strings, credenciais, códigos, fotos,
URLs assinadas ou mensagens brutas de provedores. Falha de diagnóstico não muda
o resultado da operação.

## Sessão e recuperação

`AuthStatus.initializationFailed` conserva a sessão segura durante falha
temporária e bloqueia as rotas protegidas. Inicialização oferece **Tentar
novamente** e **Ir para o login**; somente a segunda apaga a sessão por escolha
explícita. Expiração local, sessão recusada e 401 continuam encerrando o acesso.
DTO inválido não equivale a sessão recusada. A expiração é reavaliada após a
chamada e no retry. O 401 invalida somente o Bearer que originou a chamada.

Gerações e persistência serializada descartam respostas após logout/cancelamento.
Códigos e payloads de confirmação, vínculo e autenticação recente permanecem;
cancelamento Google continua silencioso. A credencial Google inválida não expira
uma sessão MoveMind válida por uma chamada pública de autenticação.

Gravação confirmada com falha posterior de leitura gera pendência de atualização;
**Atualizar** faz apenas leitura. Comunicação incerta não autoriza reenvio
automático. Recuperação alimentar exige origem, status e código específicos,
conforme [MEALS.md](MEALS.md); servidor antigo sem código mantém a operação pendente.

## Avisos temporários

`AppFeedback` é o emissor compartilhado de SnackBar: superfície tonal, texto
sólido, ícone discreto, anúncio acessível e `persist: false`, inclusive com ações.

| Aviso | Normal | Navegação acessível |
| --- | --- | --- |
| Sem ação | 4 s | 8 s |
| Com Desfazer/Atualizar | 8 s | 12 s |

Um novo aviso remove o atual e limpa a fila. Emitir após uma operação, nunca no
`build`. Notices do AuthStore são consumidos uma vez. Trocar a sessão recria o
ScaffoldMessenger, descartando a fila antiga. Operações conferem sessão antes
de mostrar e executar ações. **Desfazer** Água exclui somente o ID confirmado.
Movimento reduzido desativa a transição.

Pendências de sincronização, armazenamento e gravação incerta continuam na tela
após o aviso. Erro de exclusão Água/Sono fica também no histórico; sua nova
tentativa consulta os registros. Confirmações destrutivas e etapas obrigatórias
de autenticação seguem nos fluxos atuais.

## Implantação e verificações

Publicar **API primeiro, mobile depois**. Não exige migration ou configuração
nova. O contrato está em `docs/ERROS-E-DIAGNOSTICO.md` e os exemplos em `postman/`
do backend. Não há commit ou push automático.

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter drive --no-dds --driver test_driver/feedback_driver.dart --target integration_test/feedback_smoke_test.dart -d emulator-5554
flutter build apk --release
```

Testes usam HTTP, sessão e contas sintéticas, sem enviar e-mail nem chamar Google,
Gemini ou banco real. TalkBack falado em aparelho é separado da semântica automatizada.

Verificação desta entrega em 22/10/2026:

- Flutter: `analyze --no-pub` sem problemas; suíte completa com 680 aprovados e
  um ignorado. Inclui timers 4/8/8/12 s, acessibilidade, 320dp/200%, teclado,
  fila, sessão, respostas tardias e recuperação alimentar conservadora.
- Backend: build Release sem avisos/erros; 222 testes aprovados e 17 ignorados
  (integrações SQL opt-in). Nenhuma conexão real ou migration executada.
- Emulador Android 17: teste de integração aprovado com sessão sintética,
  recuperação, expiração dos avisos com/sem ação, Desfazer pelo ID confirmado,
  Light/Dark e texto 100/200%. Sete capturas em `build/feedback-qa/`, inspecionadas
  visualmente; captura Flutter não inclui os pixels do teclado nativo.
- Postman: JSON, 87 scripts e 46 exemplos verificados; 70 requisições. A cópia
  compartilhada em `C:/tcc/movemind/postman` foi preservada porque já divergia
  da versão do backend; a coleção atualizada desta entrega está no backend.
- Não verificados nesta etapa: APK Release final, TalkBack falado, aparelho
  físico e integrações reais. As verificações foram encerradas a pedido do usuário.

Sem commits, pushes ou publicação. As alterações anteriores da Home e as
configurações locais foram preservadas.
