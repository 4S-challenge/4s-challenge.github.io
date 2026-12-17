import 'dart:async';

import 'package:flutter/material.dart';

import 'analytics/analytics.dart';
import 'api/four_s_api.dart';
import 'invite_link.dart';
import 'screens/home_screen.dart';
import 'settings/game_fx.dart';
import 'screens/versus_lobby_screen.dart';
import 'theme/app_theme.dart';
import 'winter/winter_controller.dart';

class FourSApp extends StatefulWidget {
  const FourSApp({super.key, this.api, this.initialRoomCode, this.inviteLinks, this.seasonal = false});

  /// 테스트에서 넘기는 서버 클라이언트. 없으면 빌드 설정(API_BASE_URL)을 따른다.
  final FourSApi? api;

  /// 초대 링크로 들어온 방 코드 (웹).
  final String? initialRoomCode;

  /// 앱으로 들어오는 초대 링크 (Android App Links / iOS Universal Links).
  final Stream<Uri>? inviteLinks;

  /// 계절 테마(겨울 눈 내리기 등)와 아이콘 변경 안내를 쓸지. 실제 앱(main.dart)만 켠다.
  final bool seasonal;

  @override
  State<FourSApp> createState() => _FourSAppState();
}

class _FourSAppState extends State<FourSApp> {
  late final FourSApi? _api = widget.api ?? FourSApi.fromEnvironment();
  late final WinterController _winter =
      widget.seasonal ? (WinterController(api: _api)..load()) : WinterController.disabled();
  final _navigator = GlobalKey<NavigatorState>();
  StreamSubscription<Uri>? _links;

  @override
  void initState() {
    super.initState();
    _links = widget.inviteLinks?.listen(_onInviteLink);
    // 사용 기록(익명)은 실제 앱에서만 남긴다.
    final api = _api;
    if (widget.seasonal && api != null) Analytics.instance.start(api);
    if (widget.seasonal) GameFx.instance.start();
  }

  @override
  void dispose() {
    _links?.cancel();
    _winter.dispose();
    super.dispose();
  }

  void _onInviteLink(Uri uri) {
    final code = roomCodeFromUri(uri);
    if (code == null) return;
    // 앱을 막 켰을 때는 화면이 아직 없으니 첫 화면이 그려진 뒤에 연다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = _navigator.currentState;
      if (navigator == null) return;
      navigator.popUntil((route) => route.isFirst);
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => VersusLobbyScreen(initialCode: code)),
      );
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  Widget build(BuildContext context) {
    return ApiScope(
      api: _api,
      child: WinterScope(
        controller: _winter,
        child: MaterialApp(
          navigatorKey: _navigator,
          title: '4S 챌린지 - 숫자야구',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: HomeScreen(
            initialRoomCode: widget.initialRoomCode,
            showIconNotice: widget.seasonal,
          ),
        ),
      ),
    );
  }
}
