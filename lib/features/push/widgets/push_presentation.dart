import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import 'package:provider/provider.dart';
import '../../medications/data/medication_store.dart';
import '../../reminders/providers/reminder_store.dart';
import '../models/push_notice.dart';
import '../providers/push_inbox_store.dart';
import '../providers/push_store.dart';
import 'push_habit_icon.dart';

class PushPresentation extends StatefulWidget {
  const PushPresentation({
    required this.store,
    required this.inbox,
    required this.navigatorKey,
    required this.sessionToken,
    required this.child,
    super.key,
  });

  final PushStore store;
  final PushInboxStore inbox;
  final GlobalKey<NavigatorState>? navigatorKey;
  final String? sessionToken;
  final Widget child;

  @override
  State<PushPresentation> createState() => _PushPresentationState();
}

class _PushPresentationState extends State<PushPresentation>
    with WidgetsBindingObserver {
  bool _scheduled = false;
  bool _refreshInbox = true;
  Timer? _timer;
  PushNotice? _banner;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.store.addListener(_schedule);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.store.refresh());
    });
    _schedule();
  }

  @override
  void didUpdateWidget(PushPresentation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      oldWidget.store.removeListener(_schedule);
      widget.store.addListener(_schedule);
    }
    if (oldWidget.navigatorKey != widget.navigatorKey ||
        oldWidget.sessionToken != widget.sessionToken) {
      _timer?.cancel();
      _banner = null;
      _refreshInbox = true;
      _schedule();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.store.refresh());
      _refreshInbox = true;
      _schedule();
    } else if (state == AppLifecycleState.paused) {
      _dismiss();
    }
  }

  void _schedule() {
    if (_scheduled || widget.navigatorKey == null) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _present();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  String? _route(PushNotice notice) => switch (notice.destination) {
    PushDestination.water => AppRoutes.waterEditor,
    PushDestination.sleep => AppRoutes.sleepEditor,
    PushDestination.food => AppRoutes.mealEntry,
    _ => null,
  };

  void _present() {
    final navigator = widget.navigatorKey?.currentState;
    if (navigator == null) return;
    final opened = widget.store.takeOpen();
    final notice = widget.store.takeForeground();
    if (_refreshInbox || notice != null || opened != null) {
      _refreshInbox = false;
      unawaited(
        widget.inbox.refresh(
          expectedId: notice?.notificationId ?? opened?.notificationId,
        ),
      );
    }
    final event = notice ?? opened;
    if (event?.destination == PushDestination.medication) {
      unawaited(context.read<MedicationStore?>()?.refresh());
    } else if (event != null && event.destination != PushDestination.test) {
      unawaited(context.read<ReminderStore?>()?.refresh());
    }
    if (opened != null) {
      final route = _route(opened);
      if (route == null) {
        _openInbox(opened);
      } else {
        final id = opened.notificationId;
        if (id != null) unawaited(widget.inbox.markRead(id));
        unawaited(navigator.pushNamed(route));
      }
    }
    final current = _banner;
    if (current != null && !widget.store.belongsToSession(current)) _dismiss();
    if (notice == null || (notice.title == null && notice.body == null)) return;
    _timer?.cancel();
    setState(() => _banner = notice);
    unawaited(widget.store.playForegroundSound());
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _timer = Timer(const Duration(seconds: 5), _dismiss);
    }
  }

  void _dismiss() {
    _timer?.cancel();
    if (mounted && _banner != null) setState(() => _banner = null);
  }

  void _openInbox(PushNotice notice) {
    if (!widget.store.belongsToSession(notice)) return;
    _dismiss();
    final navigator = widget.navigatorKey?.currentState;
    if (navigator != null) {
      unawaited(navigator.pushNamed(AppRoutes.pushSettings, arguments: notice));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.store.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _banner;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            minimum: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppMotion.standard,
                child: banner == null
                    ? const SizedBox.shrink()
                    : _PushBanner(
                        banner,
                        key: ObjectKey(banner),
                        onOpen: () => _openInbox(banner),
                        onClose: _dismiss,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PushBanner extends StatelessWidget {
  const _PushBanner(
    this.notice, {
    required this.onOpen,
    required this.onClose,
    super.key,
  });
  final PushNotice notice;
  final VoidCallback onOpen, onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return Semantics(
      liveRegion: true,
      child: DomainSurface(
        accent: pushAccent(theme, notice.destination),
        padding: const EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Row(
                    children: [
                      PushHabitIcon(notice.destination),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              notice.title ?? 'Nova notificação',
                              style: textTheme.titleSmall,
                            ),
                            if (notice.body case final body?)
                              Text(
                                body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Semantics(
              label: 'Dispensar aviso',
              child: IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
