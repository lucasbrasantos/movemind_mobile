import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/data/meal_photo_picker.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/pages/meal_camera_page.dart';
import 'package:movemind/features/meals/data/meal_camera_service.dart';
import 'package:movemind/features/meals/providers/meal_camera_store.dart';
import 'profile_test_helpers.dart';
import 'meals_test_helpers.dart';
import 'records_widget_helpers.dart' show loadRecordFonts;
import 'test_helpers.dart';

const front = CameraDescription(
  name: '1',
  lensDirection: CameraLensDirection.front,
  sensorOrientation: 90,
);
const rear = CameraDescription(
  name: '10',
  lensDirection: CameraLensDirection.back,
  sensorOrientation: 90,
);

class _Camera extends CameraController {
  _Camera(CameraDescription description)
    : super(description, ResolutionPreset.high, enableAudio: false);
  int closes = 0, captures = 0;
  Completer<void>? initialization;
  Completer<XFile>? captureResult;
  Object? failure;
  Object? flashFailure;
  @override
  Future<void> setFlashMode(FlashMode mode) async {
    if (flashFailure != null) throw flashFailure!;
    value = value.copyWith(flashMode: mode);
  }

  @override
  Widget buildPreview() =>
      Image.asset('assets/images/healthy-food-1.jpg', fit: BoxFit.cover);
  @override
  Future<void> initialize() async {
    if (initialization != null) await initialization!.future;
    if (failure != null) throw failure!;
    value = value.copyWith(
      isInitialized: true,
      previewSize: const Size(640, 480),
    );
  }

  @override
  Future<XFile> takePicture() async {
    captures++;
    return captureResult == null
        ? XFile(File('assets/images/healthy-food-1.jpg').absolute.path)
        : captureResult!.future;
  }

  @override
  Future<void> dispose() async {
    closes++;
    await super.dispose();
  }
}

