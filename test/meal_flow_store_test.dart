import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/features/meals/data/meal_photo_picker.dart';
import 'package:movemind/features/meals/models/meal_models.dart';

import 'meals_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'simulation skips estimation by default and optional estimate does not create a meal',
    () async {
      final rig = await MealTestRig.create();
      await rig.start();
      final id = rig.store.analysis!.id;
      rig.advance(11);
      expect(
        (await rig.simulated.get(id)).stage,
        MealAnalysisStage.correlation,
      );
      rig.advance(2);
      expect(
        (await rig.simulated.get(id)).state,
        MealAnalysisState.awaitingConfirmation,
      );
      rig.settings.scenario = MealSimulationScenario.withEstimation;
      final next = await rig.simulated.start(rig.store.photo!);
      rig.advance(14);
      expect(
        (await rig.simulated.get(next.id)).stage,
        MealAnalysisStage.estimation,
      );
      rig.advance(3);
      expect(
        (await rig.simulated.get(next.id)).state,
        MealAnalysisState.awaitingConfirmation,
      );
    },
  );

  test(
    'cancelled selection and invalid image preserve the previous photo',
    () async {
      final rig = await MealTestRig.create();
      await rig.store.selectPhoto(MealPhotoSource.gallery);
      final photo = rig.store.photo;
      rig.picker.selected = null;
      expect(await rig.store.selectPhoto(MealPhotoSource.camera), isFalse);
      expect(rig.store.photo, same(photo));
      rig.picker.error = const MealPhotoException('Imagem inválida');
      expect(await rig.store.selectPhoto(MealPhotoSource.gallery), isFalse);
      expect(rig.store.photo, same(photo));
      expect(rig.store.error, 'Imagem inválida');
    },
  );

  test(
    'a pending picker cannot be opened twice or leak its result after logout',
    () async {
      final rig = await MealTestRig.create();
      rig.picker.pending = Completer<MealPhoto?>();
      final pending = rig.store.selectPhoto(MealPhotoSource.camera);
      expect(await rig.store.selectPhoto(MealPhotoSource.gallery), isFalse);
      expect(rig.picker.calls, 1);
      await rig.auth.logout();
      rig.picker.pending!.complete(rig.picker.selected);
      expect(await pending, isFalse);
      expect(rig.store.photo, isNull);
      expect(rig.store.busy, isFalse);
    },
  );

  test(
    'start is single flight and an old session cannot restore an analysis',
    () async {
      final rig = await MealTestRig.create();
      await rig.store.selectPhoto(MealPhotoSource.gallery);
      rig.service.pendingStart = Completer<MealAnalysisSnapshot>();
      final pending = rig.store.start();
      expect(await rig.store.start(), isFalse);
      await rig.auth.logout();
      await rig.auth.login(email: 'second@example.test', password: 'password');
      rig.service.pendingStart!.complete(
        const MealAnalysisSnapshot(id: 1, state: MealAnalysisState.pending),
      );
      expect(await pending, isFalse);
      expect(rig.store.analysis, isNull);
      expect(rig.store.photo, isNull);
      expect(rig.service.starts, 1);
    },
  );

  testWidgets(
    'polling is single flight, stops offscreen/background and resumes with GET',
    (tester) async {
      final rig = await MealTestRig.create();
      await rig.start();
      rig.service.pendingRead = Completer<MealAnalysisSnapshot>();
      rig.store.setAnalysisVisible(true);
      await tester.pump(const Duration(seconds: 8));
      await rig.store.refreshAnalysis();
      expect(rig.service.reads, 1);
      rig.service.pendingRead!.complete(
        const MealAnalysisSnapshot(id: 1, state: MealAnalysisState.pending),
      );
      await tester.pump();
      rig.service.pendingRead = null;
      rig.store.setAnalysisVisible(false);
      await tester.pump(const Duration(seconds: 10));
      expect(rig.service.reads, 1);
      rig.store.setAnalysisVisible(true);
      await tester.pump();
      expect(rig.service.reads, 2);
      rig.store.setAppResumed(false);
      await tester.pump(const Duration(seconds: 10));
      expect(rig.service.reads, 2);
      rig.advance(20);
      rig.store.setAppResumed(true);
      await tester.pump();
      expect(rig.store.analysis!.state, MealAnalysisState.awaitingConfirmation);
      expect(rig.service.starts, 1);
      final reads = rig.service.reads;
      await tester.pump(const Duration(seconds: 10));
      expect(rig.service.reads, reads);
    },
  );

  testWidgets(
    'cancellation waits for acknowledgement and rejects a late completed result',
    (tester) async {
      final rig = await MealTestRig.create();
      await rig.start();
      rig.service.pendingRead = Completer<MealAnalysisSnapshot>();
      rig.service.pendingCancel = Completer<MealAnalysisSnapshot>();
      rig.store.setAnalysisVisible(true);
      final cancelling = rig.store.cancel();
      expect(rig.store.analysis!.isProcessing, isTrue);
      rig.service.pendingCancel!.complete(
        const MealAnalysisSnapshot(id: 1, state: MealAnalysisState.cancelled),
      );
      expect(await cancelling, isTrue);
      rig.service.pendingRead!.complete(
        const MealAnalysisSnapshot(
          id: 1,
          state: MealAnalysisState.awaitingConfirmation,
        ),
      );
      await tester.pump();
      expect(rig.store.analysis!.state, MealAnalysisState.cancelled);
    },
  );

  testWidgets(
    'failure requires explicit retry and reuses the photo and analysis ID',
    (tester) async {
      final rig = await MealTestRig.create();
      rig.store.selectScenario(MealSimulationScenario.recoverableFailure);
      await rig.start();
      final photo = rig.store.photo;
      rig.advance(9);
      rig.store.setAnalysisVisible(true);
      await tester.pump();
      expect(rig.store.analysis!.canReprocess, isTrue);
      await tester.pump(const Duration(seconds: 20));
      expect(rig.service.retries, 0);
      expect(await rig.store.reprocess(), isTrue);
      expect(rig.store.analysis!.id, 1);
      expect(rig.store.photo, same(photo));
      expect(rig.picker.calls, 1);
      rig.advance(15);
      await rig.store.refreshAnalysis();
      expect(rig.store.analysis!.state, MealAnalysisState.awaitingConfirmation);
      expect(rig.service.starts, 1);
      rig.store.setAnalysisVisible(false);
    },
  );

  test(
    'replacement requires consent and keeps old run on cancelled/failed selection',
    () async {
      final rig = await MealTestRig.create();
      await rig.start();
      final previous = rig.store.analysis;
      expect(await rig.store.selectPhoto(MealPhotoSource.gallery), isFalse);
      expect(rig.picker.calls, 1);
      final photo = rig.picker.selected;
      rig.picker.selected = null;
      await rig.store.selectPhoto(
        MealPhotoSource.gallery,
        replaceAnalysis: true,
      );
      expect(rig.store.analysis, same(previous));
      expect(rig.service.cancellations, 0);
      rig.picker.error = const MealPhotoException('Sem permissão');
      await rig.store.selectPhoto(
        MealPhotoSource.camera,
        replaceAnalysis: true,
      );
      expect(rig.store.analysis, same(previous));
      rig.picker.error = null;
      rig.picker.selected = photo;
      expect(
        await rig.store.selectPhoto(
          MealPhotoSource.gallery,
          replaceAnalysis: true,
        ),
        isTrue,
      );
      expect(rig.service.cancellations, 1);
      expect(rig.store.analysis, isNull);
      expect(rig.store.photo, same(photo));
    },
  );

  test(
    'discard cancels the run and restart does not recover a persisted draft',
    () async {
      final rig = await MealTestRig.create();
      await rig.start();
      expect(await rig.store.discard(), isTrue);
      expect(rig.service.cancellations, 1);
      expect(rig.store.hasDraft, isFalse);
      final newRig = await MealTestRig.create(auth: rig.auth);
      expect(newRig.store.hasDraft, isFalse);
      expect(newRig.store.analysis, isNull);
    },
  );

  test(
    'interrupted native selection is consumed once without attaching a photo',
    () async {
      final rig = await MealTestRig.create();
      rig.picker.interrupted = true;
      await rig.store.checkInterruptedCapture();
      await rig.store.checkInterruptedCapture();
      expect(rig.picker.recoveries, 1);
      expect(rig.store.error, contains('interrompida'));
      expect(rig.store.photo, isNull);
      expect(rig.service.starts, 0);
    },
  );

  testWidgets(
    'slow and expired runs are distinct; expired analysis cannot retry',
    (tester) async {
      final rig = await MealTestRig.create();
      rig.store.selectScenario(MealSimulationScenario.slow);
      await rig.start();
      rig.advance(20);
      rig.store.setAnalysisVisible(true);
      await tester.pump();
      expect(rig.store.analysis!.state, MealAnalysisState.pending);
      rig.store.setAnalysisVisible(false);
      await rig.store.discard();
      rig.store.selectScenario(MealSimulationScenario.expiration);
      await rig.start();
      rig.advance(7);
      rig.store.setAnalysisVisible(true);
      await tester.pump();
      expect(rig.store.analysis!.state, MealAnalysisState.expired);
      expect(await rig.store.reprocess(), isFalse);
      rig.store.setAnalysisVisible(false);
    },
  );
}
