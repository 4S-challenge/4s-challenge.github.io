import { describe, expect, it } from 'vitest';
import { isAllowedOrigin, rankingSource } from '../src/origins';

const LIST =
  'https://4s-challenge.ohsangplay.com,https://4s-challenge.github.io,http://localhost,http://127.0.0.1,https://*.poglusercontent.com';

describe('허용 출처', () => {
  it('기존 출처는 그대로 통과한다', () => {
    expect(isAllowedOrigin('https://4s-challenge.ohsangplay.com', LIST)).toBe(true);
    expect(isAllowedOrigin('https://4s-challenge.github.io', LIST)).toBe(true);
    expect(isAllowedOrigin('http://localhost', LIST)).toBe(true);
    expect(isAllowedOrigin('http://localhost:4321', LIST)).toBe(true);
  });

  it('127.0.0.1:포트를 통과시킨다 (로컬 개발, Pogl 자동 검사)', () => {
    expect(isAllowedOrigin('http://127.0.0.1', LIST)).toBe(true);
    expect(isAllowedOrigin('http://127.0.0.1:45895', LIST)).toBe(true);
    expect(isAllowedOrigin('http://127.0.0.1.evil.com', LIST)).toBe(false);
    expect(isAllowedOrigin('http://127.0.0.1:80.evil.com', LIST)).toBe(false);
    expect(isAllowedOrigin('http://localhost.evil.com', LIST)).toBe(false);
  });

  it('Pogl 게임 주소(g-<id>.poglusercontent.com)를 통과시킨다', () => {
    expect(isAllowedOrigin('https://g-abc123.poglusercontent.com', LIST)).toBe(true);
    expect(isAllowedOrigin('https://G-ABC123.poglusercontent.com', LIST)).toBe(true);
  });

  it('비슷하지만 다른 주소는 막는다', () => {
    expect(isAllowedOrigin('https://poglusercontent.com', LIST)).toBe(false);
    expect(isAllowedOrigin('https://evilpoglusercontent.com', LIST)).toBe(false);
    expect(isAllowedOrigin('https://g-1.poglusercontent.com.evil.com', LIST)).toBe(false);
    expect(isAllowedOrigin('https://a.b.poglusercontent.com', LIST)).toBe(false);
    expect(isAllowedOrigin('http://g-1.poglusercontent.com', LIST)).toBe(false);
    expect(isAllowedOrigin('https://g-1.poglusercontent.com:8443', LIST)).toBe(false);
    expect(isAllowedOrigin('https://example.com', LIST)).toBe(false);
    expect(isAllowedOrigin('https://4s-challenge.ohsangplay.com.evil.com', LIST)).toBe(false);
    expect(isAllowedOrigin('null', LIST)).toBe(false);
  });

  it('목록이 비어 있으면 모두 막는다', () => {
    expect(isAllowedOrigin('https://4s-challenge.ohsangplay.com', undefined)).toBe(false);
    expect(isAllowedOrigin('https://g-1.poglusercontent.com', '')).toBe(false);
  });
});

describe('랭킹 기록 출처', () => {
  it('Origin 헤더로 웹과 Pogl을 나눈다 (보낸 값보다 우선)', () => {
    expect(rankingSource('https://g-abc123.poglusercontent.com', 'web')).toBe('pogl');
    expect(rankingSource('https://4s-challenge.ohsangplay.com', 'pogl')).toBe('web');
    expect(rankingSource('https://4s-challenge.ohsangplay.com', undefined)).toBe('web');
    expect(rankingSource('https://a.b.poglusercontent.com', 'pogl')).toBe('web');
  });

  it('Origin이 없으면 앱이 보낸 android/ios를 쓰고, 없으면 app', () => {
    expect(rankingSource(null, 'android')).toBe('android');
    expect(rankingSource(null, 'ios')).toBe('ios');
    expect(rankingSource(null, undefined)).toBe('app');
    expect(rankingSource(null, 'pogl')).toBe('app');
    expect(rankingSource(null, 42)).toBe('app');
  });
});
