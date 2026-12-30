"""Procedural BGM generator for The Jester's Zero Hour.

Membuat 12 track loop seamless (WAV mono 22050 Hz 16-bit) ke assets/music/.
Semua suara disintesis dari nol (numpy) sehingga bebas lisensi.

Jalankan:  python tools/generate_music.py
"""
import os
import wave
import numpy as np

SR = 22050
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "music")

TWO_PI = 2.0 * np.pi


def midi(m):
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


def _env(n, a, d, s, r):
    a_n = max(1, int(a * SR))
    d_n = max(1, int(d * SR))
    r_n = max(1, int(r * SR))
    s_n = max(0, n - a_n - d_n - r_n)
    parts = [np.linspace(0.0, 1.0, a_n, endpoint=False)]
    parts.append(np.linspace(1.0, s, d_n, endpoint=False))
    if s_n > 0:
        parts.append(np.full(s_n, s))
    parts.append(np.linspace(s, 0.0, r_n))
    env = np.concatenate(parts)
    if len(env) < n:
        env = np.pad(env, (0, n - len(env)))
    return env[:n]


def note(freq, dur, kind="sine", amp=1.0, attack=0.01, decay=0.2, sustain=0.6, release=0.2):
    n = max(2, int(dur * SR))
    t = np.arange(n) / SR
    if kind == "sine":
        w = np.sin(TWO_PI * freq * t)
    elif kind == "tri":
        w = (2.0 / np.pi) * np.arcsin(np.sin(TWO_PI * freq * t))
    elif kind == "soft":
        w = (np.sin(TWO_PI * freq * t)
             + 0.32 * np.sin(TWO_PI * 2 * freq * t)
             + 0.14 * np.sin(TWO_PI * 3 * freq * t)) / 1.4
    elif kind == "saw":
        w = np.zeros(n)
        kmax = max(1, min(10, int(SR * 0.45 / freq)))
        for k in range(1, kmax + 1):
            w += np.sin(TWO_PI * k * freq * t) / k
        w *= 0.55
    elif kind == "pluck":
        w = np.zeros(n)
        kmax = max(1, min(8, int(SR * 0.45 / freq)))
        for k in range(1, kmax + 1):
            w += (np.sin(TWO_PI * k * freq * t) / k) * np.exp(-t * (2.5 + 1.3 * k))
        # pluck: exponental decay envelope
        w *= np.exp(-t * 2.2)
        env = np.minimum(1.0, t / 0.004)
        return w * env * amp
    elif kind == "bell":
        partials = [(1.0, 1.0), (2.01, 0.42), (2.99, 0.24), (4.18, 0.15), (5.43, 0.08)]
        w = np.zeros(n)
        for mult, pa in partials:
            w += pa * np.sin(TWO_PI * freq * mult * t) * np.exp(-t * (1.4 + 1.6 * mult))
        env = np.minimum(1.0, t / 0.003)
        return w * env * amp
    elif kind == "pad":
        w = np.zeros(n)
        for det in (-0.004, 0.0, 0.004):
            f = freq * (1.0 + det)
            w += np.sin(TWO_PI * f * t) + 0.3 * np.sin(TWO_PI * 2 * f * t) + 0.12 * np.sin(TWO_PI * 3 * f * t)
        w /= 3.4
        return w * _env(n, max(0.5, attack), 0.4, 0.8, max(0.6, release)) * amp
    elif kind == "bass":
        w = np.sin(TWO_PI * freq * t) + 0.35 * np.sin(TWO_PI * 2 * freq * t) + 0.15 * np.sin(TWO_PI * 3 * freq * t)
        w /= 1.3
    elif kind == "lead":
        w = np.zeros(n)
        kmax = max(1, min(12, int(SR * 0.45 / freq)))
        for k in range(1, kmax + 1):
            w += np.sin(TWO_PI * k * freq * t) / k
        w *= 0.5
        return w * _env(n, attack, decay, sustain, release) * amp
    else:
        w = np.sin(TWO_PI * freq * t)
    return w * _env(n, attack, decay, sustain, release) * amp


