import 'push_notice.dart';

class PushInboxItem {
  const PushInboxItem({
    required this.id,
    required this.destination,
    required this.title,
    required this.body,
    required this.sentAt,
    required this.read,
    this.analysisId,
    this.analysisCompletedAtUtc,
  });

  factory PushInboxItem.fromJson(Object? value) {
    final json = value as Map<String, dynamic>;
    return PushInboxItem(
      id: json['id'] as int,
      destination: pushDestination(json['tipo']),
      title: json['titulo'] as String,
      body: json['mensagem'] as String,
      sentAt: DateTime.parse(json['enviadaEm'] as String).toLocal(),
      read: json['lidaEm'] != null,
      analysisId: json['analiseRefeicaoId'] as int?,
      analysisCompletedAtUtc: json['analiseFinalizadaEmUtc'] as String?,
    );
  }

  final int id;
  final PushDestination destination;
  final String title, body;
  final DateTime sentAt;
  final bool read;
  final int? analysisId;
  final String? analysisCompletedAtUtc;
}

class PushInboxPage {
  PushInboxPage.fromJson(Object? value) {
    final json = value as Map<String, dynamic>;
    items = (json['itens'] as List<Object?>)
        .map(PushInboxItem.fromJson)
        .toList(growable: false);
    unread = json['naoLidas'] as int;
    nextCursor = json['proximoCursor'] as int?;
  }

  late final List<PushInboxItem> items;
  late final int unread;
  late final int? nextCursor;
}
