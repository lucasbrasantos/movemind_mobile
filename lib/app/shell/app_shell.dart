import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/home/pages/home_page.dart';
import '../../features/home/widgets/home_navigation.dart';
import '../../features/profile/pages/profile_page.dart';
import '../routes/app_routes.dart';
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
  late bool _profileSelected;
  late bool _profileVisited;

  @override
  void initState() {
    super.initState();
    _profileSelected = widget.startOnProfile;
    _profileVisited = _profileSelected;
  }

  void _home() {
    if (!_profileSelected) {
      _homeKey.currentState?.scrollToTop();
      return;
    }
    setState(() => _profileSelected = false);
  }

  void _profile() {
    if (_profileSelected) return;
    setState(() {
      _profileSelected = true;
      _profileVisited = true;
    });
  }

  void _open(String route, {Object? arguments}) {
    unawaited(Navigator.of(context).pushNamed(route, arguments: arguments));
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !_profileSelected,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && _profileSelected) _home();
    },
    child: Scaffold(
      bottomNavigationBar: AppNavigation(
        profileSelected: _profileSelected,
        onHome: _home,
        onProfile: _profile,
        onUnavailable: (feature) =>
            unawaited(showHomeUnavailable(context, feature)),
      ),
      body: IndexedStack(
        index: _profileSelected ? 1 : 0,
        children: [
          HomePage(key: _homeKey),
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
