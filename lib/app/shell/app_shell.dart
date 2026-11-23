import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/auth/providers/auth_store.dart';
import 'register_radial_menu.dart';

import '../../features/home/pages/home_page.dart';
import '../../features/home/widgets/home_navigation.dart';
import '../../features/insights/pages/insights_page.dart';
import '../../features/profile/pages/profile_page.dart';
import '../../features/records/models/record_editor_outcome.dart';
import '../../features/records/models/quick_record_action.dart';
import '../../features/records/pages/records_hub_page.dart';
import '../../features/records/widgets/quick_record_sheet.dart';
import '../../features/records/widgets/record_feedback.dart';
import '../routes/app_routes.dart';
import '../theme/app_tokens.dart';
import 'app_navigation.dart';

/// Estrutura única dos destinos principais da sessão autenticada.
class AppShell extends StatefulWidget {
  const AppShell({this.startOnProfile = false, super.key});

  final bool startOnProfile;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _homeKey = GlobalKey<HomePageState>();
  final _registerAnchor = GlobalKey();
  bool _recordOpen = false;
  late int _selected;
  late bool _profileVisited;
  bool _recordsVisited = false, _insightsVisited = false, _registerOpen = false;
  int _evolutionRequests = 0;

  @override
  void initState() {
    super.initState();
    _selected = widget.startOnProfile ? 2 : 0;
    _profileVisited = widget.startOnProfile;
  }

  void _home() {
    if (_selected == 0) {
      _homeKey.currentState?.scrollToTop();
      return;
    }
    setState(() => _selected = 0);
  }

  void _profile() {
    if (_selected == 2) return;
    setState(() {
      _selected = 2;
      _profileVisited = true;
    });
  }

  void _records() {
    if (_selected == 1) return;
    setState(() {
      _selected = 1;
      _recordsVisited = true;
    });
  }

  void _insights() {
    if (_selected == 3) return;
    setState(() {
      _selected = 3;
      _insightsVisited = true;
    });
  }

  void _insightsEvolution() {
    _evolutionRequests++;
    _insights();
  }

  bool _sameSession(String? token) =>
      mounted && context.read<AuthStore>().token == token;

  Future<void> _register() async {
    if (_registerOpen || _recordOpen) return;
    final box = _registerAnchor.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final navigator = Navigator.of(context, rootNavigator: true);
    final overlay = navigator.overlay?.context.findRenderObject();
    if (overlay is! RenderBox) return;
    final anchor =
        overlay.globalToLocal(box.localToGlobal(Offset.zero)) & box.size;
    final token = context.read<AuthStore>().token;
    final scheme = Theme.of(context).colorScheme;
    _registerOpen = true;
    QuickRecordAction? action;
    try {
      final route = RawDialogRoute<RadialRecordAction>(
        pageBuilder: (_, _, _) => RegisterRadialMenu(anchor: anchor),
        barrierDismissible: true,
        barrierLabel: 'Fechar menu de registro',
        barrierColor: scheme.scrim.withValues(alpha: .45),
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.standard,
        transitionBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      );
      final choice = await Navigator.of(
        context,
        rootNavigator: true,
      ).push(route);
      await route.completed;
      if (!mounted || !_sameSession(token)) return;
      if (choice == RadialRecordAction.more) {
        action = await showModalBottomSheet<QuickRecordAction>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          backgroundColor: scheme.surfaceContainer,
          barrierColor: scheme.scrim.withValues(alpha: .55),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadii.hero),
            ),
          ),
          sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
              ? AnimationStyle.noAnimation
              : null,
          builder: (_) => const QuickRecordSheet(),
        );
      } else {
        action = choice?.record;
      }
    } finally {
      _registerOpen = false;
    }
    if (_sameSession(token) && action != null) await _openRecord(action);
  }

  Future<void> _openRecord(QuickRecordAction action) async {
    if (_recordOpen || _registerOpen) return;
    _recordOpen = true;
    final token = context.read<AuthStore>().token;
    try {
      final result = await Navigator.pushNamed(context, switch (action) {
        QuickRecordAction.water => AppRoutes.waterEditor,
        QuickRecordAction.sleep => AppRoutes.sleepEditor,
        QuickRecordAction.meal => AppRoutes.mealEntry,
        QuickRecordAction.reminders => AppRoutes.reminders,
        QuickRecordAction.medications => AppRoutes.medications,
      });
      if (mounted && _sameSession(token) && result is RecordEditorOutcome) {
        showRecordFeedback(context, result);
      }
    } finally {
      _recordOpen = false;
    }
  }

  void _open(String route, {Object? arguments}) {
    unawaited(Navigator.of(context).pushNamed(route, arguments: arguments));
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: _selected == 0,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && _selected != 0) _home();
    },
    child: Scaffold(
      // Scaffold mede a barra e expõe o inset no MediaQuery do corpo.
      // As páginas usam esse valor no fim de seu conteúdo rolável.
      extendBody: true,
      bottomNavigationBar: AppNavigation(
        registerAnchorKey: _registerAnchor,
        profileSelected: _selected == 2,
        recordsSelected: _selected == 1,
        insightsSelected: _selected == 3,
        onHome: _home,
        onRecords: _records,
        onInsights: _insights,
        onRegister: _register,
        onProfile: _profile,
        onUnavailable: (feature) =>
            unawaited(showHomeUnavailable(context, feature)),
      ),
      body: IndexedStack(
        index: _selected,
        children: [
          TickerMode(
            enabled: _selected == 0,
            child: HomePage(
              key: _homeKey,
              onRegister: (action) => unawaited(_openRecord(action)),
              onInsights: _insightsEvolution,
            ),
          ),
          if (_recordsVisited)
            const RecordsHubPage()
          else
            const SizedBox.shrink(),
          if (_profileVisited)
            ProfilePage(
              onHealth: () => _open(AppRoutes.healthEditor),
              onPriorities: () => _open(AppRoutes.prioritiesEditor),
              onGoals: (habit) =>
                  _open(AppRoutes.goalsEditor, arguments: habit),
              onSettings: () => _open(AppRoutes.settings),
            )
          else
            const SizedBox.shrink(),
          if (_insightsVisited)
            InsightsPage(
              active: _selected == 3,
              evolutionRequests: _evolutionRequests,
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    ),
  );
}
