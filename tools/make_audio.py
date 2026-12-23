"""Временный свист падающей кости, die_fall.wav. Остальные звуки сделаны в ElevenLabs.

Запуск: python3 tools/make_audio.py (нужен numpy).
"""
import pathlib
import wave

import numpy as np

SR = 22050
n = int(SR * 0.9)
x = np.sin(2 * np.pi * np.cumsum(np.linspace(900, 220, n)) / SR) * np.linspace(0.1, 1, n) * 0.3
out = pathlib.Path(__file__).parent.parent / "game" / "audio" / "die_fall.wav"
with wave.open(str(out), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((x * 32767).astype("<i2").tobytes())
