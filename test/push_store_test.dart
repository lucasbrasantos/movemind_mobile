import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/push/data/firebase_push_service.dart';
import 'package:movemind/features/push/data/push_api_service.dart';
import 'package:movemind/features/push/data/push_device_storage.dart';
import 'package:movemind/features/push/models/push_notice.dart';
import 'package:movemind/features/push/pages/push_settings_page.dart';
import 'package:movemind/features/push/providers/push_inbox_store.dart';
import 'package:movemind/features/push/providers/push_store.dart';
import 'package:movemind/features/push/widgets/push_presentation.dart';
import 'package:provider/provider.dart';

import 'test_helpers.dart';

class _PushService extends FirebasePushService {
  late void Function(RemoteMessage) opened;
  late void Function(RemoteMessage) foreground;
  late void Function(String?) _registered;
  bool permissionRequested = false;
  bool? registrationAllowed;
  bool unregistered = false;
  AuthorizationStatus status = AuthorizationStatus.denied;

  @override
  Future<void> start({
    required void Function(RemoteMessage) onForeground,
    required void Function(RemoteMessage) onOpened,
    required void Function(String?) onRegistration,
    required void Function() onError,
  }) async {
    opened = onOpened;
    foreground = onForeground;
    _registered = onRegistration;
  }

  @override
  Future<AuthorizationStatus> permission({required bool request}) async {
    permissionRequested = request;
    return status;
  }

  @override
  Future<void> updateRegistration({required bool allowed}) async {
    registrationAllowed = allowed;
    if (allowed) _registered('test-installation');
  }

  @override
  Future<void> unregister() async {
    unregistered = true;
    _registered(null);
  }
}

class _Storage extends PushDeviceStorage {
  _Storage({this.enabled = false});

  static const key = '68cf8fdc-9719-4f53-bb7e-07e19b640958';
  bool enabled;

  @override
  Future<({String installationKey, bool enabled})> read() async =>
      (installationKey: key, enabled: enabled);

  @override
  Future<void> saveEnabled(bool enabled) async => this.enabled = enabled;
}

PushApiService _api(List<http.Request> requests) => PushApiService(
  ApiClient(
    baseUrl: 'http://localhost:5013',
    timeout: const Duration(seconds: 1),
    tokenProvider: () => null,
    onUnauthorized: () async {},
    httpClient: MockClient((request) async {
      requests.add(request);
      return http.Response('', 204);
    }),
  ),
);

RemoteMessage _water({String user = '7', String id = 'notice'}) =>
    RemoteMessage(
      messageId: id,
      data: {'type': 'water_reminder', 'usuarioId': user},
      notification: const RemoteNotification(title: 'Lembrete de água'),
    );

