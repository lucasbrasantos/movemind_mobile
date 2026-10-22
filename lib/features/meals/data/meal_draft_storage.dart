import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/nutrition_models.dart';

abstract class MealDraftStorage {
  Future<Json?> read(int owner);
  Future<void> write(int owner, Json value);
  Future<void> clear(int owner);
  Future<void> receipt(int owner, int mealId, String? requestId);
  Future<Json?> lastReceipt(int owner);
}

class SecureMealDraftStorage implements MealDraftStorage {
  SecureMealDraftStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  Future<void> _tail = Future.value();
  String _key(int owner) => 'meals.v1.draft.$owner';
  Future<T> _serial<T>(Future<T> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  @override
  Future<Json?> read(int owner) => _serial(() async {
    final value = await _storage.read(key: _key(owner));
    return value == null ? null : mealObject(jsonDecode(value));
  });
  @override
  Future<void> write(int owner, Json value) {
    final serialized = jsonEncode(value);
    return _serial(() => _storage.write(key: _key(owner), value: serialized));
  }

  @override
  Future<void> clear(int owner) =>
      _serial(() => _storage.delete(key: _key(owner)));
  @override
  Future<void> receipt(int owner, int mealId, String? requestId) => _serial(
    () => _storage.write(
      key: 'meals.v1.receipt.$owner',
      value: jsonEncode({'mealId': mealId, 'requestId': requestId}),
    ),
  );
  @override
  Future<Json?> lastReceipt(int owner) => _serial(() async {
    final value = await _storage.read(key: 'meals.v1.receipt.$owner');
    return value == null ? null : mealObject(jsonDecode(value));
  });
}
