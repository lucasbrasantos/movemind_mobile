import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/meal_models.dart';

typedef MealCameraCapture = Future<MealPhoto?> Function();

abstract class MealPhotoPicker {
  Future<MealPhoto?> pick(
    MealPhotoSource source, {
    MealCameraCapture? captureCamera,
  });

  /// Consumes Android's lost result without attaching it to a new session.
  Future<bool> clearInterruptedCapture();
}

class MealPhotoException implements Exception {
  const MealPhotoException(this.message);
  final String message;
}

class NativeMealPhotoPicker implements MealPhotoPicker {
  NativeMealPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<MealPhoto?> pick(
    MealPhotoSource source, {
    MealCameraCapture? captureCamera,
  }) async {
    if (source == MealPhotoSource.camera &&
        (kIsWeb ||
            (defaultTargetPlatform != TargetPlatform.android &&
                defaultTargetPlatform != TargetPlatform.iOS))) {
      throw const MealPhotoException(
        'A câmera está disponível no Android e iPhone. Escolha uma foto da galeria neste dispositivo.',
      );
    }
    try {
      final XFile? file;
      var selectedSource = source;
      if (source == MealPhotoSource.camera) {
        // image_picker's Android intent cannot guarantee rear selection. The
        // protected camera route selects the sensor by lens direction instead.
        if (captureCamera == null) {
          throw const MealPhotoException(
            'Não foi possível abrir a câmera. Volte ao registro e tente novamente.',
          );
        }
        final photo = await captureCamera();
        if (photo == null) return null;
        file = XFile(photo.path);
        selectedSource = photo.source;
      } else {
        file = await _picker.pickImage(
          source: ImageSource.gallery,
          preferredCameraDevice: CameraDevice.rear,
          maxWidth: 2048,
          maxHeight: 2048,
          imageQuality: 85,
          requestFullMetadata: false,
        );
      }
      if (file == null) return null;
      // Decode the content; suffix/MIME alone cannot prove this is a valid image.
      try {
        final codec = await ui.instantiateImageCodec(
          await file.readAsBytes(),
          targetWidth: 512,
          allowUpscaling: false,
        );
        try {
          final frame = await codec.getNextFrame();
          frame.image.dispose();
        } finally {
          codec.dispose();
        }
      } catch (_) {
        throw const MealPhotoException(
          'Não foi possível abrir esta imagem. Escolha outra foto do prato.',
        );
      }
      return MealPhoto(path: file.path, source: selectedSource);
    } on PlatformException catch (error) {
      throw MealPhotoException(switch (error.code) {
        'camera_access_denied' || 'camera_access_denied_without_prompt' =>
          'O acesso à câmera foi negado. Você pode permiti-lo nos Ajustes ou escolher uma foto da galeria.',
        'camera_access_restricted' =>
          'O acesso à câmera está restrito neste dispositivo. Escolha uma foto da galeria.',
        'photo_access_denied' || 'photo_access_denied_without_prompt' =>
          'O acesso às fotos foi negado. Você pode permiti-lo nos Ajustes ou fotografar a refeição.',
        'photo_access_restricted' =>
          'O acesso às fotos está restrito neste dispositivo. Tente fotografar a refeição.',
        'no_available_camera' || 'camera_unavailable' || 'cameraUnavailable' =>
          'Nenhuma câmera está disponível. Escolha uma foto da galeria.',
        'already_active' => 'A seleção de foto já está aberta.',
        _ => 'Não foi possível selecionar a foto. Tente novamente.',
      });
    }
  }

  @override
  Future<bool> clearInterruptedCapture() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    final lost = await _picker.retrieveLostData();
    // Do not reuse paths from a previous process/user, or delete source photos.
    return !lost.isEmpty;
  }
}
