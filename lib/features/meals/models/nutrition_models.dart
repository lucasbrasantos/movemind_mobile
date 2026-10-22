import 'dart:convert';

import '../../records/models/record_models.dart';
import 'meal_models.dart';

typedef Json = Map<String, dynamic>;
Json mealObject(Object? value) => recordObject(value);
List<Json> mealObjects(Object? value) =>
    value is List ? value.map(mealObject).toList(growable: false) : const [];
double? mealNumber(Object? value) => value is num ? value.toDouble() : null;
double? mealInput(String value) =>
    double.tryParse(value.trim().replaceAll(',', '.'));
String mealAmount(num? value, {int precision = 2}) => value == null
    ? '—'
    : value.toStringAsFixed(precision).replaceFirst(RegExp(r'\.?0+$'), '');

const mealNutrients = <String, (String, String)>{
  'ENERGIA_KCAL': ('Energia', 'kcal'),
  'CARBOIDRATO_DISPONIVEL_G': ('Carboidratos', 'g'),
  'PROTEINAS_G': ('Proteínas', 'g'),
  'GORDURAS_G': ('Gorduras', 'g'),
  'FIBRAS_G': ('Fibras', 'g'),
  'SODIO_MG': ('Sódio', 'mg'),
  'ACUCARES_G': ('Açúcares totais', 'g'),
};

class MealNutrient {
  MealNutrient(this.json);
  final Json json;
  String get code =>
      (json['codigo'] as String? ?? '').replaceFirst(RegExp(r'^TBCA_'), '');
  String get name => json['nome'] as String? ?? mealNutrients[code]?.$1 ?? code;
  String get unit => json['unidade'] as String? ?? '';
  double? get amount => mealNumber(json['quantidade']);
  double? get per100 => mealNumber(json['quantidadePor100g']);
  bool get trace => json['possuiTrace'] == true;
  bool get complete => json['completo'] != false;
  String _display(int precision) => amount == null && trace
      ? 'Traços'
      : '${mealAmount(amount, precision: precision)} $unit${trace ? ' + traços' : ''}';
  String get display => _display(2);
  String get preciseDisplay => _display(6);
}

class CatalogFood {
  CatalogFood(this.json) {
    recordInt(json, 'id', min: 1);
    if (json['nome'] is! String) throw invalidRecordData();
  }
  final Json json;
  int get id => json['id'] as int;
  String get name => json['nome'] as String;
  String? get description => json['descricao'] as String?;
  String? get category => json['categoria'] as String?;
  String? get tbcaCode => json['codigoTBCA'] as String?;
  List<MealNutrient> get nutrients => mealObjects(
    json['nutrientes'] ?? json['nutrientesPor100g'],
  ).map(MealNutrient.new).toList();
}

class DetectedFood {
  DetectedFood(this.json);
  final Json json;
  String? get itemId => json['itemId'] as String?;
  String get name => json['nome'] as String? ?? 'Alimento';
  String? get preparation => json['preparo'] as String?;
  double? get grams => mealNumber(json['gramasEstimados']);
  double? get confidence =>
      mealNumber(json['confiancaCorrelacao'] ?? json['confianca']);
  String get source => json['fonteDados'] as String? ?? '';
  bool get needsReview => json['requerRevisao'] == true;
  bool get estimated =>
      source == 'IAEstimada' &&
      json['estimativaConcluida'] == true &&
      !needsReview;
  CatalogFood? get principal {
    if (json['alimentoPrincipal'] is Map<String, dynamic>) {
      return CatalogFood(mealObject(json['alimentoPrincipal']));
    }
    final suggested = json['alimentoSugeridoId'];
    for (final item in mealObjects(json['sugestoes'])) {
      if (item['id'] == suggested) return CatalogFood(item);
    }
    return null;
  }

  String? get reason =>
      json['motivo'] as String? ?? json['motivoEstimativa'] as String?;
}

class MealAnalysis {
  MealAnalysis(this.json) {
    recordInt(json, 'id', min: 1);
    final state = recordInt(json, 'estado', min: 1);
    if (state > MealAnalysisState.values.length) throw invalidRecordData();
  }
  final Json json;
  int get id => json['id'] as int;
  MealAnalysisState get state =>
      MealAnalysisState.values[(json['estado'] as int) - 1];
  bool get processing => state.index <= MealAnalysisState.processing.index;
  String? get stage => json['etapaProcessamento'] as String?;
  List<DetectedFood> get foods =>
      mealObjects(json['alimentos']).map(DetectedFood.new).toList();
  List<String> get warnings =>
      (json['avisos'] as List? ?? []).whereType<String>().toList();
  int? get mealId => json['registroRefeicaoId'] as int?;
  bool get canReprocess => json['podeReprocessar'] == true;
  Json get failure =>
      json['falha'] is Map<String, dynamic> ? mealObject(json['falha']) : {};
  String? get failureMessage =>
      failure['mensagem'] as String? ?? json['codigoFalha'] as String?;
  DateTime? get retryAt => DateTime.tryParse(
    failure['tentarNovamenteEmUtc'] as String? ?? '',
  )?.toUtc();
}

