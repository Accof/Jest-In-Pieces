"""Placeholder sounds for Der Eisenkasper, synthesised (not final audio).

Old industrial machinery, not robots: heavy iron footfalls (a deep thump, the
ring of a loose plate, grit crushed under the boot), an electric motor's hum
with its mains buzz and a worn bearing's wobble, servo whines with gear chatter,
the waist bearing grinding round, hydraulic settling, the drums' latch and feed,
the power failing (a motor running down, relays clacking), a heavy body of iron
hitting the ground.
Run from the project root: python3 tools/gen_eisenkasper_sfx.py
"""
import os
import wave
import numpy as np

SR = 44100
rng = np.random.default_rng(1917)
OUT = "art/eisenkasper/sfx"


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, attack=0.002, decay=0.1):
    x = np.arange(n) / SR
    a = np.clip(x / max(attack, 1e-5), 0, 1)
    return a * np.exp(-x / decay)


def bandnoise(n, lo, hi):
    spec = np.fft.rfft(rng.normal(0, 1, n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec[(f < lo) | (f > hi)] = 0
    out = np.fft.irfft(spec, n)
    return out / (np.abs(out).max() + 1e-9)


def ring(n, freqs, decays, amps):
    x = np.arange(n) / SR
    out = np.zeros(n)
    for f, d, a in zip(freqs, decays, amps):
        out += a * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * np.exp(-x / d)
    return out


def place(buf, snd, at):
    i = int(at * SR)
    j = min(len(buf), i + len(snd))
    buf[i:j] += snd[: j - i]


def save(name, x, gain=0.9):
    x = x / (np.abs(x).max() + 1e-9) * gain
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(f"{OUT}/{name}.wav", "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


os.makedirs(OUT, exist_ok=True)

# footfalls: a deep thump through the ground, the boot's iron ringing, grit
for k in range(3):
    n = int(SR * 0.9)
    x = t(0.9)
    f0 = 52 + 6 * k
    thump = np.sin(2 * np.pi * (f0 * x + 18 * (1 - np.exp(-x / 0.05)))) * env(n, 0.003, 0.11)
    clank = ring(n, [212 + 23 * k, 487 + 41 * k, 905 + 60 * k, 1530], [0.25, 0.16, 0.09, 0.05], [0.5, 0.35, 0.22, 0.12])
    clank *= env(n, 0.001, 0.6)
    grit = bandnoise(n, 900, 5000) * env(n, 0.002, 0.04) * 0.35
    rattle = np.zeros(n)
    for j in range(4):
        place(rattle, ring(int(SR * 0.08), [2300 + 400 * j], [0.02], [1.0]) * 0.15, 0.06 + 0.035 * j + rng.uniform(0, 0.02))
    save("step_%d" % k, thump * 1.0 + clank * 0.55 + grit + rattle, 0.95)

# the motor's hum: mains buzz with harmonics, a slow wobble (a worn bearing); loops (2 s)
x = t(2.0)
hum = np.zeros_like(x)
for h, a in [(1, 1.0), (2, 0.6), (3, 0.35), (5, 0.18), (7, 0.1)]:
    hum += a * np.sin(2 * np.pi * 50 * h * x)
hum *= 1.0 + 0.15 * np.sin(2 * np.pi * 1.5 * x)
hum += 0.12 * bandnoise(len(x), 150, 900)
save("hum", hum, 0.5)

# servo: a whine rising and falling with gear chatter
n = int(SR * 0.6)
x = t(0.6)
fr = 220 + 260 * np.sin(np.pi * x / 0.6)
ph = 2 * np.pi * np.cumsum(fr) / SR
whine = np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3.1 * ph)
chatter = np.sign(np.sin(2 * np.pi * 38 * x)) * bandnoise(n, 1200, 4000) * 0.25
save("servo", (whine * 0.5 + chatter) * np.sin(np.pi * x / 0.6) ** 0.5, 0.6)

# the waist bearing: a low grind with ratchet clicks
n = int(SR * 0.9)
x = t(0.9)
grind = bandnoise(n, 80, 600) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * x))
clicks = np.zeros(n)
for k in range(9):
    place(clicks, ring(int(SR * 0.05), [1700, 2900], [0.012, 0.008], [0.6, 0.3]), 0.05 + k * 0.09)
save("bearing", (grind + clicks * 0.6) * np.sin(np.pi * x / 0.9) ** 0.7, 0.6)

# settle: a hydraulic hiss and a clank as the weight comes down
n = int(SR * 0.8)
x = t(0.8)
hiss = bandnoise(n, 2500, 9000) * env(n, 0.01, 0.25) * 0.4
clunk = ring(n, [140, 410, 780], [0.2, 0.12, 0.08], [0.8, 0.4, 0.2]) * env(n, 0.002, 0.3)
save("settle", hiss + clunk, 0.6)

# the drums: a latch, the feed ratcheting a belt in, the lock
n = int(SR * 0.4)
save("reload_latch", ring(n, [620, 1300, 2600], [0.08, 0.05, 0.02], [0.7, 0.4, 0.2]) + bandnoise(n, 1500, 6000) * env(n, 0.001, 0.02), 0.7)
n = int(SR * 1.2)
feed = np.zeros(n)
for k in range(14):
    place(feed, ring(int(SR * 0.06), [1100 + 50 * (k % 3), 2400], [0.02, 0.01], [0.7, 0.3]), 0.05 + k * 0.075)
feed += bandnoise(n, 200, 1200) * 0.2 * np.sin(np.pi * t(1.2) / 1.2)
save("reload_feed", feed, 0.6)
n = int(SR * 0.5)
save("reload_lock", ring(n, [180, 520, 1100], [0.15, 0.1, 0.05], [0.8, 0.5, 0.3]) * env(n, 0.001, 0.25) + bandnoise(n, 1000, 5000) * env(n, 0.001, 0.02), 0.8)

# shutdown: the motor runs down, relays clack, a last electrical fizz
n = int(SR * 2.6)
x = t(2.6)
fr = 50 * np.exp(-x / 0.9) + 8
ph = 2 * np.pi * np.cumsum(fr) / SR
run = (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)) * np.exp(-x / 1.1)
whine = np.sin(2 * np.pi * np.cumsum(900 * np.exp(-x / 0.6) + 60) / SR) * np.exp(-x / 0.7) * 0.35
relays = np.zeros(n)
for at in [0.05, 0.31, 0.62, 1.4]:
    place(relays, ring(int(SR * 0.05), [3100, 1800], [0.008, 0.012], [0.6, 0.4]), at)
fizz = bandnoise(n, 3000, 10000) * np.exp(-x / 0.3) * 0.25
save("shutdown", run + whine + relays * 0.6 + fizz, 0.85)

# impact: a heavy body of iron down on the ground
n = int(SR * 1.6)
x = t(1.6)
boom = np.sin(2 * np.pi * (38 * x + 25 * (1 - np.exp(-x / 0.06)))) * env(n, 0.002, 0.25)
crash = ring(n, [160, 330, 610, 1020, 1750], [0.6, 0.4, 0.25, 0.15, 0.08], [0.6, 0.5, 0.35, 0.25, 0.15]) * env(n, 0.001, 0.9)
debris = np.zeros(n)
for k in range(10):
    place(debris, ring(int(SR * 0.12), [rng.uniform(1500, 4000)], [0.03], [1.0]) * rng.uniform(0.1, 0.3), 0.05 + rng.uniform(0, 0.6))
save("impact", boom * 1.2 + crash * 0.6 + debris + bandnoise(n, 400, 4000) * env(n, 0.002, 0.08) * 0.5, 0.95)
print("written to", OUT)
