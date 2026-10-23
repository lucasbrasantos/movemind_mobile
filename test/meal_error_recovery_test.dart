import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'meal_real_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const unproven = [
    ApiException(
      type: ApiErrorType.notFound,
      statusCode: 404,
      origin: ApiErrorOrigin.unexpectedResponse,
      message: 'HTML',
    ),
    ApiException(
      type: ApiErrorType.notFound,
      statusCode: 404,
      origin: ApiErrorOrigin.api,
      message: 'Não encontrado',
    ),
    ApiException(
      type: ApiErrorType.notFound,
      statusCode: 404,
      origin: ApiErrorOrigin.api,
      code: 'endpoint_not_found',
      message: 'Rota não encontrada',
    ),
    ApiException(
      type: ApiErrorType.notFound,
      statusCode: 404,
      origin: ApiErrorOrigin.api,
      code: 'meal_not_found',
      message: 'Outra consulta',
    ),
  ];
  for (final (index, failure) in unproven.indexed) {
    test(
      'unproven 404 case $index preserves confirmation and never resends it',
      () async {
        final rig = await RealMealRig.create();
        await rig.manual();
        rig.service.saveError = mealTimeout;
        await rig.store.confirm();
        final requestId = rig.store.draft!.frozen!['idRequisicao'];
        rig.service.lookupError = failure;
        rig.service.saveError = null;
        await rig.store.retryOperation();
        expect(rig.service.saves, 1);
        expect(rig.store.locked, isTrue);
        expect(rig.store.draft!.frozen!['idRequisicao'], requestId);
        expect(rig.store.error, isNotNull);
      },
    );
  }

  test(
    'a request lookup only authorizes explicit resend with the matching absence code',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      rig.service.saveError = mealTimeout;
      await rig.store.confirm();
      rig.service.lookupError = mealRequestMissing;
      await rig.store.recover();
      expect(rig.service.saves, 1);
      expect(rig.store.locked, isTrue);
      rig.service.saveError = null;
      await rig.store.retryOperation();
      expect(rig.service.saves, 2);
    },
  );

  test(
    'an upload remains pending on generic 404 and only recognizes its own query code',
    () async {
      final rig = await RealMealRig.create();
      rig.service.uploadError = mealTimeout;
      await rig.photo();
      final requestId = rig.store.draft!.uploadId;
      rig.service.lookupError = unproven[1];
      rig.service.uploadError = null;
      await rig.store.retryOperation();
      expect(rig.service.uploads, 1);
      expect(rig.store.draft!.uploadId, requestId);
      rig.service.lookupError = const ApiException(
        type: ApiErrorType.notFound,
        origin: ApiErrorOrigin.api,
        statusCode: 404,
        code: 'meal_analysis_request_not_found',
        message: 'Envio não localizado',
      );
      await rig.store.retryOperation();
      expect(rig.service.uploads, 2);
    },
  );
}
