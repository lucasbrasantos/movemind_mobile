import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/data/meal_analysis_service.dart';
import 'package:movemind/features/meals/data/meal_photo_picker.dart';
import 'package:movemind/features/meals/data/simulated_meal_analysis_service.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/providers/meal_flow_store.dart';

import 'profile_test_helpers.dart';

class TestMealPicker implements MealPhotoPicker {
  MealPhoto? selected = MealPhoto(
    path: File('assets/images/healthy-food-1.jpg').absolute.path,
    source: MealPhotoSource.gallery,
  );
  MealPhotoException? error;
  Completer<MealPhoto?>? pending;
  int calls = 0, recoveries = 0;
  bool interrupted = false;
  MealPhotoSource? lastSource;

  @override
  Future<MealPhoto?> pick(
    MealPhotoSource source, {
    MealCameraCapture? captureCamera,
  }) async {
    ++calls;
    lastSource = source;
    if (error != null) throw error!;
    return pending != null ? pending!.future : selected;
  }

  @override
  Future<bool> clearInterruptedCapture() async {
    ++recoveries;
    return interrupted;
  }
}

class TestMealService implements MealAnalysisService {
  TestMealService(this.delegate);
  final MealAnalysisService delegate;
  int starts = 0, reads = 0, cancellations = 0, retries = 0;
  MealPhoto? startedPhoto;
  Completer<MealAnalysisSnapshot>? pendingStart, pendingRead, pendingCancel;

  @override
  Future<MealAnalysisSnapshot> start(MealPhoto photo) async {
    ++starts;
    startedPhoto = photo;
    final snapshot = await delegate.start(photo);
    return pendingStart == null ? snapshot : pendingStart!.future;
  }

  @override
  Future<MealAnalysisSnapshot> get(int id) async {
    ++reads;
    return pendingRead == null ? delegate.get(id) : pendingRead!.future;
  }

  @override
  Future<MealAnalysisSnapshot> cancel(int id) async {
    ++cancellations;
    return pendingCancel == null ? delegate.cancel(id) : pendingCancel!.future;
  }

  @override
  Future<MealAnalysisSnapshot> reprocess(int id) async {
    ++retries;
    return delegate.reprocess(id);
  }
}

class MealTestRig {
  MealTestRig._(this.auth) {
    simulated = SimulatedMealAnalysisService(
      settings: settings,
      clock: () => now,
    );
    service = TestMealService(simulated);
    store = MealFlowStore(
      authStore: auth,
      photoPicker: picker,
      analysisService: service,
      simulationSettings: settings,
    );
  }
  final AuthStore auth;
  final settings = MealSimulationSettings();
  final picker = TestMealPicker();
  DateTime now = DateTime.utc(2026, 10, 20, 12);
  late final SimulatedMealAnalysisService simulated;
  late final TestMealService service;
  late final MealFlowStore store;

  static Future<MealTestRig> create({AuthStore? auth}) async {
    final rig = MealTestRig._(auth ?? await buildProfileAuth());
    addTearDown(rig.store.dispose);
    return rig;
  }

  Future<void> start() async {
    await store.selectPhoto(MealPhotoSource.gallery);
    await store.start();
  }

  void advance(int seconds) => now = now.add(Duration(seconds: seconds));
}
