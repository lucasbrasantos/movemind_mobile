import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/focused_editor_frame.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../../records/models/record_editor_outcome.dart';
import '../../records/models/record_models.dart';
import '../../records/providers/records_store.dart';
import '../../records/widgets/record_date_time_field.dart';
import '../../records/widgets/record_hero.dart';
import '../../records/widgets/record_uncertain_actions.dart';
import '../models/sleep_record.dart';

class SleepEditorPage extends StatefulWidget {
  const SleepEditorPage({this.record, super.key});
  final SleepRecord? record;
  @override
  State<SleepEditorPage> createState() => _SleepEditorPageState();
}

class _SleepEditorPageState extends State<SleepEditorPage> {
  late final SleepDraft _draft;
  late final TextEditingController _notes;
  bool _dirty = false, _saving = false, _uncertain = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _draft = widget.record == null
        ? SleepDraft()
        : SleepDraft.edit(widget.record!);
    _notes = TextEditingController(text: _draft.notes ?? '');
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
    final result = await store.saveSleep(_draft, id: widget.record?.id);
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
    final accent = theme.extension<AppFeatureColors>()!.sleep;
    final estimate = _draft.estimate;
    final estimatedMinutes = estimate != null && estimate.inMicroseconds > 0
        ? (estimate.inMicroseconds / Duration.microsecondsPerMinute).ceil()
        : null;
    return FocusedEditorFrame(
      title: widget.record == null ? 'Registrar Sono' : 'Editar Sono',
      introduction: 'Conte quando dormiu e quando acordou.',
      icon: Icons.bedtime_rounded,
      accent: accent,
      showIntroduction: false,
      loading: false,
      saving: _saving,
      dirty: _dirty,
      saveError: _error,
      onSave: _save,
      onRetry: () {},
      saveEnabled: !_uncertain,
      saveLabel: widget.record == null ? 'Registrar sono' : 'Salvar alterações',
      saveKey: const ValueKey('sleep.editor.save'),
      scrollKey: const ValueKey('sleep.editor.scroll'),
      footer: Text(
        'Você pode ajustar os horários antes de salvar.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      ),
      child: AbsorbPointer(
        absorbing: _saving,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'MOVEMIND • SEU DESCANSO',
              style: theme.textTheme.labelMedium?.copyWith(
                color: accent,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Como foi sua noite?', style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Registre seu descanso e a transição para um novo dia.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            RecordMetricHero(
              metric: estimatedMinutes != null
                  ? '${estimatedMinutes ~/ 60}h${(estimatedMinutes % 60).toString().padLeft(2, '0')}'
                  : '—',
              caption: estimatedMinutes != null
                  ? 'Duração estimada'
                  : 'Escolha os horários',
              accessibilityLabel: estimatedMinutes != null
                  ? 'Duração estimada: ${recordDurationLabel(estimatedMinutes)}'
                  : 'Informe os horários para estimar a duração.',
              accent: accent,
              orbit: true,
            ),
            const SizedBox(height: AppSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                final scaler = MediaQuery.textScalerOf(context);
                final columns =
                    constraints.maxWidth >= 310 && scaler.scale(16) <= 20;
                final start = RecordDateTimeField(
                  label: 'Dormiu',
                  value: _draft.start,
                  compact: true,
                  accent: accent,
                  icon: Icons.bedtime_outlined,
                  onChanged: (value) => _change(() => _draft.start = value),
                );
                final end = RecordDateTimeField(
                  label: 'Acordou',
                  value: _draft.end,
                  compact: true,
                  accent: accent,
                  icon: Icons.wb_sunny_outlined,
                  allowNow: true,
                  onChanged: (value) => _change(() => _draft.end = value),
                );
                if (!columns) {
                  return Column(
                    children: [
                      start,
                      const SizedBox(height: AppSpacing.md),
                      end,
                    ],
                  );
                }
                return Stack(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: start),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: end),
                      ],
                    ),
                    Positioned(
                      top: 56,
                      left: (constraints.maxWidth - 28) / 2,
                      child: ExcludeSemantics(
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.surfaceContainer,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Como você acordou?', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Opcional. Você pode deixar sem resposta.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final expandedType =
                    MediaQuery.textScalerOf(context).scale(16) > 20;
                final width = expandedType
                    ? constraints.maxWidth
                    : (constraints.maxWidth - AppSpacing.md) / 2;
                const icons = [
                  Icons.sentiment_very_dissatisfied_rounded,
                  Icons.sentiment_dissatisfied_rounded,
                  Icons.sentiment_neutral_rounded,
                  Icons.sentiment_satisfied_alt_rounded,
                  Icons.sentiment_very_satisfied_rounded,
                ];
                return Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (
                      var index = 0;
                      index < sleepQualityLabels.length;
                      index++
                    )
                      SizedBox(
                        width: index == sleepQualityLabels.length - 1
                            ? constraints.maxWidth
                            : width,
                        child: Semantics(
                          key: ValueKey('sleep.quality.${index + 1}'),
                          selected: _draft.quality == index + 1,
                          child: TonalCard(
                            borderColor: _draft.quality == index + 1
                                ? accent
                                : theme.colorScheme.outline,
                            accent: _draft.quality == index + 1
                                ? accent
                                : theme.colorScheme.outlineVariant,
                            color: _draft.quality == index + 1
                                ? accent.withValues(alpha: 0.12)
                                : theme.colorScheme.surfaceContainer,
                            glow: _draft.quality == index + 1,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            onTap: () => _change(
                              () => _draft.quality = _draft.quality == index + 1
                                  ? null
                                  : index + 1,
                            ),
                            child: Row(
                              children: [
                                ExcludeSemantics(
                                  child: Icon(
                                    icons[index],
                                    color: accent,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    sleepQualityLabels[index],
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: _draft.quality == index + 1
                                      ? Icon(
                                          Icons.check_circle_rounded,
                                          color: accent,
                                          size: 16,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            TextField(
              key: const ValueKey('sleep.notes'),
              controller: _notes,
              enabled: !_saving,
              maxLength: 512,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Observações (opcional)',
                prefixIcon: Icon(Icons.edit_note_rounded),
                hintText: 'Algo que você queira lembrar sobre seu sono',
              ),
              onChanged: (value) =>
                  _change(() => _draft.notes = value.isEmpty ? null : value),
            ),
            if (_uncertain) ...[
              const SizedBox(height: AppSpacing.lg),
              RecordUncertainActions(
                habit: RecordHabit.sleep,
                date: _draft.start,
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
    _notes.dispose();
    super.dispose();
  }
}
