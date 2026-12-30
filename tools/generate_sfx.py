"""Procedural gameplay SFX generator for The Jester's Zero Hour.

Membuat 10 SFX WAV pendek (mono 22050 Hz 16-bit) ke assets/sfx/.
Jalankan:  python tools/generate_sfx.py
"""
import os
import wave
import numpy as np

SR = 22050
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
TWO_PI = 2.0 * np.pi


def t_axis(dur):
    n = max(1, int(dur * SR))
    return np.arange(n) / SR


def sweep(f0, f1, dur, amp=0.5, decay=6.0):
    t = t_axis(dur)
    f = np.linspace(f0, f1, len(t))
    phase = TWO_PI * np.cumsum(f) / SR
    return np.sin(phase) * np.exp(-t * decay) * amp


def noise(dur, amp=0.4, decay=30.0, seed=1):
    rng = np.random.default_rng(seed)
    t = t_axis(dur)
    return rng.standard_normal(len(t)) * np.exp(-t * decay) * amp


def tone(freq, dur, amp=0.4, decay=5.0, partials=((1, 1.0),)):
    t = t_axis(dur)
    w = np.zeros(len(t))
    for mult, a in partials:
        w += a * np.sin(TWO_PI * freq * mult * t)
    return w * np.exp(-t * decay) * amp


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def write(name, buf):
    os.makedirs(OUT_DIR, exist_ok=True)
    peak = np.max(np.abs(buf)) + 1e-9
    data = np.clip(buf / peak * 0.85, -1.0, 1.0)
    pcm = (data * 32767).astype(np.int16)
    path = os.path.join(OUT_DIR, name + ".wav")
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"  {name}.wav  {len(buf)/SR:.2f}s")


def main():
    # kartu diletakkan: whoosh pendek + klik kayu
    write("card_play", mix(noise(0.10, 0.35, 38.0, 1), sweep(520, 180, 0.09, 0.30, 30.0)))
    # kartu dibuang: whoosh turun lebih lembut
    write("card_discard", mix(noise(0.13, 0.30, 30.0, 2), sweep(360, 120, 0.12, 0.22, 24.0)))
    # kartu dipilih: blip naik halus
    write("card_select", sweep(660, 880, 0.05, 0.35, 40.0))
    # skor bertambah: ding pendek
    write("score_tick", tone(880, 0.10, 0.35, 28.0, ((1, 1.0), (2.0, 0.35), (3.0, 0.15))))
    # boss kena: dentum rendah
    write("boss_hit", mix(sweep(160, 50, 0.20, 0.55, 14.0), noise(0.08, 0.25, 45.0, 3)))
    # potion: gelembung naik
    write("potion", mix(sweep(420, 760, 0.12, 0.30, 18.0), sweep(760, 1180, 0.14, 0.28, 16.0)))
    # kemenangan: arpeggio mayor pendek
    seq = [523.25, 659.25, 783.99, 1046.5]
    parts = [tone(f, 0.22, 0.28, 10.0, ((1, 1.0), (2, 0.3))) for f in seq]
    win = np.zeros(int(0.62 * SR))
    for i, p in enumerate(parts):
        s = int(i * 0.085 * SR)
        win[s:s + len(p)] += p
    write("victory_sting", win)
    # kalah: turun minor
    parts = [tone(f, 0.30, 0.30, 8.0, ((1, 1.0), (2, 0.3))) for f in [392.0, 329.63, 261.63, 196.0]]
    lose = np.zeros(int(0.95 * SR))
    for i, p in enumerate(parts):
        s = int(i * 0.13 * SR)
        lose[s:s + len(p)] += p
    write("defeat_sting", lose)
    # koin
    write("gold_gain", mix(tone(1318.5, 0.08, 0.30, 30.0), tone(1760.0, 0.14, 0.26, 22.0)))
    # panel naratif muncul
    write("narrative_open", mix(sweep(300, 420, 0.10, 0.22, 20.0), noise(0.06, 0.10, 50.0, 4)))
    print("Done.")


if __name__ == "__main__":
    main()
