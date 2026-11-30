import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:four_s_challenge/api/four_s_api.dart';
import 'package:four_s_challenge/game/solo_game.dart';
import 'package:four_s_challenge/screens/home_screen.dart';
import 'package:four_s_challenge/screens/solo_play_screen.dart';
import 'package:four_s_challenge/theme/app_theme.dart';
import 'package:four_s_challenge/winter/winter_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_server.dart';

void main() {
  setUp(() {
    AppFonts.useGoogleFonts = false;
    SharedPreferences.setMockInitialValues({});
  });

  DateTime kst(int y, int m, int d, [int h = 0]) => DateTime.utc(y, m, d, h).subtract(const Duration(hours: 9));

  group('겨울 기간 (기기 날짜, 한국 시간)', () {
    test('12월 1일부터 2월 말일까지', () {
      expect(isWinterDate(kst(2026, 11, 30, 23)), isFalse);
      expect(isWinterDate(kst(2026, 12, 1)), isTrue);
      expect(isWinterDate(kst(2027, 2, 28, 23)), isTrue);
      expect(isWinterDate(kst(2027, 3, 1)), isFalse);
    });
  });

  group('WinterController', () {
    test('겨울이 아니면 눈 설정과 상관없이 꺼져 있다', () {
      final c = WinterController(now: () => kst(2027, 4, 1));
      expect(c.season, isFalse);
      expect(c.homeSnow, isFalse);
      expect(c.gameSnow, isFalse);
    });

    test('서버가 겨울이 끝났다고 하면 기기 날짜보다 서버를 따른다', () async {
      final server = FakeServer()..winter = false;
      final c = WinterController(api: server.api, now: () => kst(2027, 1, 10));
      expect(c.season, isTrue);
      await c.load();
      expect(c.season, isFalse);
    });

    test('서버에 연결하지 못하면 기기 날짜로 정한다', () async {
      final server = FakeServer()..offline = true;
      final c = WinterController(api: server.api, now: () => kst(2027, 1, 10));
      await c.load();
      expect(c.season, isTrue);
    });

    test('게임 ❄ 버튼: 눈이 꺼져 있으면 둘 다 켜고, 아니면 게임 중 눈만 바꾼다', () async {
      final c = WinterController(now: () => kst(2026, 12, 24));
      await c.load();
      expect(c.gameSnow, isTrue);
      c.toggleGameSnow();
      expect(c.gameSnow, isFalse);
      expect(c.homeSnow, isTrue);
      c.setSnow(false);
      c.toggleGameSnow();
      expect(c.homeSnow, isTrue);
      expect(c.gameSnow, isTrue);
    });

    test('끄고 켠 설정은 다음 실행에도 남는다', () async {
      final first = WinterController(now: () => kst(2026, 12, 24));
      await first.load();
      first.setSnow(false);
      first.setGameSnow(false);
      await Future<void>.delayed(Duration.zero);

      final next = WinterController(now: () => kst(2026, 12, 25));
      await next.load();
      expect(next.snowOn, isFalse);
      expect(next.gameSnowOn, isFalse);
    });
  });

  group('화면', () {
    void usePhoneSize(WidgetTester tester) {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Widget host(Widget home, WinterController winter, {FourSApi? api}) => ApiScope(
          api: api,
          child: WinterScope(
            controller: winter,
            child: MaterialApp(theme: buildAppTheme(), home: home),
          ),
        );

    testWidgets('홈: 겨울이면 ❄ 버튼으로 눈을 끄고, 설정에서 다시 켠다', (tester) async {
      usePhoneSize(tester);
      final winter = WinterController(now: () => kst(2026, 12, 24));
      await winter.load();
      await tester.pumpWidget(host(const HomeScreen(), winter));
      await tester.pump();

      expect(find.byKey(const Key('home-snow')), findsOneWidget);
      await tester.tap(find.byKey(const Key('home-snow')));
      await tester.pump();
      expect(winter.snowOn, isFalse);

      await tester.tap(find.byKey(const Key('home-settings')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('눈 내리기'), findsOneWidget);
      expect(find.text('게임 중에도 눈'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings-snow')));
      await tester.pump();
      expect(winter.snowOn, isTrue);
    });

    testWidgets('홈: 겨울이 아니면 ❄ 버튼과 눈 설정이 없다', (tester) async {
      usePhoneSize(tester);
      final winter = WinterController(now: () => kst(2027, 5, 5));
      await tester.pumpWidget(host(const HomeScreen(), winter));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home-snow')), findsNothing);
      await tester.tap(find.byKey(const Key('home-settings')));
      await tester.pumpAndSettle();
      expect(find.text('눈 내리기'), findsNothing);
      expect(find.text('게임 규칙'), findsWidgets);
    });

    testWidgets('혼자 하기: 겨울에 맞히면 "4S!" 연출 뒤 결과 화면으로 간다', (tester) async {
      usePhoneSize(tester);
      final winter = WinterController(now: () => kst(2026, 12, 24));
      await winter.load();
      await tester.pumpWidget(host(SoloPlayScreen(game: SoloGame(secret: '4725')), winter));
      await tester.pump();

      expect(find.byKey(const Key('game-snow')), findsOneWidget);
      for (final d in '4725'.split('')) {
        await tester.tap(find.byKey(Key('key-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('key-submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('4S!'), findsOneWidget);
      expect(find.text('1번 만에 정답'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('4S!'), findsNothing);
    });
  });
}
