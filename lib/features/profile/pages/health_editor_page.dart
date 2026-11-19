import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/profile_models.dart';
import '../providers/profile_store.dart';
import '../widgets/editors/health_fields.dart';
import '../widgets/editors/profile_editor_frame.dart';

class HealthEditorPage extends StatefulWidget {
  const HealthEditorPage({super.key});
  @override
  State<HealthEditorPage> createState() => _HealthEditorPageState();
}

class _HealthEditorPageState extends State<HealthEditorPage> {
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _objective = TextEditingController();
  final _notes = TextEditingController();
  final _preferencesText = TextEditingController();
  final _preferences = <String>{};
  HealthProfile? _original;
  int? _owner;
  bool _loaded = false;
  bool _dirty = false;
  bool _submitting = false;
  String? _error;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final store = context.read<ProfileStore>();
    await store.ensureLoaded();
    final data = store.data;
    if (!mounted || data == null) return;
    _original = data.health ?? HealthProfile();
    _owner = data.user.id;
    _weight.text = _numberText(_original!.weightKg);
    _height.text = _numberText(_original!.heightCm);
    _objective.text = _original!.objective ?? '';
    _notes.text = _original!.notes ?? '';
    _preferencesText.text = _original!.preferencesText ?? '';
    _preferences
      ..clear()
      ..addAll(_original!.usagePreferences);
    setState(() {
      _loaded = true;
      _dirty = false;
      _error = null;
    });
  }

  static String _numberText(double? value) =>
      value == null ? '' : value.toString().replaceAll('.', ',');
  static double? _parse(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));
  static String? _editedText(
    TextEditingController controller,
    String? original,
  ) => controller.text == (original ?? '')
      ? original
      : _nullable(controller.text);
  static String? _nullable(String value) =>
      value.trim().isEmpty ? null : value.trim();

  Future<void> _save() async {
    final store = context.read<ProfileStore>();
    if (_submitting ||
        store.isSaving ||
        !_loaded ||
        store.data?.user.id != _owner) {
      return;
    }
    if (!_dirty) {
      closeProfileEditor(context, null, saved: false);
      return;
    }
    final weight = _parse(_weight.text);
    final height = _parse(_height.text);
    if (_weight.text.trim().isNotEmpty &&
            (weight == null ||
                !weight.isFinite ||
                weight <= 0 ||
                weight > 700) ||
        _height.text.trim().isNotEmpty &&
            (height == null ||
                !height.isFinite ||
                height <= 0 ||
                height > 300)) {
      setState(
        () => _error =
            'Confira peso (até 700 kg) e altura (até 300 cm), usando valores maiores que zero.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
      _saveError = null;
    });
    // Start from the complete server snapshot; no unedited field is dropped.
    final draft = _original!.copyWith(
      weightKg: weight,
      heightCm: height,
      objective: _editedText(_objective, _original!.objective),
      notes: _editedText(_notes, _original!.notes),
      preferencesText: _editedText(
        _preferencesText,
        _original!.preferencesText,
      ),
      usagePreferences: _preferences,
    );
    final success = await store.saveHealth(draft);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _saveError = success ? null : store.saveError;
    });
    if (success) {
      setState(() => _dirty = false);
      closeProfileEditor(context, store.refreshWarning);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<ProfileStore>();
    final ready = _loaded && store.data?.user.id == _owner;
    return ProfileEditorFrame(
      title: 'Dados de saúde',
      introduction:
          'Ajuste seus dados e preferências no seu ritmo. Todos os campos são opcionais.',
      icon: Icons.favorite_outline_rounded,
      accent: theme.colorScheme.primary,
      loading: !ready && store.status != ProfileStatus.error,
      error: ready ? null : store.errorMessage,
      saving: store.isSaving || _submitting,
      dirty: _dirty,
      saveError: _error ?? _saveError,
      onRetry: _load,
      onSave: _save,
      child: HealthFields(
        weight: _weight,
        height: _height,
        objective: _objective,
        notes: _notes,
        preferencesText: _preferencesText,
        usagePreferences: _preferences,
        enabled: !store.isSaving && !_submitting,
        onChanged: () => setState(() {
          _dirty = true;
          _error = null;
        }),
        onPreferencesChanged: (next) => setState(() {
          _preferences
            ..clear()
            ..addAll(next);
          _dirty = true;
          _error = null;
        }),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in [
      _weight,
      _height,
      _objective,
      _notes,
      _preferencesText,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }
}
