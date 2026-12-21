import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/four_s_api.dart';
import '../pogl.dart';
import 'app_version.dart';

/// 사용 기록 (익명). 날짜별 횟수만 서버에 쌓는다.
///
/// 몇 대가 실제로 켜서 게임을 하는지, 혼자 하기·대결 비율, 몇 번 만에 맞히는지 같은 것을 보려고 쓴다.
/// 개인 정보는 보내지 않는다. 기기마다 무작위 번호(did) 하나만 두고 "하루에 몇 대" 세는 데만 쓴다.
/// 서버 모양은 오늘도 당구와 같아서 오상플레이 리포트 사이트(report.ohsangplay.com)가 그대로 읽는다.
///
/// 실제 앱(main.dart → FourSApp)에서만 [start]하고, 테스트에서는 아무것도 보내지 않는다.
class Analytics {
  Analytics._();

  static final instance = Analytics._();

  static const _didKey = 'track.did';
  static const _batchSize = 25;
  static const _maxPerRequest = 60;
  static const _flushDelay = Duration(seconds: 15);

  FourSApi? _api;
  bool _on = false;
  String _did = '';
  final _queue = <Map<String, String>>[];
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  int _sessionGames = 0;
  final _startedAt = <String, DateTime>{};

  @visibleForTesting
  List<Map<String, String>> get pending => List.unmodifiable(_queue);

  /// 기록을 켠다. 기기 번호를 읽거나 만들고, 실행(open)을 남긴다.
  Future<void> start(FourSApi api, {Future<SharedPreferences> Function()? prefs}) async {
    if (_on) return;
    _api = api;
    _on = true;
    track('open');
    _lifecycle = AppLifecycleListener(onHide: flush, onPause: flush, onDetach: flush);
    try {
      final store = await (prefs ?? SharedPreferences.getInstance)();
      var did = store.getString(_didKey) ?? '';
      if (did.isEmpty) {
        final rng = Random.secure();
        did = List.generate(24, (_) => rng.nextInt(36).toRadixString(36)).join();
        await store.setString(_didKey, did);
      }
      _did = did;
    } catch (_) {
      // 저장소를 못 쓰면 이번 실행에서만 쓰는 번호로 센다.
      _did = List.generate(24, (_) => Random().nextInt(36).toRadixString(36)).join();
    }
    _schedule();
  }

  /// 테스트용: 다시 처음 상태로.
  @visibleForTesting
  void reset() {
    _timer?.cancel();
    _lifecycle?.dispose();
    _lifecycle = null;
    _timer = null;
    _api = null;
    _on = false;
    _did = '';
    _queue.clear();
    _sessionGames = 0;
    _startedAt.clear();
  }

  static String get platform {
    if (isPogl) return 'pogl';
    if (kIsWeb) return 'web';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
  }

  /// 기록 하나를 남긴다. [mode]는 solo/versus 등, [k]는 이벤트마다 뜻이 다른 값.
  void track(String event, {String mode = '', Object? k}) {
    if (!_on) return;
    _queue.add({'e': event, 'mode': mode, 'k': k == null ? '' : '$k'});
    if (_queue.length >= _batchSize) {
      flush();
    } else {
      _schedule();
    }
  }

  /// 게임 시작 (mode: solo/versus). 이어서 한 판이면 [k]에 resume.
  void gameStarted(String mode, {String? k}) {
    if (!_on) return;
    _startedAt[mode] = DateTime.now();
    track('game_start', mode: mode, k: k);
  }

  /// 게임 끝. 걸린 시간 구간과, 이번 실행에서 몇 번째로 끝낸 판인지 남긴다.
  void gameEnded(String mode) {
    if (!_on) return;
    final t0 = _startedAt.remove(mode);
    final minutes = t0 == null ? 0.0 : DateTime.now().difference(t0).inSeconds / 60;
    track('game_end', mode: mode, k: durationBucket(minutes));
    _sessionGames++;
    track('session_game', mode: mode, k: min(10, _sessionGames));
  }

  static String durationBucket(double minutes) => minutes < 1
      ? 'lt1'
      : minutes < 3
          ? '1-3'
          : minutes < 5
              ? '3-5'
              : minutes < 10
                  ? '5-10'
                  : '10+';

  void _schedule() {
    _timer ??= Timer(_flushDelay, flush);
  }

  /// 쌓인 기록을 보낸다. 실패하면 버린다 (다시 보내지 않는다).
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    final api = _api;
    if (!_on || api == null || _queue.isEmpty) return;
    if (_did.isEmpty) {
      _schedule(); // 기기 번호를 아직 준비 중
      return;
    }
    while (_queue.isNotEmpty) {
      final take = min(_maxPerRequest, _queue.length);
      final batch = _queue.sublist(0, take);
      _queue.removeRange(0, take);
      try {
        await api.sendEvents({'did': _did, 'plat': platform, 'ver': kIsWeb ? 'web' : appVersion, 'ev': batch});
      } catch (_) {
        // 기록은 놓쳐도 괜찮다.
      }
    }
  }
}
