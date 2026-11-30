# 4S 챌린지 - 숫자야구

숨겨진 네 자리 숫자를 추리하는 숫자야구 게임. Flutter 하나로 웹과 Android/iOS 앱을 함께 만듭니다.

- 웹: https://4s-challenge.ohsangplay.com
- 개인정보처리방침: https://4s-challenge.ohsangplay.com/privacy.html (`web/privacy.html`, 스토어 등록에 이 주소를 씀)
- 예전 주소 `https://4s-challenge.github.io`는 GitHub가 새 주소로 자동으로 넘겨준다.

### 도메인 (4s-challenge.ohsangplay.com)

웹은 GitHub Pages에서 그대로 호스팅하고, 주소만 Cloudflare에서 산 `ohsangplay.com`의 하위 도메인으로 쓴다.

1. Cloudflare 대시보드 → `ohsangplay.com` → **DNS → 레코드 추가**: 유형 `CNAME`, 이름 `4s-challenge`, 대상 `4s-challenge.github.io`, **프록시 상태: DNS 전용(회색 구름)**. 주황 구름(프록시)이면 GitHub가 HTTPS 인증서를 발급하지 못한다.
2. GitHub 저장소 **Settings → Pages → Custom domain**에 `4s-challenge.ohsangplay.com` 저장 → 인증서가 나오면 **Enforce HTTPS** 켜기. (Actions로 배포하므로 `CNAME` 파일은 필요 없다.)
3. (권장) GitHub 조직 **Settings → Pages → Verified domains**에 `ohsangplay.com`을 추가하고 안내하는 TXT 레코드를 DNS에 넣는다. 다른 사람이 이 도메인을 자기 Pages에 연결하지 못하게 막는다.

## 규칙

- 비밀 숫자는 서로 다른 숫자 4개 (0으로 시작 가능)
- **S(스트라이크)**: 숫자와 자리가 모두 맞음 · **B(볼)**: 숫자는 있지만 자리가 다름 · **OUT**: 맞는 숫자 없음
- 4S면 정답. 횟수 제한 없이 몇 번 만에 맞혔는지 기록
- 정답을 맞히면 영문 대문자 3글자 이니셜로 랭킹 등록 (적은 시도 → 짧은 시간 순)

## 현재 상태

| 기능 | 상태 |
| --- | --- |
| 혼자 하기 (횟수 제한 없음, 서버 판정 / 오프라인 시 기기 판정) | ✅ |
| 결과 화면 · 결과 복사 | ✅ |
| 랭킹 등록 (이니셜 3글자) · 랭킹 보기 | ✅ — Cloudflare Workers + D1 (`worker/`) |
| 웹 키보드 입력 (숫자, Backspace, Enter) | ✅ |
| 친구와 대결 (온라인 1:1, 방 코드·초대 링크) | ✅ — Cloudflare Durable Objects + WebSocket |

## 구조

```
lib/
  main.dart, app.dart
  invite_link.dart    # 초대 링크(?room=CODE)에서 방 코드 꺼내기 (웹 주소·앱 링크 공통)
  api/four_s_api.dart # 랭킹·대결 서버 클라이언트
  versus/             # 친구와 대결: 서버 상태 모델, WebSocket 연결·재접속
  game/
    game_logic.dart   # 판정·검증·비밀 숫자 생성 (순수 로직)
    solo_game.dart    # 혼자 하기 상태 (ChangeNotifier)
  screens/            # 홈, 혼자 하기, 결과, 랭킹, 대결 로비·대결방
  theme/app_theme.dart
  widgets/common.dart # 전광판 숫자, S/B/OUT 배지, 버튼, 규칙 시트
test/                 # 로직·상태·위젯 테스트
web/                  # 웹 진입점
worker/               # Cloudflare Worker 랭킹 서버 (TypeScript + D1)
```

## 랭킹 서버 (Cloudflare)

혼자 하기의 비밀 숫자와 판정은 서버에서만 처리합니다. 그래서 기기에서 결과를 조작해 랭킹에 올릴 수 없습니다. 서버에 연결할 수 없으면 기기에서 판정하는 오프라인 모드로 진행하고, 이때는 랭킹에 등록할 수 없습니다.

