import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/profile/models/profile_models.dart';
import 'package:movemind/features/profile/providers/profile_store.dart';

import 'profile_test_helpers.dart';
import 'test_helpers.dart';

void main() {
  test(
    'forced refresh supersedes an older same-session nutrition snapshot',
    () async {
      final auth = await buildProfileAuth();
      final oldStarted = Completer<void>();
      final oldGate = Completer<void>();
      var goalReads = 0;
      final methods = <String>[];
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          methods.add(request.method);
          if (request.url.path.endsWith('/metas')) {
            final version = ++goalReads;
            final current = <String, dynamic>{
              'inicio': '2026-10-23',
              'fim': null,
              'caloriasKcal': version == 1 ? 1800 : 2100,
              'proteinasG': null,
              'carboidratosDisponiveisG': null,
              'gordurasG': null,
            };
            final snapshot = {
              ...profileGoalsPayload(),
              'alimentacao': {
                'dataReferencia': '2026-10-23',
                'versao': version,
                'aplicavel': current,
                'vigente': current,
                'agendada': null,
              },
            };
            if (version == 1) {
              oldStarted.complete();
              await oldGate.future;
            }
            return jsonResponse(envelope(snapshot));
          }
          return jsonResponse(envelope(profilePayload(request)));
        },
      );
      final oldRead = store.refresh();
      await oldStarted.future;
      await store.refresh(force: true);
      expect(store.data!.goals.nutrition!.version, 2);
      expect(store.data!.goals.nutrition!.current!.calories, 2100);
      oldGate.complete();
      await oldRead;
      expect(store.status, ProfileStatus.ready);
      expect(store.data!.goals.nutrition!.version, 2);
      expect(store.data!.goals.nutrition!.current!.calories, 2100);
      expect(goalReads, 2);
      expect(methods, everyElement('GET'));
    },
  );

  test(
    'forced refresh during save preserves the write and exposes pending read',
    () async {
      final auth = await buildProfileAuth();
      final gate = Completer<void>();
      var reads = 0;
      var writes = 0;
      var priorities = <String>['agua', 'sono'];
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          if (request.method == 'PUT') {
            writes++;
            await gate.future;
            priorities = ['sono'];
            return jsonResponse(envelope({'tipos': priorities}));
          }
          reads++;
          return jsonResponse(
            envelope(
              request.url.path.endsWith('/prioridades')
                  ? {'tipos': priorities}
                  : profilePayload(request),
            ),
          );
        },
      );
      await store.refresh();
      final save = store.savePriorities({'sono'});
      await store.refresh(force: true);
      expect(store.isSaving, isTrue);
      expect(reads, 4);
      expect(store.refreshWarning, contains('pendente'));
      gate.complete();
      expect(await save, isTrue);
      expect(store.isSaving, isFalse);
      expect(store.data!.priorities, {'sono'});
      expect(store.refreshWarning, contains('pendente'));
      await store.refresh(force: true);
      expect(reads, 12);
      expect(writes, 1);
      expect(store.refreshWarning, isNull);
    },
  );

  test(
    'lazy load reads four real endpoints and repeated ensureLoaded is deduplicated',
    () async {
      final auth = await buildProfileAuth();
      final requests = <http.Request>[];
      final gate = Completer<void>();
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          requests.add(request);
          await gate.future;
          return jsonResponse(envelope(profilePayload(request)));
        },
      );
      expect(store.status, ProfileStatus.initial);
      expect(requests, isEmpty);
      final first = store.ensureLoaded();
      final second = store.ensureLoaded();
      expect(identical(first, second), isTrue);
      expect(store.isLoading, isTrue);
      gate.complete();
      await first;
      expect(store.status, ProfileStatus.ready);
      expect(store.data!.user.displayName, 'Cris');
      expect(
        store.data!.health!.preferencesText,
        'Prefiro registrar ao fim do dia',
      );
      expect(store.data!.priorities, {'agua', 'sono'});
      expect(store.data!.goals.water!.unit, 'litros');
      await store.ensureLoaded();
      expect(requests.length, 4);
    },
  );

  test('absent health, priorities and goals stay absent', () async {
    final auth = await buildProfileAuth();
    final store = buildProfileStore(
      auth,
      handler: (request) async => jsonResponse(
        envelope(switch (request.url.path) {
          '/api/v1/me/perfil-saude' => profileHealthStatusPayload(
            exists: false,
          ),
          '/api/v1/me/prioridades' => {'tipos': <String>[]},
          '/api/v1/me/metas' => profileGoalsPayload(
            waterExists: false,
            sleepExists: false,
          ),
          _ => profilePayload(request),
        }),
      ),
    );
    await store.refresh();
    expect(store.status, ProfileStatus.ready);
    expect(store.data!.health, isNull);
    expect(store.data!.priorities, isEmpty);
    expect(store.data!.goals.water, isNull);
    expect(store.data!.goals.sleep, isNull);
  });

  test(
    'failure can be retried, refresh error retains previously loaded data',
    () async {
      final auth = await buildProfileAuth();
      var fail = true;
      final store = buildProfileStore(
        auth,
        handler: (request) async => fail
            ? jsonResponse({}, status: 503)
            : jsonResponse(envelope(profilePayload(request))),
      );
      await store.refresh();
      expect(store.status, ProfileStatus.error);
      expect(store.data, isNull);
      expect(store.errorMessage, isNotEmpty);
      fail = false;
      await store.refresh();
      expect(store.status, ProfileStatus.ready);
      fail = true;
      await store.refresh();
      expect(store.status, ProfileStatus.error);
      expect(store.data!.user.id, 7);
    },
  );

  test(
    'health save includes unedited preferences and notes and calls Home refresh',
    () async {
      final auth = await buildProfileAuth();
      var refreshes = 0;
      var health = profileHealthPayload();
      Map<String, dynamic>? written;
      final store = buildProfileStore(
        auth,
        onSaved: () async {
          refreshes++;
        },
        handler: (request) async {
          if (request.method == 'PUT') {
            written = jsonDecode(request.body) as Map<String, dynamic>;
            health = {...health, ...written!};
            return jsonResponse(envelope(health));
          }
          return jsonResponse(
            envelope(
              request.url.path.endsWith('/perfil-saude')
                  ? profileHealthStatusPayload(profile: health)
                  : profilePayload(request),
            ),
          );
        },
      );
      await store.refresh();
      final initial = store.data!.health!;
      expect(await store.saveHealth(initial.copyWith(weightKg: 75)), isTrue);
      expect(written, {...initial.toJson(), 'pesoKg': 75});
      expect(store.data!.health!.weightKg, 75);
      expect(refreshes, 1);
      expect(store.isSaving, isFalse);
    },
  );

  test(
    'priority save reads authoritative result and concurrent save is rejected',
    () async {
      final auth = await buildProfileAuth();
      var priorities = <String>['agua', 'sono'];
      final gate = Completer<void>();
      var writes = 0;
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          if (request.method == 'PUT') {
            writes++;
            await gate.future;
            priorities = ['sono'];
            return jsonResponse(envelope({'tipos': priorities}));
          }
          return jsonResponse(
            envelope(
              request.url.path.endsWith('/prioridades')
                  ? {'tipos': priorities}
                  : profilePayload(request),
            ),
          );
        },
      );
      await store.refresh();
      final first = store.savePriorities({'sono'});
      expect(store.isSaving, isTrue);
      expect(await store.savePriorities({'agua'}), isFalse);
      gate.complete();
      expect(await first, isTrue);
      expect(writes, 1);
      expect(store.data!.priorities, {'sono'});
    },
  );

  test(
    'individual goal save reloads API current/scheduled groups and preserves other habit',
    () async {
      final auth = await buildProfileAuth();
      final oldSleep = profileGoalPayload(habit: 'sono', id: 22);
      var goals = profileGoalsPayload(sleep: oldSleep);
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          if (request.method == 'PUT') {
            expect(request.url.path, '/api/v1/me/metas/agua');
            final future = profileGoalPayload(
              id: 23,
              target: 16.1,
              periodicity: 2,
              start: '2026-10-10',
            );
            goals = profileGoalsPayload(sleep: oldSleep, scheduled: [future]);
            return jsonResponse(envelope(future));
          }
          return jsonResponse(
            envelope(
              request.url.path.endsWith('/metas')
                  ? goals
                  : profilePayload(request),
            ),
          );
        },
      );
      await store.refresh();
      expect(
        await store.saveGoal(
          'agua',
          GoalInput(
            target: 16.1,
            unit: 'litros',
            periodicity: 2,
            start: DateTime(2026, 10, 10),
          ),
        ),
        isTrue,
      );
      expect(store.data!.goals.water!.id, 21);
      expect(store.data!.goals.sleep!.id, 22);
      expect(store.data!.goals.scheduledFor('agua').single.id, 23);
    },
  );

  test(
    'confirmed PUT followed by failed GET still reports saved and retry sends no PUT',
    () async {
      final auth = await buildProfileAuth();
      var putConfirmed = false;
      var failRefresh = true;
      var writes = 0;
      var homeRefreshes = 0;
      final store = buildProfileStore(
        auth,
        onSaved: () async {
          homeRefreshes++;
        },
        handler: (request) async {
          if (request.method == 'PUT') {
            writes++;
            putConfirmed = true;
            return jsonResponse(
              envelope({
                'tipos': ['sono'],
              }),
            );
          }
          if (putConfirmed && failRefresh) return jsonResponse({}, status: 503);
          return jsonResponse(
            envelope(
              request.url.path.endsWith('/prioridades') && putConfirmed
                  ? {
                      'tipos': ['sono'],
                    }
                  : profilePayload(request),
            ),
          );
        },
      );
      await store.refresh();
      expect(await store.savePriorities({'sono'}), isTrue);
      expect(store.saveError, isNull);
      expect(store.refreshWarning, contains('salvas'));
      expect(store.data!.priorities, {'sono'});
      expect(homeRefreshes, 1);
      failRefresh = false;
      await store.refresh();
      expect(writes, 1);
      expect(store.refreshWarning, isNull);
    },
  );

  test(
    'rejected PUT retains server snapshot and allows corrected retry',
    () async {
      final auth = await buildProfileAuth();
      var fail = true;
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          if (request.method == 'PUT' && fail) {
            return jsonResponse(
              envelope(null, success: false, error: 'Revise os dados'),
              status: 400,
            );
          }
          return jsonResponse(
            envelope(
              request.method == 'PUT'
                  ? {
                      'tipos': ['agua'],
                    }
                  : profilePayload(request),
            ),
          );
        },
      );
      await store.refresh();
      expect(await store.savePriorities({'agua'}), isFalse);
      expect(store.saveError, 'Revise os dados');
      expect(store.data!.priorities, {'agua', 'sono'});
      expect(store.isSaving, isFalse);
      fail = false;
      expect(await store.savePriorities({'agua'}), isTrue);
      expect(store.saveError, isNull);
    },
  );

  test('logout during GET discards late data and all save state', () async {
    final auth = await buildProfileAuth();
    final gate = Completer<void>();
    final store = buildProfileStore(
      auth,
      handler: (request) async {
        await gate.future;
        return jsonResponse(envelope(profilePayload(request)));
      },
    );
    final pending = store.refresh();
    await auth.logout();
    gate.complete();
    await pending;
    expect(store.status, ProfileStatus.initial);
    expect(store.data, isNull);
    expect(store.errorMessage, isNull);
    expect(await store.savePriorities({'agua'}), isFalse);
  });

  test(
    'late unauthorized from previous account cannot expire newly logged-in account',
    () async {
      final auth = await buildProfileAuth();
      final oldGate = Completer<void>();
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          if (request.headers['Authorization'] == 'Bearer first-token') {
            await oldGate.future;
            return jsonResponse({}, status: 401);
          }
          return jsonResponse(envelope(profilePayload(request, userId: 8)));
        },
      );
      final first = store.refresh();
      await auth.logout();
      expect(
        await auth.login(email: 'other@movemind.local', password: 'test-only'),
        isTrue,
      );
      await store.refresh();
      oldGate.complete();
      await first;
      expect(auth.status, AuthStatus.authenticated);
      expect(store.status, ProfileStatus.ready);
      expect(store.data!.user.id, 8);
    },
  );

  test(
    'late successful PUT cannot update new account or refresh Home for it',
    () async {
      final auth = await buildProfileAuth();
      final gate = Completer<void>();
      var homeRefreshes = 0;
      final store = buildProfileStore(
        auth,
        onSaved: () async {
          homeRefreshes++;
        },
        handler: (request) async {
          if (request.method == 'PUT') {
            await gate.future;
            return jsonResponse(
              envelope({
                'tipos': ['sono'],
              }),
            );
          }
          return jsonResponse(
            envelope(
              profilePayload(request, userId: auth.sessionInfo!.userId!),
            ),
          );
        },
      );
      await store.refresh();
      final save = store.savePriorities({'sono'});
      await auth.logout();
      await auth.login(email: 'other@movemind.local', password: 'test-only');
      await store.refresh();
      gate.complete();
      expect(await save, isFalse);
      expect(store.data!.user.id, 8);
      expect(store.data!.priorities, {'agua', 'sono'});
      expect(store.isSaving, isFalse);
      expect(homeRefreshes, 0);
    },
  );

  test(
    '401 in active session clears profile rather than exposing prior snapshot',
    () async {
      final auth = await buildProfileAuth();
      var unauthorized = false;
      final store = buildProfileStore(
        auth,
        handler: (request) async => unauthorized
            ? jsonResponse({}, status: 401)
            : jsonResponse(envelope(profilePayload(request))),
      );
      await store.refresh();
      unauthorized = true;
      await store.refresh();
      expect(auth.status, AuthStatus.sessionExpired);
      expect(store.data, isNull);
      expect(store.status, ProfileStatus.initial);
    },
  );

  test(
    'incomplete health snapshot blocks saving instead of clearing hidden fields',
    () async {
      final auth = await buildProfileAuth();
      var writes = 0;
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          if (request.method == 'PUT') writes++;
          return jsonResponse(
            envelope(
              request.url.path.endsWith('/perfil-saude')
                  ? profileHealthStatusPayload(
                      profile: profileHealthPayload()..remove('observacoes'),
                    )
                  : profilePayload(request),
            ),
          );
        },
      );
      await store.refresh();
      expect(store.status, ProfileStatus.error);
      expect(await store.saveHealth(HealthProfile(weightKg: 75)), isFalse);
      expect(writes, 0);
    },
  );

  test(
    'refresh while saving cannot supersede the write or publish stale reads',
    () async {
      final auth = await buildProfileAuth();
      final gate = Completer<void>();
      var priorities = <String>['agua', 'sono'];
      var gets = 0;
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          if (request.method == 'PUT') {
            await gate.future;
            priorities = ['sono'];
            return jsonResponse(envelope({'tipos': priorities}));
          }
          gets++;
          return jsonResponse(
            envelope(
              request.url.path.endsWith('/prioridades')
                  ? {'tipos': priorities}
                  : profilePayload(request),
            ),
          );
        },
      );
      await store.refresh();
      final saving = store.savePriorities({'sono'});
      await store.refresh();
      expect(gets, 4);
      gate.complete();
      expect(await saving, isTrue);
      expect(gets, 8);
      expect(store.data!.priorities, {'sono'});
    },
  );

  test(
    'GET from previous token of same user cannot overwrite new session snapshot',
    () async {
      final storage = MemorySessionStorage();
      storage.value = StoredSession(
        token: 'old-token',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
      final auth = buildAuthStore(
        storage: storage,
        handler: (request) async => jsonResponse(
          envelope(
            request.url.path.endsWith('/login')
                ? {...authPayload(), 'token': 'new-token'}
                : sessionPayload(),
          ),
        ),
      );
      await auth.initialize();
      addTearDown(auth.dispose);
      final gate = Completer<void>();
      final store = buildProfileStore(
        auth,
        handler: (request) async {
          final old = request.headers['Authorization'] == 'Bearer old-token';
          if (old) await gate.future;
          return jsonResponse(
            envelope(
              request.url.path.endsWith('/prioridades')
                  ? {
                      'tipos': [old ? 'agua' : 'sono'],
                    }
                  : profilePayload(request),
            ),
          );
        },
      );
      final oldLoad = store.refresh();
      await auth.logout();
      await auth.login(email: 'usuario@movemind.local', password: 'test-only');
      await store.refresh();
      gate.complete();
      await oldLoad;
      expect(store.data!.user.id, 7);
      expect(store.data!.priorities, {'sono'});
    },
  );
}
