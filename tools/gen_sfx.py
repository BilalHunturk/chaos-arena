"""Kaos Arena ilk ses seti: tüm efektleri sayısal olarak sentezler (dış kaynak yok, sabit tohumlu, tekrarlanabilir).

Kullanım:  python tools/gen_sfx.py      -> assets/sfx/*.wav (44,1 kHz, 16 bit, tek kanal)
Ardından Godot içe aktarımı:  Godot --headless --path . --import

Her ses için 3 çeşit (_0.._2) üretilir; oyun her çalışta birini rastgele seçer ve perdesini ±%3 oynatır.
Bunlar geçici yer tutuculardır; ileride Kenney / ChipTone (CC0) gibi kaynaklardan gelen seslerle aynı adlarla değiştirilebilir.
"""
import os
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env(dur, attack=0.002, decay=0.1, hold=0.0):
    """Hızlı yükselen, üstel sönen zarf."""
    t = t_axis(dur)
    a = np.clip(t / max(attack, 1e-5), 0, 1)
    d = np.exp(-np.clip(t - attack - hold, 0, None) / max(decay, 1e-5))
    return a * d


def bell(dur, peak=0.4):
    """Ortada tepe yapan yumuşak zarf (savurma/hışırtı)."""
    t = t_axis(dur) / dur
    return np.sin(np.pi * np.clip(t, 0, 1) ** (np.log(0.5) / np.log(peak))) ** 2


def sweep_sine(dur, f0, f1, curve=4.0):
    t = t_axis(dur)
    f = f1 + (f0 - f1) * np.exp(-t * curve / dur)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def svf_band(x, fc, q=0.7):
    """Zamanla değişen merkez frekanslı bant geçiren (Chamberlin SVF). fc: dizi ya da sayı."""
    fc = np.broadcast_to(np.asarray(fc, dtype=float), x.shape)
    low = band = 0.0
    out = np.empty_like(x)
    damp = 1.0 / q
    for i in range(len(x)):
        f = 2 * np.sin(np.pi * min(fc[i], SR / 6) / SR)
        high = x[i] - low - damp * band
        band += f * high
        low += f * band
        out[i] = band
    return out


def lowpass(x, fc):
    a = np.exp(-2 * np.pi * fc / SR)
    y = np.empty_like(x)
    s = 0.0
    for i in range(len(x)):
        s = (1 - a) * x[i] + a * s
        y[i] = s
    return y


def highpass(x, fc):
    return x - lowpass(x, fc)


def metal(dur, f, rng, decay=0.08):
    """Uyumsuz kısmi seslerle metal tını (zincir halkası, çınlama)."""
    t = t_axis(dur)
    out = np.zeros_like(t)
    for k, amp in ((1.0, 1.0), (2.76, 0.6), (5.40, 0.4), (8.93, 0.25)):
        out += amp * np.sin(2 * np.pi * f * k * (1 + rng.uniform(-0.01, 0.01)) * t + rng.uniform(0, 6.28))
    return out * env(dur, 0.001, decay)


def place(dst, src, at):
    i = int(at * SR)
    n = min(len(src), len(dst) - i)
    if n > 0:
        dst[i:i + n] += src[:n]
    return dst


def note(freq, dur, decay=0.25, harm=0.35):
    t = t_axis(dur)
    s = np.sin(2 * np.pi * freq * t) + harm * np.sin(4 * np.pi * freq * t) + 0.12 * np.sin(6 * np.pi * freq * t)
    return s * env(dur, 0.004, decay)


def finish(x, gain_db=-1.0, fade=0.01):
    x = np.tanh(x / (np.max(np.abs(x)) + 1e-9) * 1.2)
    x /= np.max(np.abs(x)) + 1e-9
    n = int(fade * SR)
    if n and len(x) > n:
        x[-n:] *= np.linspace(1, 0, n)
    return x * 10 ** (gain_db / 20)


def write(name, x, gain_db=-1.0):
    x = finish(np.asarray(x, dtype=float), gain_db)
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# --- sesler ----------------------------------------------------------------

def hit_light(rng):
    d = 0.13
    thump = sweep_sine(d, rng.uniform(190, 230), 70, 6) * env(d, 0.001, 0.045)
    click = highpass(rng.standard_normal(int(SR * d)), 2500) * env(d, 0.0005, 0.008)
    body = lowpass(rng.standard_normal(int(SR * d)), 1800) * env(d, 0.001, 0.03)
    return thump * 1.0 + click * 0.5 + body * 0.9


def hit_heavy(rng):
    d = 0.26
    thump = sweep_sine(d, rng.uniform(140, 170), 45, 5) * env(d, 0.001, 0.09)
    crunch = np.tanh(3 * lowpass(rng.standard_normal(int(SR * d)), 2400)) * env(d, 0.001, 0.06)
    click = highpass(rng.standard_normal(int(SR * d)), 3000) * env(d, 0.0005, 0.012)
    return thump * 1.2 + crunch * 0.8 + click * 0.5