| API | 설명 |
| --- | --- |
| `POST /api/solo/start` | 새 게임. 서버가 비밀 숫자를 만든다 |
| `POST /api/solo/guess` | `{gameId, guess}` 판정. 맞히면 걸린 시간 반환 |
| `POST /api/rankings` | `{gameId, initials}` 정답 맞힌 게임만, 한 번만, 24시간 안에 등록 |
| `GET /api/rankings?limit=50` | 랭킹 목록 |

## 친구와 대결

- 번갈아 한 번씩 던지고, 상대 숫자를 먼저 4S로 맞히면 승리. 차례당 30초, 넘기면 차례가 넘어감
- 각자 상대가 맞힐 비밀 숫자를 직접 정함 (서버만 알고, 끝난 뒤 공개)
- 방 만들기 → 4글자 방 코드 또는 초대 링크(`https://4s-challenge.ohsangplay.com/?room=CODE`)로 입장
- 대결 중 나가면 기권패. 연결이 끊기면 자동으로 다시 연결하고 게임을 이어감
- 끝난 뒤 둘 다 '한 판 더'를 누르면 선공을 바꿔 새 판

| API | 설명 |
| --- | --- |
| `POST /api/versus/rooms` | 방 만들기 → `{code}` |
| `GET /api/versus/rooms/{code}/ws?name=AAA[&playerId=…]` | 방 WebSocket. 서버 → `welcome`, `state`, `error` / 앱 → `setSecret`, `guess`, `rematch`, `leave` |

방 하나가 Durable Object 하나이고, 방 규칙은 `worker/src/versus.ts`(순수 로직, 단위 테스트), 연결·저장·타이머는 `worker/src/room.ts`에 있습니다.

### 처음 한 번 설정

GitHub에 Cloudflare 시크릿 두 개만 넣으면 됩니다. 나머지(D1 데이터베이스 생성, 마이그레이션, Worker 배포, 웹에 서버 주소 연결)는 `main`에 배포될 때 GitHub Actions가 자동으로 합니다.

1. Cloudflare 대시보드 → 오른쪽 위 프로필 → **My Profile → API Tokens → Create Token**
   - **Edit Cloudflare Workers** 템플릿 선택 → 권한에 **Account · D1 · Edit** 추가
   - Account Resources: 사용할 계정, Zone Resources: All zones (도메인을 안 쓰면 그대로)
2. Cloudflare 대시보드 **Workers & Pages** 화면 오른쪽의 **Account ID** 복사
3. GitHub 저장소 **Settings → Secrets and variables → Actions → New repository secret**
   - `CLOUDFLARE_API_TOKEN`: 1번 토큰
   - `CLOUDFLARE_ACCOUNT_ID`: 2번 ID
4. **Actions → CI & Deploy → Run workflow**(main) 실행 또는 `main`에 머지

같은 Cloudflare 계정을 다른 프로젝트와 함께 써도 됩니다. Worker(`four-s-challenge-api`)와 D1(`four-s-challenge`)은 이름으로 분리되고, 토큰은 프로젝트별로 따로 만드는 것을 권장합니다.

**서버 주소**: `https://api.ohsangplay.com/4s` — 오상플레이 공용 API 도메인을 앱마다 경로로 나눠 쓴다(`worker/wrangler.toml`의 `routes`, `/4s`는 `worker/src/routing.ts`가 떼고 처리). Cloudflare DNS에 `api` AAAA `100::`(프록시됨) 레코드가 있어야 한다. 앱(`config/prod.json`)과 웹 빌드가 이 주소를 쓴다.

예전 주소 `https://four-s-challenge-api.shark-keeper.workers.dev`는 **처음 출시된 앱(Android 빌드 93, iOS 1.0)이 쓰므로 켜 둔다**(`workers_dev = true`). 새 주소가 들어간 업데이트가 나가고 대부분 업데이트한 뒤에 끈다. 그 전에 Cloudflare 계정의 workers.dev 이름을 바꾸면 그 앱들이 오프라인이 된다.

저장소 변수 `API_BASE_URL`을 넣으면 웹 빌드는 그 값을 우선 사용합니다.

## 로컬 실행

```bash
flutter pub get
flutter run -d chrome     # 웹
flutter test
```

## 앱 (Android/iOS)

