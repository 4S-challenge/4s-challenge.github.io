"""flutter build web --dart-define=POGL=true 결과(build/pogl)를 Pogl 업로드용으로 다듬는다.

    python3 tool/make_pogl_build.py build/pogl

- index.html: <base> 제거(상대 주소), <html data-pogl-room="auto">, pogl-ready.js 연결
- flutter_bootstrap.js: CanvasKit을 CDN 대신 같이 올린 canvaskit/에서 읽고, 서비스 워커는 쓰지 않음
- 쓰지 않는 렌더러(skwasm·wimp 등)와 디버그 심볼, 오상플레이 사이트 전용 파일 삭제
- pogl/pogl.json, pogl/pogl-ready.js 복사
"""

import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# 오상플레이 사이트 전용이거나 Pogl에서 쓰지 않는 파일
REMOVE_FILES = [
    'app-ads.txt', 'privacy.html', 'support.html', 'terms.html', 'CNAME',
    'og-image.png', 'flutter_service_worker.js',
]


def main(out: Path) -> None:
    index = out / 'index.html'
    html = index.read_text(encoding='utf-8')
    html = re.sub(r'\s*<base href=[^>]*>', '', html)
    if 'data-pogl-room="auto"' not in html:
        html, n = re.subn(r'<html lang="ko">', '<html lang="ko" data-pogl-room="auto">', html)
        if n != 1:
            sys.exit('index.html에서 <html lang="ko">를 찾지 못했습니다')
    html, n = re.subn(
        r'(<script src="flutter_bootstrap.js" async></script>)',
        r'<script src="pogl-ready.js"></script>\n  \1',
        html,
    )
    if n != 1:
        sys.exit('index.html에서 flutter_bootstrap.js를 찾지 못했습니다')
    index.write_text(html, encoding='utf-8')

    bootstrap = out / 'flutter_bootstrap.js'
    js = bootstrap.read_text(encoding='utf-8')
    start = js.find('_flutter.loader.load(')
    if start < 0:
        sys.exit('flutter_bootstrap.js에서 _flutter.loader.load를 찾지 못했습니다')
    js = js[:start] + (
        '// Pogl: CanvasKit을 CDN 대신 같이 올린 파일에서 읽고, 서비스 워커는 쓰지 않는다.\n'
        '_flutter.loader.load({\n'
        '  config: { canvasKitBaseUrl: "canvaskit/" }\n'
        '});\n'
    )
    bootstrap.write_text(js, encoding='utf-8')

    canvaskit = out / 'canvaskit'
    for path in list(canvaskit.rglob('*')):
        if not path.exists():
            continue
        name = path.name
        if path.is_dir() and path.name != 'chromium':
            shutil.rmtree(path)
        elif path.is_file() and (name.endswith('.symbols') or name.startswith(('skwasm', 'wimp'))):
            path.unlink()
    for needed in ['canvaskit.js', 'canvaskit.wasm', 'chromium/canvaskit.js', 'chromium/canvaskit.wasm']:
        if not (canvaskit / needed).is_file():
            sys.exit(f'canvaskit/{needed}가 없습니다')

    for name in REMOVE_FILES:
        (out / name).unlink(missing_ok=True)

    shutil.copy(ROOT / 'pogl' / 'pogl.json', out / 'pogl.json')
    shutil.copy(ROOT / 'pogl' / 'pogl-ready.js', out / 'pogl-ready.js')

    files = sorted(p for p in out.rglob('*') if p.is_file())
    total = sum(p.stat().st_size for p in files)
    print(f'Pogl 빌드: 파일 {len(files)}개, {total / 1024 / 1024:.1f}MB')


if __name__ == '__main__':
    main(Path(sys.argv[1] if len(sys.argv) > 1 else 'build/pogl'))
