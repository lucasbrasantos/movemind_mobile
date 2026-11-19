import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:movemind/features/meals/data/meal_photo_normalizer.dart';
import 'package:movemind/features/meals/data/meal_photo_picker.dart';
import 'package:movemind/features/meals/models/meal_models.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final normalizer = NativeMealPhotoNormalizer();
  Future<({int width, int height})> dimensions(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      final size = (width: frame.image.width, height: frame.image.height);
      frame.image.dispose();
      return size;
    } finally {
      codec.dispose();
    }
  }

  Future<File> input(String name, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/native-meal-test-$name');
    await file.writeAsBytes(bytes, flush: true);
    addTearDown(() async {
      if (await file.exists()) await file.delete();
    });
    return file;
  }

  testWidgets(
    'native compressor normalizes a real large photo within JPEG limits',
    (_) async {
      final bytes = await rootBundle.load('assets/images/healthy-food-1.jpg');
      final file = await input('large.jpg', bytes.buffer.asUint8List());
      final result = await normalizer.normalize(
        MealPhoto(path: file.path, source: MealPhotoSource.gallery),
      );
      final output = await File(result.path).readAsBytes();
      final size = await dimensions(output);
      expect(output.take(3), [255, 216, 255]);
      expect(output.length, lessThanOrEqualTo(5 * 1024 * 1024));
      expect(size.width, lessThanOrEqualTo(2048));
      expect(size.height, lessThanOrEqualTo(2048));
      expect(latin1.decode(output), isNot(contains('Exif\u0000\u0000')));
      await normalizer.release(result);
      expect(await File(result.path).exists(), isFalse);
      expect(await file.exists(), isTrue);
    },
  );
  testWidgets(
    'native PNG conversion does not upscale and corrects JPEG EXIF rotation',
    (_) async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawColor(const ui.Color(0xffe78243), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(120, 80);
      picture.dispose();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = await input('small.png', png!.buffer.asUint8List());
      final jpeg = await normalizer.normalize(
        MealPhoto(path: file.path, source: MealPhotoSource.gallery),
      );
      final jpegBytes = await File(jpeg.path).readAsBytes();
      final size = await dimensions(jpegBytes);
      expect(size, (width: 120, height: 80));
      // Minimal TIFF IFD0 orientation=6 (90° clockwise), inserted as JPEG APP1.
      final exif = <int>[
        0x45,
        0x78,
        0x69,
        0x66,
        0,
        0,
        0x49,
        0x49,
        0x2a,
        0,
        8,
        0,
        0,
        0,
        1,
        0,
        0x12,
        1,
        3,
        0,
        1,
        0,
        0,
        0,
        6,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
      ];
      final length = exif.length + 2;
      final rotatedInput = await input('rotated.jpg', [
        255,
        216,
        255,
        225,
        length >> 8,
        length & 255,
        ...exif,
        ...jpegBytes.skip(2),
      ]);
      final rotated = await normalizer.normalize(
        MealPhoto(path: rotatedInput.path, source: MealPhotoSource.camera),
      );
      final actual = await dimensions(await File(rotated.path).readAsBytes());
      expect(actual, (width: 80, height: 120));
      await normalizer.release(jpeg);
      await normalizer.release(rotated);
    },
  );
  testWidgets('invalid image is controlled and never passed to upload', (
    _,
  ) async {
    final file = await input('invalid.jpg', utf8.encode('not an image'));
    await expectLater(
      normalizer.normalize(
        MealPhoto(path: file.path, source: MealPhotoSource.gallery),
      ),
      throwsA(isA<MealPhotoException>()),
    );
  });
}
