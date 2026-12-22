# Pogl 업로드

4S 챌린지 웹 버전을 [Pogl](https://pogl.com)에도 올린다. 기존 웹(4s-challenge.ohsangplay.com)과 Android·iOS 앱은 그대로 둔다.

## Pogl 빌드가 기존 웹과 다른 점

`flutter build web --dart-define=POGL=true`일 때만 바뀐다 (`lib/pogl.dart`). 다른 빌드에는 영향이 없다.

| 항목 | 기존 웹·앱 | Pogl 빌드 |
| --- | --- | --- |
| 개인정보처리방침 버튼 (홈, 설정) | 있음 | 숨김 (Pogl은 새 창을 막고, Pogl 방침이 적용됨) |
| 결과 공유 | 글 + 오상플레이 링크 | 글만 |
| 대결 초대 | 방 코드 복사 + 초대 링크 | 방 코드 복사만 |
| 사용 기록 플랫폼 | web / android / ios | pogl |
| 광고 | 웹에는 원래 없음 | 없음 |

랭킹과 대결 서버는 같이 쓴다. 랭킹 화면도 하나로 보인다.

## 서버

- `worker/wrangler.toml`의 `ALLOWED_ORIGINS`에 `https://*.poglusercontent.com`을 넣었다. Pogl은 게임마다 `g-<id>.poglusercontent.com`에서 실행한다. `*`는 하위 도메인 한 칸만 허용한다 (`worker/src/origins.ts`).
- 랭킹 기록마다 출처(`source`)를 저장한다: `web`, `pogl`, `android`, `ios`, `app`(출처를 안 보내는 예전 앱), `unknown`(이 칸을 만들기 전 기록). 웹·Pogl은 브라우저가 붙이는 Origin 헤더로 정하고, 앱은 보낸 값을 쓴다. 화면에는 보이지 않는다.
  - 출처별로 보기: `wrangler d1 execute DB --remote --command "SELECT source, COUNT(*) FROM rankings GROUP BY source"`
  - 나중에 Pogl 랭킹을 따로 보여주려면 `GET /api/rankings`에 출처 조건을 넣으면 된다.

## 빌드 받기

`main`에 머지되면 두 곳에 올라간다.

- **`pogl-dist` 브랜치**: 빌드 결과만 있는 브랜치 (매번 덮어씀). `git clone -b pogl-dist --depth 1 …`으로 받아 그대로 올린다.
- GitHub **Actions → CI & Deploy → Artifacts**의 `pogl-web-<번호>` (30일 보관).

- `tool/make_pogl_build.py`가 다듬는다: `<html data-pogl-room="auto">`, `<base>` 제거(상대 주소), CanvasKit을 CDN 대신 같이 올린 `canvaskit/`에서 읽기, 서비스 워커 끔, 안 쓰는 렌더러·디버그 심볼·사이트 전용 파일 삭제, `pogl/pogl.json`·`pogl/pogl-ready.js` 복사.
- `pogl-ready.js`: Flutter 첫 화면이 그려지면 Pogl에 플레이 영역 등록 + "플레이 가능" 알림 (안 하면 Pogl이 로딩 화면을 10초 띄움).
- Pogl은 게임을 iframe(srcdoc) 안에서 열어 `history.replaceState`가 오류가 나므로, Pogl 빌드는 `setUrlStrategy(null)`로 주소를 건드리지 않는다 (`lib/main.dart`).
- Flutter(CanvasKit)는 캔버스를 `flt-glass-pane`의 shadow DOM 안에 그려서, Pogl 자동 검사가 "화면에 그려진 것이 없음"으로 본다. Pogl 빌드는 접근성 정보(`ensureSemantics`)를 항상 켜서 버튼·글자가 페이지에 실제 요소로 생기게 하고, `pogl-ready.js`는 shadow DOM 안의 실제 캔버스를 등록한다.
- Pogl 자동 검사는 조작(터치·키보드) 반응을 확인한다. 홈 화면은 메뉴라서, Pogl 빌드는 "혼자 하기" 버튼에 `data-pogl-card="start"`를 붙여(`pogl-ready.js`, 접근성 표시 `pogl-start`) 검사가 그 버튼으로 게임에 들어가게 한다. 또 저절로 움직이는 눈과 조작 결과를 구분하지 못해, Pogl 빌드는 눈 내리기 기본값을 꺼 둔다(이용자가 ❄로 켤 수 있음).
- Pogl 자동 검사는 `http://127.0.0.1:<포트>`에서 게임을 연다. 서버 `ALLOWED_ORIGINS`에 `http://127.0.0.1`을 넣어 둔 이유.

## 올리기 (Pogl MCP)

1. AI에 MCP 서버 `https://mcp.pogl.com/mcp`를 추가하고 Pogl 계정으로 로그인한다. Claude Code: `claude mcp add --transport http pogl https://mcp.pogl.com/mcp`
2. `get_started`로 계약(pogl.json 형식 포함)을 읽는다.
3. `create_game`으로 gameId를 받고, `upload_files`로 폴더 전체를 올린다. 이후 업데이트도 같은 gameId.
4. `get_status`, `get_screenshots`로 자동 검사 결과를 본다. 콘솔 오류가 있으면 통과하지 못한다.
5. 통과한 버전은 비공개로 대기한다. 스튜디오나 `publish`로 게시한다.

MCP 업로드·업데이트는 AI 크레딧을 쓰지 않는다 (Pogl 개발자 문서, 2026년 12월 기준). 크레딧은 Pogl AI에 수정을 맡길 때만 쓴다.

## 참고

- 개발자 문서: https://pogl.com/developers
- 업로드 조건·제한: https://pogl.com/ko/developers/upload (파일당 50MB, 전체 500MB, 첫 화면 10MB·JS 5MB 넘으면 경고만)
- 지원 안 됨: WebRTC P2P, 직접 마이크, 팝업·새 창(팝업 로그인 포함)
- 나중에 해볼 것: 초대는 `pogl.shell.invite()`(Pogl 초대 시트)로 바꿀 수 있다.

## Pogl 게임

- gameId: `bf4cd381-575e-4fe2-8a99-b9a45ea4d3f4` (스튜디오 https://pogl.com/experiences/bf4cd381-575e-4fe2-8a99-b9a45ea4d3f4). 업데이트는 항상 이 gameId로.
- 파일은 `upload_files`에서 `pogl:large-file`로 보내고, 받은 PUT 주소로 올린 뒤 같은 요청을 다시 보낸다.
