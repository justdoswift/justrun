#!/usr/bin/env python3
"""程序生成芯片音效，避免引入外部素材。

用法：python3 tools/make_sfx.py
输出：assets/audio/*.wav（22050Hz、16-bit、单声道）
"""

import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio"
SR = 22050


def tone(freq, dur, vol=0.35, kind="square", f1=None, attack=0.004, decay=1.0, tremolo=0.0):
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / max(1, n - 1)
        f = freq if f1 is None else freq + (f1 - freq) * t
        phase += f / SR
        if kind == "square":
            v = 1.0 if (phase % 1.0) < 0.5 else -1.0
        elif kind == "triangle":
            v = 4.0 * abs((phase % 1.0) - 0.5) - 1.0
        else:
            v = math.sin(phase * math.tau)
        env = min(1.0, i / max(1.0, SR * attack)) * (1.0 - t) ** decay
        if tremolo:
            env *= 0.6 + 0.4 * math.sin(i / SR * math.tau * 18.0)
        out.append(v * vol * env)
    return out


def noise(dur, vol=0.3, decay=1.6, smooth=0.7):
    n = int(SR * dur)
    rnd = random.Random(int(dur * 10000))
    out = []
    last = 0.0
    for i in range(n):
        t = i / max(1, n - 1)
        v = rnd.uniform(-1.0, 1.0)
        last = last * smooth + v * (1.0 - smooth)
        out.append(last * vol * (1.0 - t) ** decay)
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out


def seq(*parts):
    out = []
    for p in parts:
        out.extend(p)
    return out


def silence(dur):
    return [0.0] * int(SR * dur)


def write(name, data):
    OUT.mkdir(parents=True, exist_ok=True)
    peak = max(1e-6, max(abs(v) for v in data))
    scale = min(1.0, 0.9 / peak)
    frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v * scale)) * 32767)) for v in data)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(frames)
    return name


def main():
    # 脚步：闷一点的低频噪声，别抢戏
    write("step", mix(noise(0.05, 0.18, decay=3.0, smooth=0.85), tone(90, 0.04, 0.12, "triangle")))
    # 开门：低频下滑 + 门轴噪声
    write("door", mix(tone(95, 0.18, 0.25, "triangle", f1=55), noise(0.10, 0.10, decay=2.0, smooth=0.8)))
    # 捡东西 / 硬币
    write("pickup", seq(tone(880, 0.05, 0.25), tone(1320, 0.07, 0.25)))
    write("coin", seq(tone(988, 0.05, 0.28), tone(1319, 0.10, 0.28)))
    # 街机开机 / 上机
    write("arcade", seq(tone(523, 0.06, 0.22), tone(659, 0.06, 0.22), tone(784, 0.06, 0.22), tone(1046, 0.10, 0.22)))
    # 娃娃机：机械嗡鸣
    write("claw", mix(tone(110, 0.30, 0.18, "square", tremolo=1.0), noise(0.30, 0.06, decay=1.0, smooth=0.9)))
    # 被抓：下行警报
    write("caught", seq(tone(440, 0.10, 0.30), tone(330, 0.10, 0.30), tone(220, 0.22, 0.30, decay=0.6)))
    # 敲门 / 查隔间
    write("knock", seq(tone(80, 0.05, 0.35, "triangle"), silence(0.08), tone(80, 0.05, 0.35, "triangle"), silence(0.08), tone(80, 0.05, 0.35, "triangle")))
    # 躲着时的心跳
    write("heartbeat", seq(tone(55, 0.09, 0.30, "triangle"), silence(0.10), tone(50, 0.08, 0.22, "triangle")))
    # UI：移动、确认、错误
    write("blip", tone(1200, 0.02, 0.16))
    write("confirm", seq(tone(880, 0.04, 0.22), tone(1320, 0.06, 0.22)))
    write("wrong", tone(140, 0.18, 0.26, "square", decay=0.8))
    # 洗脸 / 洗手
    write("wash", noise(0.35, 0.20, decay=1.2, smooth=0.75))
    # 藏货 / 铁皮
    write("stash", mix(tone(300, 0.06, 0.22), noise(0.05, 0.12, decay=2.5, smooth=0.6)))
    print("sfx done")


if __name__ == "__main__":
    main()
