import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/four_s_api.dart';
import '../pogl.dart';

/// 한국 시간 기준 12월·1월·2월이면 겨울. 서버에 연결하지 못했을 때 쓴다.
bool isWinterDate(DateTime now) {
  final month = now.toUtc().add(const Duration(hours: 9)).month;
  return month == 12 || month == 1 || month == 2;
}

/// 겨울 테마 상태: 지금이 겨울인지(서버가 정함)와, 사용자가 고른 눈 내리기 설정.
///
/// - [season]: 서버의 GET /api/season (실패하면 기기 날짜)로 정한다. 3월 1일에 자동으로 꺼진다.
/// - [snowOn]: 눈 내리기 전체 (홈 ❄ 버튼, 설정).
/// - [gameSnowOn]: 게임 화면에서도 옅게 내릴지 (게임 화면 ❄ 버튼, 설정).
class WinterController extends ChangeNotifier {
  WinterController({
    this.api,
    DateTime Function()? now,
    Future<SharedPreferences> Function()? prefs,
  })  : _now = now ?? DateTime.now,
        _prefs = prefs ?? SharedPreferences.getInstance,
        _enabled = true {
    _season = isWinterDate(_now());
  }

  /// 겨울 테마를 아예 쓰지 않는 상태 (테스트, 스크린샷).
  WinterController.disabled()
      : api = null,
        _now = DateTime.now,
        _prefs = null,
        _enabled = false;

  static const _snowKey = 'winter.snow';
  static const _gameSnowKey = 'winter.gameSnow';

  final FourSApi? api;
  final DateTime Function() _now;
  final Future<SharedPreferences> Function()? _prefs;
  final bool _enabled;

  /// 눈 내리기 기본값. Pogl 빌드는 꺼 둔다 (자동 검사가 저절로 움직이는 눈과 조작 결과를 구분하지 못함).
  /// 이용자가 ❄ 버튼으로 켜면 그 설정이 저장된다.
  static const _snowDefault = !isPogl;

  bool _season = false;
  bool _snowOn = _snowDefault;
  bool _gameSnowOn = true;

  /// 지금이 겨울 테마 기간인지.
  bool get season => _enabled && _season;
  bool get snowOn => _snowOn;
  bool get gameSnowOn => _gameSnowOn;

  /// 홈 화면에 눈이 내리는지.
  bool get homeSnow => season && _snowOn;

  /// 게임 화면에 눈이 (옅게) 내리는지.
  bool get gameSnow => season && _snowOn && _gameSnowOn;

  /// 저장된 설정을 읽고 서버에 계절을 물어본다. 실패해도 조용히 넘어간다.
  Future<void> load() async {
    if (!_enabled) return;
    try {
      final prefs = await _prefs!();
      _snowOn = prefs.getBool(_snowKey) ?? _snowDefault;
      _gameSnowOn = prefs.getBool(_gameSnowKey) ?? true;
      notifyListeners();
    } catch (_) {
      // 저장소를 못 쓰면 기본값으로 둔다.
    }
    final client = api;
    if (client == null) return;
    try {
      final winter = await client.winterSeason();
      if (winter != _season) {
        _season = winter;
        notifyListeners();
      }
    } catch (_) {
      // 서버에 연결하지 못하면 기기 날짜로 정한 값을 그대로 쓴다.
    }
  }

  void setSnow(bool on) {
    if (_snowOn == on) return;
    _snowOn = on;
    notifyListeners();
    _save(_snowKey, on);
  }

  void setGameSnow(bool on) {
    if (_gameSnowOn == on) return;
    _gameSnowOn = on;
    notifyListeners();
    _save(_gameSnowKey, on);
  }

  /// 게임 화면의 ❄ 버튼. 눈 전체가 꺼져 있으면 둘 다 켜고, 아니면 게임 중 눈만 바꾼다.
  void toggleGameSnow() {
    if (!_snowOn) {
      setSnow(true);
      setGameSnow(true);
    } else {
      setGameSnow(!_gameSnowOn);
    }
  }

  Future<void> _save(String key, bool value) async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await (await prefs()).setBool(key, value);
    } catch (_) {
      // 저장에 실패해도 이번 실행 동안은 바뀐 값을 쓴다.
    }
  }
}

/// 위젯 트리 어디서든 겨울 테마 상태를 꺼내 쓰게 해준다.
class WinterScope extends InheritedNotifier<WinterController> {
  const WinterScope({super.key, required WinterController controller, required super.child})
      : super(notifier: controller);

  /// 없으면(테스트처럼 화면만 띄운 경우) null. 그때는 겨울 테마를 쓰지 않는다.
  static WinterController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WinterScope>()?.notifier;
}