def add(buf, sig, start_sec):
    N = len(buf)
    start = int(start_sec * SR) % N
    L = len(sig)
    if start + L <= N:
        buf[start:start + L] += sig
    else:
        first = N - start
        buf[start:] += sig[:first]
        buf[:L - first] += sig[first:]


def reverb(buf, decay=1.8, wet=0.28, seed=7):
    N = len(buf)
    rng = np.random.default_rng(seed)
    L = int(SR * decay)
    h = np.zeros(N)
    t = np.arange(L) / SR
    h[:L] = rng.standard_normal(L) * np.exp(-t * (5.5 / decay))
    # lowpass the impulse a bit for a darker tail
    H = np.fft.rfft(h)
    f = np.fft.rfftfreq(N, 1.0 / SR)
    H *= 1.0 / (1.0 + (f / 3500.0) ** 2)
    X = np.fft.rfft(buf)
    wet_sig = np.fft.irfft(X * H, N)
    peak = np.max(np.abs(wet_sig)) + 1e-9
    return buf + (wet_sig / peak) * wet * np.max(np.abs(buf))


def lowpass(buf, fc=6000.0):
    N = len(buf)
    X = np.fft.rfft(buf)
    f = np.fft.rfftfreq(N, 1.0 / SR)
    X *= 1.0 / np.sqrt(1.0 + (f / fc) ** 4)
    return np.fft.irfft(X, N)


def wind(buf, seed=3, lfo_hz=0.11, amp=0.05):
    N = len(buf)
    rng = np.random.default_rng(seed)
    n = rng.standard_normal(N)
    X = np.fft.rfft(n)
    f = np.fft.rfftfreq(N, 1.0 / SR)
    band = np.exp(-((f - 380.0) / 180.0) ** 2) + 0.4 * np.exp(-((f - 900.0) / 300.0) ** 2)
    w = np.fft.irfft(X * band, N)
    w /= (np.max(np.abs(w)) + 1e-9)
    # circular LFO: integer cycles over the loop for seamless wrap
    cycles = max(1, int(round(lfo_hz * N / SR)))
    lfo = 0.55 + 0.45 * np.sin(TWO_PI * cycles * np.arange(N) / N)
    buf += w * lfo * amp


def kick(dur=0.16, amp=0.5):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = 120.0 * np.exp(-t * 22.0) + 42.0
    w = np.sin(TWO_PI * f * t) * np.exp(-t * 16.0)
    return w * amp


def hat(dur=0.05, amp=0.12, seed=1):
    n = int(dur * SR)
    rng = np.random.default_rng(seed)
    w = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 90.0)
    return w * amp


def snare(dur=0.12, amp=0.28, seed=2):
    n = int(dur * SR)
    rng = np.random.default_rng(seed)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n) * np.exp(-t * 34.0)
    body = np.sin(TWO_PI * 185.0 * t) * np.exp(-t * 28.0)
    return (noise * 0.7 + body) * amp


def write_wav(name, buf):
    os.makedirs(OUT_DIR, exist_ok=True)
    peak = np.max(np.abs(buf)) + 1e-9
    data = np.clip(buf / peak * 0.86, -1.0, 1.0)
    pcm = (data * 32767.0).astype(np.int16)
    path = os.path.join(OUT_DIR, name + ".wav")
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    dur = len(buf) / SR
    print(f"  {name}.wav  {dur:.2f}s  {os.path.getsize(path)/1024:.0f} KB")


def pad_chord(buf, start, dur, notes, amp=0.10):
    for m in notes:
        add(buf, note(midi(m), dur + 0.5, "pad", amp, attack=0.6, release=1.2), start)


def bell_seq(buf, start, notes, beat, amp=0.16):
    for i, m in enumerate(notes):
        if m is None:
            continue
        add(buf, note(midi(m), beat * 1.6, "bell", amp), start + i * beat)


def pluck_arp(buf, start, notes, step, dur, amp=0.14, kind="pluck"):
    for i, m in enumerate(notes):
        add(buf, note(midi(m), dur, kind, amp), start + i * step)