- 패키지 ID: `com.ohsang.play.fourschallenge` (Android·iOS 공통, 스토어에 올린 뒤에는 바꿀 수 없음)
- 홈 화면 이름: `4S 챌린지`
- 스토어 출시 준비(등록 정보, 등급, 개인정보, 출시 순서): [docs/STORE.md](docs/STORE.md)
- 광고: 홈·결과·랭킹·대결 대기/결과 화면 맨 아래 AdMob 배너 (`lib/ads/`). 실제 AdMob ID(Android·iOS), 설정과 app-ads.txt는 [docs/STORE.md](docs/STORE.md#3-1-광고-admob-하단-배너)

앱에는 서버 주소가 빌드할 때 들어갑니다. 주소는 `config/prod.json`에 있고, 앱을 빌드·실행할 때는 항상 이 파일을 넘깁니다.

```bash
flutter run --dart-define-from-file=config/prod.json
flutter build appbundle --dart-define-from-file=config/prod.json   # Android (Play 스토어)
flutter build ipa --dart-define-from-file=config/prod.json         # iOS (macOS에서)
```

Android 릴리스 빌드는 `API_BASE_URL`이 없으면 실패하도록 막아 두었습니다(`android/app/build.gradle.kts`). 실수로 오프라인 앱을 스토어에 올리지 않기 위해서입니다. 디버그 빌드는 주소 없이도 됩니다(오프라인 모드).

### Android 서명 (업로드 키)

Play 스토어에는 **업로드 키**로 서명한 AAB를 올리고, Google이 실제 배포용 키(앱 서명 키)로 다시 서명합니다(Play 앱 서명). 업로드 키는 잃어버려도 Play Console에서 재설정할 수 있지만, 번거로우니 백업해 두세요.

1. 업로드 키 만들기 (한 번만, 저장소 밖에 보관)

   ```bash
   keytool -genkeypair -v -keystore upload-keystore.jks -storetype PKCS12 \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

   `keytool`은 Android Studio에 들어 있습니다 (Windows: `C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`). 키스토어 파일과 비밀번호는 비밀번호 관리자 등 안전한 곳에 백업합니다.

2. GitHub 저장소 **Settings → Secrets and variables → Actions → New repository secret**

   | 시크릿 | 값 |
   | --- | --- |
   | `ANDROID_KEYSTORE_BASE64` | 키스토어 파일을 base64로 바꾼 값. macOS/Linux: `base64 -i upload-keystore.jks`, Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))` |
   | `ANDROID_KEYSTORE_PASSWORD` | 키스토어 비밀번호 |
   | `ANDROID_KEY_ALIAS` | `upload` |
   | `ANDROID_KEY_PASSWORD` | 키 비밀번호 (PKCS12면 키스토어 비밀번호와 같음) |

3. `main`에 머지되면 GitHub Actions의 **Build Android app bundle**이 서명된 AAB를 만들어 실행 결과 페이지의 **Artifacts**(`app-release-<번호>`)에 30일 동안 올려 둡니다. 이 파일을 Play Console에 올립니다. 버전 코드는 Actions 실행 번호라 실행할 때마다 커집니다.

로컬에서 서명하려면 `android/key.properties`를 만듭니다 (`.gitignore`에 있어 커밋되지 않음).

```properties
storeFile=C:/keys/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

`key.properties`가 없으면 릴리스 빌드도 디버그 키로 서명되고, 그 AAB는 Play 스토어에 올릴 수 없습니다.

### 앱 아이콘

전광판 LED 도트로 쓴 "4S"와 B·S·O 표시등. 원본은 `tool/make_icon.dart`가 만드는 SVG(`assets/icon/`)이고, 여기서 PNG를 만든 뒤 `flutter_launcher_icons`(설정은 `pubspec.yaml`)로 Android(적응형·테마 아이콘 포함), iOS, 웹에 적용합니다.

```bash
dart run tool/make_icon.dart        # assets/icon/*.svg, web/favicon.svg
# 각 SVG를 1024×1024 PNG로 저장 (예: Chrome 헤드리스, 투명 배경)
chrome --headless=new --default-background-color=00000000 --window-size=1024,1024 \
  --screenshot=assets/icon/icon.png assets/icon/icon.svg   # icon_foreground, icon_monochrome도 같게
dart run flutter_launcher_icons
```

#### 겨울 아이콘 (12월~2월)

겨울 업데이트에는 `dart run tool/make_icon.dart --winter`로 만든 겨울 아이콘(표시등이 눈송이, 4·S 위에 눈, 날리는 눈꽃)을 넣습니다. iOS와 Android가 같은 그림을 쓰도록 테두리가 없고, 웹 파비콘은 바꾸지 않습니다. 3월 업데이트에서 `dart run tool/make_icon.dart`(옵션 없이)로 원래 아이콘을 다시 만들어 넣고, `lib/winter/winter_controls.dart`의 `appIconVariant`를 `'default'`로 바꿉니다. 앱은 아이콘이 바뀐 뒤 처음 켤 때 한 번 안내 창을 띄우고(`assets/icon/notice.png`도 같은 그림으로 바꾸기), Play 스토어 등록 아이콘은 `store/icon-512.png`로 직접 바꿉니다.

`flutter_launcher_icons` 실행 후 두 가지를 되돌려야 합니다.
- `ios/Runner.xcodeproj/project.pbxproj`의 `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS`가 `AppIcon`으로 바뀜 → `git checkout -- ios/Runner.xcodeproj/project.pbxproj`
- `web/manifest.json`을 다시 써서 `favicon.svg` 항목과 들여쓰기가 사라짐 → 아이콘 목록만 남기고 되돌리기

### 겨울 테마

12월 1일부터 2월 말일(한국 시간)까지 화면 뒤로 눈이 내리고(홈은 보통, 게임 화면은 아주 옅게), 전광판 위에 눈이 쌓이고, 혼자 하기에서 맞히면 눈송이가 퍼지는 "4S!" 연출이 나옵니다. 코드는 `lib/winter/`에 있습니다.

- 기간은 서버 `GET /api/season`(`worker/src/season.ts`)이 정하고, 서버에 연결하지 못하면 기기 날짜로 정합니다. 3월 1일이 되면 업데이트 없이 꺼집니다.
- 급하게 끄거나 켜려면 `worker/wrangler.toml`의 `WINTER_MODE`를 `off`/`on`으로 바꿔 배포합니다(평소에는 `auto`).
- 사용자는 홈 오른쪽 위 ❄(눈 전체), 게임 화면 ❄(게임 중 눈만), 홈 왼쪽 위 톱니 → 설정에서 끄고 켤 수 있고, 설정은 기기에 저장됩니다.

### 초대 링크로 앱 열기 (App Links / Universal Links)

초대 링크 `https://4s-challenge.ohsangplay.com/?room=CODE`를 누르면, 앱이 설치된 기기에서는 앱의 대결 화면이 방 코드가 채워진 채로 열립니다. 앱이 없거나 아래 설정 전이면 지금처럼 웹이 열립니다. 링크 처리는 `lib/invite_link.dart`, `lib/app.dart`(`app_links` 패키지)에 있습니다.

Android·iOS가 "이 도메인은 이 앱 것"이라고 확인하려면 웹에 검증 파일이 있어야 합니다. 두 파일은 `main` 배포 때 CI가 저장소 변수로 만듭니다(**Settings → Secrets and variables → Actions → Variables**).

| 변수 | 값 | 만들어지는 파일 |
| --- | --- | --- |
| `ANDROID_CERT_SHA256` | Play Console → 앱 → **테스트 및 출시 → 설정 → 앱 서명**의 SHA-256 인증서 지문. 업로드 키 지문도 쉼표로 이어 붙이면 직접 설치한 빌드에서도 동작 | `/.well-known/assetlinks.json` |
| `APPLE_TEAM_ID` | Apple Developer → **Membership details**의 Team ID (10글자) | `/.well-known/apple-app-site-association` |

변수를 넣은 뒤 `main`에 배포하고 확인합니다.

- Android: `https://4s-challenge.ohsangplay.com/.well-known/assetlinks.json` 이 열리는지, 기기에서 `adb shell pm get-app-links com.ohsang.play.fourschallenge` 결과가 `verified`인지
- iOS: `https://app-site-association.cdn-apple.com/a/v1/4s-challenge.ohsangplay.com` 에서 Apple이 파일을 가져갔는지 (반영까지 최대 하루)

Android는 경로 `/`만 앱으로 받으므로 `/privacy.html` 같은 다른 페이지는 브라우저로 열립니다. iOS는 `?room=`이 붙은 링크만 앱으로 엽니다.

## 배포

`main`에 머지되면 GitHub Actions가 분석 → 테스트 → `flutter build web` → GitHub Pages 배포를 진행합니다. PR에서는 배포 없이 분석·테스트·빌드만 확인합니다.

처음 한 번은 저장소 **Settings → Pages → Build and deployment → Source**를 **GitHub Actions**로 설정해야 합니다.
