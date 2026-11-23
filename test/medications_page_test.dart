import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/medications/data/medication_store.dart';
import 'package:movemind/features/medications/pages/medications_page.dart';
import 'package:provider/provider.dart';

import 'test_helpers.dart';

void main() {
  testWidgets(
    'confirma horário com lembretes ativos e permite finalizar o cadastro',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = buildAuthStore(
        storage: MemorySessionStorage(),
        handler: (_) async => jsonResponse(envelope(authPayload())),
      );
      await auth.initialize();
      await auth.login(email: 'teste@movemind.local', password: 'fake');
      Map<String, dynamic>? draft;
      final store = MedicationStore(
        ApiClient(
          baseUrl: 'https://example.test',
          timeout: const Duration(seconds: 1),
          tokenProvider: () => auth.token,
          onUnauthorized: () async {},
          httpClient: MockClient((request) async {
            expect(request.url.path, '/api/v1/me/medicamentos');
            if (request.method == 'POST') {
              draft = jsonDecode(request.body) as Map<String, dynamic>;
              return http.Response('', 204);
            }
            return jsonResponse(
              envelope({
                'pausados': false,
                'itens': [
                  if (draft != null) {'id': 1, ...draft!},
                ],
              }),
            );
          }),
        ),
        auth,
      );
      addTearDown(auth.dispose);
      addTearDown(store.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: store,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const MedicationsPage(),
            routes: {
              AppRoutes.medicationEditor: (_) => const MedicationEditorPage(),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adicionar medicamento'));
      await tester.pumpAndSettle();
      final formScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Ativar lembretes'),
        150,
        scrollable: formScroll,
      );
      await tester.tap(find.text('Ativar lembretes'));
      await tester.pumpAndSettle();
      final addTime = find.text('Adicionar horário');
      await tester.ensureVisible(addTime);
      await tester.tap(addTime);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('09:00'),
        -120,
        scrollable: formScroll,
      );
      expect(find.text('09:00'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Nome'),
        -200,
        scrollable: formScroll,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome'),
        'Medicamento de teste',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Descrição (opcional)'),
        'Descrição de teste',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Dose padrão'),
        'Dose cadastrada',
      );
      final slotDose = find.widgetWithText(TextFormField, 'Dose neste horário');
      await tester.scrollUntilVisible(slotDose, 100, scrollable: formScroll);
      expect(
        tester.widget<TextFormField>(slotDose).controller!.text,
        'Dose cadastrada',
      );
      await tester.enterText(slotDose, 'Dose específica');
      final defaultDose = find.widgetWithText(TextFormField, 'Dose padrão');
      await tester.scrollUntilVisible(
        defaultDose,
        -100,
        scrollable: formScroll,
      );
      await tester.enterText(defaultDose, 'Dose padrão atualizada');
      await tester.scrollUntilVisible(slotDose, 100, scrollable: formScroll);
      expect(
        tester.widget<TextFormField>(slotDose).controller!.text,
        'Dose específica',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(draft, {
        'nome': 'Medicamento de teste',
        'dose': 'Dose padrão atualizada',
        'descricao': 'Descrição de teste',
        'horarios': [
          {'hora': '09:00', 'dose': 'Dose específica'},
        ],
        'diasSemana': [1, 2, 3, 4, 5, 6, 7],
        'lembretesAtivos': true,
      });
      expect(find.text('Medicamento de teste'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
}
