#!/usr/bin/env python3
"""Recordings -> game sounds (experimental/battle, 25 Nov 2026).

The CC0 / CC BY packs Andrew approved (docs/SOUND_CREDITS.md lists every
source) are long field recordings: a file of the Free Firearm Sound Library is
~10 s at 96 kHz holding several shots with their tails. This tool decodes a
recording, finds the onsets in it, cuts single events with their natural
tails, trims silence, fades the end, normalises loudness, optionally shapes
it (low-pass and a longer tail for "far" versions), and writes 48 kHz mono
Ogg Vorbis takes as res://audio/sfx/<name>_<n>.ogg, which SfxSynth.stream()
picks at random per play.

  python3 tools/sfx_import.py plot  <file> [<file> ...] --out sheet.png
  python3 tools/sfx_import.py cut   <file> --name rifle_shot [--max 4] [--tail 1.6]
                                    [--far] [--lp HZ] [--gain DB] [--skip N] [--start S --end S]
  python3 tools/sfx_import.py loop  <file> --name wind --len 20 [--lp HZ] [--start S]

Needs ffmpeg, numpy, scipy, Pillow.
"""
import argparse, os, subprocess, sys, json
import numpy as np

SR = 48000
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "sfx")


def decode(path, sr=SR):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(sr), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).copy()


def envelope(x, win=0.005):
    n = max(1, int(SR * win))
    k = len(x) // n
    e = np.sqrt(np.mean(x[: k * n].reshape(k, n) ** 2, axis=1) + 1e-12)
    return 20 * np.log10(e + 1e-9)


def onsets(x, thresh_db=-22.0, min_gap=0.25, rise_db=14.0):
    """Shot starts: envelope frames that jump `rise_db` over the previous
    30 ms and sit within `thresh_db` of the file's peak."""
    e = envelope(x)
    peak = e.max()
    win = 6
    out = []
    last = -1e9
    for i in range(win, len(e)):
        if e[i] > peak + thresh_db and e[i] - e[i - win: i].min() > rise_db:
            t = i * 0.005
            if t - last >= min_gap:
                out.append(t)
                last = t
    return out


def lowpass(x, hz, order=4):
    from scipy.signal import butter, sosfilt
    sos = butter(order, hz, btype="low", fs=SR, output="sos")
    return sosfilt(sos, x).astype(np.float32)


def highpass(x, hz, order=2):
    from scipy.signal import butter, sosfilt
    sos = butter(order, hz, btype="high", fs=SR, output="sos")
    return sosfilt(sos, x).astype(np.float32)


def tail_reverb(x, seconds=2.2, mix=0.45, seed=3):
    """A cheap diffuse tail (exponentially decaying filtered noise convolved
    in): what a shot sounds like from far across open ground."""
    from scipy.signal import fftconvolve
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    ir = rng.standard_normal(n).astype(np.float32) * np.exp(-np.linspace(0, 6.5, n)).astype(np.float32)
    ir = lowpass(ir, 2500)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    dry = np.concatenate([x, np.zeros(n, np.float32)])
    wet = fftconvolve(x, ir)[: len(dry)].astype(np.float32)
    if len(wet) < len(dry):
        wet = np.concatenate([wet, np.zeros(len(dry) - len(wet), np.float32)])
    return (1 - mix) * dry + mix * wet * 0.9


END_DB = -52.0
LOUD = None
UNDER = None
UNDER_DB = -6.0


