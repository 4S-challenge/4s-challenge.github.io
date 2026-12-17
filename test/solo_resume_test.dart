import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:four_s_challenge/api/four_s_api.dart';
import 'package:four_s_challenge/game/game_logic.dart';
import 'package:four_s_challenge/game/solo_game.dart';
import 'package:four_s_challenge/game/solo_save.dart';
import 'package:four_s_challenge/screens/home_screen.dart';
import 'package:four_s_challenge/screens/solo_play_screen.dart';
import 'package:four_s_challenge/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  GuessRecord rec(String g, int s, int b) => GuessRecord(guess: g, result: GuessResult(strikes: s, balls: b));

  group('저장 형식', () {
    test('오프라인 판을 저장했다 그대로 읽는다', () {
      final snap = SoloSnapshot(
        secret: '4725',
        startedAt: DateTime.fromMillisecondsSinceEpoch(1000),
        history: [rec('1234', 0, 2), rec('4790', 2, 0)],
      );
      final back = SoloSnapshot.fromJson(jsonDecode(jsonEncode(snap.toJson())))!;
      expect(back.secret, '4725');
      expect(back.gameId, isNull);
      expect(back.tries, 2);
      expect(back.history.last.result.strikes, 2);
      expect(back.startedAt.millisecondsSinceEpoch, 1000);
    });

    test('이상한 내용이나 이미 맞힌 판은 읽지 않는다', () {
      expect(SoloSnapshot.fromJson(null), isNull);
      expect(SoloSnapshot.fromJson({'v': 1, 'startedAt': 1, 'history': []}), isNull);
      expect(
        SoloSnapshot.fromJson({'v': 1, 'gameId': 'g', 'startedAt': 1, 'history': [['1123', 0, 0]]}),
        isNull,
      );
      expect(
        SoloSnapshot.fromJson({'v': 1, 'gameId': 'g', 'startedAt': 1, 'history': [['1234', 4, 0]]}),
        isNull,
      );
    });

    test('이어서 한 판은 같은 숫자로 계속 판정한다', () async {
      final game = SoloGame.resume(SoloSnapshot(
        secret: '4725',
        startedAt: DateTime.now(),
        history: [rec('1234', 0, 2)],
      ));
      expect(game.tries, 1);
      expect(game.isPlaying, isTrue);
      for (final d in '4725'.split('')) {
        game.press(d);
      }
      final r = await game.submit();
      expect(r!.isWin, isTrue);
      expect(game.tries, 2);
      expect(game.snapshot(), isNull);
    });
  });

  group('저장소', () {
    test('24시간이 지난 판은 이어하지 않고 지운다', () async {
      var now = DateTime(2026, 12, 17, 9);
      final store = SoloSaveStore(clock: () => now);
      await store.save(SoloSnapshot(secret: '4725', startedAt: now, history: [rec('1234', 0, 2)]));
      expect(await store.load(), isNotNull);
      now = now.add(const Duration(hours: 25));
      expect(await store.load(), isNull);
      now = DateTime(2026, 12, 17, 9);
      expect(await store.load(), isNull);
    });
  });

  group('화면', () {
    void usePhoneSize(WidgetTester tester) {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Widget host(Widget home) => ApiScope(api: null, child: MaterialApp(theme: buildAppTheme(), home: home));

    Future<void> throwGuess(WidgetTester tester, String digits) async {
      for (final d in digits.split('')) {
        await tester.tap(find.byKey(Key('key-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('key-submit')));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('던질 때마다 저장하고, 홈에서 이어서 하기를 고르면 그대로 돌아온다', (tester) async {
      usePhoneSize(tester);
      final store = SoloSaveStore();
      await tester.pumpWidget(host(SoloPlayScreen(game: SoloGame(secret: '4725'), store: store)));
      await throwGuess(tester, '1234');
      await throwGuess(tester, '5678');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      final saved = await tester.runAsync(store.load);
      expect(saved?.tries, 2);

      await tester.pumpWidget(host(const HomeScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('혼자 하기'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('solo-resume-sheet')), findsOneWidget);
      expect(find.text('2번 던졌어요'), findsOneWidget);

      await tester.tap(find.byKey(const Key('solo-resume')));
      await tester.pumpAndSettle();
      expect(find.text('2회'), findsOneWidget);
      expect(find.text('1234'), findsOneWidget);
      expect(find.byKey(const Key('solo-resumed-note')), findsOneWidget);
      // 이어서 맞히면 저장한 판이 지워진다.
      await throwGuess(tester, '4725');
      await tester.pump(const Duration(seconds: 1));
      expect(await tester.runAsync(store.load), isNull);
      await tester.pumpAndSettle();
    });

    testWidgets('홈에서 새로 시작을 고르면 하던 판을 지우고 0회부터', (tester) async {
      usePhoneSize(tester);
      SharedPreferences.setMockInitialValues({});
      final store = SoloSaveStore();
      await tester.runAsync(() => store.save(SoloSnapshot(
            secret: '4725',
            startedAt: DateTime.now(),
            history: [rec('1234', 0, 2)],
          )));
      await tester.pumpWidget(host(const HomeScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('혼자 하기'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('solo-fresh')));
      await tester.pumpAndSettle();
      expect(find.text('0회'), findsOneWidget);
      expect(await tester.runAsync(store.load), isNull);
    });

    testWidgets('하던 판이 없으면 선택 창 없이 바로 시작', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(host(const HomeScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('혼자 하기'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('solo-resume-sheet')), findsNothing);
      expect(find.text('0회'), findsOneWidget);
    });

    testWidgets('게임 중 새로 시작: 던진 게 있으면 묻고, 고르면 0회부터', (tester) async {
      usePhoneSize(tester);
      final store = SoloSaveStore();
      await tester.pumpWidget(host(SoloPlayScreen(game: SoloGame(secret: '4725'), store: store)));
      await throwGuess(tester, '1234');
      expect(find.text('1회'), findsOneWidget);

      await tester.tap(find.byKey(const Key('solo-restart')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('restart-dialog')), findsOneWidget);
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      expect(find.text('1회'), findsOneWidget);

      await tester.tap(find.byKey(const Key('solo-restart')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('restart-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('0회'), findsOneWidget);
      expect(find.text('1234'), findsNothing);
      expect(await tester.runAsync(store.load), isNull);

      // 안 던진 상태에서는 묻지 않는다.
      await tester.tap(find.byKey(const Key('solo-restart')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('restart-dialog')), findsNothing);
    });
  });
}
