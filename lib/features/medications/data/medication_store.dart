import 'package:flutter/foundation.dart';

import '../../../core/errors/failure_messages.dart';
import '../../../core/http/api_client.dart';
import '../../auth/providers/auth_store.dart';

typedef MedicationSlot = ({String time, String? dose});

class Medication {
  Medication.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['nome'] as String,
      dose = json['dose'] as String,
      description = json['descricao'] as String?,
      createdAt = DateTime.tryParse(
        json['criadoEm'] as String? ?? '',
      )?.toLocal(),
      active = json['ativo'] as bool? ?? true,
      alertsEnabled =
          json['lembretesAtivos'] as bool? ?? (json['horario'] != null),
      days = List<int>.from(
        json['diasSemana'] as List? ?? [1, 2, 3, 4, 5, 6, 7],
      ),
      slots =
          (json['horarios'] as List?)
              ?.map(
                (row) =>
                    (time: row['hora'] as String, dose: row['dose'] as String?),
              )
              .toList() ??
          [
            if (json['horario'] is String)
              (time: json['horario'] as String, dose: null),
          ],
      next = DateTime.tryParse(json['proximo'] as String? ?? ''),
      nextRoutine = DateTime.tryParse(
        (json['proximoHorario'] ?? json['proximo']) as String? ?? '',
      );

  final int id;
  final String name, dose;
  final String? description;
  final List<MedicationSlot> slots;
  final List<int> days;
  final bool active, alertsEnabled;
  final DateTime? next, nextRoutine, createdAt;

  String? get time => slots.isEmpty ? null : slots.first.time;
  String get nextDose {
    final date = nextRoutine;
    if (date == null) return dose;
    final hour =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    for (final slot in slots) {
      if (slot.time == hour) return slot.dose ?? dose;
    }
    return dose;
  }
}

class MedicationStore extends ChangeNotifier {
  MedicationStore(this._api, this._auth) : _token = _auth.token {
    _auth.addListener(_sessionChanged);
  }

  static const _path = '/api/v1/me/medicamentos';
  final ApiClient _api;
  final AuthStore _auth;
  String? _token;
  List<Medication>? items;
  String? loadError, writeError;
  bool paused = false, saving = false, _disposed = false;
  Future<void>? _pending;
  int _version = 0;
  List<Medication>? get activeItems =>
      items?.where((item) => item.active).toList();

  Medication? get next => _earliest((item) => item.next);
  Medication? get nextInRoutine => _earliest((item) => item.nextRoutine);

  Medication? _earliest(DateTime? Function(Medication) dateOf) {
    Medication? result;
    for (final item in items ?? const <Medication>[]) {
      final time = dateOf(item);
      if (time != null && (result == null || time.isBefore(dateOf(result)!))) {
        result = item;
      }
    }
    return result;
  }

  Future<void> refresh({bool force = false}) {
    final token = _token;
    if (token == null || !_current(token)) return Future.value();
    if (!force && _pending != null) return _pending!;
    return _pending = _load(token, ++_version);
  }

  Future<void> _load(String token, int version) async {
    bool current() => _current(token) && _version == version;
    try {
      final response = await _api.get('$_path?incluirArquivados=true');
      if (!current()) return;
      response.decodePayload<void>((value) {
        final json = value as Map<String, dynamic>;
        items = (json['itens'] as List)
            .map((item) => Medication.fromJson(item as Map<String, dynamic>))
            .toList(growable: false);
        paused = json['pausados'] as bool;
        loadError = null;
      });
    } catch (error) {
      if (current()) {
        loadError = FailureMessages.message(
          error,
          operation: FailureOperation.load,
          subject: 'os medicamentos',
        );
      }
    } finally {
      if (current()) {
        _pending = null;
        notifyListeners();
      }
    }
  }

  Future<bool> save({
    int? id,
    required String name,
    required String dose,
    required String description,
    required List<MedicationSlot> slots,
    required List<int> days,
    required bool alerts,
  }) => _mutate(() async {
    final body = {
      'nome': name,
      'dose': dose,
      'descricao': description,
      'horarios': [
        for (final slot in slots) {'hora': slot.time, 'dose': slot.dose},
      ],
      'diasSemana': days,
      'lembretesAtivos': alerts,
    };
    if (id == null) {
      await _api.post(_path, body: body);
    } else {
      await _api.put('$_path/$id', body: body);
    }
  });

  Future<bool> archive(int id) => _mutate(() async {
    await _api.delete('$_path/$id');
  });

  Future<bool> _mutate(Future<void> Function() call) async {
    final token = _token;
    if (token == null || !_current(token) || saving) return false;
    saving = true;
    writeError = null;
    notifyListeners();
    try {
      await call();
      if (!_current(token)) return false;
      await refresh(force: true);
      return _current(token);
    } catch (error) {
      if (_current(token)) {
        writeError = FailureMessages.message(
          error,
          operation: FailureOperation.save,
          subject: 'o medicamento',
        );
      }
      return false;
    } finally {
      if (_current(token)) {
        saving = false;
        notifyListeners();
      }
    }
  }

  bool _current(String token) =>
      !_disposed && _auth.isAuthenticated && _token == token;

  void _sessionChanged() {
    if (_token == _auth.token) return;
    _token = _auth.token;
    items = null;
    loadError = null;
    writeError = null;
    paused = false;
    saving = false;
    _pending = null;
    _version++;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
