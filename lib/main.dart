import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'ads/banner_ad.dart';
import 'app.dart';
import 'invite_link.dart';
import 'pogl.dart';

void main() {
  // Pogl은 게임을 iframe(srcdoc) 안에서 열어서 주소 바꾸기(history.replaceState)가 오류가 난다.
  // Pogl 빌드에서만 브라우저 주소를 건드리지 않게 한다.
  if (isPogl) setUrlStrategy(null);
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Pogl 빌드: 접근성(화면 읽기) 정보를 항상 켠다. Flutter는 화면을 shadow DOM 안의 캔버스에 그려서
  // 페이지에는 글자가 없는데, 접근성 정보를 켜면 버튼·글자가 페이지에 실제 요소로 생긴다.
  // 화면 낭독기 사용자에게도 도움이 되고, Pogl 자동 검사도 이걸 보고 화면이 그려졌는지 판단한다.
  if (isPogl) binding.ensureSemantics();
  // 앱에 넣은 Roboto 글꼴의 라이선스. 라이선스 목록을 열 때만 읽는다.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Roboto'], await rootBundle.loadString('assets/fonts/Roboto-OFL.txt'));
  });
  // 광고 SDK는 기다리지 않고 뒤에서 준비한다 (앱에서만, 웹은 아무것도 안 함).
  initAds();
  runApp(FourSApp(
    // 웹: 페이지 주소의 ?room= 을 읽는다.
    initialRoomCode: kIsWeb ? roomCodeFromUri(Uri.base) : null,
    // 앱: 초대 링크로 앱을 켰을 때와, 켜져 있는 동안 링크를 열었을 때 모두 이 스트림으로 들어온다.
    inviteLinks: kIsWeb ? null : AppLinks().uriLinkStream,
    seasonal: true,
  ));
}
