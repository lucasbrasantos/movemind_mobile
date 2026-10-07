import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/focused_editor_frame.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../../home/models/home_models.dart';
import '../../records/models/record_editor_outcome.dart';
import '../../records/models/record_models.dart';
import '../../records/providers/records_store.dart';
import '../../records/widgets/record_date_time_field.dart';
import '../../records/widgets/record_hero.dart';
import '../../records/widgets/record_uncertain_actions.dart';
import '../models/water_record.dart';

const waterPresets = [200, 250, 350, 500, 750, 1000];

class WaterEditorPage extends StatefulWidget {
  const WaterEditorPage({this.record, super.key});
  final WaterRecord? record;
  @override
  State<WaterEditorPage> createState() => _WaterEditorPageState();
}

class _WaterEditorPageState extends State<WaterEditorPage> {
  late final WaterDraft _draft;
  late final TextEditingController _volume, _notes;
  bool _dirty = false, _saving = false, _uncertain = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _draft = widget.record == null
        ? WaterDraft()
        : WaterDraft.edit(widget.record!);
    _volume = TextEditingController(text: _draft.volumeMl?.toString() ?? '');
    _notes = TextEditingController(text: _draft.notes ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RecordsStore>().loadWaterSummary();
    });
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _dirty = true;
    _error = null;
  });
  Future<void> _save() async {
    if (_saving || _uncertain) return;
    final validation = _draft.validate();
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    final store = context.read<RecordsStore>();
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await store.saveWater(_draft, id: widget.record?.id);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = result.error;
      _uncertain = result.uncertain;
    });
    if (!result.confirmed) return;
    setState(() => _dirty = false);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) {
      Navigator.pop(
        context,
        RecordEditorOutcome(
          record: result.record,
          created: widget.record == null,
          refreshPending: result.refreshPending,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.extension<AppFeatureColors>()!.water;
    final store = context.watch<RecordsStore>();
    return FocusedEditorFrame(
      title: widget.record == null ? 'Registrar Água' : 'Editar Água',
      introduction: 'Escolha o volume e confirme seu registro.',
      icon: Icons.water_drop_rounded,
      accent: accent,
      showIntroduction: false,
      loading: false,
      saving: _saving,
      dirty: _dirty,
      saveError: _error,
      onSave: _save,
      onRetry: () {},
      saveEnabled: !_uncertain,
      saveLabel: widget.record != null
          ? 'Salvar alterações'
          : _draft.volumeMl == null
          ? 'Registrar água'
          : 'Registrar ${_draft.volumeMl} mL',
      saveKey: const ValueKey('water.editor.save'),
      scrollKey: const ValueKey('water.editor.scroll'),
      footer: Text(
        'Você pode ajustar a quantidade antes de salvar.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      ),
      child: AbsorbPointer(
        absorbing: _saving,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const WaterEditorialPhoto(),
            const SizedBox(height: AppSpacing.lg),
            if (store.waterSummary != null)
              _WaterProgress(summary: store.waterSummary!, accent: accent),
            if (store.summaryLoading && store.waterSummary == null)
              TonalCard(
                accent: accent,
                child: const Text('Carregando progresso…'),
              ),
            if (store.summaryError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(store.summaryError!, style: theme.textTheme.bodyMedium),
              TextButton(
                onPressed: () => store.loadWaterSummary(force: true),
                child: const Text('Atualizar progresso'),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            Text('Quanto você bebeu?', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Escolha um volume ou informe outra quantidade.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                final painter = TextPainter(
                  text: TextSpan(
                    text: '1.000',
                    style: theme.textTheme.headlineMedium,
                  ),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout();
                final columns =
                    (constraints.maxWidth - AppSpacing.sm * 2) / 3 >=
                        painter.width + AppSpacing.md * 2
                    ? 3
                    : 2;
                painter.dispose();
                final width =
                    (constraints.maxWidth - AppSpacing.sm * (columns - 1)) /
                    columns;
                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final volume in waterPresets)
                      SizedBox(
                        width: width,
                        child: Semantics(
                          selected: _draft.volumeMl == volume,
                          child: TonalCard(
                            key: ValueKey('water.preset.$volume'),
                            glow: _draft.volumeMl == volume,
                            borderColor: _draft.volumeMl == volume
                                ? accent
                                : theme.colorScheme.outline,
                            accent: _draft.volumeMl == volume
                                ? accent
                                : theme.colorScheme.outlineVariant,
                            color: _draft.volumeMl == volume
                                ? accent.withValues(alpha: 0.10)
                                : null,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            onTap: _saving
                                ? null
                                : () => _change(() {
                                    _draft.volumeMl = volume;
                                    _volume.text = '$volume';
                                  }),
                            child: Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: _draft.volumeMl == volume
                                        ? Icon(
                                            Icons.check_circle_rounded,
                                            color: accent,
                                            size: 20,
                                            semanticLabel: 'Selecionado',
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  '${volume == 1000 ? '1.000' : volume}',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineMedium,
                                ),
                                Text('mL', style: theme.textTheme.bodySmall),
                                const SizedBox(height: AppSpacing.xs),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              key: const ValueKey('water.volume'),
              controller: _volume,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Quantidade personalizada',
                suffixText: 'mL',
                prefixIcon: Icon(Icons.water_drop_outlined),
              ),
              onChanged: (value) =>
                  _change(() => _draft.volumeMl = int.tryParse(value)),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (_draft.dateTime == null) ...[
              Align(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: theme.colorScheme.surfaceContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                  ),
                  onPressed: _saving
                      ? null
                      : () => _change(() => _draft.dateTime = brasiliaNow()),
                  icon: const Icon(Icons.schedule_rounded, size: 20),
                  label: const Text('Agora · alterar data e hora'),
                ),
              ),
            ] else ...[
              RecordDateTimeField(
                label: 'Quando bebeu',
                value: _draft.dateTime,
                onChanged: _saving
                    ? (_) {}
                    : (value) => _change(() => _draft.dateTime = value),
              ),
              if (widget.record == null)
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => _change(() => _draft.dateTime = null),
                  child: const Text('Usar Agora'),
                ),
            ],
            const SizedBox(height: AppSpacing.md),
            ExpansionTile(
              title: const Text('Observações (opcional)'),
              initiallyExpanded: _draft.notes != null,
              tilePadding: EdgeInsets.zero,
              children: [
                TextField(
                  controller: _notes,
                  enabled: !_saving,
                  maxLength: 512,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Observações'),
                  onChanged: (value) => _change(
                    () => _draft.notes = value.isEmpty ? null : value,
                  ),
                ),
              ],
            ),
            if (_uncertain) ...[
              const SizedBox(height: AppSpacing.lg),
              RecordUncertainActions(
                habit: RecordHabit.water,
                date: _draft.dateTime,
                onPermitNewSend: () => setState(() {
                  _uncertain = false;
                  _error = null;
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _volume.dispose();
    _notes.dispose();
    super.dispose();
  }
}

class _WaterProgress extends StatelessWidget {
  const _WaterProgress({required this.summary, required this.accent});
  final HomeWaterSummary summary;
  final Color accent;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final period = summary.goalPeriod;
    final label = switch (period.periodicity) {
      GoalPeriodicity.daily =>
        period.defaultGoalApplied ? 'Referência diária' : 'Meta diária',
      GoalPeriodicity.weekly => 'Meta semanal',
      GoalPeriodicity.mixed => 'Meta do período',
    };
    String amount(double ml) => ml >= 1000
        ? '${(ml / 1000).toStringAsFixed(2).replaceAll('.', ',')} L'
        : '${ml.toStringAsFixed(0)} mL';
    final metric = amount(period.achieved);
    final caption = 'de ${amount(period.target)}';
    return RecordMetricHero(
      accent: accent,
      eyebrow: label,
      metric: metric,
      caption: caption,
      percentage: period.percentage,
      accessibilityLabel:
          '$label. $metric $caption. ${period.percentage.toStringAsFixed(0)}% do período.',
      detail: Column(
        children: [
          Text(
            '${summary.consumedMl} mL em ${recordDateLabel(summary.date)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${recordDateLabel(period.start)} – ${recordDateLabel(period.end)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
