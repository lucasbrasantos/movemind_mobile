import 'dart:io';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/data/meal_camera_service.dart';
import 'package:movemind/features/meals/data/meal_photo_picker.dart';
import 'package:movemind/features/meals/data/meal_photo_normalizer.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/pages/meal_camera_page.dart';
import 'package:movemind/features/meals/providers/meal_camera_store.dart';
import '../test/profile_test_helpers.dart';

// Run only on a device/emulator. Camera permission must be granted by the
// operator/runner; this test never changes sensor/AVD configuration or uses API.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'opens rear native sensor, survives pause, captures a decodable photo',
    (tester) async {
      final auth = await buildProfileAuth();
      MealPhoto? result;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthStore>.value(value: auth),
            Provider<MealCameraService>(
              create: (_) => NativeMealCameraService(),
            ),
            Provider<MealPhotoPicker>(create: (_) => NativeMealPhotoPicker()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            onGenerateRoute: (settings) =>
                RouteGenerator.generateRoute(settings, authStatus: auth.status),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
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
        ),
      );
      await tester.tap(find.text('Abrir câmera'));
      for (
        var i = 0;
        i < 20 && find.byType(MealCameraPage).evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final store = tester
          .element(find.byType(MealCameraPage))
          .read<MealCameraStore>();
      Future<void> ready() async {
        for (var i = 0; i < 100 && !store.ready && store.error == null; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(store.error, isNull);
        expect(store.ready, isTrue);
        expect(
          store.controller!.description.lensDirection,
          CameraLensDirection.back,
        );
        expect(store.controller!.enableAudio, isFalse);
      }

      await ready();
      await tester.pump(const Duration(seconds: 2));
      if (Platform.isAndroid) {
        await binding.convertFlutterSurfaceToImage();
        await tester.pump();
        await binding.takeScreenshot('meal-camera-rear');
      }
      await store.setActive(false);
      expect(store.controller, isNull);
      await store.setActive(true);
      await ready();
      await tester.pump();
      await tester.tap(find.byKey(const Key('meal.camera.capture')));
      for (var i = 0; i < 100 && result == null; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(result, isNotNull);
      expect(result!.source, MealPhotoSource.camera);
      final normalizer = NativeMealPhotoNormalizer();
      final normalized = await normalizer.normalize(result!);
      final bytes = await File(normalized.path).readAsBytes();
      expect(bytes.take(3), [255, 216, 255]);
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(0));
      expect(frame.image.height, greaterThan(0));
      frame.image.dispose();
      codec.dispose();
      await normalizer.release(normalized);
      await File(result!.path).delete();
      await tester.pumpWidget(const SizedBox());
    },
  );
}
