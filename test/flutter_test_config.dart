import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 모든 테스트: 기기 저장소(이어하기, 눈 설정 등)를 테스트마다 비운 메모리 저장소로 바꾼다.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  await testMain();
}
