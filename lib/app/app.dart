import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../features/auth/pages/auth_flow_page.dart';
import '../features/auth/pages/session_expired_page.dart';
import '../features/auth/providers/auth_store.dart';
import '../features/meals/providers/meal_notice_settings.dart';
import '../features/meals/providers/meal_store.dart';
import '../features/meals/widgets/meal_ready_presentation.dart';
import 'shell/app_shell.dart';
import '../features/onboarding/pages/onboarding_page.dart';
import '../features/onboarding/providers/onboarding_gate.dart';
import '../features/push/providers/push_store.dart';
import '../features/push/providers/push_inbox_store.dart';
import '../features/push/widgets/push_presentation.dart';
import '../features/startup/pages/session_loading_page.dart';
import '../features/startup/pages/session_recovery_page.dart';
import 'app_provider.dart';
import 'routes/route_generator.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const _minimumStartupDuration = Duration(milliseconds: 400);
  final _startupNavigatorKey = GlobalKey<NavigatorState>();
  final _loginNavigatorKey = GlobalKey<NavigatorState>();
  var _authenticatedNavigatorKey = GlobalKey<NavigatorState>();
  var _mealNoticeNavigation = MealNoticeNavigation();
  var _messengerKey = GlobalKey<ScaffoldMessengerState>();
  String? _navigatorSessionToken;
  var _onboardingNavigatorKey = GlobalKey<NavigatorState>();
  final _expiredNavigatorKey = GlobalKey<NavigatorState>();
  Timer? _startupTimer;
  bool _minimumStartupElapsed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startupTimer = Timer(_minimumStartupDuration, () {
        if (mounted) setState(() => _minimumStartupElapsed = true);
      });
    });
  }

  @override
  void dispose() {
    _startupTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingGate?>();
    final pushStore = context.read<PushStore?>();
    final inbox = context.read<PushInboxStore?>();
    return Consumer2<AppProvider, AuthStore>(
      builder: (context, app, auth, _) {
        // Uma nova sessão recebe outra pilha, inclusive se a troca ocorrer
        // entre dois frames. Rotas e dialogs da conta anterior são descartados.
        if (_navigatorSessionToken != auth.token) {
          _navigatorSessionToken = auth.token;
          _authenticatedNavigatorKey = GlobalKey<NavigatorState>();
          _mealNoticeNavigation = MealNoticeNavigation();
          _onboardingNavigatorKey = GlobalKey<NavigatorState>();
          _messengerKey = GlobalKey<ScaffoldMessengerState>();
        }
        final gateReady =
            onboarding?.readyFor(auth.sessionInfo?.userId) ?? true;
        final visibleStatus =
            _minimumStartupElapsed &&
                (auth.status != AuthStatus.authenticated || gateReady)
            ? auth.status
            : AuthStatus.initializing;
        final showOnboarding =
            visibleStatus == AuthStatus.authenticated &&
            (onboarding?.shouldShow ?? false);
        final navigatorKey = switch (visibleStatus) {
          AuthStatus.initializing ||
          AuthStatus.initializationFailed => _startupNavigatorKey,
          AuthStatus.unauthenticated ||
          AuthStatus.authenticating => _loginNavigatorKey,
          AuthStatus.authenticated =>
            showOnboarding
                ? _onboardingNavigatorKey
                : _authenticatedNavigatorKey,
          AuthStatus.sessionExpired => _expiredNavigatorKey,
        };
        return MaterialApp(
          title: app.brandName,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: app.themeMode,
          navigatorKey: navigatorKey,
          scaffoldMessengerKey: _messengerKey,
          navigatorObservers: [
            if (navigatorKey == _authenticatedNavigatorKey)
              _mealNoticeNavigation,
          ],
          themeAnimationDuration:
              (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
              ? Duration.zero
              : AppMotion.standard,
          builder: (context, child) {
            final theme = Theme.of(context);
            final page = child ?? const SizedBox.shrink();
            final authenticated = navigatorKey == _authenticatedNavigatorKey;
            final meals = authenticated ? context.read<MealStore?>() : null;
            final mealNotices = authenticated
                ? context.read<MealNoticeSettings?>()
                : null;
            final content = meals != null && mealNotices != null
                ? MealReadyPresentation(
                    key: ObjectKey(navigatorKey),
                    meals: meals,
                    settings: mealNotices,
                    navigation: _mealNoticeNavigation,
                    inbox: inbox,
                    child: page,
                  )
                : page;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.systemOverlayStyle(theme.brightness),
              child: pushStore == null || inbox == null
                  ? content
                  : PushPresentation(
                      store: pushStore,
                      inbox: inbox,
                      navigatorKey:
                          visibleStatus == AuthStatus.authenticated &&
                              !showOnboarding
                          ? _authenticatedNavigatorKey
                          : null,
                      sessionToken: auth.token,
                      child: content,
                    ),
            );
          },
          home: switch (visibleStatus) {
            AuthStatus.initializing => const SessionLoadingPage(),
            AuthStatus.initializationFailed => const SessionRecoveryPage(),
            AuthStatus.unauthenticated ||
            AuthStatus.authenticating => const AuthFlowPage(),
            AuthStatus.authenticated =>
              showOnboarding ? const OnboardingPage() : const AppShell(),
            AuthStatus.sessionExpired => const SessionExpiredPage(),
          },
          onGenerateRoute: (settings) => RouteGenerator.generateRoute(
            settings,
            authStatus: visibleStatus,
            onboardingRequired: showOnboarding,
          ),
        );
      },
    );
  }
}
