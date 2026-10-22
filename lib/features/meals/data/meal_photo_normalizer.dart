import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'meal_photo_picker.dart';
import '../models/meal_models.dart';

abstract class MealPhotoNormalizer {
  Future<MealPhoto> normalize(MealPhoto photo);
  Future<void> release(MealPhoto photo);
}

class NativeMealPhotoNormalizer implements MealPhotoNormalizer {
  static const maxBytes = 5 * 1024 * 1024;
  @override
  Future<MealPhoto> normalize(MealPhoto photo) async {
    File? output;
    try {
      final input = await File(photo.path).readAsBytes();
      final descriptor = await ui.ImmutableBuffer.fromUint8List(input);
      late int width, height;
      try {
        final image = await ui.ImageDescriptor.encoded(descriptor);
        width = image.width;
        height = image.height;
        image.dispose();
      } finally {
        descriptor.dispose();
      }
      final scale = math.min(1.0, 2048 / math.max(width, height));
      final targetWidth = math.max(1, (width * scale).floor());
      final targetHeight = math.max(1, (height * scale).floor());
      final directory = await getTemporaryDirectory();
      output = File('${directory.path}/movemind-meal-${const Uuid().v4()}.jpg');
      for (final quality in [85, 70, 55, 40]) {
        final bytes = await FlutterImageCompress.compressWithFile(
          photo.path,
          minWidth: targetWidth,
          minHeight: targetHeight,
          quality: quality,
          autoCorrectionAngle: true,
          keepExif: false,
          format: CompressFormat.jpeg,
        );
        if (bytes == null ||
            bytes.length < 3 ||
            bytes[0] != 0xff ||
            bytes[1] != 0xd8 ||
            bytes[2] != 0xff) {
          continue;
        }
        if (bytes.length > maxBytes) continue;
        final codec = await ui.instantiateImageCodec(bytes);
        try {
          final frame = await codec.getNextFrame();
          final valid = math.max(frame.image.width, frame.image.height) <= 2048;
          frame.image.dispose();
          if (!valid) continue;
        } finally {
          codec.dispose();
        }
        await output.writeAsBytes(bytes, flush: true);
        return MealPhoto(path: output.path, source: photo.source);
      }
      throw const MealPhotoException(
        'Não foi possível reduzir a foto para até 5 MiB. Escolha outra imagem.',
      );
    } catch (error) {
      if (output != null && await output.exists()) await output.delete();
      if (error is MealPhotoException) rethrow;
      throw const MealPhotoException(
        'Não foi possível preparar esta foto. Tente outra imagem JPEG, PNG ou HEIC compatível com seu dispositivo.',
      );
    }
  }

  @override
  Future<void> release(MealPhoto photo) async {
    // Only delete files created by this normalizer, never gallery/camera originals.
    final directory = await getTemporaryDirectory();
    if (!photo.path.startsWith('${directory.path}/movemind-meal-')) return;
    final file = File(photo.path);
    if (await file.exists()) await file.delete();
  }
}
