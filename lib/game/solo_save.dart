import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'solo_game.dart';

/// 혼자 하기 이어하기 저장소. 하던 판 하나만 기기에 둔다.
class SoloSaveStore {
  SoloSaveStore({Future<SharedPreferences> Function()? prefs, DateTime Function()? clock})
      : _prefs = prefs ?? SharedPreferences.getInstance,
        _clock = clock ?? DateTime.now;

  static const _key = 'solo.saved';

  /// 이보다 오래된 판은 이어하지 않는다 (서버는 2일 뒤에 판을 지운다).
  static const maxAge = Duration(hours: 24);

  final Future<SharedPreferences> Function() _prefs;
  final DateTime Function() _clock;

  /// 이어할 수 있는 판. 없거나, 너무 오래됐거나, 읽을 수 없으면 지우고 `null`.
  Future<SoloSnapshot?> load() async {
    try {
      final prefs = await _prefs();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final saved = SoloSnapshot.fromJson(jsonDecode(raw));
      if (saved == null || _clock().difference(saved.startedAt) > maxAge) {
        await prefs.remove(_key);
        return null;
      }
      return saved;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(SoloSnapshot game) async {
    try {
      await (await _prefs()).setString(_key, jsonEncode(game.toJson()));
    } catch (_) {
      // 저장에 실패하면 이어하기만 안 될 뿐이다.
    }
  }

  Future<void> clear() async {
    try {
      await (await _prefs()).remove(_key);
    } catch (_) {}
  }
}