class _Service implements MealCameraService {
  List<CameraDescription> available = [front, rear];
  final made = <_Camera>[];
  Completer<void>? initialization;
  Object? failure;
  @override
  Future<List<CameraDescription>> cameras() async => available;
  @override
  CameraController create(CameraDescription camera) {
    final controller = _Camera(camera)
      ..initialization = initialization
      ..failure = failure;
    made.add(controller);
    return controller;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRecordFonts);
  for (final previewEnabled in [false, true]) {
    testWidgets(
      'AppProviders opens the camera without a picker override, preview=$previewEnabled',
      (tester) async {
        dotenv.loadFromString(
          envString: 'APP_NAME=MoveMind\nMEALS_PREVIEW_ENABLED=$previewEnabled',
        );
        final auth = await buildProfileAuth();
        final app = buildAppProvider();
        addTearDown(app.dispose);
        final home = buildHomeStore(auth), service = _Service();
        MealPhoto? photo;
        // Exercise the production root. Only the hardware service is replaced:
        // declaring a test MealPhotoPicker here would hide missing composition.
        await tester.pumpWidget(
          AppProviders(
            appProvider: app,
            authStore: auth,
            homeStore: home,
            child: Provider<MealCameraService>.value(
              value: service,
              child: MaterialApp(
                theme: AppTheme.dark(),
                onGenerateRoute: (settings) => RouteGenerator.generateRoute(
                  settings,
                  authStatus: auth.status,
                ),
                home: Builder(
                  builder: (context) => Scaffold(
                    body: Center(
                      child: TextButton(
                        onPressed: () async {
                          photo = await Navigator.pushNamed<MealPhoto>(
                            context,
                            AppRoutes.mealCamera,
                          );
                        },
                        child: const Text('Fotografar'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Fotografar'));
        await tester.pumpAndSettle();
        final cameraContext = tester.element(find.byType(MealCameraPage));
        expect(
          cameraContext.read<MealPhotoPicker>(),
          isA<NativeMealPhotoPicker>(),
        );
        expect(cameraContext.read<MealCameraStore>().ready, isTrue);
        expect(
          service.made.single.description.lensDirection,
          CameraLensDirection.back,
        );
        await tester.tap(find.byKey(const Key('meal.camera.capture')));
        await tester.pumpAndSettle();
        expect(photo?.source, MealPhotoSource.camera);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  test(
    'selects rear by direction even when front enumerates first and rear ID is 10',
    () {
      expect(preferredMealCamera([front, rear]), rear);
      expect(preferredMealCamera([rear, front]), rear);
      expect(preferredMealCamera([front]), isNull);
      expect(preferredMealCamera([]), isNull);
    },
  );
  test(
    'initializes rear with audio disabled and releases it when hidden',
    () async {
      final auth = await buildProfileAuth(), service = _Service();
      final store = MealCameraStore(
        service: service,
        auth: auth,
        picker: TestMealPicker(),
      );
      addTearDown(store.dispose);
      await store.setActive(true);
      expect(store.ready, isTrue);
      expect(store.usingRear, isTrue);
      expect(store.controller!.enableAudio, isFalse);
      await store.setActive(false);
      expect(service.made.single.closes, 1);
      expect(store.ready, isFalse);
      await store.setActive(true);
      expect(service.made, hasLength(2));
    },
  );
  test('captures once and ignores duplicate shutter taps', () async {
    final auth = await buildProfileAuth(), service = _Service();
    final store = MealCameraStore(
      service: service,
      auth: auth,
      picker: TestMealPicker(),
    );
    addTearDown(store.dispose);
    await store.setActive(true);
    final camera = service.made.single..captureResult = Completer<XFile>();
    final capture = store.capture();
    expect(await store.capture(), isNull);
    camera.captureResult!.complete(XFile('photo.jpg'));
    expect((await capture)!.path, 'photo.jpg');
    expect(camera.captures, 1);
  });
  test('a late capture is discarded after logout', () async {
    final auth = await buildProfileAuth(), service = _Service();
    final store = MealCameraStore(
      service: service,
      auth: auth,
      picker: TestMealPicker(),
    );
    addTearDown(store.dispose);
    await store.setActive(true);
    final camera = service.made.single..captureResult = Completer<XFile>();
    final capture = store.capture();
    await auth.logout();
    camera.captureResult!.complete(XFile('photo.jpg'));
    expect(await capture, isNull);
    expect(store.ready, isFalse);
  });
  test(
    'background during initialization never publishes the obsolete controller',
    () async {
      final auth = await buildProfileAuth(),
          service = _Service()..initialization = Completer<void>();
      final store = MealCameraStore(
        service: service,
        auth: auth,
        picker: TestMealPicker(),
      );
      addTearDown(store.dispose);
      final opening = store.setActive(true);
      await Future<void>.delayed(Duration.zero);
      final hidden = store.setActive(false);
      service.initialization!.complete();
      await opening;
      await hidden;
      expect(store.controller, isNull);
      expect(service.made.single.closes, 1);
    },
  );
  test('permission denied gives actionable text and allows retry', () async {
    final auth = await buildProfileAuth(),
        service = _Service()
          ..failure = CameraException(
            'CameraAccessDenied',
            'private driver diagnostics',
          );
    final store = MealCameraStore(
      service: service,
      auth: auth,
      picker: TestMealPicker(),
    );
    addTearDown(store.dispose);
    await store.setActive(true);
    expect(store.error, contains('Ajustes'));
    expect(store.error, isNot(contains('private')));
    service.failure = null;
    await store.retry();
    expect(store.ready, isTrue);
  });
  test('missing camera leaves manual/gallery alternatives available', () async {
    final auth = await buildProfileAuth(), service = _Service()..available = [];
    final store = MealCameraStore(
      service: service,
      auth: auth,
      picker: TestMealPicker(),
    );
    addTearDown(store.dispose);
    await store.setActive(true);
    expect(store.ready, isFalse);
    expect(store.error, contains('galeria'));
  });

  test(
    'cancelling gallery restores the rear camera without selecting another photo',
    () async {
      final auth = await buildProfileAuth(), service = _Service();
      final picker = TestMealPicker()..selected = null;
      final store = MealCameraStore(
        service: service,
        auth: auth,
        picker: picker,
      );
      addTearDown(store.dispose);
      await store.setForeground(true);
      expect(await store.chooseGallery(), isNull);
      expect(service.made, hasLength(2));
      expect(service.made.first.closes, 1);
      expect(store.ready, isTrue);
      expect(store.usingRear, isTrue);
    },
  );
  test(
    'gallery success keeps its actual origin and leaves the sensor released',
    () async {
      final auth = await buildProfileAuth(),
          service = _Service(),
          picker = TestMealPicker();
      final store = MealCameraStore(
        service: service,
        auth: auth,
        picker: picker,
      );
      addTearDown(store.dispose);
      await store.setForeground(true);
      expect((await store.chooseGallery())!.source, MealPhotoSource.gallery);
      expect(store.controller, isNull);
      expect(service.made.single.closes, 1);
    },
  );
  test('gallery return after logout is discarded', () async {
    final auth = await buildProfileAuth(), service = _Service();
    final picker = TestMealPicker()..pending = Completer<MealPhoto?>();
    final store = MealCameraStore(service: service, auth: auth, picker: picker);
    addTearDown(store.dispose);
    await store.setForeground(true);
    final selection = store.chooseGallery();
    await Future<void>.delayed(Duration.zero);
    await auth.logout();
    picker.pending!.complete(picker.selected);
    expect(await selection, isNull);
    expect(store.controller, isNull);
  });
  test(
    'flash switches explicitly; unavailable hardware does not prevent capture',
    () async {
      final auth = await buildProfileAuth(), service = _Service();
      final store = MealCameraStore(
        service: service,
        auth: auth,
        picker: TestMealPicker(),
      );
      addTearDown(store.dispose);
      await store.setActive(true);
      expect(store.flashEnabled, isFalse);
      await store.toggleFlash();
      expect(store.flashEnabled, isTrue);
      expect(store.controller!.value.flashMode, FlashMode.always);
      service.made.single.flashFailure = CameraException(
        'unsupported',
        'no flash',
      );
      await store.toggleFlash();
      expect(store.flashAvailable, isFalse);
      expect(store.error, contains('normalmente'));
      expect(await store.capture(), isNotNull);
    },
  );
  test(
    'gallery permission error restores the camera and gives a specific message',
    () async {
      final auth = await buildProfileAuth(), service = _Service();
      final picker = TestMealPicker()
        ..error = const MealPhotoException(
          'Permita acesso às fotos nos Ajustes.',
        );
      final store = MealCameraStore(
        service: service,
        auth: auth,
        picker: picker,
      );
      addTearDown(store.dispose);
      await store.setForeground(true);
      expect(await store.chooseGallery(), isNull);
      expect(store.ready, isTrue);
      expect(store.error, contains('fotos nos Ajustes'));
    },
  );

  for (final brightness in Brightness.values) {
    for (final size in [
      const Size(320, 740),
      const Size(430, 932),
      const Size(844, 390),
    ]) {
      testWidgets(
        'camera $brightness $size supports scaled text, help and typed photo return',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final auth = await buildProfileAuth(),
              service = _Service(),
              picker = TestMealPicker();
          MealPhoto? result;
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthStore>.value(value: auth),
                Provider<MealCameraService>.value(value: service),
                Provider<MealPhotoPicker>.value(value: picker),
              ],
              child: MaterialApp(
                theme: brightness == Brightness.dark
                    ? AppTheme.dark()
                    : AppTheme.light(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(2),
                    padding: const EdgeInsets.only(top: 24, bottom: 24),
                  ),
                  child: child!,
                ),
                onGenerateRoute: (settings) => RouteGenerator.generateRoute(
                  settings,
                  authStatus: auth.status,
                ),
                home: Builder(
                  builder: (context) => Scaffold(
                    body: TextButton(
                      onPressed: () async {
                        result = await Navigator.pushNamed<MealPhoto>(
                          context,
                          AppRoutes.mealCamera,
                        );
                      },
                      child: const Text('Abrir câmera'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Abrir câmera'));
          await tester.pumpAndSettle();
          expect(find.byType(MealCameraPage), findsOneWidget);
          expect(
            find.byKey(const Key('meal.camera.viewfinder')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          final shutter = find.byKey(const Key('meal.camera.capture'));
          expect(
            tester.getSize(shutter).shortestSide,
            greaterThanOrEqualTo(88),
          );
          await tester.tap(find.byTooltip('Dicas para fotografar'));
          await tester.pumpAndSettle();
          expect(find.text('Uma boa foto ajuda'), findsOneWidget);
          await tester.dragUntilVisible(
            find.text('Entendi'),
            find.byType(SingleChildScrollView).last,
            const Offset(0, -120),
          );
          await tester.tap(find.text('Entendi'));
          await tester.pumpAndSettle();
          await tester.tap(shutter);
          await tester.pumpAndSettle();
          expect(result?.source, MealPhotoSource.camera);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
