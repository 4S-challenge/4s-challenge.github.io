import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:four_s_challenge/analytics/analytics.dart';
import 'package:four_s_challenge/analytics/app_version.dart';
import 'package:four_s_challenge/api/four_s_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Analytics.instance.reset();
  });
  tearDown(Analytics.instance.reset);

  test('appVersion은 pubspec.yaml 버전과 같다', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*([^+\s]+)', multiLine: true).firstMatch(pubspec)!.group(1);
    expect(appVersion, version);
  });

  test('시작하지 않으면 아무것도 쌓지 않는다 (테스트·스크린샷)', () {
    Analytics.instance
      ..track('open')
      ..gameStarted('solo');
    expect(Analytics.instance.pending, isEmpty);
  });

  test('기록을 모아 기기 번호와 함께 보낸다', () async {
    final sent = <Map<String, dynamic>>[];
    final api = FourSApi(
      baseUrl: Uri.parse('https://example.test'),
      client: MockClient((req) async {
        sent.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response('{"ok":true}', 200);
      }),
    );
    final a = Analytics.instance;
    await a.start(api);
    a
      ..gameStarted('solo')
      ..gameEnded('solo')
      ..track('solo_tries', mode: 'solo', k: 7);
    await a.flush();

    expect(sent, hasLength(1));
    final body = sent.single;
    expect(body['did'], isA<String>());
    expect((body['did'] as String).length, 24);
    expect(body['plat'], isIn(['ios', 'android', 'web']));
    final names = [for (final e in body['ev'] as List) (e as Map)['e']];
    expect(names, ['open', 'game_start', 'game_end', 'session_game', 'solo_tries']);
    final end = (body['ev'] as List)[2] as Map;
    expect(end['mode'], 'solo');
    expect(end['k'], 'lt1');
    expect(a.pending, isEmpty);

    // 같은 기기는 다음 실행에도 같은 번호를 쓴다.
    final did = body['did'];
    a.reset();
    await a.start(api);
    await a.flush();
    expect(sent.last['did'], did);
  });

  test('보내기에 실패해도 오류 없이 넘어간다', () async {
    final api = FourSApi(
      baseUrl: Uri.parse('https://example.test'),
      client: MockClient((_) async => http.Response('nope', 500)),
    );
    await Analytics.instance.start(api);
    await Analytics.instance.flush();
    expect(Analytics.instance.pending, isEmpty);
  });

  test('걸린 시간 구간', () {
    expect(Analytics.durationBucket(0.5), 'lt1');
    expect(Analytics.durationBucket(2), '1-3');
    expect(Analytics.durationBucket(4), '3-5');
    expect(Analytics.durationBucket(7), '5-10');
    expect(Analytics.durationBucket(30), '10+');
  });
}