# --------------------------------------------------------------------------
# TRACKS
# --------------------------------------------------------------------------

def track_menu():
    """Melancholic music-box waltz in D minor (3/4, 8 bars)."""
    bpm = 78.0
    beat = 60.0 / bpm
    bars = 8
    N = int(bars * 3 * beat * SR)
    buf = np.zeros(N)
    chords = [
        (38, [50, 53, 57]),  # Dm
        (38, [50, 53, 57]),
        (43, [55, 58, 62]),  # Gm
        (45, [57, 61, 64]),  # A
        (38, [50, 53, 57]),  # Dm
        (41, [53, 57, 60]),  # F
        (36, [48, 52, 55]),  # C
        (45, [57, 61, 64]),  # A
    ]
    for b, (root, chord) in enumerate(chords):
        t0 = b * 3 * beat
        pad_chord(buf, t0, 3 * beat, chord, amp=0.075)
        add(buf, note(midi(root - 12), 3 * beat, "bass", 0.16, attack=0.02, decay=0.5, sustain=0.6, release=0.4), t0)
        add(buf, note(midi(root), 1.6 * beat, "bass", 0.10, attack=0.02, decay=0.4, sustain=0.5, release=0.3), t0 + beat)
    melody = [
        # bar 1
        (0, 69), (1, 74), (2, 77),
        # bar 2
        (3, 76), (4, 74), (5, 69),
        # bar 3
        (6, 70), (7, 74), (8, 79),
        # bar 4
        (9, 76), (10, 73), (11, 69),
        # bar 5
        (12, 69), (13, 74), (14, 77),
        # bar 6
        (15, 81), (16, 79), (17, 77),
        # bar 7
        (18, 76), (19, 72), (20, 76),
        # bar 8
        (21, 73), (22, 76), (23, 69),
    ]
    for bt, m in melody:
        add(buf, note(midi(m), beat * 1.5, "bell", 0.20), bt * beat)
        add(buf, note(midi(m - 12), beat * 0.9, "pluck", 0.08), bt * beat)
    buf = reverb(buf, 2.0, 0.30, 11)
    return lowpass(buf, 5200)


def track_act1():
    """Desolate burning world: drone, wind, low bell tolls."""
    N = int(32.0 * SR)
    buf = np.zeros(N)
    for m, a in [(26, 0.16), (33, 0.10), (38, 0.09)]:
        add(buf, note(midi(m), 32.0, "pad", a, attack=2.0, release=2.0), 0.0)
    wind(buf, seed=5, lfo_hz=0.09, amp=0.10)
    # low tolls
    for t in [2.0, 10.0, 18.0, 26.0]:
        add(buf, note(midi(38), 5.0, "bell", 0.20), t)
        add(buf, note(midi(45), 5.0, "bell", 0.08), t + 0.05)
    # sparse sad high notes
    for t, m in [(6.0, 69), (14.5, 65), (22.0, 62), (28.5, 64)]:
        add(buf, note(midi(m), 3.0, "soft", 0.07, attack=0.4), t)
    buf = reverb(buf, 2.4, 0.34, 17)
    return lowpass(buf, 4200)


def track_tutorial():
    """Mysterious guidance voice: soft pad progression + bell arpeggio."""
    N = int(28.0 * SR)
    buf = np.zeros(N)
    prog = [(45, [57, 60, 64]), (41, [53, 57, 60]), (36, [48, 52, 55]), (43, [55, 59, 62])]
    for i, (root, chord) in enumerate(prog):
        t0 = i * 7.0
        pad_chord(buf, t0, 7.0, chord, amp=0.085)
        add(buf, note(midi(root - 12), 7.0, "pad", 0.11, attack=1.0, release=1.5), t0)
        arp = chord + [chord[0] + 12, chord[1] + 12]
        for j in range(8):
            m = arp[j % len(arp)]
            add(buf, note(midi(m), 1.3, "bell", 0.11), t0 + j * 0.875)
    buf = reverb(buf, 2.2, 0.30, 23)
    return lowpass(buf, 4800)


