import 'package:camera/camera.dart';

/// Select by lens direction: Android camera IDs and enumeration order are not
/// portable (the emulator, for example, exposes front "1" and rear "10").
CameraDescription? preferredMealCamera(List<CameraDescription> cameras) {
  for (final camera in cameras) {
    if (camera.lensDirection == CameraLensDirection.back) return camera;
  }
  return null;
}

abstract class MealCameraService {
  Future<List<CameraDescription>> cameras();
  CameraController create(CameraDescription camera);
}

class NativeMealCameraService implements MealCameraService {
  @override
  Future<List<CameraDescription>> cameras() => availableCameras();

  @override
  CameraController create(CameraDescription camera) =>
      CameraController(camera, ResolutionPreset.high, enableAudio: false);
}
