"""Синтез всех звуков пролога. Запуск: python3 tools/make_audio.py (нужны numpy и ffmpeg)."""
import os
import subprocess
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "audio")
rng = np.random.default_rng(20)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def lowpass(x, cutoff):
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(f / (1 + (hz / cutoff) ** 4), len(x))


def bandpass(x, lo, hi):
    return lowpass(x, hi) - lowpass(x, lo)


def noise(sec):
    return rng.standard_normal(int(SR * sec))


def knock(freq, sec=0.18, hard=1.0):
    x = t(sec)
    body = np.sin(2 * np.pi * freq * x * (1 + 0.15 * np.exp(-x * 60))) * np.exp(-x * 34)
    return body + hard * lowpass(noise(sec), 2400) * np.exp(-x * 120) * 0.7


def mix(length, *parts):
    out = np.zeros(int(SR * length))
    for at, sig, gain in parts:
        i = int(at * SR)
        sig = sig[: len(out) - i]
        out[i : i + len(sig)] += sig * gain
    return out


def save(name, x, peak=0.8, ogg=False):
    x = x / np.max(np.abs(x)) * peak
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "3",
                        path.replace(".wav", ".ogg")], check=True)
        os.remove(path)


def pluck(freq, sec, bright=0.5):
    """Струна Карплуса-Стронга, это лютня в зале."""
    n = int(SR / freq)
    buf = lowpass(rng.uniform(-1, 1, max(n, 8)), 2500 + 3000 * bright)
    out = np.empty(int(SR * sec))
    for i in range(0, len(out), n):
        chunk = min(n, len(out) - i)
        out[i : i + chunk] = buf[:chunk]
        buf = 0.996 * (0.5 * buf + 0.5 * np.roll(buf, 1))
    return out * np.minimum(1, np.linspace(sec * 12, 0, len(out)))


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def tavern_tune():
    """16 тактов на три четверти, ре дорийский."""
    beat = 0.42
    chords = [(50, 57, 65), (48, 55, 64), (50, 57, 65), (45, 57, 64), (50, 57, 65), (53, 60, 69), (48, 55, 64), (50, 57, 65)] * 2
    tune = [74, 72, 69, 67, 69, 72, 69, 65, 67, 64, None, None, 74, 77, 76, 72, 69, 72, 67, 69, 64, 62, None, None,
            69, 69, 72, 76, 74, 72, 69, 67, 65, 64, None, 57, 65, 67, 69, 72, 69, 65, 67, 71, 67, 62, None, None]
    total = len(chords) * 3 * beat
    out = np.zeros(int(SR * total))

    def add(at, sig, gain):
        idx = (int(at * SR) + np.arange(len(sig))) % len(out)  # хвост переходит в начало, петля без щелчка
        np.add.at(out, idx, sig * gain)

    for bar, chord in enumerate(chords):
        for k, note in enumerate(chord):
            add((bar * 3 + k) * beat, pluck(hz(note), 1.6, 0.1), 0.5)
    for i, note in enumerate(tune):
        if note:
            add(i * beat + rng.uniform(0, 0.012), pluck(hz(note), 1.3, 0.6), 0.55)
            if i % 6 == 3:
                add((i + 0.5) * beat, pluck(hz(note - 2 if note - 2 in (72, 69, 67, 65) else note), 0.8, 0.5), 0.35)
    return out


def tavern_room(sec=12.0):
    """Гул голосов и потрескивание очага."""
    n = int(SR * sec)
    out = np.zeros(n)
    for f in (180, 230, 310, 420):
        env = np.abs(lowpass(rng.standard_normal(n), 2.2))
        out += bandpass(rng.standard_normal(n), f, f * 1.7) * env / env.max()
    out = out / np.abs(out).max()
    for at in rng.integers(0, n - 900, 70):
        out[at : at + 400] += lowpass(rng.standard_normal(400), 6000) * np.exp(-np.arange(400) / 45) * rng.uniform(0.1, 0.5)
    fade = SR // 2
    out[:fade] = out[:fade] * np.linspace(0, 1, fade) + out[-fade:] * np.linspace(1, 0, fade)
    return out[:-fade]


