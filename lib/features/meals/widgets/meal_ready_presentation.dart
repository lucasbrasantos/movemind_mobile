import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/in_app_notice_banner.dart';
import '../../push/providers/push_inbox_store.dart';
import '../data/meal_notice_sound.dart';
import '../providers/meal_notice_settings.dart';
import '../providers/meal_store.dart';

class MealNoticeNavigation extends NavigatorObserver {
  String? topRouteName;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    topRouteName = topRoute.settings.name;
  }
}

class MealReadyPresentation extends StatefulWidget {
  const MealReadyPresentation({
    required this.meals,
    required this.settings,
    required this.navigation,
    required this.child,
    this.inbox,
    super.key,
  });

  final MealStore meals;
  final MealNoticeSettings settings;
  final MealNoticeNavigation navigation;
  final PushInboxStore? inbox;
  final Widget child;

  @override
  State<MealReadyPresentation> createState() => _MealReadyPresentationState();
}

class _MealReadyPresentationState extends State<MealReadyPresentation>
    with WidgetsBindingObserver {
  MealReadyNotice? _banner;
  Timer? _dismissTimer;
  bool _scheduled = false;
  bool get _isResumed =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.meals.addListener(_schedule);
    widget.settings.addListener(_schedule);
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.meals.setResumed(state == AppLifecycleState.resumed);
    _schedule();
  }

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _update();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _update() {
    final meals = widget.meals;
    meals.setResumed(_isResumed);
    meals.setAnalysisNotificationsEnabled(widget.settings.enabled);
    if (!_isResumed || !widget.settings.enabled) {
      _dismiss();
      return;
    }
    final current = _banner;
    if (current != null && !meals.canOpenReadyNotice(current)) _dismiss();
    final ready = meals.takeReadyNotice();
    if (ready == null) return;
    _dismissTimer?.cancel();
    setState(() => _banner = ready);
    _recordInInbox(ready);
    unawaited(playMealNoticeSound());
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _dismissTimer = Timer(const Duration(seconds: 8), _dismiss);
    }
  }

  void _dismiss() {
    _dismissTimer?.cancel();
    if (_banner != null) setState(() => _banner = null);
  }

  void _recordInInbox(MealReadyNotice notice, {bool read = false}) {
    final completedAtUtc = notice.completedAtUtc;
    if (completedAtUtc != null) {
      unawaited(
        widget.inbox?.recordMealReady(
          notice.analysisId,
          completedAtUtc,
          read: read,
        ),
      );
    }
  }

  void _open(MealReadyNotice notice) {
    if (!_isResumed ||
        !widget.settings.enabled ||
        !widget.meals.canOpenReadyNotice(notice)) {
      return;
    }
    _recordInInbox(notice, read: true);
    _dismiss();
    final navigation = widget.navigation;
    final navigator = navigation.navigator;
    if (navigator == null || navigation.topRouteName == AppRoutes.mealReview) {
      return;
    }
    if (navigation.topRouteName == AppRoutes.mealAnalysis) {
      unawaited(navigator.pushReplacementNamed(AppRoutes.mealReview));
    } else {
      unawaited(navigator.pushNamed(AppRoutes.mealReview));
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.meals.removeListener(_schedule);
    widget.settings.removeListener(_schedule);
    widget.meals.setAnalysisNotificationsEnabled(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.extension<AppFeatureColors>()!.meal;
    final banner = _banner;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (banner != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              minimum: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: InAppNoticeBanner(
                  key: const Key('meal.notice.banner'),
                  accent: accent,
                  icon: Icon(Icons.restaurant_rounded, color: accent),
                  title: 'Análise pronta para revisão',
                  body: 'Toque para revisar.',
                  onOpen: () => _open(banner),
                  onClose: _dismiss,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