def hit_kill(rng):
    d = 0.55
    boom = sweep_sine(d, 120, 35, 4) * env(d, 0.002, 0.18)
    crunch = np.tanh(4 * lowpass(rng.standard_normal(int(SR * d)), 3000)) * env(d, 0.001, 0.09)
    ring = metal(d, rng.uniform(620, 700), rng, 0.22) * 0.35
    return boom * 1.3 + crunch * 0.8 + ring


def whoosh(rng, d, f_lo, f_hi, q, peak=0.45, grit=0.0):
    t = t_axis(d) / d
    fc = f_lo + (f_hi - f_lo) * np.sin(np.pi * np.clip(t, 0, 1)) ** 1.5
    x = svf_band(rng.standard_normal(int(SR * d)), fc, q) * bell(d, peak)
    if grit:
        x += grit * highpass(rng.standard_normal(int(SR * d)), 4000) * bell(d, peak) * 0.3
    return x


def swing_blade(rng):
    return whoosh(rng, 0.17, rng.uniform(900, 1100), rng.uniform(4200, 5200), 2.2, 0.35, grit=1.0)


def swing_chain(rng):
    d = 0.26
    x = whoosh(rng, d, 300, rng.uniform(1300, 1600), 1.4, 0.5)
    for i in range(6):  # halka şıngırtısı
        place(x, metal(0.06, rng.uniform(1800, 2600), rng, 0.012) * 0.25, 0.02 + i * 0.03 + rng.uniform(0, 0.01))
    return x


def throw_rock(rng):
    d = 0.22
    x = whoosh(rng, d, 200, rng.uniform(700, 900), 1.0, 0.3)
    grind = lowpass(rng.standard_normal(int(SR * d)), 600) * env(d, 0.003, 0.05)
    return x + grind * 1.2


def dash(rng):
    d = 0.14  # dash anlık hissettirmeli: kısa
    x = whoosh(rng, d, rng.uniform(500, 650), rng.uniform(2600, 3200), 0.9, 0.2)
    return x * env(d, 0.001, 0.07) * 1.5


def hook_throw(rng):
    d = 0.3
    x = whoosh(rng, d, 700, 2200, 1.6, 0.25) * 0.6
    for i in range(10):
        place(x, metal(0.05, rng.uniform(2200, 3000), rng, 0.01) * 0.3, i * 0.022 + rng.uniform(0, 0.006))
    return x


def wall_raise(rng):
    d = 0.42
    rumble = lowpass(rng.standard_normal(int(SR * d)), 220) * env(d, 0.01, 0.16) * 3
    thud = sweep_sine(d, 110, 40, 5) * env(d, 0.002, 0.12)
    for i in range(5):
        place(rumble, lowpass(rng.standard_normal(int(SR * 0.04)), 1500) * env(0.04, 0.001, 0.01) * 0.6, rng.uniform(0.02, 0.25))
    return rumble + thud


def interrupt(rng):
    d = 0.32
    clang = metal(d, rng.uniform(820, 900), rng, 0.12)
    return place(clang, hit_light(rng), 0.0)


def death(rng):
    d = 0.6
    fall = sweep_sine(d, 520, 90, 2.5) * env(d, 0.003, 0.25) * 0.6
    poof = lowpass(rng.standard_normal(int(SR * d)), 1200) * env(d, 0.002, 0.12)
    return fall + poof


def chime(freqs, gap, decay=0.3, tail=0.4):
    d = gap * len(freqs) + tail
    x = np.zeros(int(SR * d))
    for i, f in enumerate(freqs):
        place(x, note(f, tail + gap, decay), i * gap)
    return x


C5, D5, E5, G5, A5, C6, E6, G4 = 523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1318.5, 392.0


def main():
    rng = np.random.default_rng(20261122)
    makers = {
        "hit_light": hit_light, "hit_heavy": hit_heavy, "hit_kill": hit_kill,
        "swing_blade": swing_blade, "swing_chain": swing_chain, "throw_rock": throw_rock,
        "dash": dash, "hook_throw": hook_throw, "wall_raise": wall_raise, "interrupt": interrupt, "death": death,
    }
    for name, fn in makers.items():
        for v in range(3):
            write(f"{name}_{v}", fn(rng))
    write("flag_pickup_0", chime([E5, A5], 0.07))
    write("flag_drop_0", chime([A5, E5], 0.08, 0.2, 0.3), -4)
    write("flag_return_0", chime([G5, C6], 0.06, 0.2, 0.3), -4)
    write("flag_capture_0", chime([C5, E5, G5, C6], 0.09, 0.4, 0.7))
    write("match_end_0", chime([G4, C5, E5, G5, C6, E6], 0.11, 0.6, 1.0))
    print("yazıldı:", len(os.listdir(OUT)), "dosya ->", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
