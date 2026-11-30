// 앱 아이콘 SVG 만들기: dart run tool/make_icon.dart
// 겨울 아이콘(12월~2월 배포용): dart run tool/make_icon.dart --winter
//
// 야구장 전광판처럼 LED 도트로 "4S"를 쓰고, 아래에 B·S·O 표시등을 둔다.
// 만든 SVG는 PNG로 바꿔 assets/icon/에 두고 flutter_launcher_icons로 각 플랫폼에 적용한다 (README 참고).
import 'dart:io';
import 'dart:math' as math;

const ground = '#0E2A22';
const board = '#08201A';
const line = '#2C5A4B';
const unlit = '#173A30';
const strike = '#F5B83D';
const ball = '#8FD3F4';
const out = '#E8836B';
const snow = '#F3F8FA';

// 5x7 도트 글꼴
const glyphs = {
  '4': ['00010', '00110', '01010', '10010', '11111', '00010', '00010'],
  'S': ['01111', '10000', '10000', '01110', '00001', '00001', '11110'],
};

/// [cx], [cy]를 가운데로 하는 도트 "4S"와 표시등. [pitch]는 도트 간격.
/// [mono]면 켜진 도트와 표시등만 한 색으로 그린다 (Android 테마 아이콘).
/// [winter]면 표시등이 눈송이가 되고, 4와 S 위에 눈이 얹히고, 빈 곳에 눈꽃이 날린다.
String scoreboard(double cx, double cy, double pitch, {bool mono = false, bool winter = false}) {
  final b = StringBuffer();
  const cols = 11; // 5 + 사이 1칸 + 5
  const rows = 7;
  final lampGap = pitch * 1.5;
  final lampR = pitch * 0.55;
  final height = rows * pitch + lampGap + lampR * 2;
  final left = cx - (cols - 1) * pitch / 2;
  final top = cy - height / 2 + pitch / 2;
  final r = pitch * 0.38;

  b.writeln('<g>');
  for (var row = 0; row < rows; row++) {
    for (var col = 0; col < cols; col++) {
      if (col == 5) continue;
      final glyph = glyphs[col < 5 ? '4' : 'S']!;
      final on = glyph[row][col < 5 ? col : col - 6] == '1';
      final x = left + col * pitch;
      final y = top + row * pitch;
      if (on) {
        if (!mono) {
          b.writeln('<circle cx="${x.toStringAsFixed(1)}" cy="${y.toStringAsFixed(1)}" r="${(r * 1.45).toStringAsFixed(1)}" fill="$strike" opacity="0.18"/>');
        }
        b.writeln('<circle cx="${x.toStringAsFixed(1)}" cy="${y.toStringAsFixed(1)}" r="${r.toStringAsFixed(1)}" fill="${mono ? '#FFFFFF' : strike}"/>');
      } else if (!mono) {
        b.writeln('<circle cx="${x.toStringAsFixed(1)}" cy="${y.toStringAsFixed(1)}" r="${(r * 0.8).toStringAsFixed(1)}" fill="$unlit"/>');
      }
    }
  }
  // B · S · O 표시등
  final lampY = top + (rows - 1) * pitch + lampGap + lampR;
  final lampStep = pitch * 2.2;
  final colors = [ball, strike, out];
  for (var i = 0; i < 3; i++) {
    final x = cx + (i - 1) * lampStep;
    if (winter) {
      b.write(flake(x, lampY, pitch * 0.75, mono ? '#FFFFFF' : colors[i], pitch * 0.225, glow: !mono, branches: true));
      continue;
    }
    if (!mono) {
      b.writeln('<circle cx="${x.toStringAsFixed(1)}" cy="${lampY.toStringAsFixed(1)}" r="${(lampR * 1.5).toStringAsFixed(1)}" fill="${colors[i]}" opacity="0.18"/>');
    }
    b.writeln('<circle cx="${x.toStringAsFixed(1)}" cy="${lampY.toStringAsFixed(1)}" r="${lampR.toStringAsFixed(1)}" fill="${mono ? '#FFFFFF' : colors[i]}"/>');
  }
  if (winter) {
    // 4와 S 맨 윗줄에 얹힌 눈
    final capY = top - pitch * 0.45;
    if (!mono) {
      b.writeln(snowCap(left + 3 * pitch - pitch * 0.45, left + 3 * pitch + pitch * 0.45, capY, pitch / 40));
      b.writeln(snowCap(left + 7 * pitch - pitch * 0.45, left + 10 * pitch + pitch * 0.45, capY, pitch / 40));
    }
    // 빈 곳에 날리는 눈꽃 (가운데 기준 위치·크기·굵기, 도트 간격 단위)
    const flakes = [
      [-5.5, -5.25, 0.575, 0.2],
      [0.0, -6.25, 0.425, 0.175],
      [6.6, -2.925, 0.5, 0.1875],
      [-6.0, 3.2, 0.525, 0.1875],
      [6.0, 3.0, 0.625, 0.2],
    ];
    for (final f in flakes) {
      b.write(flake(cx + f[0] * pitch, cy + f[1] * pitch, f[2] * pitch, mono ? '#FFFFFF' : snow, f[3] * pitch));
    }
  }
  b.writeln('</g>');
  return b.toString();
}

String _n(double v) => v.toStringAsFixed(1);

/// 6갈래 눈꽃. [branches]면 가지마다 작은 곁가지를 단다 (작은 크기에서는 곁가지 없이 굵게).
String flake(double cx, double cy, double r, String color, double width, {bool glow = false, bool branches = false}) {
  final d = StringBuffer();
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3 - math.pi / 2;
    d.write('M${_n(cx)} ${_n(cy)}L${_n(cx + math.cos(a) * r)} ${_n(cy + math.sin(a) * r)}');
    if (branches) {
      final bx = cx + math.cos(a) * r * 0.58;
      final by = cy + math.sin(a) * r * 0.58;
      final len = r * 0.32;
      for (final side in [-1, 1]) {
        final aa = a + side * math.pi / 4;
        d.write('M${_n(bx)} ${_n(by)}L${_n(bx + math.cos(aa) * len)} ${_n(by + math.sin(aa) * len)}');
      }
    }
  }
  final b = StringBuffer();
  if (glow) {
    b.writeln('<circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(r * 1.25)}" fill="$color" opacity="0.16"/>');
  }
  b.writeln('<path d="$d" stroke="$color" stroke-width="${_n(width)}" stroke-linecap="round" fill="none"/>');
  return b.toString();
}

/// [x1]~[x2] 위에 소복이 얹힌 눈. [k]는 도트 간격 40 기준 배율.
String snowCap(double x1, double x2, double y, double k) {
  final m = (x1 + x2) / 2;
  String p(double x, double y) => '${_n(x)} ${_n(y)}';
  return '<path d="M${p(x1 - 6 * k, y + 4 * k)} '
      'C${p(x1 - 8 * k, y - 14 * k)} ${p(x1 + 6 * k, y - 22 * k)} ${p(x1 + 18 * k, y - 18 * k)} '
      'C${p(m - 10 * k, y - 30 * k)} ${p(m + 10 * k, y - 26 * k)} ${p(x2 - 18 * k, y - 20 * k)} '
      'C${p(x2 - 2 * k, y - 22 * k)} ${p(x2 + 10 * k, y - 10 * k)} ${p(x2 + 6 * k, y + 4 * k)} '
      'C${p(x2 - 10 * k, y - 2 * k)} ${p(x1 + 10 * k, y - 2 * k)} ${p(x1 - 6 * k, y + 4 * k)} Z" fill="$snow"/>';
}

String svg(String body, {int size = 1024}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $size $size" width="$size" height="$size">\n$body</svg>\n';

void main(List<String> args) {
  final out = Directory('assets/icon')..createSync(recursive: true);
  if (args.contains('--winter')) {
    _winter(out);
    return;
  }

  // iOS·웹·기본 아이콘: 꽉 찬 배경 + 전광판 판
  final full = StringBuffer()
    ..writeln('<rect width="1024" height="1024" fill="$ground"/>')
    ..writeln('<rect x="96" y="96" width="832" height="832" rx="120" fill="$board" stroke="$line" stroke-width="16"/>')
    ..write(scoreboard(512, 512, 62));
  File('${out.path}/icon.svg').writeAsStringSync(svg(full.toString()));

  // Android 적응형 아이콘 앞면: 투명 배경, 가운데 안전 영역(지름 66%) 안에만 그림
  File('${out.path}/icon_foreground.svg').writeAsStringSync(svg(scoreboard(512, 512, 40)));

  // Android 13+ 테마 아이콘: 모양(알파)만 쓰므로 켜진 도트와 표시등만
  File('${out.path}/icon_monochrome.svg').writeAsStringSync(svg(scoreboard(512, 512, 40, mono: true)));

  // 웹 파비콘
  File('web/favicon.svg').writeAsStringSync(svg(full.toString()));
}

/// 겨울 아이콘: iOS·Android가 같은 그림을 쓰도록 테두리 없이 그린다 (웹 파비콘은 그대로).
void _winter(Directory out) {
  // iOS·기본 아이콘: Android 적응형 아이콘에서 보이는 가운데 부분(2/3)을 꽉 차게 키운 것과 같다.
  final full = StringBuffer()
    ..writeln('<rect width="1024" height="1024" fill="$board"/>')
    ..write(scoreboard(512, 512, 60, winter: true));
  File('${out.path}/icon.svg').writeAsStringSync(svg(full.toString()));
  File('${out.path}/icon_foreground.svg').writeAsStringSync(svg(scoreboard(512, 512, 40, winter: true)));
  File('${out.path}/icon_monochrome.svg')
      .writeAsStringSync(svg(scoreboard(512, 512, 40, mono: true, winter: true)));
}