void main() {
  testWidgets('push aberto mostra banner e preserva o aviso até a leitura', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (_) async => jsonResponse(envelope(authPayload())),
    );
    await auth.initialize();
    await auth.login(email: 'usuario@movemind.local', password: 'fake');
    var sent = false;
    var read = false;
    final requests = <String>[];
    final api = PushApiService(
      ApiClient(
        baseUrl: 'http://localhost:5013',
        timeout: const Duration(seconds: 2),
        tokenProvider: () => auth.token,
        onUnauthorized: () async {},
        httpClient: MockClient((request) async {
          requests.add(request.url.path);
          if (request.method == 'POST') {
            if (request.url.path.endsWith('/31/lida')) read = true;
            return http.Response('', 204);
          }
          return jsonResponse(
            envelope({
              'itens': [
                if (sent)
                  {
                    'id': 31,
                    'tipo': 'water_reminder',
                    'titulo': 'Um lembrete de água',
                    'mensagem': 'Faça uma pausa para se hidratar.',
                    'enviadaEm': DateTime.now().toUtc().toIso8601String(),
                    'lidaEm': read
                        ? DateTime.now().toUtc().toIso8601String()
                        : null,
                  },
              ],
              'naoLidas': sent && !read ? 1 : 0,
              'proximoCursor': null,
            }),
          );
        }),
      ),
    );
    final firebase = _PushService()..status = AuthorizationStatus.authorized;
    final push = PushStore(
      firebase,
      auth,
      api,
      storage: _Storage(enabled: true),
    );
    final inbox = PushInboxStore(api, auth);
    final navigator = GlobalKey<NavigatorState>();
    addTearDown(auth.dispose);
    addTearDown(push.dispose);
    addTearDown(inbox.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: push),
          ChangeNotifierProvider.value(value: inbox),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          navigatorKey: navigator,
          routes: {AppRoutes.pushSettings: (_) => const PushSettingsPage()},
          home: const Scaffold(body: Text('Hoje')),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.3)),
            child: PushPresentation(
              store: push,
              inbox: inbox,
              navigatorKey: navigator,
              sessionToken: auth.token,
              child: child!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    sent = true;
    firebase.foreground(
      const RemoteMessage(
        messageId: 'test-31',
        data: {
          'type': 'water_reminder',
          'usuarioId': '7',
          'notificacaoId': '31',
        },
        notification: RemoteNotification(
          title: 'Um lembrete de água',
          body: 'Faça uma pausa para se hidratar.',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Um lembrete de água'), findsOneWidget);
    expect(inbox.unread, 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Um lembrete de água'), findsNothing);
    expect(inbox.unread, 1);

    unawaited(navigator.currentState!.pushNamed(AppRoutes.pushSettings));
    await tester.pumpAndSettle();
    expect(find.text('1 não lida'), findsOneWidget);
    await tester.tap(find.text('Um lembrete de água'));
    await tester.pumpAndSettle();
    expect(find.text('Ir para registro'), findsOneWidget);
    expect(requests, contains('/api/v1/me/push/notificacoes/31/lida'));
    expect(inbox.unread, 0);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lembretes'));
    await tester.pumpAndSettle();
    expect(find.text('Lembretes em breve'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('ativa e pausa o aparelho no Firebase e na conta autenticada', () async {
    final auth = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (_) async => jsonResponse(envelope(authPayload())),
    );
    await auth.initialize();
    await auth.login(email: 'usuario@movemind.local', password: 'fake');
    final firebase = _PushService();
    final requests = <http.Request>[];
    final storage = _Storage();
    final store = PushStore(firebase, auth, _api(requests), storage: storage);
    addTearDown(auth.dispose);
    addTearDown(store.dispose);

    await store.refresh();
    expect(firebase.permissionRequested, isFalse);
    expect(firebase.registrationAllowed, isFalse);
    expect(store.installationId, isNull);

    firebase.status = AuthorizationStatus.authorized;
    await store.setEnabled(true);
    expect(firebase.permissionRequested, isTrue);
    expect(firebase.registrationAllowed, isTrue);
    expect(store.installationId, 'test-installation');
    expect(store.registered, isTrue);
    expect(requests.last.url.path, '/api/v1/me/push/registrar');
    expect(requests.last.headers['authorization'], 'Bearer jwt-token');
    expect(jsonDecode(requests.last.body), {
      'instalacaoId': _Storage.key,
      'fid': 'test-installation',
    });

    await store.setEnabled(false);
    expect(store.installationId, isNull);
    expect(store.registered, isFalse);
    expect(firebase.unregistered, isTrue);
    expect(storage.enabled, isFalse);
    expect(requests.last.url.path, '/api/v1/me/push/remover');
  });

  test(
    'toque de inicialização exige a conta restaurada e é consumido uma vez',
    () async {
      final auth = buildAuthStore(
        storage: MemorySessionStorage()
          ..value = StoredSession(
            token: 'saved-session',
            expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
          ),
        handler: (_) async => jsonResponse(envelope(sessionPayload())),
      );
      final firebase = _PushService();
      final requests = <http.Request>[];
      final store = PushStore(
        firebase,
        auth,
        _api(requests),
        storage: _Storage(enabled: true),
      );
      addTearDown(auth.dispose);
      addTearDown(store.dispose);

      await store.refresh();
      firebase.opened(_water());
      await auth.initialize();
      expect(store.takeOpen()?.destination, PushDestination.water);
      firebase.opened(_water());
      expect(store.takeOpen(), isNull);

      firebase.opened(_water(user: '8', id: 'other'));
      firebase.foreground(_water(user: '8', id: 'other'));
      expect(store.takeOpen(), isNull);
      expect(store.takeForeground(), isNull);

      firebase.opened(_water(id: 'after'));
      firebase.foreground(_water(id: 'after'));
      await store.detachForLogout();
      expect(requests.last.url.path, '/api/v1/me/push/remover');
      expect(requests.last.headers['authorization'], 'Bearer saved-session');
      await auth.logout();
      expect(store.takeOpen(), isNull);
      expect(store.takeForeground(), isNull);
    },
  );

  test('payload não escolhe uma rota arbitrária', () {
    expect(
      PushNotice.fromMessage(
        const RemoteMessage(
          data: {'type': 'water_reminder', 'usuarioId': '7', 'route': '/login'},
        ),
      ),
      isNull,
    );
    expect(PushNotice.fromMessage(_water(user: '')), isNull);
  });
}
