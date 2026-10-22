import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/app/app_images.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/data/auth_service.dart';
import 'package:movemind/features/auth/pages/auth_flow_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import '../test/test_helpers.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android auth forms: themes, keyboard, scaling, confirmation and recovery',
    (tester) async {
      final client = ApiClient(
        baseUrl: 'http://auth.test',
        timeout: const Duration(seconds: 3),
        tokenProvider: () => null,
        onUnauthorized: () async {},
        httpClient: MockClient((r) async {
          final payload = r.url.path.endsWith('/reset')
              ? {'senhaRedefinida': true}
              : {
                  'desafioId': '021a4444-1111-2222-3333-444444444444',
                  'emailMascarado': 'q***@example.test',
                  'expiraEm': DateTime.now()
                      .toUtc()
                      .add(const Duration(minutes: 5))
                      .toIso8601String(),
                  'reenviarEm': DateTime.now().toUtc().toIso8601String(),
                };
          return http.Response(
            jsonEncode(envelope(payload)),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final auth = AuthStore(
        authService: AuthService(client),
        sessionStorage: MemorySessionStorage(),
      );
      await auth.initialize();
      final mode = ValueNotifier(ThemeMode.dark);
      final scale = ValueNotifier(1.0);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: ValueListenableBuilder(
            valueListenable: mode,
            builder: (_, selected, _) => MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: selected,
              builder: (_, child) => ValueListenableBuilder(
                valueListenable: scale,
                builder: (context, value, _) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(value)),
                  child: child!,
                ),
              ),
              home: const AuthFlowPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final assetContext = tester.element(find.byType(AuthFlowPage));
      for (final asset in [
        AppImages.logoHorizontalLight,
        AppImages.logoHorizontalDark,
        AppImages.googleIconLight,
        AppImages.googleIconDark,
      ]) {
        await precacheImage(AssetImage(asset), assetContext);
      }
      await binding.convertFlutterSurfaceToImage();
      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pumpAndSettle();
        await binding.takeScreenshot(name);
        expect(tester.takeException(), isNull);
      }

      for (final theme in [ThemeMode.dark, ThemeMode.light]) {
        mode.value = theme;
        await auth.cancelFlow();
        await capture('auth-login-${theme.name}');
        auth.showStep(AuthStep.register);
        await tester.pumpAndSettle();
        await capture('auth-register-${theme.name}');
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Pessoa QA');
        await tester.enterText(fields.at(1), 'qa@example.test');
        await tester.enterText(fields.at(2), 'SenhaTeste#123');
        await tester.enterText(fields.at(3), 'SenhaTeste#123');
        await tester.ensureVisible(fields.at(3));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.widgetWithText(FilledButton, 'Criar conta'),
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
        await tester.pumpAndSettle();
        expect(auth.step, AuthStep.confirmEmail);
        await capture('auth-confirm-${theme.name}');
        await auth.cancelFlow();
        auth.showStep(AuthStep.forgotPassword);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'qa@example.test');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.widgetWithText(FilledButton, 'Enviar código'),
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Enviar código'));
        await tester.pumpAndSettle();
        expect(auth.step, AuthStep.resetPassword);
        await capture('auth-reset-${theme.name}');
        scale.value = 2;
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('auth.confirm_password')),
        );
        await tester.pumpAndSettle();
        await capture('auth-reset-large-text-${theme.name}');
        scale.value = 1;
      }
      await tester.pumpWidget(const SizedBox());
      auth.dispose();
      mode.dispose();
      scale.dispose();
    },
  );
}
