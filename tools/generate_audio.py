"""Generator efek suara & musik latar Replication Rescue (sintesis sendiri, bebas lisensi).
Jalankan: python3 tools/generate_audio.py  (butuh numpy)
"""
import os, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
os.makedirs(OUT, exist_ok=True)
SR = 22050
rng = np.random.default_rng(7)


def save(name, data, peak=0.8):
    data = np.asarray(data, dtype=np.float64)
    m = np.max(np.abs(data)) or 1.0
    data = data / m * peak
    pcm = (data * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def t_arr(dur):
    return np.arange(int(SR * dur)) / SR


def osc(freq, kind="square"):
    """freq: array frekuensi per-sampel (Hz) atau skalar."""
    f = np.asarray(freq, dtype=np.float64)
    if f.ndim == 0:
        f = np.full(1, f)
    ph = np.cumsum(f) / SR
    if kind == "square":
        return np.sign(np.sin(2 * np.pi * ph)) * 0.6
    if kind == "saw":
        return 2 * (ph % 1.0) - 1
    if kind == "tri":
        return 2 * np.abs(2 * (ph % 1.0) - 1) - 1
    return np.sin(2 * np.pi * ph)


def sweep(f0, f1, dur, kind="square", decay=3.0):
    t = t_arr(dur)
    f = np.linspace(f0, f1, len(t))
    env = np.exp(-decay * t / dur)
    return osc(f, kind) * env


def tone(freq, dur, kind="square", decay=4.0, attack=0.005):
    t = t_arr(dur)
    f = np.full(len(t), freq)
    env = np.exp(-decay * t / dur) * np.minimum(1.0, t / attack)
    return osc(f, kind) * env


def noise(dur, decay=6.0):
    t = t_arr(dur)
    return rng.uniform(-1, 1, len(t)) * np.exp(-decay * t / dur)


def seq(notes, dur, kind="square", decay=3.0):
    return np.concatenate([tone(n, dur, kind, decay) for n in notes])


def hz(n):  # n = nomor nada MIDI
    return 440.0 * 2 ** ((n - 69) / 12)


# ------------------------------------------------------------------ SFX
save("sfx_jump", sweep(300, 700, 0.16, "square", 4))
save("sfx_dash", noise(0.2, 5) * 0.7 + sweep(900, 200, 0.2, "saw", 4) * 0.4)
save("sfx_attack", noise(0.14, 7) * 0.8 + sweep(700, 300, 0.14, "tri", 5) * 0.4)
save("sfx_hurt", sweep(420, 90, 0.35, "saw", 3))
save("sfx_enemy_die", sweep(800, 150, 0.22, "square", 4) + noise(0.22, 8) * 0.4)
save("sfx_packet", seq([880, 1320], 0.07, "square", 3))
save("sfx_heart", seq([hz(72), hz(76), hz(79), hz(84)], 0.08, "tri", 3))
save("sfx_ack", seq([1400, 1900], 0.05, "square", 4), 0.6)
save("sfx_power", sweep(300, 1400, 0.45, "square", 2))
save("sfx_buy", seq([700, 1000, 1300], 0.07, "tri", 3))
save("sfx_error", tone(150, 0.22, "square", 3))
save("sfx_success", seq([hz(72), hz(76), hz(79), hz(84), hz(88)], 0.11, "square", 2.5))
save(
    "sfx_win",
    np.concatenate(
        [seq([hz(72), hz(76), hz(79), hz(84)], 0.13, "square", 2.0), seq([hz(79), hz(84), hz(88), hz(91)], 0.13, "square", 2.0), tone(hz(96), 0.6, "tri", 2.5)]
    ),
)
save("sfx_lose", seq([hz(67), hz(64), hz(60), hz(55)], 0.2, "saw", 2.5))
save("sfx_click", tone(800, 0.05, "square", 5), 0.5)
save("sfx_alarm", np.concatenate([tone(620, 0.15, "square", 1.0), tone(880, 0.15, "square", 1.0)] * 3))
save("sfx_terminal_ok", seq([hz(76), hz(83)], 0.09, "square", 3))
save("sfx_store", seq([hz(60), hz(67), hz(72), hz(79)], 0.09, "tri", 2.5))
save("sfx_shield", sweep(500, 900, 0.12, "tri", 3) + noise(0.12, 8) * 0.3)


# ------------------------------------------------------------------ MUSIC
def drum_kick(dur=0.18):
    t = t_arr(dur)
    f = 140 * np.exp(-t * 28) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 18)


def hat(dur=0.05):
    return noise(dur, 9) * 0.4


def music(name, bpm, prog, arp_pattern, lead_kind="square", bass_kind="tri", kick=True, root_shift=0):
    step = 60.0 / bpm / 2.0  # 8th note
    n_step = len(prog) * 16
    total = int(SR * step * n_step)
    out = np.zeros(total + SR)
    for ci, chord in enumerate(prog):
        root, third, fifth = chord
        tones = [root + 12, third + 12, fifth + 12, root + 24]
        for s in range(16):
            idx = ci * 16 + s
            pos = int(SR * step * idx)
            note = tones[arp_pattern[s % len(arp_pattern)] % 4] + root_shift
            seg = tone(hz(note), step * 0.95, lead_kind, 3.5) * 0.30
            out[pos : pos + len(seg)] += seg
            if s % 4 == 0:
                b = tone(hz(root - 12 + root_shift), step * 3.6, bass_kind, 1.8) * 0.55
                out[pos : pos + len(b)] += b
            if kick and s % 4 == 0:
                k = drum_kick() * 0.7
                out[pos : pos + len(k)] += k
            if s % 2 == 1:
                h = hat() * 0.5
                out[pos : pos + len(h)] += h
    out = out[:total]
    # fade kecil di ujung supaya loop mulus
    fade = int(SR * 0.01)
    out[:fade] *= np.linspace(0, 1, fade)
    out[-fade:] *= np.linspace(1, 0, fade)
    save("music_" + name, out, 0.55)


A_MIN = [(57, 60, 64), (53, 57, 60), (48, 52, 55), (55, 59, 62)]  # Am F C G
D_MIN = [(50, 53, 57), (46, 50, 53), (53, 57, 60), (48, 52, 55)]  # Dm Bb F C
E_MIN = [(52, 55, 59), (48, 52, 55), (45, 48, 52), (47, 51, 54)]  # Em C Am B

# menu: tenang & lambat, tanpa kick
music("menu", 92, A_MIN, [0, 2, 1, 2, 0, 2, 1, 3], "tri", "tri", kick=False)
# game: ceria & energik
music("game", 124, D_MIN, [0, 1, 2, 1, 3, 2, 1, 2], "square", "tri", kick=True)
# tense (level 3): lebih cepat & gelap
music("tense", 140, E_MIN, [0, 2, 1, 3, 0, 3, 2, 1], "saw", "square", kick=True)
print("OK audio")
