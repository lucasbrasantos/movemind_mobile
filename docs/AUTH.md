# Cadastro e autenticação no Android

O acesso continua obrigatório. A conta e o histórico pertencem ao Identity da
API; o SDK Firebase não é uma sessão MoveMind. Cadastro, senha, confirmação e
Google concluem pela mesma persistência segura e pelo mesmo onboarding.

Falha temporária ao validar uma sessão salva conserva a credencial e oferece
nova tentativa, mantendo o acesso bloqueado. **Ir para o login** a remove por
escolha explícita; expiração e 401 continuam encerrando a sessão. Mensagens e
confirmações seguem o [padrão compartilhado](FEEDBACK.md).

## Organização

- `AuthStore` mantém sessão, operação atual e etapas `login`, `register`,
  `confirmEmail`, `forgotPassword`, `resetPassword`, `googleLink`, `googleName`.
  Notificações de outra operação são descartadas por geração.
- `AuthService` traduz os contratos reais. `ApiException.code` e `payload`
  preservam as decisões de negócio e desafios inclusive em respostas de erro.
- `AuthFlowPage` seleciona a etapa pública; `AuthShell` compartilha fotografia,
  marca, composição e rolagem do login. `AuthLabeledField` mantém rótulos fora do
  campo para acomodar texto ampliado e fornecer a semântica acessível.
- `AuthChallengeStorage` salva somente ID, e-mail mascarado, expiração e prazo
  de reenvio de confirmação. Senha, código, recuperação e credencial Google
  permanecem somente em memória. Fechar durante recuperação exige novo pedido.
- Gravação e limpeza da sessão são serializadas. Logout/cancelamento invalidam
  respostas pendentes. O secure storage marca gravação incompleta/revogação antes
  de alterar credenciais, impedindo retomada de uma gravação parcial ou de um
  token cuja remoção física tenha falhado. Sessões legadas continuam legíveis.
- `FirebaseGoogleAuthService` inicializa os SDKs sob demanda, serializa a seleção
  Google e faz sign-out dos SDKs ao obter a credencial temporária. Falha nessa
  inicialização não bloqueia senha. Só Android foi integrado.

## Uso

Login oferece cadastro, recuperação e Google. Cadastro pede somente nome,
e-mail, senha e confirmação. A política informa oito caracteres mínimos,
maiúscula, minúscula, número e símbolo. Saúde continua no onboarding.

Após cadastro, confirmar código recebido por e-mail antes de acessar o app.
Falha de entrega ainda abre a confirmação pendente, com erro e reenvio explícito;
não reenviar o cadastro automaticamente. Ao reiniciar, a confirmação pendente
pode ser retomada. Expiração/tentativas são decididas pela API; o contador local
apenas orienta quando reenviar.

Google com e-mail já existente abre a prova de acesso à conta anterior. O JWT
obtido por essa prova só é persistido depois que o vínculo termina. Uma conta
nova sem nome Google solicita somente nome completo. Cancelar a seleção é
silencioso; cancelar o fluxo descarta a credencial temporária.

Configurações → Conta → Métodos de acesso consulta senha e Google na API.
Conectar exige o mesmo e-mail e autenticação recente; quando necessário, a tela
pede a senha da conta existente antes de concluir. Contas Google sem senha
podem definir a primeira por código. Redefinição encerra as sessões e retorna ao
login. Não há remoção de provedor nem fusão de duas contas.

Rotas públicas estão em `AppRoutes`: login, cadastro, confirmação e recuperação.
Confirmação/redefinição sem contexto não contornam o pedido de código. As demais
rotas continuam protegidas, com troca de pilha por sessão e gate de onboarding.
Logout mantém sua semântica anterior para rascunhos; 401/expiração permitem a
retomada protegida do rascunho de refeição conforme `MEALS.md`.

## Firebase Android

- Projeto: `movemind-520a8`.
- Package/applicationId: `com.movemind.app.movemind`.
- Certificados e comandos de consulta: `keys/README.md`.
- Habilitar Google no Authentication e cadastrar SHA-1/SHA-256 de cada assinatura.
- Baixar novamente `android/app/google-services.json` depois de concluir essa
  configuração. O cliente OAuth Web (`client_type: 3`) é necessário ao plugin;
  o cliente Android deve corresponder ao package/certificado.

Na conferência local de 22/10/2026, após a substituição pelo usuário, o arquivo
contém projeto e package corretos, um cliente OAuth Android e um Web. O SHA-1
do cliente Android corresponde ao certificado documentado em `keys/README.md`.
O APK Release foi recompilado com esse arquivo.
Não colocar a conta de serviço Firebase Admin nem senha SMTP no app ou `.env`.

Dependências diretas acrescentadas: `firebase_core`, `firebase_auth` e
`google_sign_in`. O lock registra a resolução compatível utilizada nos testes;
não houve atualização geral das dependências existentes. Os registradores de
plugins de outras plataformas são arquivos gerados pelo Flutter; não significam
configuração funcional de Google no iPhone/desktop.

O botão usa PNGs @4x do [pacote oficial Google](https://developers.google.com/identity/branding-guidelines),
preservando a marca. A UI mostra somente o recorte da marca e mantém as cores de
cada tema. PNG foi usado porque o SVG oficial atual contém filtros não
suportados pelo renderizador Flutter.

## Verificação

Executar validação Flutter elevada conforme a rotina do projeto:

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --release
flutter drive --driver test_driver/auth_flow_driver.dart --target integration_test/auth_flow_smoke_test.dart -d emulator-5554
```

O teste de dispositivo usa HTTP e contas sintéticas, não Gmail/Google reais.
Ao alternar testes de integração e Release no Flutter 3.47, manter a geração
de tooling nativo habilitada (não usar `--no-pub` nesses dois comandos), para
registrar/excluir corretamente os plugins exclusivos de desenvolvimento.
O SDK atual também avisa sobre plugins que ainda aplicam KGP; o build passa,
mas uma atualização futura de Flutter/Gradle deve revalidar essa compatibilidade.
Capturas em `build/auth-qa/` cobrem login/cadastro/confirmação/redefinição em
claro/escuro e texto 200%. Foi executado no Pixel 10 Pro emulado, Android 17/API
37, com teclado e rolagem. Ele não substitui teste físico, TalkBack manual ou
entrada real com o provedor. A assinatura release atual continua sendo debug,
como no setup anterior; não é uma entrega assinada para a Play Store.

Na regressão completa, 580 testes passaram e um teste opt-in permaneceu ignorado.
`flutter analyze --no-pub` terminou sem apontamentos. Os testes de estado cobrem cancelamento Google, colisão/vínculo, confirmação,
retomada, recuperação, armazenamento, logout durante HTTP/gravação, respostas
antigas e preservação de sessão válida durante credencial Google/senha de prova
inválidas. A regressão completa inclui rotas, onboarding, água, sono e refeições.

Em 22/10/2026, o usuário confirmou que o login Google real funcionou depois de
configurar a chave Firebase Admin no backend. A configuração SMTP local também
está preenchida; o envio real ainda não foi confirmado nesta validação.
Antes de publicar, conferir os demais cenários com e-mails de teste escolhidos
pelo usuário:

1. Cadastro → Gmail → confirmação → onboarding.
2. Senha incorreta, conta antiga sem confirmação, expiração e reenvio.
3. Google novo e cancelamento da seleção.
4. Google com e-mail existente → prova → vínculo, preservando histórico.
5. Recuperação e primeira senha Google → login; JWT anterior recusado.
6. Métodos de acesso, troca de conta e leitura com TalkBack.

Notificações, convidado, sincronização offline e iPhone permanecem fora do escopo.