def track_hub():
    """Royal hall hub: warm pad + gentle harp arpeggio."""
    N = int(32.0 * SR)
    buf = np.zeros(N)
    prog = [(36, [48, 52, 55], "C"), (43, [55, 59, 62], "G"), (45, [57, 60, 64], "Am"), (41, [53, 57, 60], "F")]
    for i, (root, chord, _n) in enumerate(prog):
        t0 = i * 8.0
        pad_chord(buf, t0, 8.0, chord, amp=0.09)
        add(buf, note(midi(root - 12), 8.0, "bass", 0.13, attack=0.05, decay=1.0, sustain=0.6, release=1.2), t0)
        seq = chord + [chord[2] + 12, chord[1] + 12, chord[0] + 12, chord[1] + 12]
        for j in range(16):
            m = seq[j % len(seq)]
            add(buf, note(midi(m), 1.4, "pluck", 0.13), t0 + j * 0.5)
    # slow bell melody
    for t, m in [(1.0, 76), (5.0, 74), (9.0, 71), (13.0, 74), (17.0, 72), (21.0, 69), (25.0, 71), (29.0, 67)]:
        add(buf, note(midi(m), 2.4, "bell", 0.12), t)
    buf = reverb(buf, 1.9, 0.26, 29)
    return lowpass(buf, 5200)


def track_training():
    """Night training: tense ostinato in D minor."""
    N = int(28.0 * SR)
    buf = np.zeros(N)
    step = 0.4
    pattern = [50, 57, 62, 65, 62, 57, 50, 57, 48, 55, 60, 64, 60, 55, 48, 55]
    for i in range(int(28.0 / step)):
        m = pattern[i % len(pattern)]
        add(buf, note(midi(m), 0.6, "pluck", 0.16), i * step)
        if i % 4 == 0:
            add(buf, note(midi(m - 12), 1.5, "bass", 0.20, attack=0.01, decay=0.5, sustain=0.5, release=0.4), i * step)
        if i % 8 == 0:
            add(buf, kick(0.14, 0.30), i * step)
    pad_chord(buf, 0.0, 14.0, [50, 53, 57], amp=0.06)
    pad_chord(buf, 14.0, 14.0, [48, 52, 55], amp=0.06)
    buf = reverb(buf, 1.2, 0.20, 31)
    return lowpass(buf, 5500)


def track_combat():
    """Normal combat: driving arpeggio + bass + light drums in E minor."""
    bpm = 112.0
    beat = 60.0 / bpm
    bars = 16
    N = int(bars * 4 * beat * SR)
    buf = np.zeros(N)
    prog = [
        (40, [52, 55, 59]),  # Em
        (40, [52, 55, 59]),
        (36, [48, 52, 55]),  # C
        (38, [50, 54, 57]),  # D
    ]
    for b in range(bars):
        root, chord = prog[b % len(prog)]
        t0 = b * 4 * beat
        for j in range(8):
            m = root if j % 2 == 0 else root + 7
            add(buf, note(midi(m), beat * 0.55, "bass", 0.20, attack=0.005, decay=0.18, sustain=0.5, release=0.1), t0 + j * beat * 0.5)
        arp = chord + [chord[0] + 12, chord[2], chord[1] + 12, chord[2]]
        for j in range(16):
            m = arp[j % len(arp)]
            add(buf, note(midi(m + 12), beat * 0.45, "pluck", 0.12), t0 + j * beat * 0.25)
        for j in range(4):
            add(buf, kick(0.15, 0.42 if j in (0, 2) else 0.30), t0 + j * beat)
            if j in (1, 3):
                add(buf, snare(0.11, 0.20, seed=b * 7 + j), t0 + j * beat)
            add(buf, hat(0.035, 0.06, seed=b * 13 + j), t0 + j * beat + beat * 0.5)
    buf = reverb(buf, 0.9, 0.14, 37)
    return lowpass(buf, 6000)


