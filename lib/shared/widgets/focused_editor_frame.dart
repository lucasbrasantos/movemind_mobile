import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import 'tonal_card.dart';

/// Focused pages own their drafts. This frame only handles keyboard, scrolling
/// and the explicit discard affordance shared by all three editors.
class FocusedEditorFrame extends StatefulWidget {
  const FocusedEditorFrame({
    super.key,
    required this.title,
    required this.introduction,
    required this.icon,
    required this.accent,
    required this.child,
    required this.loading,
    required this.saving,
    required this.dirty,
    required this.onSave,
    required this.onRetry,
    this.error,
    this.saveError,
    this.saveLabel = 'Salvar alterações',
    this.saveEnabled = true,
    this.compactHeader = false,
    this.showIntroduction = true,
    this.showSaveAction = true,
    this.footer,
    this.saveKey = const ValueKey('profile.editor.save'),
    this.scrollKey = const ValueKey('profile.editor.scroll'),
  });
  final String title, introduction, saveLabel;
  final bool saveEnabled, compactHeader;
  final bool showIntroduction;
  final bool showSaveAction;
  final Widget? footer;
  final Key saveKey, scrollKey;
  final IconData icon;
  final Color accent;
  final Widget child;
  final bool loading, saving, dirty;
  final String? error, saveError;
  final VoidCallback onSave, onRetry;
  @override
  State<FocusedEditorFrame> createState() => _FocusedEditorFrameState();
}

class _FocusedEditorFrameState extends State<FocusedEditorFrame> {
  bool _allowPop = false;
  bool _confirming = false;

  Future<void> _leave() async {
    if (widget.saving || _confirming) return;
    if (widget.dirty) {
      _confirming = true;
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Descartar alterações?'),
          content: const Text(
            'As alterações desta tela ainda não foram salvas.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Continuar editando'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Descartar'),
            ),
          ],
        ),
      );
      _confirming = false;
      if (discard != true || !mounted) return;
    }
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final titlePainter = TextPainter(
      text: TextSpan(text: widget.title, style: theme.textTheme.titleLarge),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.max(48, MediaQuery.sizeOf(context).width - 112));
    final toolbarHeight = math.max(
      kToolbarHeight,
      titlePainter.height + AppSpacing.lg,
    );
    titlePainter.dispose();
    return PopScope(
      canPop: _allowPop || !widget.dirty && !widget.saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: toolbarHeight,
          leading: IconButton(
            style: IconButton.styleFrom(
              minimumSize: const Size.square(minimumTouchTarget),
            ),
            tooltip: 'Voltar',
            onPressed: widget.saving ? null : _leave,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(widget.title),
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                key: widget.scrollKey,
                padding: const EdgeInsets.all(AppSpacing.lg),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.showIntroduction) ...[
                      TonalCard(
                        accent: widget.accent,
                        glow: true,
                        child: widget.compactHeader
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  TonalIcon(
                                    icon: widget.icon,
                                    color: widget.accent,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      widget.introduction,
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  TonalIcon(
                                    icon: widget.icon,
                                    color: widget.accent,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    widget.introduction,
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    if (widget.loading)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: Semantics(
                          liveRegion: true,
                          label: 'Carregando dados…',
                          child: Center(
                            child: MediaQuery.disableAnimationsOf(context)
                                ? const Icon(Icons.hourglass_top_rounded)
                                : const CircularProgressIndicator(),
                          ),
                        ),
                      )
                    else if (widget.error != null) ...[
                      Text(widget.error!, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton(
                        onPressed: widget.onRetry,
                        child: const Text('Tentar novamente'),
                      ),
                    ] else ...[
                      widget.child,
                      if (widget.saveError != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            widget.saveError!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      if (widget.showSaveAction)
                        FilledButton(
                          key: widget.saveKey,
                          onPressed: widget.saving || !widget.saveEnabled
                              ? null
                              : widget.onSave,
                          child: Text(
                            widget.saving ? 'Salvando…' : widget.saveLabel,
                          ),
                        ),
                      if (widget.footer != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        widget.footer!,
                      ],
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: widget.saving ? null : _leave,
                      child: const Text('Cancelar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
