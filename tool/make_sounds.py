"""효과음 만들기: python3 tool/make_sounds.py → assets/sounds/*.wav

외부 음원 없이 직접 합성한다 (저작권 걱정 없음). 22050Hz 모노 16비트, 모두 1초 이하.
"""
import math, os, struct, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds')


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, attack=0.005, release=0.08, sec=None):
    """짧게 올라갔다 지수로 사라지는 모양"""
    x = np.arange(n) / SR
    a = np.clip(x / attack, 0, 1)
    r = np.exp(-x / release)
    return a * r


def tone(freq, sec, release=0.1, shape='sine', vol=1.0):
    x = t(sec)
    if shape == 'sine':
        w = np.sin(2 * math.pi * freq * x)
    elif shape == 'tri':
        w = 2 / math.pi * np.arcsin(np.sin(2 * math.pi * freq * x))
    else:  # 부드러운 사각파 (홀수 배음 몇 개)
        w = sum(np.sin(2 * math.pi * freq * k * x) / k for k in (1, 3, 5)) * 0.8
    return w * env(len(x), release=release) * vol


def bell(freq, sec, release=0.25, vol=1.0):
    """종소리 느낌: 기본음 + 비정수 배음"""
    x = t(sec)
    w = (np.sin(2 * math.pi * freq * x) + 0.45 * np.sin(2 * math.pi * freq * 2.76 * x) * np.exp(-x / 0.08)
         + 0.25 * np.sin(2 * math.pi * freq * 5.4 * x) * np.exp(-x / 0.04))
    return w * env(len(x), attack=0.002, release=release) * vol


def seq(*parts):
    """(시작 초, 소리) 목록을 겹쳐 놓는다"""
    end = max(s + len(p) / SR for s, p in parts)
    out = np.zeros(int(SR * end) + 1)
    for s, p in parts:
        i = int(SR * s)
        out[i:i + len(p)] += p
    return out


def save(name, x, peak=0.7):
    x = x / max(1e-9, np.max(np.abs(x))) * peak
    fade = min(len(x), int(SR * 0.01))
    x[-fade:] *= np.linspace(1, 0, fade)
    data = (x * 32767).astype('<i2').tobytes()
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = np.random.default_rng(7)

    # 숫자 누름: 아주 짧고 작은 딸깍
    save('tap', tone(1800, 0.04, release=0.008, shape='tri'), peak=0.35)

    # 던지기: 바람 가르는 소리 (걸러낸 잡음이 위로 쓸려 올라감) + 끝의 톡
    n = int(SR * 0.16)
    noise = rng.standard_normal(n)
    sweep = np.cumsum(np.linspace(0.05, 0.45, n))
    whoosh = noise * (0.5 + 0.5 * np.sin(sweep)) * np.hanning(n)
    save('throw', seq((0, whoosh * 0.6), (0.11, tone(900, 0.06, release=0.02, shape='tri'))), peak=0.5)

    # 스트라이크: 밝은 두 음 종소리 (미→라)
    save('strike', seq((0, bell(1318.5, 0.35, 0.15)), (0.07, bell(1760, 0.45, 0.2))), peak=0.6)

    # 볼만: 낮은 블립 하나
    save('ball', seq((0, tone(660, 0.18, release=0.06, shape='tri')), (0.06, tone(880, 0.16, release=0.05, shape='tri') * 0.6)), peak=0.5)

    # 아웃: 둔탁하게 내려가는 소리
    x = t(0.28)
    f = 260 * np.exp(-x * 3)
    thud = np.sin(2 * math.pi * np.cumsum(f) / SR) * env(len(x), release=0.09)
    save('out', thud, peak=0.55)

    # 정답(4S): 도-미-솔-도 올라가는 팡파르 + 반짝이
    notes = [523.25, 659.25, 783.99, 1046.5]
    parts = [(i * 0.09, bell(f, 0.5, 0.18)) for i, f in enumerate(notes)]
    parts.append((0.36, tone(1046.5, 0.7, release=0.3, shape='sq') * 0.35))
    parts += [(0.4 + i * 0.06, bell(2093 * (1.12 ** i), 0.2, 0.06) * 0.25) for i in range(4)]
    save('win', seq(*parts), peak=0.7)

    # 대결 패배: 부드럽게 내려가는 두 음
    save('lose', seq((0, tone(392, 0.3, release=0.15, shape='tri')), (0.18, tone(311.1, 0.45, release=0.2, shape='tri'))), peak=0.5)

    # 내 차례: 딩-동
    save('turn', seq((0, bell(987.8, 0.4, 0.18)), (0.16, bell(1318.5, 0.5, 0.22))), peak=0.6)

    # 남은 10초: 시계 똑딱
    save('tick', seq((0, tone(2400, 0.03, release=0.006, shape='tri')), (0.002, tone(1200, 0.04, release=0.01))), peak=0.4)


if __name__ == '__main__':
    main()
