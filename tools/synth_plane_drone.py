#!/usr/bin/env python3
"""The biplane's engine drone (experimental/battle): no free recording of a
WW1 rotary was reachable, so this synthesises one - a rough 46 Hz prop
fundamental with harmonics, the blade beat, a band of rattle - as an 8 s
loop. Own work, CC0. Writes audio/sfx/plane_drone.ogg."""
import numpy as np, subprocess, os
from scipy.signal import butter, sosfilt
SR = 48000; dur = 9.0; t = np.arange(int(SR * dur)) / SR
f0 = 46.0
eng = np.zeros_like(t)
for h, a in [(1, 1.0), (2, 0.7), (3, 0.5), (4, 0.35), (5, 0.25), (6, 0.18), (8, 0.1)]:
    eng += a * np.sin(2 * np.pi * f0 * h * t + np.random.default_rng(h).random() * 6)
prop = 0.6 + 0.25 * np.sign(np.sin(2 * np.pi * f0 * 2 * t)) + 0.2 * np.sin(2 * np.pi * f0 * t)
noise = sosfilt(butter(2, [150, 1800], "band", fs=SR, output="sos"), np.random.default_rng(5).standard_normal(len(t))) * 0.35
x = sosfilt(butter(3, 2200, "low", fs=SR, output="sos"), eng * prop + noise)
xf = SR
x[:xf] = x[:xf] * np.linspace(0, 1, xf) + x[-xf:] * np.linspace(1, 0, xf)
x = x[:-xf]
x = x / np.max(np.abs(x)) * 0.7
out = os.path.join(os.path.dirname(__file__), "..", "audio", "sfx", "plane_drone.ogg")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", out], input=x.astype(np.float32).tobytes(), check=True)
print("  plane_drone.ogg  8.0s loop (synthesised)")
