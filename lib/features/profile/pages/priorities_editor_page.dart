import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/profile_store.dart';
import '../widgets/editors/priority_selection.dart';
import '../widgets/editors/profile_editor_frame.dart';

class PrioritiesEditorPage extends StatefulWidget {
  const PrioritiesEditorPage({super.key});
  @override
  State<PrioritiesEditorPage> createState() => _PrioritiesEditorPageState();
}

class _PrioritiesEditorPageState extends State<PrioritiesEditorPage> {
  final _selected = <String>{};
  String? _saveError;
  int? _owner;
  bool _loaded = false, _dirty = false, _submitting = false;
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
    _selected
      ..clear()
      ..addAll(data.priorities);
    _owner = data.user.id;
    setState(() {
      _loaded = true;
      _dirty = false;
    });
  }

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
    setState(() {
      _submitting = true;
      _saveError = null;
    });
    final success = await store.savePriorities({..._selected});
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
      title: 'Prioridades',
      introduction:
          'Escolha o que deseja acompanhar primeiro: água, sono e alimentação. Suas preferências não ocultam os demais resumos da Home.',
      icon: Icons.tune_rounded,
      accent: theme.colorScheme.primary,
      loading: !ready && store.status != ProfileStatus.error,
      error: ready ? null : store.errorMessage,
      saving: store.isSaving || _submitting,
      dirty: _dirty,
      saveError: _saveError,
      onRetry: _load,
      onSave: _save,
      child: IgnorePointer(
        ignoring: store.isSaving || _submitting,
        child: PrioritySelection(
          selectedTypes: _selected,
          onChanged: (next) => setState(() {
            _selected
              ..clear()
              ..addAll(next);
            _dirty = true;
          }),
        ),
      ),
    );
  }
}
