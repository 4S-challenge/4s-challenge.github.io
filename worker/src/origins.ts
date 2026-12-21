/**
 * 웹 출처(Origin) 허용 목록 검사.
 *
 * ALLOWED_ORIGINS는 쉼표로 이은 목록이다. 항목 모양은 세 가지:
 * - `https://4s-challenge.ohsangplay.com` : 정확히 같은 출처만
 * - `http://localhost` : 포트가 붙은 localhost도 (개발용)
 * - `https://*.poglusercontent.com` : 그 도메인의 하위 도메인 한 칸 (Pogl은 게임마다 g-<id>.poglusercontent.com)
 */
export function isAllowedOrigin(origin: string, allowedList: string | undefined): boolean {
  const allowed = (allowedList ?? '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  return allowed.some((entry) => matchesEntry(origin, entry));
}

function matchesEntry(origin: string, entry: string): boolean {
  if (origin === entry) return true;
  if (entry.endsWith('://localhost') && origin.startsWith(`${entry}:`)) return true;

  const wildcard = /^(https?):\/\/\*\.([a-z0-9.-]+)$/i.exec(entry);
  if (!wildcard) return false;
  const [, scheme, domain] = wildcard;
  let url: URL;
  try {
    url = new URL(origin);
  } catch {
    return false;
  }
  if (url.protocol !== `${scheme.toLowerCase()}:` || url.port !== '' || origin.toLowerCase() !== url.origin) return false;
  const suffix = `.${domain.toLowerCase()}`;
  const host = url.hostname;
  if (!host.endsWith(suffix)) return false;
  // 하위 도메인 한 칸만 (a.b.poglusercontent.com은 안 됨)
  const label = host.slice(0, -suffix.length);
  return /^[a-z0-9-]+$/.test(label);
}

/** 랭킹 기록의 출처. 화면에는 보이지 않고, 어디서 온 기록인지 나중에 나눠 보려고 저장한다. */
export type RankingSource = 'web' | 'pogl' | 'android' | 'ios' | 'app';

const POGL_ORIGIN = /^https:\/\/[a-z0-9-]+\.poglusercontent\.com$/;

/**
 * 출처는 브라우저가 붙이는 Origin 헤더로 먼저 정한다 (앱이 보낸 값보다 믿을 만하다).
 * - Pogl 게임 주소 → pogl, 그 밖의 웹 주소 → web
 * - Origin이 없으면 네이티브 앱. 앱이 보낸 android/ios를 쓰고, 예전 버전처럼 안 보냈으면 app.
 */
export function rankingSource(origin: string | null, claimed: unknown): RankingSource {
  if (origin) return POGL_ORIGIN.test(origin.toLowerCase()) ? 'pogl' : 'web';
  return claimed === 'android' || claimed === 'ios' ? claimed : 'app';
}
