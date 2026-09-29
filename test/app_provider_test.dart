import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/app_provider.dart';

import 'test_helpers.dart';

void main() {
  test('defaults to system and orders available modes', () async {
    final app = buildAppProvider();
    await app.initialize();
    expect(app.initialized, isTrue);
    expect(app.themeMode, ThemeMode.system);
    expect(app.enabledThemeModes, [
      ThemeMode.system,
      ThemeMode.dark,
      ThemeMode.light,
    ]);
  });

  for (final mode in ThemeMode.values) {
    test('restores ${mode.name} before exposure to the app', () async {
      final app = buildAppProvider(
        storage: MemoryThemeStorage(value: mode.name),
      );
      await app.initialize();
      expect(app.themeMode, mode);
    });
  }

  test('repairs an invalid preference', () async {
    final storage = MemoryThemeStorage(value: 'invalid');
    final app = buildAppProvider(storage: storage);
    await app.initialize();
    expect(app.themeMode, ThemeMode.system);
    expect(storage.value, 'system');
  });

  test(
    'normalizes a disabled saved mode and persists its replacement',
    () async {
      final storage = MemoryThemeStorage(value: 'dark');
      final app = AppProvider(themeStorage: storage, darkEnabled: false);
      await app.initialize();
      expect(app.themeMode, ThemeMode.system);
      expect(storage.value, 'system');
    },
  );

  test('falls back to dark, then light, when system is unavailable', () async {
    final dark = AppProvider(
      themeStorage: MemoryThemeStorage(),
      systemEnabled: false,
    );
    final light = AppProvider(
      themeStorage: MemoryThemeStorage(),
      systemEnabled: false,
      darkEnabled: false,
    );
    await dark.initialize();
    await light.initialize();
    expect(dark.themeMode, ThemeMode.dark);
    expect(light.themeMode, ThemeMode.light);
  });

  test('cycles system, dark, light and persists only mode strings', () async {
    final storage = MemoryThemeStorage();
    final app = buildAppProvider(storage: storage);
    await app.initialize();
    for (final mode in [ThemeMode.dark, ThemeMode.light, ThemeMode.system]) {
      expect(await app.cycleThemeMode(), isTrue);
      expect(app.themeMode, mode);
      expect(storage.value, mode.name);
    }
    expect(storage.writes, ['dark', 'light', 'system']);
  });

  test('skips disabled modes and refuses explicit selection of them', () async {
    final storage = MemoryThemeStorage();
    final app = AppProvider(themeStorage: storage, darkEnabled: false);
    await app.initialize();
    expect(await app.setThemeMode(ThemeMode.dark), isFalse);
    expect(app.themeMode, ThemeMode.system);
    expect(storage.writes, isEmpty);
    await app.cycleThemeMode();
    expect(app.themeMode, ThemeMode.light);
    await app.cycleThemeMode();
    expect(app.themeMode, ThemeMode.system);
  });

  test(
    'disabling the selected mode applies and saves the first available',
    () async {
      final storage = MemoryThemeStorage();
      final app = buildAppProvider(storage: storage);
      await app.initialize();
      await app.setThemeMode(ThemeMode.dark);
      expect(await app.toggleThemeModeEnabled(ThemeMode.dark), isTrue);
      expect(app.darkEnabled, isFalse);
      expect(app.themeMode, ThemeMode.system);
      expect(storage.value, 'system');
      await app.setThemeModeEnabled(ThemeMode.system, false);
      expect(app.themeMode, ThemeMode.light);
      expect(storage.value, 'light');
    },
  );

  test('availability flags are not restored as device preferences', () async {
    final storage = MemoryThemeStorage();
    final app = buildAppProvider(storage: storage);
    await app.initialize();
    await app.setThemeModeEnabled(ThemeMode.dark, false);
    final restarted = buildAppProvider(storage: storage);
    await restarted.initialize();
    expect(restarted.darkEnabled, isTrue);
  });

  test(
    're-enabling a mode makes it selectable without changing the choice',
    () async {
      final storage = MemoryThemeStorage();
      final app = AppProvider(themeStorage: storage, lightEnabled: false);
      await app.initialize();
      expect(await app.setThemeModeEnabled(ThemeMode.light, true), isTrue);
      expect(app.lightEnabled, isTrue);
      expect(app.themeMode, ThemeMode.system);
      expect(storage.writes, isEmpty);
      expect(await app.setThemeMode(ThemeMode.light), isTrue);
      expect(storage.value, 'light');
    },
  );

  test('rejects configuration with all modes disabled', () {
    expect(
      () => AppProvider(
        themeStorage: MemoryThemeStorage(),
        systemEnabled: false,
        darkEnabled: false,
        lightEnabled: false,
      ),
      throwsArgumentError,
    );
  });

  test('protects the last mode and cycling it is a no-op', () async {
    final storage = MemoryThemeStorage();
    final app = AppProvider(
      themeStorage: storage,
      darkEnabled: false,
      lightEnabled: false,
    );
    await app.initialize();
    expect(await app.setThemeModeEnabled(ThemeMode.system, false), isFalse);
    expect(await app.cycleThemeMode(), isTrue);
    expect(app.themeMode, ThemeMode.system);
    expect(storage.writes, isEmpty);
  });

  test('read failure does not block initialization', () async {
    final storage = MemoryThemeStorage()..failRead = true;
    final app = buildAppProvider(storage: storage);
    await app.initialize();
    expect(app.initialized, isTrue);
    expect(app.themeMode, ThemeMode.system);
  });

  test('failed writes keep the visual choice and allow retry', () async {
    final storage = MemoryThemeStorage()..failWrite = true;
    final app = buildAppProvider(storage: storage);
    await app.initialize();
    expect(await app.setThemeMode(ThemeMode.dark), isFalse);
    expect(app.themeMode, ThemeMode.dark);
    expect(storage.value, isNull);
    storage.failWrite = false;
    expect(await app.setThemeMode(ThemeMode.dark), isTrue);
    expect(storage.value, 'dark');
  });

  test('failed correction of a saved mode still allows startup', () async {
    final storage = MemoryThemeStorage(value: 'invalid')..failWrite = true;
    final app = buildAppProvider(storage: storage);
    await app.initialize();
    expect(app.initialized, isTrue);
    expect(app.themeMode, ThemeMode.system);
  });

  test('serializes rapid writes and restores the latest choice', () async {
    final storage = _BlockingThemeStorage();
    final app = buildAppProvider(storage: storage);
    await app.initialize();
    final first = app.setThemeMode(ThemeMode.dark);
    final second = app.setThemeMode(ThemeMode.light);
    expect(app.themeMode, ThemeMode.light);
    await Future<void>.delayed(Duration.zero);
    expect(storage.started, ['dark']);
    storage.release.complete();
    expect(await Future.wait([first, second]), [true, true]);
    expect(storage.writes, ['dark', 'light']);
    final restarted = buildAppProvider(storage: storage);
    await restarted.initialize();
    expect(restarted.themeMode, ThemeMode.light);
  });

  test(
    'a failed queued write does not prevent the next choice being saved',
    () async {
      final storage = _FirstWriteFailsStorage();
      final app = buildAppProvider(storage: storage);
      await app.initialize();
      final first = app.setThemeMode(ThemeMode.dark);
      final second = app.setThemeMode(ThemeMode.light);
      expect(await Future.wait([first, second]), [false, true]);
      expect(app.themeMode, ThemeMode.light);
      expect(storage.value, 'light');
    },
  );
}

class _FirstWriteFailsStorage extends MemoryThemeStorage {
  bool _first = true;

  @override
  Future<void> write(String mode) async {
    if (_first) {
      _first = false;
      throw StateError('First write failed');
    }
    await super.write(mode);
  }
}

class _BlockingThemeStorage extends MemoryThemeStorage {
  final release = Completer<void>();
  final started = <String>[];

  @override
  Future<void> write(String mode) async {
    started.add(mode);
    if (started.length == 1) await release.future;
    await super.write(mode);
  }
}