def track_boss():
    """Boss The Lovers: dark, heavier, dissonant."""
    bpm = 124.0
    beat = 60.0 / bpm
    bars = 16
    N = int(bars * 4 * beat * SR)
    buf = np.zeros(N)
    prog = [
        (38, [50, 53, 57]),  # Dm
        (38, [50, 53, 57]),
        (37, [49, 53, 56]),  # C#dim-ish
        (36, [48, 51, 55]),  # Cm-ish
    ]
    for b in range(bars):
        root, chord = prog[b % len(prog)]
        t0 = b * 4 * beat
        # bass 16th pulse
        for j in range(16):
            m = root - 12 + (12 if j % 4 == 2 else 0)
            add(buf, note(midi(m), beat * 0.3, "saw", 0.15, attack=0.005, decay=0.12, sustain=0.4, release=0.08), t0 + j * beat * 0.25)
        arp = chord + [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[1] + 12]
        for j in range(16):
            m = arp[j % len(arp)]
            add(buf, note(midi(m), beat * 0.4, "lead", 0.10, attack=0.005, decay=0.15, sustain=0.35, release=0.1), t0 + j * beat * 0.25)
        for j in range(4):
            add(buf, kick(0.18, 0.5 if j in (0, 2) else 0.34), t0 + j * beat)
            add(buf, snare(0.13, 0.24, seed=b * 11 + j), t0 + j * beat + beat * 0.5)
            add(buf, hat(0.03, 0.07, seed=b * 17 + j), t0 + j * beat)
            add(buf, hat(0.03, 0.05, seed=b * 19 + j), t0 + j * beat + beat * 0.75)
    # low choir pad
    for i, m in enumerate([38, 45, 50]):
        add(buf, note(midi(m), 30.5, "pad", 0.05, attack=2.0, release=2.0), 0.0)
    buf = reverb(buf, 1.1, 0.16, 41)
    return lowpass(buf, 6000)


def track_act3():
    """Act 3 nadir: somber slow chords."""
    N = int(30.0 * SR)
    buf = np.zeros(N)
    prog = [(38, [50, 53, 57]), (34, [46, 50, 53]), (43, [55, 58, 62]), (45, [57, 61, 64])]
    for i, (root, chord) in enumerate(prog):
        t0 = i * 7.5
        pad_chord(buf, t0, 7.5, chord, amp=0.10)
        add(buf, note(midi(root - 12), 7.5, "bass", 0.16, attack=0.2, decay=1.2, sustain=0.65, release=1.4), t0)
    for t, m in [(1.5, 62), (6.0, 65), (10.5, 62), (16.0, 58), (21.0, 61), (25.5, 57)]:
        add(buf, note(midi(m), 3.2, "bell", 0.16), t)
    wind(buf, seed=9, lfo_hz=0.07, amp=0.05)
    buf = reverb(buf, 2.6, 0.34, 43)
    return lowpass(buf, 4200)


def track_act0():
    """Act 0 reveal: mysterious bells, choir pad, heartbeat."""
    N = int(30.0 * SR)
    buf = np.zeros(N)
    for m, a in [(38, 0.10), (45, 0.07), (50, 0.07), (57, 0.05)]:
        add(buf, note(midi(m), 30.0, "pad", a, attack=1.5, release=2.0), 0.0)
    for t in [0.0, 5.0, 10.0, 15.0, 20.0, 25.0]:
        add(buf, note(midi(74), 2.5, "bell", 0.15), t)
        add(buf, note(midi(69), 2.5, "bell", 0.10), t + 1.25)
    # heartbeat
    for i in range(15):
        t = i * 2.0
        add(buf, kick(0.18, 0.34), t)
        add(buf, kick(0.16, 0.20), t + 0.28)
    buf = reverb(buf, 2.4, 0.36, 47)
    return lowpass(buf, 4600)


