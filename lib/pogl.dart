/// Pogl(pogl.com)에 올리는 웹 빌드인지.
///
/// `flutter build web --dart-define=POGL=true`로 빌드할 때만 켜진다. 기존 웹·Android·iOS 빌드는 항상 false라 바뀌는 것이 없다.
///
/// Pogl 빌드에서는
/// - 오상플레이 사이트로 나가는 링크(개인정보처리방침, 초대 링크, 결과 공유 링크)를 숨긴다.
///   Pogl은 새 창·팝업을 막고, 개인정보처리방침은 Pogl 것이 적용된다.
/// - 대결 초대는 방 코드만 보여준다.
/// - 사용 기록의 플랫폼을 `pogl`로 보낸다.
library;

const isPogl = bool.fromEnvironment('POGL');
