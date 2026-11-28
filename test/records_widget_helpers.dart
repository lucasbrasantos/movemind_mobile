import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/app/app_images.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/records/providers/records_store.dart';
import 'package:provider/provider.dart';

import 'profile_test_helpers.dart';
import 'records_test_helpers.dart';
import 'test_helpers.dart';

class RecordTestApi {
  final writes = <http.Request>[];
  final reads = <http.Request>[];
  bool failSave = false, failRead = false;
  List<Map<String, dynamic>> water = [waterRecordPayload()];
  List<Map<String, dynamic>> sleep = [sleepRecordPayload()];
  int _nextId = 10;
  Future<http.Response> handle(http.Request request) async {
    final isWater = request.url.path.contains('/agua');
    final target = isWater ? water : sleep;
    if (request.method != 'GET') {
      writes.add(request);
      if (failSave) {
        return jsonResponse(
          envelope(null, success: false, error: 'Corrija o registro.'),
          status: 400,
        );
      }
      if (request.method == 'DELETE') {
        final id = int.parse(request.url.path.split('/').last);
        target.removeWhere((item) => item['id'] == id);
        return http.Response('', 204);
      }
      final input = jsonDecode(request.body) as Map<String, dynamic>;
      final id = request.method == 'POST'
          ? _nextId++
          : int.parse(request.url.path.split('/').last);
      final result = {
        ...(isWater ? waterRecordPayload(id: id) : sleepRecordPayload(id: id)),
        ...input,
      };
      target.removeWhere((item) => item['id'] == id);
      target.add(result);
      return jsonResponse(
        envelope(result),
        status: request.method == 'POST' ? 201 : 200,
      );
    }
    reads.add(request);
    if (failRead) return jsonResponse({}, status: 503);
    if (request.url.path.endsWith('/resumo-diario')) {
      return jsonResponse(
        envelope(
          homeWaterPayload(
            date: request.url.queryParameters['data'] ?? '2026-10-02',
          ),
        ),
      );
    }
    final params = request.url.queryParameters;
    final dateField = isWater
        ? 'dataHoraRegistro'
        : params['porFimSono'] == 'true'
        ? 'fimSono'
        : 'inicioSono';
    final items = target.where((item) {
      final date = (item[dateField] as String).substring(0, 10);
      return date.compareTo(params['inicio']!) >= 0 &&
          date.compareTo(params['fim']!) <= 0;
    }).toList();
    if (request.url.path.endsWith('/sono/resumo')) {
      return jsonResponse(
        envelope(
          homeSleepPayload(
            date: params['inicio']!,
            records: items.length,
            minutes: items.fold(
              0,
              (total, item) => total + (item['duracaoMinutos'] as int),
            ),
          ),
        ),
      );
    }
    final page = int.parse(params['pagina'] ?? '1');
    final size = int.parse(params['tamanhoPagina'] ?? '20');
    final offset = (page - 1) * size;
    return jsonResponse(
      envelope(
        recordPagePayload(
          items.skip(offset).take(size).toList(),
          page: page,
          total: items.length,
          size: size,
        ),
      ),
    );
  }
}

Future<RecordsStore> pumpRecordWidget(
  WidgetTester tester,
  Widget page, {
  RecordTestApi? api,
  double width = 390,
  double scale = 1,
  Brightness brightness = Brightness.dark,
  bool editor = true,
  bool keyboard = false,
  TargetPlatform? platform,
}) async {
  api ??= RecordTestApi();
  final auth = await buildProfileAuth();
  final store = buildRecordsStore(auth, handler: api.handle);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthStore>.value(value: auth),
        ChangeNotifierProvider<RecordsStore>.value(value: store),
      ],
      child: RepaintBoundary(
        key: const Key('records.capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light().copyWith(platform: platform),
          darkTheme: AppTheme.dark().copyWith(platform: platform),
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              boldText: scale == 1.8,
              disableAnimations: true,
              padding: const EdgeInsets.only(top: 24, bottom: 24),
              viewInsets: keyboard
                  ? const EdgeInsets.only(bottom: 300)
                  : EdgeInsets.zero,
            ),
            child: child!,
          ),
          onGenerateRoute: (settings) =>
              RouteGenerator.generateRoute(settings, authStatus: auth.status),
          home: editor
              ? Builder(
                  builder: (context) => Scaffold(
                    body: Center(
                      child: FilledButton(
                        key: const Key('record.test.open'),
                        onPressed: () => Navigator.push<Object?>(
                          context,
                          MaterialPageRoute(builder: (_) => page),
                        ),
                        child: const Text('Abrir registro'),
                      ),
                    ),
                  ),
                )
              : Scaffold(body: page),
        ),
      ),
    ),
  );
  if (editor) await tester.tap(find.byKey(const Key('record.test.open')));
  await tester.pumpAndSettle();
  return store;
}

Future<void> tapRecord(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> loadRecordFonts() async {
  for (final (family, paths) in [
    ('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']),
    (
      'Montserrat',
      [
        'assets/fonts/montserrat/Montserrat-SemiBold.ttf',
        'assets/fonts/montserrat/Montserrat-Bold.ttf',
      ],
    ),
    (
      'BeVietnamPro',
      [
        'assets/fonts/be-vietnam-pro/BeVietnamPro-Regular.ttf',
        'assets/fonts/be-vietnam-pro/BeVietnamPro-Medium.ttf',
        'assets/fonts/be-vietnam-pro/BeVietnamPro-SemiBold.ttf',
      ],
    ),
  ]) {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
}

Future<void> captureRecordFull(
  WidgetTester tester,
  String filename, {
  bool expandScroll = true,
}) async {
  final directory = Platform.environment['RECORDS_RENDER_DIR'];
  if (directory == null) return;
  final original = tester.view.physicalSize;
  try {
    // Widget tests use a fake clock: explicitly wait for native image decoding
    // so a successful layout test cannot export a blank editorial hero.
    await tester.runAsync(
      () => Future.wait([
        for (final path in [
          AppImages.waterEditorial,
          AppImages.waterMoleculeFull,
          AppImages.homeHero,
          AppImages.logoHorizontalDark,
          AppImages.logoHorizontalLight,
        ])
          precacheImage(
            AssetImage(path),
            tester.element(find.byType(Scaffold).first),
          ),
      ]),
    );
    await tester.pumpAndSettle();
    final scrolls = find.byType(Scrollable);
    if (expandScroll && scrolls.evaluate().isNotEmpty) {
      final state = tester
          .stateList<ScrollableState>(scrolls)
          .firstWhere((state) => state.position.axis == Axis.vertical);
      state.position.jumpTo(0);
      await tester.pumpAndSettle();
      for (var attempt = 0; attempt < 3; attempt++) {
        final extra = state.position.maxScrollExtent.ceil();
        if (extra <= 0) break;
        tester.view.physicalSize = Size(
          original.width,
          tester.view.physicalSize.height + extra + 1,
        );
        state.position.jumpTo(0);
        await tester.pumpAndSettle();
      }
    }
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('records.capture')),
      );
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(directory).create(recursive: true);
      await File(
        '$directory/$filename',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  } finally {
    tester.view.physicalSize = original;
    await tester.pumpAndSettle();
  }
}
