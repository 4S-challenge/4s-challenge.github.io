/**
 * 사용 기록(익명). 날짜별 횟수만 쌓는다. 개인을 알아볼 정보는 받지 않는다.
 * 기기마다 앱이 만든 무작위 번호(did)는 "하루에 몇 대가 썼는지" 세는 데만 쓴다.
 * 모양은 오늘도 당구와 같다 (오상플레이 리포트 사이트가 그대로 읽는다).
 */
export const EVENTS = [
  'open', // 앱·페이지를 켬
  'game_start', // 게임 시작 (mode: solo/versus)
  'game_end', // 게임 끝 (mode: solo/versus, k: 걸린 시간 구간)
  'session_game', // 한 번 켜서 끝낸 n번째 판 (k: n, 10 이상은 10)
  'solo_tries', // 혼자 하기를 몇 번 만에 맞혔나 (k: 1~15, 15는 15번 이상)
  'solo_restart', // 혼자 하기 중간에 새로 시작 (k: 그때까지 던진 횟수)
  'rank_submit', // 혼자 하기 랭킹에 이니셜 등록
  'versus_room', // 대결 방에 들어감 (k: create/join/link)
  'versus_result', // 대결 결과 (k: win/lose)
  'watch', // 대결 관전 시작
  'share', // 공유 (mode: solo=결과 공유, versus=초대)
  'snow', // 눈 끄고 켜기 (mode: home/game/settings, k: on/off)
] as const;
export type EventName = (typeof EVENTS)[number];
const EVENT_SET = new Set<string>(EVENTS);
export const MAX_EVENTS = 60;

export interface IngestEvent {
  e: EventName;
  mode: string;
  game: string;
  k: string;
}
export interface IngestBatch {
  did: string;
  plat: string;
  ver: string;
  events: IngestEvent[];
}

const dim = (v: unknown, max = 16): string =>
  typeof v === 'string' && /^[A-Za-z0-9._-]*$/.test(v) ? v.slice(0, max) : '';

/** 들어온 기록을 검사한다. 모르는 이름·이상한 값은 버린다. */
export function parseBatch(body: unknown): IngestBatch | null {
  if (!body || typeof body !== 'object') return null;
  const b = body as Record<string, unknown>;
  const did = dim(b.did, 40);
  const plat = ['ios', 'android', 'web', 'pogl'].includes(b.plat as string) ? (b.plat as string) : '';
  if (!did || !plat || !Array.isArray(b.ev)) return null;
  const events: IngestEvent[] = [];
  for (const raw of b.ev.slice(0, MAX_EVENTS)) {
    if (!raw || typeof raw !== 'object') continue;
    const r = raw as Record<string, unknown>;
    if (typeof r.e !== 'string' || !EVENT_SET.has(r.e)) continue;
    events.push({ e: r.e as EventName, mode: dim(r.mode), game: dim(r.game, 4), k: dim(r.k) });
  }
  return { did, plat, ver: dim(b.ver) || '?', events };
}

/** 한국 시간 날짜 (YYYY-MM-DD) */
export function kstDay(now: number): string {
  return new Date(now + 9 * 3600_000).toISOString().slice(0, 10);
}
