# Fluxo enxuto de implementação de telas

O objetivo é transformar uma referência aprovada em uma tela Flutter fiel,
preservando o comportamento existente e evitando arquitetura antes de ela ser
necessária.

## Referências

- Colocar a captura aprovada em `design/references/screens/`, com nome simples, como
  `login-dark.png`. Essa pasta é apenas de referência: não adicionar as imagens
  ao `pubspec.yaml` nem ao bundle do aplicativo.
- Usar o prompt correspondente em `design/stitch-prompts/`; não duplicá-lo.
- A saída Dart do Figma é opcional. Se for útil para contexto, guardá-la em
  `design/references/figma-generated/`, mantendo inclusive a estrutura exportada
  do projeto. Essa pasta é excluída do analisador, fica fora de `lib/` e não é
  incluída no bundle. Ela não é fonte de verdade nem bloqueia a implementação.

## Passos

1. Conferir a captura, o prompt e a página Flutter existente. Para uma tela
   simples já autorizada, não é necessária uma proposta formal separada.
2. Implementar na feature existente, preservando API, Provider, sessão e rotas.
   Criar apenas os tokens ou componentes necessários agora; só generalizar algo
   quando houver reutilização real.
3. Esclarecer uma decisão somente se uma divergência entre referência e prompt,
   ou uma lacuna de contrato, puder mudar o resultado. Não inventar fluxos.
4. Rodar `flutter analyze --no-pub` e os testes relacionados ao comportamento
   alterado. Quando possível, conferir a tela no emulador; relatar essa
   verificação separadamente da análise estática.

## Primeira tela: Login

- O prompt oficial está em
  `design/stitch-prompts/02-auth-session/login-dark-light.md`.
- Implementar primeiro a versão Dark e depois refinar a Light, mantendo o mesmo
  conteúdo e comportamento. Consumir a base existente em `app/theme`; não
  duplicar cores e medidas do export nem criar um sistema visual completo.
- Manter a autenticação pelo `AuthStore`, com e-mail, senha, loading e erro.
  Não acrescentar cadastro, recuperação de senha ou login social.
- O prompt prevê revelar/ocultar senha; a página atual ainda não oferece esse
  controle. É um ajuste local da tela, sem mudança no contrato da API.

## Base de tema disponível

O `AppProvider` controla Sistema → Dark → Light e persiste a preferência no
aparelho, independentemente da sessão. `createAppProvider` configura os modos
habilitados. Telas usam `Theme.of(context)` e os tokens de `app/theme`; não
escolhem paletas diretamente. O controle visual de escolha será feito na etapa
das telas, usando os métodos do provider e tratando seu resultado `Future<bool>`.

## Organização do trabalho

Manter o contexto da mesma tela no chat atual, mesmo ao trocar o modelo. Usar
outro chat apenas para uma tarefa independente ou paralela. A escolha de modelo
é operacional e não deve criar etapas extras no fluxo de implementação.
