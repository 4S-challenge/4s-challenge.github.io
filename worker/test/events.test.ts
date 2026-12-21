import { describe, expect, it } from 'vitest';
import { kstDay, parseBatch, MAX_EVENTS } from '../src/events';

describe('사용 기록 검사', () => {
  it('정상 기록을 받는다', () => {
    const b = parseBatch({
      did: 'abc123',
      plat: 'ios',
      ver: '1.0.3',
      ev: [{ e: 'game_start', mode: 'solo' }, { e: 'versus_result', mode: 'versus', k: 'win' }],
    });
    expect(b?.events).toEqual([
      { e: 'game_start', mode: 'solo', game: '', k: '' },
      { e: 'versus_result', mode: 'versus', game: '', k: 'win' },
    ]);
  });
  it('모르는 이름·이상한 값은 버린다', () => {
    const b = parseBatch({ did: 'abc', plat: 'web', ver: '<x>', ev: [{ e: 'hack' }, { e: 'open', k: 'a b' }, 'x'] });
    expect(b?.ver).toBe('?');
    expect(b?.events).toEqual([{ e: 'open', mode: '', game: '', k: '' }]);
  });
  it('Pogl 빌드의 플랫폼(pogl)도 받는다', () => {
    expect(parseBatch({ did: 'a', plat: 'pogl', ev: [] })?.plat).toBe('pogl');
  });
  it('기기 번호·플랫폼이 없으면 받지 않는다', () => {
    expect(parseBatch({ plat: 'ios', ev: [] })).toBeNull();
    expect(parseBatch({ did: 'a', plat: 'pc', ev: [] })).toBeNull();
    expect(parseBatch(null)).toBeNull();
  });
  it('한 번에 너무 많이 보내면 잘라서 받는다', () => {
    const b = parseBatch({ did: 'a', plat: 'android', ev: Array.from({ length: 200 }, () => ({ e: 'open' })) });
    expect(b?.events.length).toBe(MAX_EVENTS);
  });
  it('날짜는 한국 시간 기준', () => {
    expect(kstDay(Date.UTC(2026, 11, 1, 15, 30))).toBe('2026-12-02');
    expect(kstDay(Date.UTC(2026, 11, 1, 14, 59))).toBe('2026-12-01');
  });
});
