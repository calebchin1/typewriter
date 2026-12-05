#!/usr/bin/env python3
"""Cuts the "Real Typewriter" sound pack out of BigSoundBank recordings (CC0).
Run from anywhere; expects the downloaded .wav files in the project folder."""
import array, pathlib, subprocess, tempfile, wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = pathlib.Path.home() / "Library/Application Support/BetterKeyboard/Packs/Real Typewriter"
RATE = 48000

# slot: (recording id, start seconds, end seconds, peak level)
CUTS = {
    # letters: clean strikes from one typing session, plus the single-key take
    "standard-down-1": (2842, 0.150, 0.370, 0.70),
    "standard-down-2": (2841, 0.638, 0.858, 0.70),
    "standard-down-3": (2841, 2.574, 2.780, 0.70),
    "standard-down-4": (2841, 3.434, 3.654, 0.70),
    "standard-down-5": (2841, 15.462, 15.668, 0.70),
    "standard-down-6": (2841, 38.240, 38.460, 0.70),
    "space-down": (2843, 0.080, 0.208, 0.65),
    "space-up": (2843, 0.208, 0.420, 0.45),
    "enter-down": (1065, 19.708, 19.783, 0.95),
    "enter-up": (1065, 19.783, 20.060, 0.40),
    "backspace-down": (1065, 21.960, 22.079, 0.80),
    "backspace-up": (1065, 22.079, 22.222, 0.25),
    "escape-down": (1065, 23.204, 23.560, 0.65),
    "shift-down": (1065, 16.714, 16.960, 0.65),
    "command-down": (1065, 1.878, 2.130, 0.75),
    "option-down": (1065, 24.146, 24.259, 0.55),
    "option-up": (1065, 24.259, 24.420, 0.20),
    "modifier-down": (1065, 23.894, 23.997, 0.50),
    "modifier-up": (1065, 23.997, 24.140, 0.18),
}

def recording(number, workdir):
    matches = list(ROOT.glob(f"*ID {number})*.wav"))
    if not matches:
        raise SystemExit(f"Missing BigSoundBank recording ID {number} in {ROOT}")
    target = pathlib.Path(workdir) / f"{number}.wav"
    subprocess.run(["afconvert", "-f", "WAVE", "-d", f"LEI16@{RATE}", "-c", "1",
                    str(matches[0]), str(target)], check=True)
    with wave.open(str(target)) as f:
        return array.array("h", f.readframes(f.getnframes()))

def cut(samples, start, end, level):
    piece = samples[int(start * RATE):int(end * RATE)]
    top = max(map(abs, piece))
    # Drop leading quiet so the sound begins the moment the key is pressed.
    first = next(i for i, v in enumerate(piece) if abs(v) > top * 0.06)
    piece = piece[max(0, first - 24):]
    fade_in, fade_out = 24, min(720, len(piece) // 3)
    scale = level * 32767 / top
    return array.array("h", (
        int(v * scale * min(1, i / fade_in) * min(1, (len(piece) - 1 - i) / fade_out))
        for i, v in enumerate(piece)))

OUT.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory() as workdir:
    cache = {}
    for slot, (number, start, end, level) in CUTS.items():
        if number not in cache:
            cache[number] = recording(number, workdir)
        with wave.open(str(OUT / f"{slot}.wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(cut(cache[number], start, end, level).tobytes())
print(f"Wrote {len(CUTS)} sounds to {OUT}")