def _loudest(x):
    w = int(0.05 * SR)
    if len(x) <= w:
        return float(np.sqrt(np.mean(x ** 2)) + 1e-9)
    return float(max(np.sqrt(np.mean(x[i:i + w] ** 2)) for i in range(0, len(x) - w, w // 2)) + 1e-9)


def with_under(x):
    """Mix UNDER under x at its start, its loudest 50 ms UNDER_DB below x's:
    the punch of a gun fired beside you, under the real recording's crack
    and air."""
    if UNDER is None:
        return x
    u = UNDER * (_loudest(x) / _loudest(UNDER)) * 10 ** (UNDER_DB / 20)
    n = max(len(x), len(u))
    out = np.zeros(n, np.float32)
    out[: len(x)] += x
    out[: len(u)] += u
    return out


def align_attack(x, frac=0.25, pre=0.002):
    """Start the take `pre` s before its first sample above `frac` of its
    peak (26 Nov, Andrew: shots sometimes "don't kick in"): the onset finder
    could start a take on handling noise or a weak first transient, putting
    the real bang 85-315 ms after the trigger. A 1 ms fade-in on the cut."""
    a = np.abs(x)
    i = int(np.argmax(a > a.max() * frac))
    s0 = max(0, i - int(pre * SR))
    y = x[s0:].copy()
    f = min(len(y), int(0.001 * SR))
    y[:f] *= np.linspace(0, 1, f, dtype=np.float32)
    return y


def trim_and_fade(x, end_db=None, max_len=None, fade=0.08):
    end_db = END_DB if end_db is None else end_db
    e = envelope(x)
    peak = e.max()
    idx = np.where(e > peak + end_db)[0]
    end = (idx[-1] + 1) * int(SR * 0.005) if len(idx) else len(x)
    if max_len:
        end = min(end, int(max_len * SR))
    x = x[:end].copy()
    f = min(len(x), int(fade * SR))
    if f > 0:
        x[-f:] *= np.linspace(1, 0, f) ** 2
    # a 2 ms fade in so a cut never clicks
    fi = min(len(x), int(0.002 * SR))
    x[:fi] *= np.linspace(0, 1, fi)
    return x


def normalise(x, peak_db=-1.0):
    """Loudness, not peak (25 Nov, Andrew: "every sound sounds like it's a
    million miles away"): with LOUD set (--loud DB) the take's loudest 50 ms
    is brought to DB dBFS - the level the game's mix was set for with the
    placeholders - and a fast look-ahead limiter holds the transient under
    the ceiling. A raw gunshot's spike is 13-18 dB above its body, so peak
    normalising left every recorded shot ~10 dB quieter than the synth it
    replaced. Without LOUD: the old peak normalise."""
    if LOUD is None:
        m = np.max(np.abs(x)) + 1e-9
        return (x / m * 10 ** (peak_db / 20)).astype(np.float32)
    w = int(0.05 * SR)
    r = max(np.sqrt(np.mean(x[i:i + w] ** 2)) for i in range(0, max(1, len(x) - w), max(1, w // 2))) if len(x) > w else np.sqrt(np.mean(x ** 2))
    ceiling = 10 ** (peak_db / 20)
    y = x
    gain = 10 ** (LOUD / 20) / (r + 1e-9)
    # the limiter takes some of the body back with it: re-measure and push
    # again until the loudest 50 ms sits within 0.5 dB of LOUD (max +18 dB)
    for _ in range(6):
        y = limit(x * gain, ceiling)
        miss = LOUD - 20 * np.log10(_loudest(y))
        if miss < 0.5 or gain > 10 ** (40 / 20):
            break
        gain *= 10 ** (miss / 20)
    return y


def limit(x, ceiling, look=0.0015, release=0.012):
    """Look-ahead peak limiter: gain never lets |x| past `ceiling`; attack
    over `look` s ahead of the peak, release over `release` s."""
    n = len(x)
    need = np.minimum(1.0, ceiling / (np.abs(x) + 1e-9))
    la = max(1, int(look * SR))
    # the gain must already be down when the peak arrives: running min over the next `la` samples
    from scipy.ndimage import minimum_filter1d
    g = minimum_filter1d(need, size=2 * la + 1, origin=0)
    # release: the gain recovers smoothly
    a = np.exp(-1.0 / (release * SR))
    out = np.empty_like(g)
    cur = 1.0
    for i in range(n):
        cur = g[i] if g[i] < cur else a * cur + (1 - a) * g[i]
        out[i] = cur
    return (x * out).astype(np.float32)


def write_ogg(x, path, q=6):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", str(q), path], input=x.astype(np.float32).tobytes())
    if p.returncode:
        sys.exit("ffmpeg failed on " + path)


def cmd_plot(files, out):
    from PIL import Image, ImageDraw
    W, H = 1400, 120
    sheet = Image.new("RGB", (W, H * len(files)), (16, 16, 16))
    d = ImageDraw.Draw(sheet)
    for r, f in enumerate(files):
        x = decode(f)
        e = envelope(x, 0.01)
        dur = len(x) / SR
        ons = onsets(x)
        y0 = r * H
        for i, v in enumerate(e):
            px = int(i / len(e) * (W - 10)) + 5
            h = int(np.clip((v + 70) / 70, 0, 1) * (H - 28))
            d.line([(px, y0 + H - 6), (px, y0 + H - 6 - h)], fill=(120, 170, 220))
        for t in ons:
            px = int(t / dur * (W - 10)) + 5
            d.line([(px, y0 + 14), (px, y0 + H - 6)], fill=(230, 80, 60))
        d.text((6, y0 + 2), "%s  %.1fs  %d onsets  peak %.0f dB" % (os.path.relpath(f, "/tmp/snd/x")[:110], dur, len(ons), e.max()), fill=(230, 225, 215))
    sheet.save(out)
    print("wrote", out)


def cmd_cut(a):
    x = decode(a.file)
    if a.start is not None:
        x = x[int(a.start * SR): int(a.end * SR) if a.end else None]
    ons = onsets(x, thresh_db=a.thresh, min_gap=a.gap)
    ons = ons[a.skip:]
    made = []
    # takes only (not Godot's .import files: counting those numbered appended
    # takes _9, _10 and the game, which loads _1, _2, _3 ... in order, never
    # found them)
    existing = sorted(f for f in os.listdir(OUT) if f.startswith(a.name + "_") and f.endswith(".ogg")) if os.path.isdir(OUT) else []
    n0 = len(existing) if a.append else 0
    for k, t in enumerate(ons[: a.max]):
        s = max(0, int((t - 0.004) * SR))
        nxt = ons[a.skip + k + 1] if False else None
        # up to the next onset (minus a hair) or the tail length
        later = [o for o in ons if o > t + 0.05]
        e = int((later[0] - 0.01) * SR) if later and not a.overlap else len(x)
        e = min(e, s + int(a.tail * SR))
        seg = x[s:e]
        if a.attack:
            seg = align_attack(seg)
        seg = with_under(shape(seg, a))
        seg = trim_and_fade(seg, max_len=a.tail + (a.far_tail if a.far else 0), fade=a.fade)
        seg = normalise(seg, a.gain)
        path = os.path.join(OUT, "%s_%d.ogg" % (a.name, n0 + len(made) + 1))
        write_ogg(seg, path)
        made.append((path, len(seg) / SR, t))
    for p, d, t in made:
        print("  %s  %.2fs  (from %.2fs)" % (os.path.basename(p), d, t))
    if not made:
        print("no onsets found in", a.file)


def shape(seg, a):
    if getattr(a, "hp", None):
        seg = highpass(seg, a.hp)
    if getattr(a, "lp", None):
        seg = lowpass(seg, a.lp)
    if getattr(a, "far", False):
        seg = lowpass(seg, a.lp or 1800)
        seg = tail_reverb(seg, seconds=a.far_tail, mix=0.55)
    return seg


def next_index(name, append):
    if not append or not os.path.isdir(OUT):
        return 0
    return len([f for f in os.listdir(OUT) if f.startswith(name + "_") and f.endswith(".ogg")])


def cmd_whole(a):
    """Each file is one event already: trim, shape, normalise, one take each."""
    n0 = next_index(a.name, a.append)
    for i, f in enumerate(a.files):
        x = decode(f)
        if a.start is not None:
            x = x[int(a.start * SR):]
        # start at the first sound, not at leading silence
        e = envelope(x)
        first = np.argmax(e > e.max() - 40) * int(SR * 0.005)
        x = x[max(0, first - int(0.003 * SR)):]
        if a.speed and a.speed != 1.0:
            from scipy.signal import resample
            x = resample(x, int(len(x) / a.speed)).astype(np.float32)
        if a.attack:
            x = align_attack(x)
        x = with_under(shape(x, a))
        x = trim_and_fade(x, max_len=a.tail + (a.far_tail if a.far else 0), fade=a.fade)
        x = normalise(x, a.gain)
        path = os.path.join(OUT, "%s_%d.ogg" % (a.name, n0 + i + 1))
        write_ogg(x, path)
        print("  %s  %.2fs  <- %s" % (os.path.basename(path), len(x) / SR, os.path.basename(f)))


def cmd_layer(a):
    """One take mixed from several events: file@offset_s@gain_db@lp_hz, ..."""
    parts = []
    for spec in a.layers:
        bits = spec.split("@")
        f = bits[0]; off = float(bits[1]) if len(bits) > 1 else 0.0
        g = float(bits[2]) if len(bits) > 2 else 0.0; lp = float(bits[3]) if len(bits) > 3 and bits[3] else None
        x = decode(f)
        e = envelope(x)
        first = np.argmax(e > e.max() - 40) * int(SR * 0.005)
        x = x[max(0, first - int(0.003 * SR)):]
        if lp:
            x = lowpass(x, lp)
        x = x / (np.max(np.abs(x)) + 1e-9) * 10 ** (g / 20)
        parts.append((int(off * SR), x))
    n = max(o + len(x) for o, x in parts)
    mix = np.zeros(n, np.float32)
    for o, x in parts:
        mix[o: o + len(x)] += x
    mix = shape(mix, a)
    mix = trim_and_fade(mix, max_len=a.tail, fade=a.fade)
    mix = normalise(mix, a.gain)
    n0 = next_index(a.name, True)
    path = os.path.join(OUT, "%s_%d.ogg" % (a.name, n0 + 1))
    write_ogg(mix, path)
    print("  %s  %.2fs  (%d layers)" % (os.path.basename(path), len(mix) / SR, len(parts)))


def cmd_split(a):
    """Events separated by silence (voices): every run above peak-`thresh`
    dB longer than `minlen` s, split where it falls quiet for `gap` s."""
    x = decode(a.file)
    e = envelope(x)
    on = e > e.max() + a.thresh
    fr = 0.005
    segs = []
    i = 0
    n = len(on)
    while i < n:
        if on[i]:
            j = i
            quiet = 0
            while j < n and quiet < int(a.gap / fr):
                quiet = 0 if on[j] else quiet + 1
                j += 1
            segs.append((i, j - quiet))
            i = j
        else:
            i += 1
    segs = [(s0, s1) for s0, s1 in segs if (s1 - s0) * fr >= a.minlen]
    n0 = next_index(a.name, a.append)
    k = 0
    for s0, s1 in segs[a.skip:]:
        if k >= a.max:
            break
        seg = x[max(0, int((s0 * fr - 0.02) * SR)): int((s1 * fr + 0.08) * SR)]
        seg = shape(seg, a)
        seg = trim_and_fade(seg, max_len=a.tail, fade=a.fade)
        seg = normalise(seg, a.gain)
        k += 1
        path = os.path.join(OUT, "%s_%d.ogg" % (a.name, n0 + k))
        write_ogg(seg, path)
        print("  %s  %.2fs  (from %.2fs)" % (os.path.basename(path), len(seg) / SR, s0 * fr))


def cmd_loop(a):
    x = decode(a.file)
    s = int((a.start or 0) * SR)
    n = int(a.len * SR)
    seg = x[s: s + n + int(SR * 1.0)]
    if a.lp:
        seg = lowpass(seg, a.lp)
    if a.hp:
        seg = highpass(seg, a.hp)
    # crossfade the last second into the first so it loops seamlessly
    xf = int(SR * 1.0)
    if len(seg) > n + xf - 1:
        body = seg[:n].copy()
        tail = seg[n: n + xf]
        w = np.linspace(0, 1, xf, dtype=np.float32)
        body[:xf] = body[:xf] * w + tail * (1 - w)
        seg = body
    seg = normalise(seg, a.gain)
    path = os.path.join(OUT, "%s.ogg" % a.name)
    write_ogg(seg, path)
    print("  %s  %.1fs loop" % (os.path.basename(path), len(seg) / SR))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd")
    p = sub.add_parser("plot"); p.add_argument("files", nargs="+"); p.add_argument("--out", default="/tmp/snd_sheet.png")
    c = sub.add_parser("cut"); c.add_argument("file"); c.add_argument("--name", required=True)
    c.add_argument("--max", type=int, default=4); c.add_argument("--tail", type=float, default=1.6)
    c.add_argument("--far", action="store_true"); c.add_argument("--far_tail", type=float, default=2.2)
    c.add_argument("--lp", type=float); c.add_argument("--hp", type=float); c.add_argument("--gain", type=float, default=-1.0)
    c.add_argument("--skip", type=int, default=0); c.add_argument("--start", type=float); c.add_argument("--end", type=float)
    c.add_argument("--thresh", type=float, default=-22.0); c.add_argument("--gap", type=float, default=0.25)
    c.add_argument("--fade", type=float, default=0.08); c.add_argument("--append", action="store_true")
    c.add_argument("--overlap", action="store_true", help="let a cut run past the next onset (bursts)")
    w = sub.add_parser("whole"); w.add_argument("files", nargs="+"); w.add_argument("--name", required=True)
    w.add_argument("--tail", type=float, default=3.0); w.add_argument("--far", action="store_true"); w.add_argument("--far_tail", type=float, default=2.2)
    w.add_argument("--lp", type=float); w.add_argument("--hp", type=float); w.add_argument("--gain", type=float, default=-1.0)
    w.add_argument("--start", type=float); w.add_argument("--fade", type=float, default=0.15); w.add_argument("--append", action="store_true")
    w.add_argument("--speed", type=float, default=1.0)
    y = sub.add_parser("layer"); y.add_argument("layers", nargs="+"); y.add_argument("--name", required=True)
    y.add_argument("--tail", type=float, default=5.0); y.add_argument("--gain", type=float, default=-1.0); y.add_argument("--fade", type=float, default=0.4)
    y.add_argument("--lp", type=float); y.add_argument("--hp", type=float); y.add_argument("--far", action="store_true"); y.add_argument("--far_tail", type=float, default=2.2)
    t = sub.add_parser("split"); t.add_argument("file"); t.add_argument("--name", required=True)
    t.add_argument("--max", type=int, default=12); t.add_argument("--skip", type=int, default=0)
    t.add_argument("--thresh", type=float, default=-30.0); t.add_argument("--gap", type=float, default=0.25); t.add_argument("--minlen", type=float, default=0.25)
    t.add_argument("--tail", type=float, default=3.0); t.add_argument("--fade", type=float, default=0.1); t.add_argument("--gain", type=float, default=-1.0)
    t.add_argument("--lp", type=float); t.add_argument("--hp", type=float); t.add_argument("--far", action="store_true"); t.add_argument("--far_tail", type=float, default=2.2)
    t.add_argument("--append", action="store_true")
    l = sub.add_parser("loop"); l.add_argument("file"); l.add_argument("--name", required=True)
    l.add_argument("--len", type=float, default=20.0); l.add_argument("--start", type=float)
    l.add_argument("--lp", type=float); l.add_argument("--hp", type=float); l.add_argument("--gain", type=float, default=-3.0)
    for sp in (c, w, y, t, l):
        sp.add_argument("--end_db", type=float, default=-52.0)
        sp.add_argument("--attack", action="store_true", help="start each take on its real attack (guns, impacts)")
        sp.add_argument("--loud", type=float, help="loudest 50 ms to this dBFS (then a limiter at --gain)")
        sp.add_argument("--under", help="file@db: mixed under every take at its onset (close-up punch)")
    a = ap.parse_args()
    END_DB = a.end_db
    LOUD = a.loud
    if a.under:
        f, db = a.under.split("@")
        UNDER = decode(f)
        UNDER_DB = float(db)
    if a.cmd == "plot":
        cmd_plot(a.files, a.out)
    elif a.cmd == "cut":
        cmd_cut(a)
    elif a.cmd == "whole":
        cmd_whole(a)
    elif a.cmd == "layer":
        cmd_layer(a)
    elif a.cmd == "split":
        cmd_split(a)
    elif a.cmd == "loop":
        cmd_loop(a)
    else:
        ap.print_help()