class NutritionItem {
  NutritionItem(this.json);
  final Json json;
  int get id => json['id'] as int;
  int? get foodId => json['alimentoId'] as int?;
  String get name => json['descricao'] as String? ?? '';
  double get grams => mealNumber(json['gramas']) ?? 0;
  String get source => json['fonteDados'] as String? ?? 'Manual';
  String? get notes => json['observacoes'] as String?;
  List<MealNutrient> get nutrients =>
      mealObjects(json['nutrientes']).map(MealNutrient.new).toList();
}

class MealNutrition implements HabitRecord {
  MealNutrition(this.json);
  final Json json;
  @override
  int get id => json['id'] as int? ?? 0;
  String get description => json['descricao'] as String? ?? 'Refeição';
  String? get category => json['categoria'] as String?;
  String? get version => json['versao'] as String?;
  String? get requestId => json['idRequisicao'] as String?;
  @override
  int get origin => json['origemRegistro'] as int? ?? 1;
  @override
  String? get notes => json['observacoes'] as String?;
  @override
  DateTime get dateTime => recordTime(json, 'dataHoraRegistro');
  @override
  RecordHabit get habit => RecordHabit.meal;
  bool get hasPhoto => json['possuiFoto'] == true;
  bool get complete => json['totaisCompletos'] == true;
  bool get estimated => json['possuiEstimativas'] == true;
  List<NutritionItem> get items =>
      mealObjects(json['itens']).map(NutritionItem.new).toList();
  List<MealNutrient> get totals =>
      mealObjects(json['totais']).map(MealNutrient.new).toList();
  MealNutrient? total(String code) {
    for (final n in totals) {
      if (n.code == code) return n;
    }
    return null;
  }
}

/// Text is persisted verbatim, including temporarily invalid inputs. API payloads
/// are produced only after UX validation; nutritional calculation stays on server.
class MealDraftItem {
  MealDraftItem({
    required this.key,
    this.id,
    this.foodId,
    this.analysisItemId,
    this.name = '',
    this.grams = '',
    this.source = 'Manual',
    this.resolved = false,
    this.reason,
    this.confidence,
    this.notes = '',
    this.manualChanged = false,
    Map<String, String>? values,
    Set<String>? traces,
  }) : values = values ?? {},
       traces = traces ?? {};
  final String key;
  int? id, foodId;
  String? analysisItemId;
  String name, grams, source, notes;
  bool resolved, manualChanged;
  String? reason;
  double? confidence;
  Map<String, String> values;
  Set<String> traces;
  bool get estimated => source == 'IAEstimada';
  String? validate() {
    if (!resolved) return 'Escolha um alimento ou remova este item.';
    if (estimated && id == null && analysisItemId == null) {
      return 'Esta estimativa não está mais vinculada à análise. Revise o alimento.';
    }
    if (name.trim().isEmpty || name.length > 255) {
      return 'Informe um nome de até 255 caracteres.';
    }
    final number = mealInput(grams);
    if (number == null ||
        !number.isFinite ||
        number <= 0 ||
        number > 100000 ||
        !RegExp(r'^\d+(?:[.,]\d{1,3})?$').hasMatch(grams.trim())) {
      return 'Informe gramas válidos, com até três casas decimais.';
    }
    if (foodId == null && !estimated && (id == null || manualChanged)) {
      for (final entry in values.entries) {
        if (entry.value.trim().isEmpty) continue;
        final value = mealInput(entry.value);
        if (value == null ||
            !value.isFinite ||
            value < 0 ||
            value > 1000000 ||
            !RegExp(r'^\d+(?:[.,]\d{1,6})?$').hasMatch(entry.value.trim())) {
          return 'Revise os nutrientes por 100 g.';
        }
      }
    }
    return null;
  }

