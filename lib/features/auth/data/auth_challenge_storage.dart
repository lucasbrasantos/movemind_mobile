import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/auth_challenge.dart';

abstract interface class AuthChallengeStorage {
  Future<AuthChallenge?> read();
  Future<void> save(AuthChallenge challenge);
  Future<void> clear();
}

class SharedAuthChallengeStorage implements AuthChallengeStorage {
  static const _key = 'auth.pending_email_confirmation.v1';
  @override
  Future<AuthChallenge?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return AuthChallenge.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await prefs.remove(_key);
      return null;
    }
  }

  @override
  Future<void> save(AuthChallenge challenge) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, jsonEncode(challenge.toJson()))) {
      throw StateError('Não foi possível guardar a confirmação pendente.');
    }
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(_key)) {
      throw StateError('Não foi possível limpar a confirmação.');
    }
  }
}
