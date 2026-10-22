import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/home/pages/home_page.dart';
import '../../features/home/widgets/home_navigation.dart';
import '../../features/profile/pages/profile_page.dart';
import '../../features/records/models/record_editor_outcome.dart';
import '../../features/records/models/quick_record_action.dart';
import '../../features/records/pages/records_page.dart';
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
  late int _selected;
  late bool _profileVisited;
  bool _recordsVisited = false, _registerOpen = false;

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

  Future<void> _register() async {
    if (_registerOpen) return;
    _registerOpen = true;
    final action = await showModalBottomSheet<QuickRecordAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.55),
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
    if (!mounted) return;
    _registerOpen = false;
    if (action == null) return;
    final result = await Navigator.pushNamed(context, switch (action) {
      QuickRecordAction.water => AppRoutes.waterEditor,
      QuickRecordAction.sleep => AppRoutes.sleepEditor,
      QuickRecordAction.meal => AppRoutes.mealEntry,
    });
    if (mounted && result is RecordEditorOutcome) {
      showRecordFeedback(context, result);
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
      bottomNavigationBar: AppNavigation(
        profileSelected: _selected == 2,
        recordsSelected: _selected == 1,
        onHome: _home,
        onRecords: _records,
        onRegister: _register,
        onProfile: _profile,
        onUnavailable: (feature) =>
            unawaited(showHomeUnavailable(context, feature)),
      ),
      body: IndexedStack(
        index: _selected,
        children: [
          HomePage(key: _homeKey),
          if (_recordsVisited) const RecordsPage() else const SizedBox.shrink(),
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
        ],
      ),
    ),
  );
}