  Json toRequest() => {
    if (id != null) 'id': id,
    if (analysisItemId != null && id == null && estimated)
      'analiseItemId': analysisItemId,
    if (foodId != null) 'alimentoId': foodId,
    'descricao': name.trim(),
    'gramas': mealInput(grams),
    'observacoes': notes.trim().isEmpty ? null : notes.trim(),
    if (foodId == null && !estimated && (id == null || manualChanged))
      'nutrientesManuaisPor100g': [
        for (final code in mealNutrients.keys)
          if (traces.contains(code) || (values[code] ?? '').trim().isNotEmpty)
            {
              'codigo': code,
              'quantidadePor100g': traces.contains(code)
                  ? null
                  : mealInput(values[code]!),
              'possuiTrace': traces.contains(code),
            },
      ],
  };
  Json toJson() => {
    'key': key,
    'id': id,
    'foodId': foodId,
    'analysisItemId': analysisItemId,
    'name': name,
    'grams': grams,
    'source': source,
    'resolved': resolved,
    'reason': reason,
    'confidence': confidence,
    'notes': notes,
    'manualChanged': manualChanged,
    'values': values,
    'traces': traces.toList(),
  };
  factory MealDraftItem.fromJson(Json j) => MealDraftItem(
    key: j['key'] as String,
    id: j['id'] as int?,
    foodId: j['foodId'] as int?,
    analysisItemId: j['analysisItemId'] as String?,
    name: j['name'] as String? ?? '',
    grams: j['grams'] as String? ?? '',
    source: j['source'] as String? ?? 'Manual',
    resolved: j['resolved'] == true,
    reason: j['reason'] as String?,
    confidence: mealNumber(j['confidence']),
    notes: j['notes'] as String? ?? '',
    manualChanged: j['manualChanged'] == true,
    values: Map<String, String>.from(j['values'] as Map? ?? {}),
    traces: Set<String>.from(j['traces'] as List? ?? []),
  );
}

class MealDraft {
  MealDraft({required this.owner, required this.date});
  final int owner;
  String date, description = 'Refeição', category = '', notes = '';
  bool metadataEdited = false;
  bool hadPhoto = false;
  int? analysisId, mealId;
  String? version, uploadId, appliedResult, reprocessId;
  // Frozen remote operation is kept until confirmed or explicitly reconciled.
  String? operation;
  Json? frozen;
  List<MealDraftItem> items = [];
  MealDraftItem? pendingManual;
  String? pendingReplacing;
  bool get editing => mealId != null;
  Json request({bool resolvedOnly = false}) => {
    if (analysisId != null && !editing) 'analiseId': analysisId,
    if (editing) 'versao': version,
    'dataHoraRegistro': date,
    'descricao': description.trim(),
    'categoria': category.trim().isEmpty ? null : category.trim(),
    'observacoes': notes.trim().isEmpty ? null : notes.trim(),
    'itens': [
      for (final i in items)
        if (!resolvedOnly || i.validate() == null) i.toRequest(),
    ],
  };
  String? validate() {
    if (description.trim().isEmpty || description.length > 255) {
      return 'Informe uma descrição de até 255 caracteres.';
    }
    if (pendingManual != null) {
      return 'Conclua ou descarte o alimento manual em edição.';
    }
    if (category.length > 255 || notes.length > 512) {
      return 'Categoria ou observações muito longas.';
    }
    if (DateTime.tryParse(date) == null) return 'Informe data e hora válidas.';
    if (items.isEmpty || items.length > 30) {
      return 'Inclua entre um e 30 alimentos.';
    }
    for (final i in items) {
      final error = i.validate();
      if (error != null) return error;
    }
    return null;
  }

  Json toJson() => {
    'schema': 1,
    'owner': owner,
    'date': date,
    'description': description,
    'category': category,
    'notes': notes,
    'metadataEdited': metadataEdited,
    'hadPhoto': hadPhoto,
    'analysisId': analysisId,
    'mealId': mealId,
    'version': version,
    'uploadId': uploadId,
    'appliedResult': appliedResult,
    'reprocessId': reprocessId,
    'operation': operation,
    'frozen': frozen,
    'items': items.map((i) => i.toJson()).toList(),
    'pendingManual': pendingManual?.toJson(),
    'pendingReplacing': pendingReplacing,
  };
  factory MealDraft.fromJson(Json j, int owner) {
    if (j['schema'] != 1 || j['owner'] != owner) {
      throw const FormatException('Rascunho incompatível');
    }
    final draft = MealDraft(owner: owner, date: j['date'] as String)
      ..description = j['description'] as String
      ..category = j['category'] as String? ?? ''
      ..notes = j['notes'] as String? ?? ''
      ..metadataEdited = j['metadataEdited'] == true
      ..hadPhoto = j['hadPhoto'] == true
      ..analysisId = j['analysisId'] as int?
      ..mealId = j['mealId'] as int?
      ..version = j['version'] as String?
      ..uploadId = j['uploadId'] as String?
      ..appliedResult = j['appliedResult'] as String?
      ..reprocessId = j['reprocessId'] as String?
      ..operation = j['operation'] as String?
      ..frozen = j['frozen'] as Json?
      ..items = mealObjects(j['items']).map(MealDraftItem.fromJson).toList()
      ..pendingManual = j['pendingManual'] is Map<String, dynamic>
          ? MealDraftItem.fromJson(mealObject(j['pendingManual']))
          : null
      ..pendingReplacing = j['pendingReplacing'] as String?;
    return draft;
  }
  MealDraft copy() =>
      MealDraft.fromJson(mealObject(jsonDecode(jsonEncode(toJson()))), owner);
}