def track_ending_jester():
    """Jester ending: bittersweet, serene."""
    N = int(30.0 * SR)
    buf = np.zeros(N)
    prog = [(41, [53, 57, 60]), (36, [48, 52, 55]), (38, [50, 53, 57]), (34, [46, 50, 53])]
    for i, (root, chord) in enumerate(prog):
        t0 = i * 7.5
        pad_chord(buf, t0, 7.5, chord, amp=0.09)
        add(buf, note(midi(root), 7.5, "bass", 0.13, attack=0.05, decay=1.0, sustain=0.6, release=1.2), t0)
        arp = chord + [chord[1] + 12, chord[2] + 12, chord[0] + 12]
        for j in range(16):
            m = arp[j % len(arp)]
            add(buf, note(midi(m + 12), 1.3, "pluck", 0.12), t0 + j * 0.46875)
    for t, m in [(0.5, 77), (4.0, 76), (8.0, 72), (12.0, 76), (16.0, 74), (20.0, 72), (24.0, 69), (28.0, 72)]:
        add(buf, note(midi(m), 2.6, "bell", 0.15), t)
    buf = reverb(buf, 2.2, 0.32, 53)
    return lowpass(buf, 5200)


def track_ending_joker():
    """Joker ending: manic, chaotic."""
    bpm = 168.0
    beat = 60.0 / bpm
    bars = 20
    N = int(bars * 4 * beat * SR)
    buf = np.zeros(N)
    # chromatic upward-downward 16th runs
    base = 60
    for i in range(int(N / (beat * 0.25 * SR))):
        step = i % 32
        offset = step if step < 16 else 31 - step
        m = base + offset
        add(buf, note(midi(m), beat * 0.22, "lead", 0.12, attack=0.003, decay=0.08, sustain=0.3, release=0.06), i * beat * 0.25)
    for b in range(bars):
        t0 = b * 4 * beat
        for j in range(4):
            add(buf, kick(0.14, 0.5 if j % 2 == 0 else 0.32), t0 + j * beat)
            add(buf, snare(0.10, 0.26, seed=b * 5 + j), t0 + j * beat + beat * 0.5)
            add(buf, hat(0.03, 0.09, seed=b * 3 + j), t0 + j * beat + beat * 0.25)
            add(buf, hat(0.03, 0.07, seed=b * 3 + j + 99), t0 + j * beat + beat * 0.75)
        # mad bells
        for j in range(4):
            m = [86, 89, 91, 94][(b + j) % 4]
            add(buf, note(midi(m), beat * 0.8, "bell", 0.12), t0 + j * beat + beat * 0.5)
        add(buf, note(midi(30 + (b % 3)), beat * 1.8, "saw", 0.16, attack=0.01, decay=0.3, sustain=0.5, release=0.2), t0)
    buf = reverb(buf, 1.2, 0.18, 59)
    return lowpass(buf, 6500)


def track_infinity():
    """Closing infinity: wide ambient drone with shimmering bells."""
    N = int(30.0 * SR)
    buf = np.zeros(N)
    for m, a in [(38, 0.13), (45, 0.08), (50, 0.07), (57, 0.05)]:
        add(buf, note(midi(m), 30.0, "pad", a, attack=2.0, release=2.0), 0.0)
    rng = np.random.default_rng(71)
    scale = [74, 76, 78, 81, 83, 86, 88]
    for i in range(26):
        t = float(rng.uniform(0, 30.0))
        m = int(rng.choice(scale))
        add(buf, note(midi(m), 2.2, "bell", 0.08 + float(rng.uniform(0, 0.05))), t)
    for i in range(15):
        add(buf, kick(0.15, 0.18), i * 2.0)
    wind(buf, seed=13, lfo_hz=0.05, amp=0.04)
    buf = reverb(buf, 2.8, 0.38, 67)
    return lowpass(buf, 5000)


def main():
    print("Generating BGM into", os.path.abspath(OUT_DIR))
    tracks = {
        "menu": track_menu,
        "act1": track_act1,
        "tutorial": track_tutorial,
        "hub": track_hub,
        "training": track_training,
        "combat": track_combat,
        "boss": track_boss,
        "act3": track_act3,
        "act0": track_act0,
        "ending_jester": track_ending_jester,
        "ending_joker": track_ending_joker,
        "infinity": track_infinity,
    }
    for name, fn in tracks.items():
        write_wav(name, fn())
    print("Done.")


if __name__ == "__main__":
    main()
