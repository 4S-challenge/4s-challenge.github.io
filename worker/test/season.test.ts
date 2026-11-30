import { describe, expect, it } from 'vitest';
import { currentSeason, isWinterKst } from '../src/season';

describe('겨울 테마 기간 (한국 시간 12월~2월)', () => {
  it('12월 1일 0시(한국 시간)부터 켜진다', () => {
    // 2026-12-01 00:00 KST = 2026-11-30 15:00 UTC
    expect(isWinterKst(new Date('2026-11-30T14:59:59Z'))).toBe(false);
    expect(isWinterKst(new Date('2026-11-30T15:00:00Z'))).toBe(true);
  });

  it('1월·2월에는 켜져 있다 (윤년 2월 29일 포함)', () => {
    expect(isWinterKst(new Date('2027-01-15T03:00:00Z'))).toBe(true);
    expect(isWinterKst(new Date('2028-02-29T14:00:00Z'))).toBe(true);
  });

  it('3월 1일 0시(한국 시간)에 꺼진다', () => {
    // 2027-03-01 00:00 KST = 2027-02-28 15:00 UTC
    expect(isWinterKst(new Date('2027-02-28T14:59:59Z'))).toBe(true);
    expect(isWinterKst(new Date('2027-02-28T15:00:00Z'))).toBe(false);
  });

  it('WINTER_MODE가 on/off면 날짜보다 우선한다', () => {
    const july = new Date('2027-07-01T00:00:00Z');
    const jan = new Date('2027-01-10T00:00:00Z');
    expect(currentSeason(july, 'on')).toEqual({ winter: true });
    expect(currentSeason(jan, 'OFF')).toEqual({ winter: false });
    expect(currentSeason(jan, 'auto')).toEqual({ winter: true });
    expect(currentSeason(july, undefined)).toEqual({ winter: false });
  });
});
