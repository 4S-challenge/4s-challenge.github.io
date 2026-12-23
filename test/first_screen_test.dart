import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 첫 화면이 빨리, 비어 있지 않게 뜨도록 넣은 설정이 빠지지 않았는지 확인한다.
void main() {
  test('index.html에 로딩 화면과 제거 코드가 있고, Flutter 스크립트보다 먼저다', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html, contains('<div id="boot" role="status">'));
    expect(html, contains('불러오는 중…'));
    expect(html, contains('평소보다 오래 걸려요. 계속 안 뜨면 새로고침해 주세요'));
    expect(html, contains("addEventListener('flutter-first-frame'"));
    expect(html, contains('boot.remove()'));
    // Pogl 빌드는 pogl-ready.js를 flutter_bootstrap.js 앞에 넣는다. 로딩 화면 제거가 그보다 먼저 등록돼야 한다.
    expect(html.indexOf('boot.remove()'), lessThan(html.indexOf('<script src="flutter_bootstrap.js" async></script>')));
  });

  test('Roboto 400·500·700과 라이선스가 앱에 들어 있다', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- family: Roboto'));
    expect(pubspec, contains('- assets/fonts/Roboto-OFL.txt'));
    for (final name in ['Regular.ttf', 'Medium.ttf', 'Bold.ttf', 'OFL.txt']) {
      expect(File('assets/fonts/Roboto-$name').existsSync(), isTrue, reason: name);
    }
    for (final name in ['Regular', 'Medium', 'Bold']) {
      expect(pubspec, contains('- asset: assets/fonts/Roboto-$name.ttf'));
    }
  });
}
