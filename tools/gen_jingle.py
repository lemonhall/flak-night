"""Generate a loopable bell-carillon Jingle Bells chorus for the Santa easter egg."""
import math
import wave

import numpy as np

SR = 44100
BPM = 138.0
SPB = 60.0 / BPM
OUT = "audio/jingle_bells.wav"

# note -> frequency (Hz)
N = {
    "C4": 261.63,
    "D4": 293.66,
    "E4": 329.63,
    "F4": 349.23,
    "G4": 392.00,
    "A4": 440.00,
    "B4": 493.88,
    "C5": 523.25,
}

# (note, beats) — the familiar chorus, phrased for bells.
A = [
    ("E4", 0.5), ("E4", 0.5), ("E4", 1.0),
    ("E4", 0.5), ("E4", 0.5), ("E4", 1.0),
    ("E4", 0.5), ("G4", 0.5), ("C4", 0.5), ("D4", 0.5), ("E4", 1.0),
]
B = [
    ("F4", 0.5), ("F4", 0.5), ("F4", 0.5), ("F4", 0.5),
    ("F4", 0.5), ("E4", 0.5), ("E4", 0.5), ("E4", 0.5), ("E4", 1.0),
    ("E4", 0.5), ("D4", 0.5), ("D4", 0.5), ("E4", 0.5), ("D4", 1.0),
    ("G4", 1.0),
]
C = [
    ("F4", 0.5), ("F4", 0.5), ("F4", 0.5), ("F4", 0.5),
    ("F4", 0.5), ("E4", 0.5), ("E4", 0.5), ("E4", 1.0),
    ("G4", 0.5), ("G4", 0.5), ("F4", 0.5), ("D4", 0.5),
    ("C4", 2.0),
]
MELODY = A + B + A + C


def bell(freq: float, dur: float, amp: float) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = np.arange(n) / SR
    # inharmonic bell partials, highs decay faster
    partials = [(1.0, 1.0, 1.00), (2.01, 0.48, 0.72), (2.99, 0.26, 0.52),
                (4.07, 0.16, 0.38), (5.43, 0.09, 0.28), (7.1, 0.05, 0.20)]
    sig = np.zeros(n)
    for ratio, weight, decay in partials:
        phase = np.random.uniform(0, 2 * math.pi)
        sig += weight * np.sin(2 * math.pi * freq * ratio * t + phase) * np.exp(-t / (1.8 * decay))
    # soft strike transient
    strike = np.random.randn(n) * np.exp(-t / 0.012) * 0.12
    env = (1.0 - np.exp(-t / 0.0035))
    return (sig + strike) * env * amp


def sleigh_bell(dur: float = 0.18) -> np.ndarray:
    """Tiny high shimmer, like a harness bell."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = np.random.randn(n)
    # crude high-pass
    noise = noise - np.concatenate(([0.0], noise[:-1])) * 0.92
    env = np.exp(-t / 0.045)
    return noise * env


def main() -> None:
    np.random.seed(7)
    total_beats = sum(b for _, b in MELODY)
    total_samples = int((total_beats * SPB + 2.2) * SR)
    mix = np.zeros(total_samples)

    pos = 0.0
    for note, beats in MELODY:
        freq = N[note]
        start = int(pos * SPB * SR)
        dur = beats * SPB * 1.9
        sig = bell(freq, dur, 0.22)
        end = min(total_samples, start + len(sig))
        mix[start:end] += sig[: end - start]
        # soft octave sparkle
        if beats >= 1.0:
            sp = bell(freq * 2.0, beats * SPB * 1.2, 0.045)
            e = min(total_samples, start + len(sp))
            mix[start:e] += sp[: e - start]
        pos += beats

    # harness sleigh bells on every beat
    beat = 0.0
    while beat < total_beats:
        s = int(beat * SPB * SR)
        j = sleigh_bell()
        e = min(total_samples, s + len(j))
        mix[s:e] += j[: e - s] * 0.10
        beat += 1.0

    # simple stereo-ish reverb via delayed taps (mono file)
    for delay, gain in ((0.11, 0.26), (0.23, 0.16), (0.37, 0.09)):
        d = int(delay * SR)
        mix[d:] += mix[:-d] * gain

    # gentle low-pass to remove harsh highs
    kernel = np.ones(7) / 7.0
    mix = np.convolve(mix, kernel, mode="same")

    peak = float(np.max(np.abs(mix))) or 1.0
    mix = mix / peak * 0.82
    pcm = np.clip(mix * 32767.0, -32768, 32767).astype("<i2")

    with wave.open(OUT, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"wrote {OUT}  {len(pcm)/SR:.2f}s  {peak:.2f} peak")


if __name__ == "__main__":
    main()
