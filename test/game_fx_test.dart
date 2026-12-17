import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:four_s_challenge/screens/home_screen.dart';
import 'package:four_s_challenge/settings/game_fx.dart';
import 'package:four_s_challenge/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    AppFonts.useGoogleFonts = false;
    GameFx.instance.reset();
  });
  tearDown(GameFx.instance.reset);

  test('효과음·진동 설정은 다음 실행에도 남는다', () async {
    final fx = GameFx.instance;
    await fx.start();
    expect(fx.sound, isTrue);
    expect(fx.vibrate, isTrue);
    fx
      ..setSound(false)
      ..setVibrate(false);
    await Future<void>.delayed(Duration.zero);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('fx.sound'), isFalse);
    expect(prefs.getBool('fx.vibrate'), isFalse);

    fx.reset();
    await fx.start();
    expect(fx.sound, isFalse);
    expect(fx.vibrate, isFalse);
  });

  testWidgets('설정 창에서 효과음을 끈다', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const HomeScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-settings')));
    await tester.pumpAndSettle();
    expect(find.text('효과음'), findsOneWidget);
    expect(find.text('진동'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-sound')));
    await tester.pumpAndSettle();
    expect(GameFx.instance.sound, isFalse);
  });
}
