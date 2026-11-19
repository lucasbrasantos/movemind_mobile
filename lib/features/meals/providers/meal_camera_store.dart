import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import '../../auth/providers/auth_store.dart';
import '../data/meal_camera_service.dart';
import '../data/meal_photo_picker.dart';
import '../models/meal_models.dart';

class MealCameraStore extends ChangeNotifier {
  MealCameraStore({
    required MealCameraService service,
    required AuthStore auth,
    required MealPhotoPicker picker,
  }) : _service = service,
       _picker = picker,
       _auth = auth,
       _token = auth.token {
    _auth.addListener(_sessionChanged);
  }
  final MealCameraService _service;
  final MealPhotoPicker _picker;
  final AuthStore _auth;
  final String? _token;
  CameraController? controller;
  String? error;
  bool initializing = false, capturing = false;
  bool pickingGallery = false, changingFlash = false, flashEnabled = false;
  bool flashAvailable = true, _foreground = true;
  bool _active = false, _disposed = false;
  int _generation = 0;
  Future<void> _tail = Future.value();

  bool get ready => controller?.value.isInitialized == true && _active;
  bool get usingRear =>
      controller?.description.lensDirection == CameraLensDirection.back;
  bool _current(int g) =>
      !_disposed &&
      _active &&
      g == _generation &&
      _auth.isAuthenticated &&
      _auth.token == _token;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _sessionChanged() {
    if (!_auth.isAuthenticated || _auth.token != _token) {
      unawaited(setActive(false));
    }
  }

  Future<void> _serial(Future<void> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<void> _release(CameraController? camera) async {
    // Hardware can disappear or the native session can already be closed.
    // Cleanup failure must not leave an unhandled future on route disposal.
    try {
      await camera?.dispose();
    } catch (_) {}
  }

  Future<void> setActive(bool active) {
    if (_disposed ||
        active && (!_auth.isAuthenticated || _token != _auth.token)) {
      return Future.value();
    }
    if (_active == active && (initializing || ready || !active)) return _tail;
    _active = active;
    final g = ++_generation;
    initializing = active;
    error = null;
    _notify();
    return _serial(() async {
      final previous = controller;
      controller = null;
      await _release(previous);
      if (!_current(g)) return;
      CameraController? candidate;
      try {
        final camera = preferredMealCamera(await _service.cameras());
        if (!_current(g)) return;
        if (camera == null) {
          error =
              'A câmera traseira está indisponível. Escolha uma foto da galeria.';
          return;
        }
        candidate = _service.create(camera);
        await candidate.initialize();
        if (!_current(g)) {
          await _release(candidate);
          return;
        }
        flashEnabled = false;
        flashAvailable = true;
        try {
          await candidate.setFlashMode(FlashMode.off);
        } catch (_) {
          flashAvailable = false;
        }
        if (!_current(g)) {
          await _release(candidate);
          return;
        }
        controller = candidate;
      } catch (e) {
        await _release(candidate);
        if (_current(g)) error = _message(e);
      } finally {
        if (_current(g)) {
          initializing = false;
          _notify();
        }
      }
    });
  }

  Future<void> retry() async {
    await setActive(false);
    await setActive(true);
  }

  Future<void> setForeground(bool active) {
    _foreground = active;
    return setActive(active && !pickingGallery);
  }

  Future<MealPhoto?> chooseGallery() async {
    if (pickingGallery || capturing || changingFlash || !_sessionCurrent) {
      return null;
    }
    pickingGallery = true;
    await setActive(false);
    MealPhoto? photo;
    String? failure;
    try {
      photo = await _picker.pick(MealPhotoSource.gallery);
      return _sessionCurrent ? photo : null;
    } on MealPhotoException catch (e) {
      failure = e.message;
      return null;
    } catch (_) {
      failure = 'Não foi possível abrir a galeria. Tente novamente.';
      return null;
    } finally {
      pickingGallery = false;
      if (_sessionCurrent) {
        if (photo == null) await setForeground(_foreground);
        if (failure != null) error = failure;
        _notify();
      }
    }
  }

  bool get _sessionCurrent =>
      !_disposed && _auth.isAuthenticated && _auth.token == _token;

  Future<void> toggleFlash() async {
    if (!ready ||
        capturing ||
        pickingGallery ||
        changingFlash ||
        !flashAvailable) {
      return;
    }
    final g = _generation;
    final next = !flashEnabled;
    changingFlash = true;
    _notify();
    try {
      await controller!.setFlashMode(next ? FlashMode.always : FlashMode.off);
      if (_current(g)) {
        flashEnabled = next;
        error = null;
      }
    } catch (_) {
      if (_current(g)) {
        flashAvailable = false;
        error =
            'O flash não está disponível nesta câmera. Você pode fotografar normalmente.';
      }
    } finally {
      changingFlash = false;
      _notify();
    }
  }

  Future<MealPhoto?> capture() async {
    if (!ready ||
        capturing ||
        pickingGallery ||
        changingFlash ||
        !_current(_generation)) {
      return null;
    }
    final g = _generation, camera = controller!;
    capturing = true;
    error = null;
    _notify();
    try {
      final image = await camera.takePicture();
      if (!_current(g)) return null;
      return MealPhoto(path: image.path, source: MealPhotoSource.camera);
    } catch (e) {
      if (_current(g)) error = _message(e);
      return null;
    } finally {
      if (!_disposed) {
        capturing = false;
        _notify();
      }
    }
  }

  String _message(Object error) => error is CameraException
      ? switch (error.code) {
          'CameraAccessDenied' || 'CameraAccessDeniedWithoutPrompt' =>
            'O acesso à câmera foi negado. Permita-o nos Ajustes ou volte e escolha uma foto da galeria.',
          'CameraAccessRestricted' =>
            'O acesso à câmera está restrito neste dispositivo. Use a galeria.',
          _ =>
            'Não foi possível abrir ou usar a câmera. Tente novamente ou use a galeria.',
        }
      : 'Não foi possível usar a câmera. Tente novamente ou use a galeria.';

  @override
  void dispose() {
    _disposed = true;
    _active = false;
    ++_generation;
    _auth.removeListener(_sessionChanged);
    unawaited(
      _serial(() async {
        final camera = controller;
        controller = null;
        await _release(camera);
      }),
    );
    super.dispose();
  }
}
