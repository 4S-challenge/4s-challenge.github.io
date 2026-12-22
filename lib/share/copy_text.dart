import 'copy_text_native.dart' if (dart.library.js_interop) 'copy_text_web.dart' as platform;

/// [text]를 클립보드에 복사한다. 성공하면 true. 예외는 던지지 않는다.
///
/// 웹에서는 버튼을 누른 그 순간에만 복사할 수 있으니 이 앞에 await를 두지 않는다.
Future<bool> copyText(String text) => platform.copyText(text);
