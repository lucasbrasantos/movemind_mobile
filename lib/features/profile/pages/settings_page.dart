import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/config/app_config.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../../auth/providers/auth_store.dart';
import '../../meals/providers/meal_notice_settings.dart';
import '../../push/providers/push_store.dart';
import '../providers/profile_store.dart';

/// A focused route: appearance is local to the device; identity comes from me.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _scroll = ScrollController();
  int _themeWrite = 0;
  ThemeMode? _savingTheme;
  ThemeMode? _failedTheme;
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProfileStore>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _setTheme(ThemeMode mode) async {
    final app = context.read<AppProvider>();
    final write = ++_themeWrite;
    setState(() {
      _savingTheme = mode;
      _failedTheme = null;
    });
    final saved = await app.setThemeMode(mode);
    // An older queued write must never overwrite feedback for the latest mode.
    if (!mounted || write != _themeWrite) return;
    setState(() {
      _savingTheme = null;
      _failedTheme = !saved && app.themeMode == mode ? mode : null;
    });
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    final auth = context.read<AuthStore>();
    final token = auth.token;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('settings.logout.dialog'),
        title: const Text('Sair da conta?'),
        content: const Text('Deseja encerrar sua sessão neste aparelho?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('settings.logout.confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        !auth.isAuthenticated ||
        auth.token != token) {
      return;
    }
    setState(() => _loggingOut = true);
    await context.read<PushStore?>()?.detachForLogout();
    if (auth.token == token) await auth.logout();
    if (mounted) setState(() => _loggingOut = false);
  }

  Future<void> _unavailable(String feature) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Ainda não implementado'),
      content: Text('$feature: esta funcionalidade ainda não está disponível.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accents = theme.extension<AppFeatureColors>()!;
    final app = context.watch<AppProvider>();
    final mealNotices = context.watch<MealNoticeSettings?>();
    final profile = context.watch<ProfileStore>();
    final user = profile.data?.user;
    final showSaveError = _failedTheme == app.themeMode;
    return Scaffold(
      key: const Key('settings.page'),
      appBar: AppBar(
        leading: IconButton(
          key: const Key('settings.back'),
          tooltip: 'Voltar',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Configurações'),
        toolbarHeight: MediaQuery.textScalerOf(context).scale(22) > 30
            ? 96
            : 64,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('settings.scroll'),
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TonalCard(
                accent: accents.water,
                glow: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TonalIcon(icon: Icons.tune_rounded, color: scheme.primary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PREFERÊNCIAS DO APP',
                            style: textTheme.labelLarge?.copyWith(
                              color: accents.water,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Personalização e conta',
                            style: textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _SectionHeading(
                label: 'Aparência',
                icon: Icons.palette_outlined,
                color: scheme.primary,
              ),
              const SizedBox(height: AppSpacing.md),
              TonalCard(
                accent: scheme.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ThemePicker(
                      modes: app.enabledThemeModes,
                      selected: app.themeMode,
                      onSelected: _setTheme,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: scheme.primary),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(switch (app.themeMode) {
                            ThemeMode.system =>
                              'Usa o tema do seu dispositivo.',
                            ThemeMode.dark => 'Usa o tema escuro do MoveMind.',
                            ThemeMode.light => 'Usa o tema claro do MoveMind.',
                          }, style: textTheme.bodyMedium),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'A preferência de aparência é salva neste aparelho.',
                      style: textTheme.bodySmall,
                    ),
                    if (_savingTheme != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      const Text(
                        'Salvando preferência…',
                        key: Key('settings.theme.saving'),
                      ),
                    ],
                    if (showSaveError) ...[
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          'O tema foi aplicado, mas não foi possível salvar '
                          'a preferência neste aparelho.',
                          key: const Key('settings.theme.error'),
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.error,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton.icon(
                        key: const Key('settings.theme.retry'),
                        onPressed: () => _setTheme(app.themeMode),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Tentar salvar novamente'),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    const _ThemePreview(),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _SectionHeading(
                label: 'Notificações',
                icon: Icons.notifications_active_outlined,
                color: accents.editorial,
              ),
              const SizedBox(height: AppSpacing.md),
              TonalCard(
                child: Column(
                  children: [
                    if (mealNotices != null) ...[
                      SwitchListTile(
                        key: const Key('settings.notifications.mealAnalysis'),
                        title: const Text('Análises nutricionais prontas'),
                        subtitle: const Text(
                          'Aviso com som dentro do MoveMind.',
                        ),
                        value: mealNotices.enabled,
                        onChanged: mealNotices.loaded && !mealNotices.saving
                            ? mealNotices.setEnabled
                            : null,
                      ),
                      if (mealNotices.saveFailed)
                        TextButton(
                          onPressed: () =>
                              mealNotices.setEnabled(mealNotices.enabled),
                          child: const Text(
                            'Preferência não salva. Tentar novamente',
                          ),
                        ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (context.read<PushStore?>() != null) ...[
                      _SettingsRow(
                        label: 'Notificações do aparelho',
                        icon: Icons.notifications_outlined,
                        color: scheme.primary,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.pushSettings,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    _SettingsRow(
                      label: 'Lembretes de hábitos',
                      icon: Icons.flag_outlined,
                      color: scheme.primary,
                      onTap: () => _unavailable('Lembretes de hábitos'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _SettingsRow(
                      label: 'Resumo do dia',
                      icon: Icons.wb_sunny_outlined,
                      color: accents.editorial,
                      onTap: () => _unavailable('Resumo do dia'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _SectionHeading(
                label: 'Conta',
                icon: Icons.shield_outlined,
                color: accents.water,
              ),
              const SizedBox(height: AppSpacing.md),
              TonalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Identidade da conta', style: textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.sm),
                    if (user != null) ...[
                      Text(
                        user.displayName,
                        key: const Key('settings.account.name'),
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        user.email,
                        key: const Key('settings.account.email'),
                        style: textTheme.bodyMedium,
                      ),
                    ] else if (profile.isLoading) ...[
                      if (MediaQuery.disableAnimationsOf(context))
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Icon(Icons.hourglass_top_rounded),
                        )
                      else
                        const LinearProgressIndicator(),
                      const SizedBox(height: AppSpacing.sm),
                      const Text('Carregando identidade…'),
                    ] else ...[
                      const Text('Não foi possível carregar sua identidade.'),
                    ],
                    if (profile.errorMessage != null ||
                        user == null && !profile.isLoading) ...[
                      const SizedBox(height: AppSpacing.sm),
                      if (user != null)
                        const Text('Não foi possível atualizar a conta.'),
                      OutlinedButton.icon(
                        key: const Key('settings.account.retry'),
                        onPressed: profile.isLoading ? null : profile.refresh,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Tentar novamente'),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    _SettingsRow(
                      label: 'Métodos de acesso',
                      description: 'Senha e conta Google',
                      icon: Icons.key_outlined,
                      color: accents.water,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.accessMethods),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _SettingsRow(
                      label: 'Privacidade',
                      description: 'Política de Privacidade',
                      icon: Icons.lock_outline_rounded,
                      color: accents.sleep,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.privacyPolicy),
                    ),
                    if (AppConfig.mealsPreviewEnabled) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _SettingsRow(
                        label: 'Simulação de alimentação',
                        description: 'Prévia de teste, sem registros reais',
                        icon: Icons.science_outlined,
                        color: accents.editorial,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.mealPreviewEntry,
                        ),
                      ),
                    ],
                    if (AppConfig.debugScreensEnabled) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _SettingsRow(
                        label: 'Visualizar tela de teste',
                        icon: Icons.visibility_outlined,
                        color: scheme.primary,
                        onTap: () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.debugPreview),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    _SettingsRow(
                      key: const Key('settings.logout'),
                      label: 'Sair da conta',
                      description: 'Encerrar sessão neste aparelho',
                      icon: Icons.logout_rounded,
                      color: scheme.onSurfaceVariant,
                      onTap: _loggingOut ? null : _logout,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(label, style: textTheme.titleLarge)),
      ],
    );
  }
}

class _ThemePicker extends StatelessWidget {
  const _ThemePicker({
    required this.modes,
    required this.selected,
    required this.onSelected,
  });

  final List<ThemeMode> modes;
  final ThemeMode selected;
  final ValueChanged<ThemeMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack =
            constraints.maxWidth < 240 ||
            MediaQuery.textScalerOf(context).scale(14) > 20;
        Widget option(ThemeMode mode) {
          final isSelected = selected == mode;
          final label = switch (mode) {
            ThemeMode.system => 'Sistema',
            ThemeMode.dark => 'Escuro',
            ThemeMode.light => 'Claro',
          };
          final icon = switch (mode) {
            ThemeMode.system => Icons.devices_outlined,
            ThemeMode.dark => Icons.dark_mode_outlined,
            ThemeMode.light => Icons.light_mode_outlined,
          };
          return Semantics(
            label: label,
            selected: isSelected,
            button: true,
            onTap: () => onSelected(mode),
            child: ExcludeSemantics(
              child: Material(
                color: isSelected
                    ? scheme.primary.withValues(alpha: 0.16)
                    : scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadii.control),
                child: InkWell(
                  key: Key('settings.theme.${mode.name}'),
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  onTap: () => onSelected(mode),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: minimumTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.control),
                      border: Border.all(
                        color: isSelected
                            ? scheme.primary
                            : scheme.outlineVariant,
                      ),
                    ),
                    child: stack
                        ? Row(
                            children: [
                              Icon(icon, color: scheme.primary),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(label, style: textTheme.labelLarge),
                              ),
                              if (isSelected)
                                Icon(Icons.check, color: scheme.primary),
                            ],
                          )
                        : Column(
                            children: [
                              Icon(
                                isSelected ? Icons.check_circle_outline : icon,
                                color: isSelected
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(label, style: textTheme.labelLarge),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          );
        }

        if (stack) {
          return Column(
            children: [
              for (var i = 0; i < modes.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                option(modes[i]),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < modes.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs),
              Expanded(child: option(modes[i])),
            ],
          ],
        );
      },
    );
  }
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accents = theme.extension<AppFeatureColors>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Cores do tema atual', style: textTheme.labelLarge),
            const SizedBox(height: AppSpacing.md),
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final color in [
                    scheme.surfaceContainerLowest,
                    scheme.surfaceContainerHigh,
                    scheme.primary,
                    accents.water,
                  ])
                    Expanded(
                      child: Container(
                        height: 32,
                        margin: const EdgeInsets.only(right: AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.description,
  });

  final String label;
  final String? description;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadii.control),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              TonalIcon(icon: icon, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: textTheme.bodyLarge),
                    if (description != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(description!, style: textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
