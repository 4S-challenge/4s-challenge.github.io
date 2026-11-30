// 계절 테마(겨울 눈 내리기 등)를 켤지 정한다.
// 앱 업데이트 없이 서버에서 켜고 끌 수 있도록, 앱은 시작할 때 GET /api/season 을 물어본다.

export type WinterMode = 'auto' | 'on' | 'off';

export interface Season {
  /** 겨울 테마를 켤지 */
  winter: boolean;
}

const KST_OFFSET_MS = 9 * 60 * 60 * 1000;

/** 한국 시간 기준 12월·1월·2월이면 겨울. */
export function isWinterKst(now: Date): boolean {
  const month = new Date(now.getTime() + KST_OFFSET_MS).getUTCMonth() + 1;
  return month === 12 || month === 1 || month === 2;
}

/**
 * [mode]가 'on'·'off'면 날짜와 상관없이 그대로 따르고, 그 밖('auto'나 비어 있음)이면 날짜로 정한다.
 * 급하게 끄거나 켜야 할 때 wrangler.toml의 WINTER_MODE만 바꿔 배포하면 된다.
 */
export function currentSeason(now: Date, mode?: string): Season {
  const m = (mode ?? '').trim().toLowerCase();
  if (m === 'on') return { winter: true };
  if (m === 'off') return { winter: false };
  return { winter: isWinterKst(now) };
}
