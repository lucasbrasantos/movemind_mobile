import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:movemind/features/meals/data/meal_photo_picker.dart';
import 'package:movemind/features/meals/models/meal_models.dart';

class _Picker extends ImagePicker {
  XFile? result;
  PlatformException? error;
  ImageSource? source;
  double? width, height;
  int? quality;
  bool? metadata;
  CameraDevice? camera;
  LostDataResponse lost = LostDataResponse.empty();

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.source = source;
    width = maxWidth;
    height = maxHeight;
    quality = imageQuality;
    metadata = requestFullMetadata;
    camera = preferredCameraDevice;
    if (error != null) throw error!;
    return result;
  }

  @override
  Future<LostDataResponse> retrieveLostData() async => lost;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('requests a single resized photo without full metadata', () async {
    final picker = _Picker()
      ..result = XFile(File('assets/images/healthy-food-2.jpg').absolute.path);
    final photo = await NativeMealPhotoPicker(
      picker: picker,
    ).pick(MealPhotoSource.gallery);
    expect(photo!.path, picker.result!.path);
    expect(picker.source, ImageSource.gallery);
    expect(picker.width, 2048);
    expect(picker.height, 2048);
    expect(picker.quality, 85);
    expect(picker.metadata, isFalse);
    expect(picker.camera, CameraDevice.rear);
  });

  test(
    'camera uses the explicit sensor capture route instead of an Android camera intent',
    () async {
      final picker = _Picker();
      final photo = MealPhoto(
        path: File('assets/images/healthy-food-2.jpg').absolute.path,
        source: MealPhotoSource.camera,
      );
      final result = await NativeMealPhotoPicker(
        picker: picker,
      ).pick(MealPhotoSource.camera, captureCamera: () async => photo);
      expect(result!.path, photo.path);
      expect(picker.source, isNull);
    },
  );

  test('cancelling the camera does not launch another camera app', () async {
    final picker = _Picker();
    expect(
      await NativeMealPhotoPicker(
        picker: picker,
      ).pick(MealPhotoSource.camera, captureCamera: () async => null),
      isNull,
    );
    expect(picker.source, isNull);
  });

  test(
    'gallery chosen inside the camera preserves the gallery source',
    () async {
      final photo = MealPhoto(
        path: File('assets/images/healthy-food-2.jpg').absolute.path,
        source: MealPhotoSource.gallery,
      );
      final result = await NativeMealPhotoPicker(
        picker: _Picker(),
      ).pick(MealPhotoSource.camera, captureCamera: () async => photo);
      expect(result!.source, MealPhotoSource.gallery);
    },
  );

  test(
    'cancelling gallery returns null and does not invent a selected photo',
    () async {
      final picker = _Picker();
      expect(
        await NativeMealPhotoPicker(
          picker: picker,
        ).pick(MealPhotoSource.gallery),
        isNull,
      );
      expect(picker.source, ImageSource.gallery);
    },
  );

  test('rejects invalid bytes even when the name ends in jpg', () async {
    final picker = _Picker()
      ..result = XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        name: 'fake.jpg',
      );
    await expectLater(
      NativeMealPhotoPicker(picker: picker).pick(MealPhotoSource.gallery),
      throwsA(
        isA<MealPhotoException>().having(
          (error) => error.message,
          'message',
          contains('outra foto'),
        ),
      ),
    );
  });

  for (final (code, message) in [
    ('camera_access_denied', 'Ajustes'),
    ('camera_access_restricted', 'restrito'),
    ('photo_access_denied_without_prompt', 'Ajustes'),
    ('photo_access_restricted', 'restrito'),
    ('no_available_camera', 'galeria'),
    ('already_active', 'já está aberta'),
  ]) {
    test('translates $code into a safe actionable message', () async {
      final picker = _Picker()
        ..error = PlatformException(
          code: code,
          message: 'secret native diagnostics',
        );
      await expectLater(
        NativeMealPhotoPicker(picker: picker).pick(MealPhotoSource.gallery),
        throwsA(
          isA<MealPhotoException>().having(
            (error) => error.message,
            'message',
            allOf(contains(message), isNot(contains('secret'))),
          ),
        ),
      );
    });
  }

  test(
    'Android lost image is consumed without returning its path for reuse',
    () async {
      final picker = _Picker()
        ..lost = LostDataResponse(
          files: [XFile('old-user-photo.jpg')],
          type: RetrieveType.image,
        );
      expect(
        await NativeMealPhotoPicker(picker: picker).clearInterruptedCapture(),
        isTrue,
      );
    },
  );

  test('desktop camera limitation leaves gallery available', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await expectLater(
      NativeMealPhotoPicker(picker: _Picker()).pick(MealPhotoSource.camera),
      throwsA(
        isA<MealPhotoException>().having(
          (error) => error.message,
          'message',
          contains('galeria'),
        ),
      ),
    );
  });
}
