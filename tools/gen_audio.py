#!/usr/bin/env python3
"""Sons provisórios sintetizados (sem samples externos, sem voz).

Gera em audio/*.wav: loop de propulsor, ignição, tiro, impacto, faísca,
passo, pouso e clique de UI. 22.050 Hz, mono, 16-bit.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")
os.makedirs(OUT, exist_ok=True)
random.seed(7)


def write(name, samples):
    path = os.path.join(OUT, name)
    with wave.open(path, "w") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        frames = bytearray()
        for s in samples:
            v = int(max(-1.0, min(1.0, s)) * 32000)
            frames += struct.pack("<h", v)
        f.writeframes(bytes(frames))
    print(f"[audio] {name}: {len(samples)/RATE:.2f}s {os.path.getsize(path)//1024} kB")


def env(i, n, attack=0.01, release=0.6):
    a = int(n * attack) or 1
    r = int(n * release) or 1
    if i < a:
        return i / a
    if i > n - r:
        return max(0.0, (n - i) / r)
    return 1.0


def noise():
    return random.uniform(-1.0, 1.0)


def lowpass(samples, alpha=0.25):
    out = []
    prev = 0.0
    for s in samples:
        prev = prev + alpha * (s - prev)
        out.append(prev)
    return out


def thruster_loop(dur=2.0):
    n = int(RATE * dur)
    raw = []
    for i in range(n):
        t = i / RATE
        rumble = math.sin(2 * math.pi * 58 * t) * 0.35
        whine = math.sin(2 * math.pi * 212 * t) * 0.12
        air = noise() * 0.55
        raw.append(rumble + whine + air)
    filtered = lowpass(raw, 0.10)
    # loop contínuo: crossfade das pontas
    fade = int(RATE * 0.06)
    for i in range(fade):
        k = i / fade
        filtered[i] = filtered[i] * k + filtered[n - fade + i] * (1 - k)
    return [s * 0.8 for s in filtered[: n - fade]]


def thruster_start(dur=0.45):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        k = min(1.0, i / (n * 0.3))
        sweep = 90 + 260 * k
        s = math.sin(2 * math.pi * sweep * t) * 0.5 + noise() * 0.35 * k
        out.append(s * env(i, n, 0.02, 0.5))
    return out


def shot(dur=0.16):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        s = math.sin(2 * math.pi * (900 - 2600 * t) * t) * 0.55
        s += noise() * 0.5
        out.append(s * env(i, n, 0.005, 0.85))
    return out


def impact(dur=0.28):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        s = math.sin(2 * math.pi * 70 * t) * 0.85
        s += noise() * 0.35 * math.exp(-12 * t)
        out.append(s * env(i, n, 0.004, 0.7))
    return out


def spark(dur=0.20):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        s = noise() * (0.8 if random.random() > 0.55 else 0.15)
        s += math.sin(2 * math.pi * 3200 * t) * 0.1
        out.append(s * env(i, n, 0.002, 0.9))
    return out


def step(dur=0.13):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        s = noise() * 0.5
        out.append(s * env(i, n, 0.01, 0.8))
    return lowpass(out, 0.35)


def land(dur=0.5):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        s = math.sin(2 * math.pi * 52 * t) * 0.7 + noise() * 0.3 * math.exp(-8 * t)
        out.append(s * env(i, n, 0.005, 0.75))
    return out


def short(dur=0.55):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        tt = i / RATE
        e = env(i, n, 0.004, 0.35)
        buzz = 0.6 if (int(tt * 90) % 2 == 0) else 0.15
        s = (noise() * 0.8 + math.sin(2 * math.pi * 60 * tt) * 0.5) * buzz * e
        s += math.sin(2 * math.pi * (900 - 600 * tt) * tt) * 0.25 * e
        out.append(max(-1.0, min(1.0, s * 0.85)))
    return out


def phone(dur=0.62):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        tt = i / RATE
        e = env(i, n, 0.01, 0.25)
        vib = 1.0 if (math.sin(2 * math.pi * 22 * tt) > -0.2 and tt < 0.34) else 0.0
        s = (math.sin(2 * math.pi * 520 * tt) * 0.35 + math.sin(2 * math.pi * 780 * tt) * 0.18) * vib * e
        out.append(s * 0.8)
    return out


def audio_hum(dur=4.0):
    """Zumbido de poste/transformador: 60 Hz + harmônicos + ruído baixo."""
    n = int(RATE * dur)
    out = []
    for i in range(n):
        tt = i / RATE
        e = 0.5 + 0.5 * math.sin(2 * math.pi * 0.25 * tt)
        s = (math.sin(2 * math.pi * 60 * tt) * 0.22
             + math.sin(2 * math.pi * 120 * tt) * 0.10
             + math.sin(2 * math.pi * 240 * tt) * 0.05
             + noise() * 0.012) * e
        out.append(s * 0.5)
    return out


def audio_wind(dur=6.0):
    """Vento de rua: ruído filtrado, bem lento."""
    n = int(RATE * dur)
    raw = [noise() for _ in range(n)]
    lp = lowpass(raw, 0.02)
    out = []
    for i in range(n):
        tt = i / RATE
        e = 0.45 + 0.35 * math.sin(2 * math.pi * 0.11 * tt) + 0.2 * math.sin(2 * math.pi * 0.27 * tt)
        out.append(lp[i] * e * 0.22)
    return out


def carpass(dur=3.0):
    """Carro passando ao longe: quem passa com doppler grosseiro."""
    n = int(RATE * dur)
    raw = [noise() for _ in range(n)]
    lp = lowpass(raw, 0.12)
    out = []
    for i in range(n):
        tt = i / RATE
        x = tt / dur
        swell = math.sin(math.pi * x) ** 2
        f = 90 - 40 * x
        s = lp[i] * 0.5 + math.sin(2 * math.pi * f * tt) * 0.25
        out.append(s * swell * 0.35)
    return out


def siren(dur=5.0):
    """Sirene distante: duas notas, muito baixa e abafada."""
    n = int(RATE * dur)
    out = []
    for i in range(n):
        tt = i / RATE
        f = 520 if int(tt * 1.6) % 2 == 0 else 660
        e = math.sin(math.pi * min(1.0, tt / dur)) ** 2
        s = math.sin(2 * math.pi * f * tt) * 0.6 + math.sin(2 * math.pi * f * 2 * tt) * 0.15
        out.append(s * e * 0.16)
    return out


def dog(dur=0.9):
    """Latido distante: dois pulsos com queda de tom."""
    n = int(RATE * dur)
    out = []
    for i in range(n):
        tt = i / RATE
        out.append(0.0)
    for start, amp in [(0.02, 1.0), (0.38, 0.7)]:
        s0 = int(start * RATE)
        ln = int(0.16 * RATE)
        for k in range(ln):
            x = k / ln
            tt = k / RATE
            f = 260 - 120 * x
            env = math.sin(math.pi * x) ** 2
            out[s0 + k] += (noise() * 0.35 + math.sin(2 * math.pi * f * tt) * 0.5) * env * amp * 0.3
    return out


def ui(dur=0.09):
    n = int(RATE * dur)
    return [math.sin(2 * math.pi * 880 * (i / RATE)) * 0.35 * env(i, n, 0.02, 0.7) for i in range(n)]


def night_pad(dur=16.0):
    """Pad noturno: parciais em múltiplos exatos de 1/dur (loop sem estalo)."""
    n = int(dur * RATE)
    partials = [
        (55.0, 0.34, 0.0625, 0.0),
        (82.5, 0.20, 0.1250, 1.1),
        (110.0, 0.16, 0.0625, 2.2),
        (137.5, 0.10, 0.2500, 0.8),
        (164.75, 0.05, 0.1875, 3.1),
    ]
    out = []
    tau = 2.0 * math.pi
    for i in range(n):
        t = i / RATE
        s = 0.0
        for f, a, lfo, ph in partials:
            s += a * math.sin(tau * f * t + ph) * (0.62 + 0.38 * math.sin(tau * lfo * t + ph))
        out.append(s)
    peak = max(abs(v) for v in out) or 1.0
    out = [v / peak * 0.55 for v in out]
    out = lowpass(out, 0.055)
    return out


def servo(dur=0.55):
    """Servo do traje: motor curto com chiado de engrenagem."""
    n = int(dur * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        f = 70.0 + 26.0 * math.sin(2.0 * math.pi * 3.2 * t)
        carrier = math.sin(2.0 * math.pi * f * t) + 0.5 * math.sin(2.0 * math.pi * f * 2.02 * t)
        env = min(1.0, t / 0.02) * max(0.0, 1.0 - t / dur)
        out.append(carrier * env * 0.6 + (random.random() * 2.0 - 1.0) * 0.06 * env)
    return lowpass(out, 0.35)


def whoosh(dur=1.1):
    """Ar rasgando: ruído com filtro que abre e fecha."""
    n = int(dur * RATE)
    out = []
    smooth = 0.0
    for i in range(n):
        t = i / RATE
        x = random.random() * 2.0 - 1.0
        alpha = 0.03 + 0.30 * math.sin(math.pi * min(1.0, t / dur))
        smooth += (x - smooth) * alpha
        env = math.sin(math.pi * min(1.0, t / dur)) ** 1.6
        out.append(smooth * env)
    return out


def cine_tension(dur=16.0):
    """Trilha curta e tensa da noite: drone grave + pulso + dissonância."""
    n = int(dur * RATE)
    partials = [
        (41.25, 0.34, 0.0625, 0.0),
        (55.0, 0.22, 0.1250, 0.9),
        (82.5, 0.18, 0.0625, 2.0),
        (110.0, 0.10, 0.2500, 1.4),
        (123.75, 0.07, 0.1875, 2.8),
        (164.75, 0.04, 0.0625, 0.4),
    ]
    out = []
    tau = 2.0 * math.pi
    for i in range(n):
        t = i / RATE
        s = 0.0
        for f, a, lfo, ph in partials:
            s += a * math.sin(tau * f * t + ph) * (0.58 + 0.42 * math.sin(tau * lfo * t + ph))
        # pulso a cada 2 s (8 ciclos no loop de 16 s)
        pulse = math.sin(tau * 0.5 * t)
        s += 0.22 * (max(0.0, pulse) ** 8) * math.sin(tau * 55.0 * t)
        out.append(s)
    peak = max(abs(v) for v in out) or 1.0
    out = [v / peak * 0.62 for v in out]
    return lowpass(out, 0.06)


if __name__ == "__main__":
    write("thruster_loop.wav", thruster_loop())
    write("thruster_start.wav", thruster_start())
    write("shot.wav", shot())
    write("impact.wav", impact())
    write("spark.wav", spark())
    write("step.wav", step())
    write("land.wav", land())
    write("ui.wav", ui())
    write("short.wav", short())
    write("phone.wav", phone())
    write("hum.wav", audio_hum())
    write("wind.wav", audio_wind())
    write("carpass.wav", carpass())
    write("siren.wav", siren())
    write("dog.wav", dog())
    write("night_pad.wav", night_pad())
    write("servo.wav", servo())
    write("whoosh.wav", whoosh())
    write("cine_tension.wav", cine_tension())
    print("[audio] pronto")
