import 'package:flutter/services.dart';

/// Android/iOS 앱: 시스템 클립보드.
Future<bool> copyText(String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    return true;
  } catch (_) {
    return false;
  }
}
