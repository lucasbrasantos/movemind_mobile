import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:movemind/features/push/widgets/push_details_dialog.dart';
import 'package:movemind/features/push/widgets/push_presentation.dart';
import 'package:movemind/features/reminders/data/reminder_api_service.dart';
import 'package:movemind/features/reminders/pages/reminder_editor_page.dart';
import 'package:movemind/features/reminders/providers/reminder_store.dart';
import 'package:movemind/shared/widgets/domain_surface.dart';
import 'package:provider/provider.dart';

import 'meal_real_test_helpers.dart';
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
  testWidgets(
    'aviso de análise abre revisão e depois o registro correspondente',
    (tester) async {
      final rig = await RealMealRig.create();
      const completedAt = '2026-10-21T15:00:00.1234567Z';
      const title = 'Análise pronta para revisão';
      rig.service.analysisValue = analysisTestPayload(stamp: completedAt);
      final api = PushApiService(
        ApiClient(
          baseUrl: 'https://fixtures.example.test',
          timeout: const Duration(seconds: 3),
          tokenProvider: () => rig.auth.token,
          onUnauthorized: rig.auth.handleUnauthorized,
          httpClient: MockClient(
            (_) async => jsonResponse(
              envelope({
                'itens': [
                  {
                    'id': 51,
                    'tipo': 'meal_analysis_ready',
                    'titulo': title,
                    'mensagem':
                        'A análise nutricional da sua refeição ficou pronta.',
                    'enviadaEm': completedAt,
                    'lidaEm': completedAt,
                    'analiseRefeicaoId': 44,
                    'analiseFinalizadaEmUtc': completedAt,
                  },
                ],
                'naoLidas': 0,
                'proximoCursor': null,
              }),
            ),
          ),
        ),
      );
      final inbox = PushInboxStore(api, rig.auth);
      final push = PushStore(
        _PushService(),
        rig.auth,
        api,
        storage: _Storage(),
      );
      addTearDown(inbox.dispose);
      addTearDown(push.dispose);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: rig.store),
            ChangeNotifierProvider.value(value: inbox),
            ChangeNotifierProvider.value(value: push),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            navigatorKey: navigator,
            home: const PushSettingsPage(),
            routes: {
              AppRoutes.mealReview: (_) =>
                  const Scaffold(body: Text('Tela de revisão')),
              AppRoutes.mealDetail: (context) => Scaffold(
                body: Text(
                  'Detalhe ${ModalRoute.of(context)!.settings.arguments}',
                ),
              ),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final item = find.text(title);
      final review = find.text('Revisar refeição');
      final detail = find.text('Ver refeição registrada');
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(review, findsOneWidget);
      expect(detail, findsNothing);
      expect(rig.store.hasDraft, isFalse);

      await tester.tap(review);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Tela de revisão'), findsOneWidget);
      expect(rig.store.draft?.analysisId, 44);
      expect(rig.store.draft?.items, isNotEmpty);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();

      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(review, findsOneWidget);
      final confirmed = {
        ...analysisTestPayload(state: 5, stamp: completedAt),
        'registroRefeicaoId': 77,
      };
      rig.service.analysisValue = confirmed;
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(find.text('Tela de revisão'), findsNothing);
      expect(find.text('Detalhe 77'), findsOneWidget);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();

      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(review, findsNothing);
      expect(detail, findsOneWidget);
      await tester.tap(detail);
      await tester.pumpAndSettle();
      expect(find.text('Detalhe 77'), findsOneWidget);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();

      rig.service.analysisValue = analysisTestPayload(
        stamp: '2026-10-21T16:00:00Z',
      );
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(review, findsNothing);
      expect(detail, findsNothing);
      expect(
        find.text('Esta análise não está mais disponível.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('push aberto toca uma vez e abre o detalhe centralizado', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sounds = <String>[];
    const soundChannel = MethodChannel(
      'com.movemind.app.movemind/notifications',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(soundChannel, (call) async {
      sounds.add(call.method);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(soundChannel, null));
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
    var paused = false;
    final reminders = ReminderStore(
      ReminderApiService(
        ApiClient(
          baseUrl: 'http://localhost:5013',
          timeout: const Duration(seconds: 2),
          tokenProvider: () => auth.token,
          onUnauthorized: () async {},
          httpClient: MockClient((request) async {
            if (request.url.path.endsWith('/pausa')) {
              paused = (jsonDecode(request.body) as Map)['pausados'] as bool;
              return http.Response('', 204);
            }
            return jsonResponse(
              envelope({
                'pausados': paused,
                'hoje': '2026-11-22',
                'lembretes': [
                  {
                    'id': 5,
                    'tipo': 'personalizado',
                    'titulo': 'Levar as chaves',
                    'mensagem': null,
                    'horarios': ['09:00', '13:00'],
                    'diasSemana': [1, 2, 3, 4, 5],
                    'dataUnica': null,
                    'ativo': true,
                    'proximoEnvioEmBrasilia': paused
                        ? null
                        : '2026-11-23T09:00:00',
                  },
                ],
              }),
            );
          }),
        ),
      ),
      auth,
    );
    final navigator = GlobalKey<NavigatorState>();
    addTearDown(auth.dispose);
    addTearDown(push.dispose);
    addTearDown(inbox.dispose);
    addTearDown(reminders.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: push),
          ChangeNotifierProvider.value(value: inbox),
          ChangeNotifierProvider.value(value: reminders),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          navigatorKey: navigator,
          routes: {
            AppRoutes.pushSettings: (_) => const PushSettingsPage(),
            AppRoutes.reminderEditor: (_) => const ReminderEditorPage(),
            AppRoutes.waterEditor: (_) =>
                const Scaffold(body: Text('Registro de água')),
          },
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
    const message = RemoteMessage(
      messageId: 'test-31',
      data: {'type': 'water_reminder', 'usuarioId': '7', 'notificacaoId': '31'},
      notification: RemoteNotification(
        title: 'Um lembrete de água',
        body: 'Faça uma pausa para se hidratar.',
      ),
    );
    firebase.foreground(message);
    await tester.pumpAndSettle();
    expect(find.text('Um lembrete de água'), findsOneWidget);
    expect(inbox.unread, 1);
    firebase.foreground(message);
    await tester.pumpAndSettle();
    expect(sounds, ['playForegroundSound']);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Um lembrete de água'), findsNothing);
    expect(inbox.unread, 1);

    unawaited(navigator.currentState!.pushNamed(AppRoutes.pushSettings));
    await tester.pumpAndSettle();
    expect(find.text('1 não lida'), findsOneWidget);
    await tester.tap(find.text('Um lembrete de água'));
    await tester.pumpAndSettle();
    final dialog = find.byType(PushDetailsDialog);
    expect(dialog, findsOneWidget);
    final surface = find.descendant(
      of: dialog,
      matching: find.byType(DomainSurface),
    );
    expect(tester.getCenter(surface).dy, closeTo(320, 1));
    expect(find.textContaining('Enviada em'), findsOneWidget);
    expect(find.text('Registrar água'), findsOneWidget);
    expect(requests, contains('/api/v1/me/push/notificacoes/31/lida'));
    expect(inbox.unread, 0);
    await tester.tap(find.text('Registrar água'));
    await tester.pumpAndSettle();
    expect(find.text('Registro de água'), findsOneWidget);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lembretes'));
    await tester.pumpAndSettle();
    expect(reminders.agenda!.reminders.single.draft.title, 'Levar as chaves');
    final pause = find.text('Pausar todos');
    await tester.ensureVisible(pause);
    await tester.tap(pause);
    await tester.pumpAndSettle();
    expect(paused, isTrue);
    expect(find.text('Avisos pausados'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_paused_rounded), findsOneWidget);
    final resume = find.textContaining('Retomar agenda');
    final agendaSwitch = find.ancestor(
      of: resume,
      matching: find.byType(SwitchListTile),
    );
    expect(tester.widget<SwitchListTile>(agendaSwitch).value, isFalse);
    await tester.ensureVisible(resume);
    await tester.tap(resume);
    await tester.pumpAndSettle();
    expect(paused, isFalse);
    expect(find.text('Avisos ativos'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_active_outlined), findsOneWidget);
    await tester.tap(find.text('Novo lembrete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Personalizado'));
    await tester.pumpAndSettle();
    expect(find.text('Mensagem (opcional)'), findsOneWidget);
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
