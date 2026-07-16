# MoveMind Mobile - Orientacoes

## Estado Atual

Projeto Flutter existente em `movemind_mobile/`.

Estrutura relevante atual:

- `lib/main.dart`: inicializacao do app, `flutter_dotenv` e `Provider`.
- `lib/routes.dart`: roteamento basico e protecao simples por `AuthStore`.
- `lib/core/`: configuracao, tema, rotas e store de autenticacao.
- `lib/providers/app_provider.dart`: provider global inicial.
- `lib/services/auth_service.dart`: autenticacao de desenvolvimento.
- `lib/pages/login.dart`: tela de login mockado.
- `lib/pages/home.dart`: home inicial com proximos passos.
- `lib/widgets/app_scaffold.dart`: scaffold compartilhado.

Dependencias atuais relevantes:

- `provider`
- `http`
- `flutter_dotenv`
- `flutter_svg`
- `flutter_lints`

## Papel do Mobile

O mobile e o cliente principal do MoveMind. Deve priorizar uso diario rapido, baixa friccao e clareza de progresso.

Fluxos prioritarios:

- Boas-vindas e autenticacao.
- Onboarding de perfil de saude.
- Definicao de metas iniciais.
- Home diaria com resumo.
- Registro de agua.
- Registro de sono.
- Registro de refeicoes.
- Medicamentos e lembretes.
- Insights e estatisticas simples.

## Arquitetura Alvo

Evoluir a estrutura atual gradualmente para uma organizacao por features, sem quebrar a base existente antes de existir necessidade real.

Estrutura alvo sugerida:

```text
lib/
  core/
    config/
    routes/
    theme/
    errors/
    storage/
  shared/
    widgets/
    models/
    services/
  features/
    auth/
      data/
      domain/
      presentation/
    onboarding/
    home/
    profile/
    goals/
    water/
    sleep/
    meals/
    medicines/
    reminders/
    insights/
```

Enquanto o app estiver pequeno, manter mudancas simples. Migrar para `features/` quando houver pelo menos dois ou tres arquivos por dominio.

## Regras de Implementacao

- Nao duplicar regras do backend no app, exceto validacoes imediatas de UX.
- Services devem encapsular HTTP e conversao de DTOs.
- Providers/ViewModels devem controlar estado de tela, loading e erro.
- Widgets compartilhados devem ficar fora de paginas especificas.
- Evitar telas muito genericas; cada modulo deve ser claro para o usuario.
- Manter textos e fluxos coerentes com o prototipo e a documentacao do TCC.
- Preparar UX para uso rapido: botoes grandes, registro em poucos toques e feedback visual imediato.
- Preservar login mockado ate a autenticacao real estar definida.

## Verificacao

Comandos esperados a partir de `movemind_mobile/`:

```powershell
flutter pub get
flutter analyze
flutter test
```

Antes de concluir mudancas de tela, executar `flutter analyze` quando o ambiente Flutter estiver disponivel.
