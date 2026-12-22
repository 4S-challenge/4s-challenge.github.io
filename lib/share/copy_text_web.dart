import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// 웹: 다른 출처 iframe(Pogl 등) 안에서는 navigator.clipboard가 막혀 있을 수 있어
/// execCommand('copy')를 먼저 쓴다. 클릭 직후에만 되므로 그 앞에 await를 두지 않는다.
Future<bool> copyText(String text) async {
  if (_inFrame()) {
    if (_execCopy(text)) return true;
    return _writeText(text);
  }
  if (await _writeText(text)) return true;
  return _execCopy(text);
}

bool _inFrame() {
  try {
    return web.window.self != web.window.top;
  } catch (_) {
    return true;
  }
}

Future<bool> _writeText(String text) async {
  try {
    await web.window.navigator.clipboard.writeText(text).toDart;
    return true;
  } catch (_) {
    return false;
  }
}

/// 잠깐 만든 입력칸의 글을 골라 복사한다.
bool _execCopy(String text) {
  try {
    final document = web.document;
    final body = document.body;
    if (body == null) return false;
    final previous = document.activeElement;
    // readOnly: 휴대폰에서 화면 키보드가 뜨지 않게.
    final area = web.HTMLTextAreaElement()
      ..value = text
      ..readOnly = true;
    area.style
      ..position = 'fixed'
      ..top = '0'
      ..left = '0'
      ..opacity = '0';
    body.appendChild(area);
    try {
      area.focus(web.FocusOptions(preventScroll: true));
      area.select();
      // iOS 사파리는 select()만으로는 골라지지 않는다.
      area.setSelectionRange(0, text.length);
      return (document as JSObject).callMethod<JSBoolean>('execCommand'.toJS, 'copy'.toJS).toDart;
    } finally {
      area.remove();
      if (previous != null && previous.isA<web.HTMLElement>()) {
        (previous as web.HTMLElement).focus(web.FocusOptions(preventScroll: true));
      }
    }
  } catch (_) {
    return false;
  }
}