def choir(sec=9.0):
    x = t(sec)
    out = np.zeros(len(x))
    for note in (50, 57, 62, 65, 69):
        for _ in range(4):
            f = hz(note) * (1 + rng.uniform(-0.004, 0.004))
            phase = 2 * np.pi * f * x + 1.2 * np.sin(2 * np.pi * rng.uniform(4.2, 5.4) * x + rng.uniform(0, 6))
            for k in range(1, 9):
                formant = np.exp(-(((f * k - 650) / 260) ** 2)) + 0.6 * np.exp(-(((f * k - 1050) / 260) ** 2)) + 0.12 / k
                out += np.sin(k * phase) * formant
    env = np.minimum(1, x / 2.5) * np.minimum(1, (sec - x) / 3.0)
    out *= env
    wet = out.copy()
    for d, g in ((0.09, 0.5), (0.17, 0.4), (0.31, 0.3), (0.47, 0.2)):
        i = int(d * SR)
        wet[i:] += out[:-i] * g
    return wet


def creak(sec=1.7):
    x = t(sec)
    rate = 26 + 38 * np.sin(np.pi * x / sec) + 6 * np.sin(2 * np.pi * 3 * x)
    phase = np.cumsum(rate) / SR
    clicks = np.diff(np.floor(phase), prepend=0)
    ring = np.exp(-t(0.05) * 90) * (np.sin(2 * np.pi * 620 * t(0.05)) + 0.6 * np.sin(2 * np.pi * 1340 * t(0.05)))
    return np.convolve(clicks, ring)[: len(x)] * np.sin(np.pi * x / sec) ** 0.5


def main():
    os.makedirs(OUT, exist_ok=True)
    save("knock", knock(150))
    save("step", knock(95, 0.09, 0.5), 0.6)
    save("blip", np.sign(np.sin(2 * np.pi * 330 * t(0.035))) * np.exp(-t(0.035) * 70), 0.35)
    save("click", knock(520, 0.05, 0.3), 0.4)
    save("mug", mix(0.4, (0, knock(210, 0.2), 1), (0.03, np.sin(2 * np.pi * 1720 * t(0.3)) * np.exp(-t(0.3) * 18), 0.25)))
    save("pour", bandpass(noise(0.9), 500, 2600) * np.sin(np.pi * t(0.9) / 0.9) ** 0.4 * (1 + 0.4 * np.sin(2 * np.pi * 17 * t(0.9))), 0.4)
    save("paper", bandpass(noise(0.4), 1500, 7000) * np.abs(np.sin(2 * np.pi * 7 * t(0.4))) * np.exp(-t(0.4) * 5), 0.4)
    save("ok", mix(0.6, (0, pluck(hz(74), 0.5, 1), 0.7), (0.09, pluck(hz(81), 0.5, 1), 0.8)), 0.55)
    save("quest", mix(1.8, *[(i * 0.11, pluck(hz(n), 1.3, 0.8), 0.6) for i, n in enumerate((62, 69, 74, 77, 81))]), 0.7)
    save("die_fall", np.sin(2 * np.pi * np.cumsum(np.linspace(900, 220, int(SR * 0.9))) / SR) * np.linspace(0.1, 1, int(SR * 0.9)), 0.3)
    x = t(1.1)
    save("die_hit", np.sin(2 * np.pi * (48 + 60 * np.exp(-x * 22)) * x) * np.exp(-x * 6)
         + lowpass(noise(1.1), 1800) * np.exp(-x * 11) * 0.9
         + mix(1.1, *[(a, knock(f, 0.12), 0.35) for a, f in ((0.08, 310), (0.15, 240), (0.23, 380), (0.36, 280))]), 0.95)
    save("die_small", mix(0.5, (0, knock(120), 1), (0.12, knock(170), 0.5), (0.2, knock(200), 0.3)), 0.7)
    save("splash", bandpass(noise(0.8), 400, 3800) * np.exp(-t(0.8) * 6)
         + 0.4 * np.sin(2 * np.pi * (300 + 500 * t(0.8)) * t(0.8)) * np.exp(-t(0.8) * 12), 0.6)
    f = np.linspace(700, 1250, int(SR * 0.28))
    save("squeak", np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t(0.28)[: len(f)] / 0.28), 0.35)
    save("creak", creak(), 0.7)
    save("handle", mix(0.4, (0, knock(700, 0.06), 0.6), (0.12, knock(420, 0.12), 1)), 0.6)
    save("tavern_tune", tavern_tune(), 0.6, ogg=True)
    save("tavern_room", tavern_room(), 0.5, ogg=True)
    save("choir", choir(), 0.6, ogg=True)


main()
