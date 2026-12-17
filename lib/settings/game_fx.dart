import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/game_logic.dart';

/// 효과음 종류. 파일은 assets/sounds/ 아래 같은 이름의 .wav (tool/make_sounds.py로 만든다).
enum Sfx { tap, throwBall, strike, ball, out, win, lose, turn, tick }

extension on Sfx {
  String get file => switch (this) {
        Sfx.throwBall => 'throw',
        _ => name,
      };
}

/// 진동 세기.
enum Buzz { light, medium, heavy }

/// 효과음과 진동. 설정(효과음·진동 켜고 끄기)은 기기에 저장한다.
///
/// 실제 앱(main.dart → FourSApp)에서만 [start]하고, 그 전에는(테스트·스크린샷) 아무 소리도 내지 않는다.
class GameFx extends ChangeNotifier {
  GameFx._();

  static final instance = GameFx._();

  static const _soundKey = 'fx.sound';
  static const _vibrateKey = 'fx.vibrate';

  bool _started = false;
  bool _sound = true;
  bool _vibrate = true;
  final _players = <Sfx, AudioPlayer>{};
  Future<SharedPreferences> Function() _prefs = SharedPreferences.getInstance;

  bool get sound => _sound;
  bool get vibrate => _vibrate;

  Future<void> start({Future<SharedPreferences> Function()? prefs}) async {
    if (_started) return;
    _started = true;
    if (prefs != null) _prefs = prefs;
    try {
      final store = await _prefs();
      _sound = store.getBool(_soundKey) ?? true;
      _vibrate = store.getBool(_vibrateKey) ?? true;
      notifyListeners();
    } catch (_) {}
    try {
      // 아이폰 무음 모드를 따르고, 듣던 음악은 멈추지 않는다.
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(respectSilence: true, focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (_) {}
  }

  void setSound(bool on) {
    if (_sound == on) return;
    _sound = on;
    notifyListeners();
    _save(_soundKey, on);
  }

  void setVibrate(bool on) {
    if (_vibrate == on) return;
    _vibrate = on;
    notifyListeners();
    _save(_vibrateKey, on);
  }

  Future<void> _save(String key, bool value) async {
    try {
      await (await _prefs()).setBool(key, value);
    } catch (_) {}
  }

  /// 효과음 하나. 실패해도 조용히 넘어간다 (웹에서 아직 화면을 누르지 않았을 때 등).
  Future<void> play(Sfx sfx) async {
    if (!_started || !_sound) return;
    try {
      final player = _players[sfx] ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await player.stop();
      await player.play(AssetSource('sounds/${sfx.file}.wav'));
    } catch (_) {}
  }

  /// 판정 결과 소리: 4S면 정답, S가 있으면 스트라이크, B만 있으면 볼, 아니면 아웃.
  void result(GuessResult r) {
    if (r.isWin) {
      play(Sfx.win);
      buzz(Buzz.heavy);
    } else if (r.strikes > 0) {
      play(Sfx.strike);
    } else if (r.balls > 0) {
      play(Sfx.ball);
    } else {
      play(Sfx.out);
    }
  }

  void buzz(Buzz level) {
    if (!_started || !_vibrate || kIsWeb) return;
    switch (level) {
      case Buzz.light:
        HapticFeedback.lightImpact();
      case Buzz.medium:
        HapticFeedback.mediumImpact();
      case Buzz.heavy:
        HapticFeedback.heavyImpact();
    }
  }

  /// 테스트용: 처음 상태로.
  @visibleForTesting
  void reset() {
    _started = false;
    _sound = true;
    _vibrate = true;
    _prefs = SharedPreferences.getInstance;
  }
}
