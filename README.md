# MoveMind

Projeto Flutter base do MoveMind, organizado em camadas simples, seguindo o mesmo estilo estrutural do `guizo_flutter`.

## Estrutura atual

```text
lib/
  assets/
    images/
  core/
    app_config.dart
    app_routes.dart
    app_theme.dart
    auth_store.dart
  models/
  pages/
    forgot_password.dart
    home.dart
    login.dart
    test_route.dart
  providers/
    app_provider.dart
  services/
    auth_service.dart
  widgets/
    app_scaffold.dart
  main.dart
  routes.dart
```

## Diretrizes deste estágio

- Sem backend real
- Sem models de API
- Sem repositorios
- Sem integracoes externas
- Autenticacao mockada apenas para desenvolvimento

## Variaveis de ambiente

Exemplo minimo:

```env
APP_NAME=MoveMind
APP_DEBUG=true
APP_DEBUG_AUTH=true
MOCK_USER_EMAIL=admin@movemind.com
MOCK_USER_PASSWORD=123456
```

## Regras de debug

- `APP_DEBUG` e o toggle global
- se `APP_DEBUG=false`, todos os recursos de debug param de funcionar
- `APP_DEBUG_AUTH` so funciona se `APP_DEBUG=true`

## Fluxo atual

1. O app inicia na tela de login
2. O login valida credenciais mockadas definidas no `.env`
3. Ao autenticar, a sessao fica em memoria via `AuthStore`
4. As rotas privadas passam a liberar acesso
