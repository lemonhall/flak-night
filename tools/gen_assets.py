"""Generate procedural textures and audio for FLAK NIGHT.

Run with the bundled python (numpy + Pillow).
Everything is deterministic (fixed seeds) so re-runs are stable.
"""
import os
import wave

import numpy as np
from PIL import Image

ROOT = r"E:\development\flak-night"
TEX = os.path.join(ROOT, "textures")
AUD = os.path.join(ROOT, "audio")
os.makedirs(TEX, exist_ok=True)
os.makedirs(AUD, exist_ok=True)

SR = 44100
rng = np.random.default_rng(20261224)


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def tile_noise(shape, beta=2.0, seed=0):
    """Tileable 1/f noise via random-phase spectrum."""
    r = np.random.default_rng(seed)
    h, w = shape
    fy = np.fft.fftfreq(h).astype(np.float32)[:, None]
    fx = np.fft.fftfreq(w).astype(np.float32)[None, :]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    amp = f ** (-beta / 2.0)
    spec = amp * np.exp(1j * r.uniform(0, 2 * np.pi, (h, w)))
    spec[0, 0] = 0
    img = np.real(np.fft.ifft2(spec))
    img -= img.min()
    img /= img.max() + 1e-9
    return img.astype(np.float32)


def normal_map(height, strength=2.0, flip_green=True):
    dx = np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)
    dy = np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)
    if not flip_green:
        dy = -dy
    n = np.dstack((-dx * strength, dy * strength, np.ones_like(height)))
    n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9
    return ((n * 0.5 + 0.5) * 255.0).astype(np.uint8)


def save_png(name, arr, mode="RGB"):
    Image.fromarray(arr, mode).save(os.path.join(TEX, name), optimize=True)
    print("tex", name, arr.shape)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


# ----------------------------------------------------------------------------
# textures
# ----------------------------------------------------------------------------
def make_snow():
    shape = (1024, 1024)
    n1 = tile_noise(shape, 1.1, 11)
    n2 = tile_noise(shape, 2.6, 12)
    n3 = tile_noise(shape, 4.2, 13)
    h = 0.55 * n1 + 0.3 * n2 + 0.15 * n3
    # wind ripples
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
    ripple = np.sin(xx * 0.09 + np.sin(yy * 0.021) * 2.0) * 0.5 + 0.5
    h = h * 0.8 + ripple * 0.2 * (0.4 + 0.6 * n2)

    base = np.array([0.78, 0.81, 0.87], np.float32)
    dark = np.array([0.55, 0.60, 0.69], np.float32)
    warm = np.array([0.72, 0.70, 0.66], np.float32)
    col = base[None, None, :] * (0.86 + 0.22 * h[..., None])
    col = col * (1 - 0.16 * n2[..., None]) + dark[None, None, :] * 0.16 * n2[..., None]
    col = col * (1 - 0.10 * smoothstep(0.6, 0.95, n3)[..., None])
    col = col + warm[None, None, :] * 0.05 * smoothstep(0.55, 0.85, n1)[..., None]
    # sparkle: sparse bright grains
    spark = (rng.random(shape) > 0.99965).astype(np.float32)
    col = col + spark[..., None] * 0.55
    col = np.clip(col, 0, 1)
    save_png("snow_albedo.png", (col * 255).astype(np.uint8))
    save_png("snow_normal.png", normal_map(h, 1.1, True), "RGB")
    # roughness: snow is mostly rough, some icy patches are smoother
    rough = 0.72 + 0.22 * (1 - n2)
    rough = np.dstack([rough, rough, rough])
    save_png("snow_rough.png", (np.clip(rough, 0, 1) * 255).astype(np.uint8))


def make_concrete():
    shape = (1024, 1024)
    n1 = tile_noise(shape, 1.4, 21)
    n2 = tile_noise(shape, 3.0, 22)
    n3 = tile_noise(shape, 5.5, 23)
    h = 0.5 * n1 + 0.3 * n2 + 0.2 * n3

    # expansion joints every 256 px
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    joint = ((xx % 256) < 4) | ((yy % 256) < 4)
    h = h * 0.9
    h[joint] -= 0.35

    # stains and oil patches
    stain = smoothstep(0.62, 0.85, n1)
    oil = smoothstep(0.72, 0.9, tile_noise(shape, 1.8, 24))

    base = np.array([0.30, 0.30, 0.29], np.float32)
    light = np.array([0.47, 0.46, 0.43], np.float32)
    hc = np.clip(h, 0.0, 1.0)
    col = base[None, None, :] + (light - base)[None, None, :] * (hc[..., None] ** 1.4)
    col = col * (1 - 0.35 * stain[..., None])
    col = col * (1 - 0.28 * oil[..., None])
    col = col - 0.12 * joint[..., None]
    # pale chalk marks
    chalk = smoothstep(0.86, 0.97, tile_noise(shape, 2.2, 25)) * 0.35
    col = col + chalk[..., None]
    col = np.clip(col, 0, 1)
    save_png("concrete_albedo.png", (col * 255).astype(np.uint8))
    h2 = np.clip(h, 0, None)
    save_png("concrete_normal.png", normal_map(h2, 2.2, True), "RGB")


def make_metal():
    shape = (512, 512)
    n = tile_noise(shape, 1.6, 31)
    brush = tile_noise((shape[0], shape[1]), 0.6, 32)
    h = 0.3 * n + 0.7 * brush
    save_png("metal_normal.png", normal_map(h, 0.8, True), "RGB")
    # snow dusting overlay (alpha)
    dust = tile_noise(shape, 2.2, 33)
    a = smoothstep(0.55, 0.9, dust) * 190
    rgba = np.zeros((shape[0], shape[1], 4), np.uint8)
    rgba[..., 0] = 232
    rgba[..., 1] = 238
    rgba[..., 2] = 246
    rgba[..., 3] = a.astype(np.uint8)
    save_png("snow_dust.png", rgba, "RGBA")


def radial(size, power=2.0, core=0.0):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2.0
    r = np.sqrt((x - c) ** 2 + (y - c) ** 2) / c
    v = np.clip(1 - r, 0, 1) ** power
    if core > 0:
        v = np.clip(v + np.clip(1 - r / core, 0, 1) ** 1.5, 0, 1)
    return v


def make_smoke():
    size = 256
    n = tile_noise((size, size), 2.0, 41)
    n2 = tile_noise((size, size), 3.2, 42)
    r = radial(size, 1.2)
    a = np.clip((0.55 * n + 0.45 * n2) * r * 2.1 - 0.25, 0, 1) ** 1.2
    a *= radial(size, 0.6) ** 0.6
    rgba = np.zeros((size, size, 4), np.uint8)
    shade = 0.72 + 0.28 * n
    rgba[..., 0] = (235 * shade).astype(np.uint8)
    rgba[..., 1] = (238 * shade).astype(np.uint8)
    rgba[..., 2] = (244 * shade).astype(np.uint8)
    rgba[..., 3] = (a * 235).astype(np.uint8)
    save_png("smoke.png", rgba, "RGBA")


def make_flash():
    size = 256
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2.0
    dx, dy = (x - c) / c, (y - c) / c
    r = np.sqrt(dx * dx + dy * dy) + 1e-6
    ang = np.arctan2(dy, dx)
    core = np.clip(1 - r / 0.22, 0, 1) ** 1.4
    glow = np.clip(1 - r, 0, 1) ** 3.4
    # 6 irregular spikes
    spikes = np.zeros_like(r)
    for i in range(6):
        a0 = i * np.pi / 3 + 0.35
        w = 0.16 + 0.08 * ((i * 37) % 5) / 4.0
        d = np.abs(np.angle(np.exp(1j * (ang - a0))))
        spikes += np.clip(1 - d / w, 0, 1) ** 2 * np.clip(1 - r, 0, 1) ** 1.2
    v = np.clip(core * 1.7 + glow * 0.7 + spikes * 0.55, 0, 1)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., 0] = 255
    rgba[..., 1] = (185 + 60 * core).astype(np.uint8)
    rgba[..., 2] = (90 + 120 * core).astype(np.uint8)
    rgba[..., 3] = (v * 255).astype(np.uint8)
    save_png("flash.png", rgba, "RGBA")


def make_tracer():
    size = 64
    v = radial(size, 2.2, 0.35)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., 0] = 255
    rgba[..., 1] = (150 + 90 * v).astype(np.uint8)
    rgba[..., 2] = (60 + 100 * v).astype(np.uint8)
    rgba[..., 3] = (v * 255).astype(np.uint8)
    save_png("tracer.png", rgba, "RGBA")


def make_spark():
    size = 32
    v = radial(size, 1.6, 0.3)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., 0] = 255
    rgba[..., 1] = (200 + 40 * v).astype(np.uint8)
    rgba[..., 2] = (130 + 80 * v).astype(np.uint8)
    rgba[..., 3] = (v * 255).astype(np.uint8)
    save_png("spark.png", rgba, "RGBA")


def make_snowflake():
    size = 32
    v = radial(size, 1.4, 0.25)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., 0] = 245
    rgba[..., 1] = 248
    rgba[..., 2] = 255
    rgba[..., 3] = (v * 235).astype(np.uint8)
    save_png("snowflake.png", rgba, "RGBA")


def make_flare():
    size = 128
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2.0
    dx, dy = (x - c) / c, (y - c) / c
    r = np.sqrt(dx * dx + dy * dy) + 1e-6
    ring = np.exp(-((r - 0.55) / 0.09) ** 2) * 0.5
    core = np.clip(1 - r / 0.12, 0, 1) ** 2
    rays = np.clip(1 - np.abs(dy) / 0.02, 0, 1) * np.clip(1 - np.abs(dx), 0, 1) ** 2
    rays += np.clip(1 - np.abs(dx) / 0.02, 0, 1) * np.clip(1 - np.abs(dy), 0, 1) ** 2
    v = np.clip(ring + core * 2.0 + rays * 0.6, 0, 1)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., 0] = 255
    rgba[..., 1] = 235
    rgba[..., 2] = 200
    rgba[..., 3] = (v * 255).astype(np.uint8)
    save_png("flare.png", rgba, "RGBA")


# ----------------------------------------------------------------------------
# audio helpers
# ----------------------------------------------------------------------------
def envelope(n, attack=0.002, decay=6.0):
    t = np.arange(n, dtype=np.float32) / SR
    a = np.clip(t / max(attack, 1e-5), 0, 1)
    return a * np.exp(-t * decay)


def bandpass(x, lo, hi):
    if len(x) < 8:
        return x
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    f = np.maximum(f, 1e-3)
    mask = 1.0 / (1.0 + (lo / f) ** 4) * 1.0 / (1.0 + (f / hi) ** 4)
    return np.fft.irfft(X * mask, n=len(x)).astype(np.float32)


def lowpass(x, cutoff):
    return bandpass(x, 1.0, cutoff)


def highpass(x, cutoff):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    mask = 1.0 / (1.0 + (cutoff / np.maximum(f, 1e-3)) ** 4)
    return np.fft.irfft(X * mask, n=len(x)).astype(np.float32)


def reverb(x, decay=1.8, wet=0.26, pre=0.012):
    n_ir = int(min(3.0, len(x) / SR * 0.7) * SR)
    if n_ir < 64:
        return x
    ir_t = np.arange(n_ir, dtype=np.float32) / SR
    ir = np.random.default_rng(99).normal(0, 1, n_ir).astype(np.float32)
    ir *= np.exp(-ir_t * decay)
    ir = bandpass(ir, 60, 7000)
    ir[: int(pre * SR)] *= 0.2
    ir /= np.sqrt(np.sum(ir * ir)) + 1e-9
    n = len(x) + n_ir
    nfft = 1 << int(np.ceil(np.log2(n)))
    y = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:n]
    y = y[: len(x)]
    return (x * (1 - wet) + y * wet).astype(np.float32)


def normalize(x, peak=0.92):
    m = float(np.max(np.abs(x))) + 1e-9
    return (x * (peak / m)).astype(np.float32)


def loopify(x, fade=0.25):
    n = int(fade * SR)
    if n * 2 >= len(x):
        return x
    N = len(x)
    w = np.linspace(0, 1, n, dtype=np.float32)
    y = x[:-n].copy()
    y[:n] = x[N - n : N] * (1 - w) + x[:n] * w
    # tiny fade at the very end into the first sample to avoid a click
    k = min(int(0.005 * SR), len(y) // 8)
    y[-k:] *= np.linspace(1, 0, k, dtype=np.float32)
    y[:k] *= np.linspace(0, 1, k, dtype=np.float32)
    return y


def save_wav(name, x, loop=False):
    x = np.nan_to_num(x).astype(np.float32)
    if loop:
        x = loopify(x)
    x = normalize(x)
    pcm = (np.clip(x, -1, 1) * 32767.0).astype("<i2")
    path = os.path.join(AUD, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wav", name, f"{len(pcm)/SR:.2f}s", f"{os.path.getsize(path)/1024:.0f}KB")


# ----------------------------------------------------------------------------
# audio content
# ----------------------------------------------------------------------------
def gun_shot(dur=0.85, f0=72.0, bright=1.0, tail=10.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = np.random.default_rng(int(f0 * 13)).normal(0, 1, n).astype(np.float32)
    crack = bandpass(noise, 900, 8000) * np.exp(-t * 60.0) * (1.1 * bright)
    body = bandpass(noise, 90, 1100) * np.exp(-t * 13.0) * 0.75
    thump = np.sin(2 * np.pi * (f0 + 45 * np.exp(-t * 28)) * t) * np.exp(-t * 16.0) * 0.85
    mech = bandpass(noise, 2400, 10000) * np.exp(-t * 130.0) * 0.45
    tail_n = bandpass(noise, 60, 600) * np.exp(-t * tail) * 0.25
    x = crack + body + thump + mech + tail_n
    return reverb(x, 1.4, 0.18)


def explosion(dur=2.6, low=38.0, power=1.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = np.random.default_rng(int(low * 7)).normal(0, 1, n).astype(np.float32)
    crack = bandpass(noise, 500, 9000) * np.exp(-t * 24.0) * 1.1
    mid = bandpass(noise, 100, 1200) * np.exp(-t * 4.5) * 0.9
    rumble = lowpass(noise, 90) * np.exp(-t * 2.0) * 1.6
    sub = np.sin(2 * np.pi * (low + 25 * np.exp(-t * 4)) * t) * np.exp(-t * 3.2) * 1.4
    x = (crack + mid + rumble + sub) * power
    return reverb(x, 1.1, 0.35)


def flak_thump(dur=1.4):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = np.random.default_rng(123).normal(0, 1, n).astype(np.float32)
    body = bandpass(noise, 70, 700) * np.exp(-t * 7.0) * 1.2
    crack = bandpass(noise, 1200, 7000) * np.exp(-t * 40.0) * 0.35
    sub = np.sin(2 * np.pi * 52 * t) * np.exp(-t * 9.0) * 0.6
    return reverb(body + crack + sub, 1.6, 0.3)


def metal_hit(dur=0.4, base=520.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    x = np.zeros(n, np.float32)
    for i, ratio in enumerate([1.0, 2.31, 3.77, 5.13]):
        x += np.sin(2 * np.pi * base * ratio * t + i) * np.exp(-t * (9 + i * 4)) * (0.5 / (i + 1))
    noise = np.random.default_rng(7).normal(0, 1, n).astype(np.float32)
    x += bandpass(noise, 2000, 12000) * np.exp(-t * 70.0) * 0.5
    return x


def jet_loop(dur=2.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = np.random.default_rng(21).normal(0, 1, n).astype(np.float32)
    band = bandpass(noise, 250, 3200) * 0.9
    # slow spectral movement
    band *= 0.8 + 0.2 * np.sin(2 * np.pi * t / dur * 2)
    whine = (
        np.sin(2 * np.pi * 220 * t) * 0.10
        + np.sin(2 * np.pi * 440 * t + 0.3) * 0.06
        + np.sin(2 * np.pi * 880 * t + 1.1) * 0.03
    )
    rumble = np.sin(2 * np.pi * 55 * t) * 0.16
    x = band + whine + rumble
    return loopify(x, 0.2)


def prop_loop(dur=1.5):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = 46.0
    pulse = (np.sin(2 * np.pi * f * t) * 0.5 + 0.5) ** 6
    noise = np.random.default_rng(22).normal(0, 1, n).astype(np.float32)
    chop = bandpass(noise, 80, 1800) * (0.35 + 0.65 * pulse)
    whine = np.sin(2 * np.pi * 138 * t) * 0.05 + np.sin(2 * np.pi * 276 * t) * 0.03
    return loopify(chop + whine, 0.15)


def wind_loop(dur=8.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = np.random.default_rng(23).normal(0, 1, n).astype(np.float32)
    base = bandpass(noise, 40, 900) * 0.7
    gust = 0.55 + 0.45 * np.sin(2 * np.pi * t / dur * 1 + 0.7) * np.sin(2 * np.pi * t / dur * 3 + 1.9)
    x = base * gust + lowpass(noise, 120) * 0.4
    return loopify(x, 0.6)


def bells(dur=4.0, count=36):
    n = int(dur * SR)
    x = np.zeros(n, np.float32)
    times = np.sort(np.random.default_rng(24).uniform(0, dur - 0.6, count))
    for i, st in enumerate(times):
        s = int(st * SR)
        length = min(n - s, int(0.7 * SR))
        if length <= 0:
            continue
        t = np.arange(length, dtype=np.float32) / SR
        f = 2600 + 2400 * ((i * 37) % 11) / 10.0
        ring = (
            np.sin(2 * np.pi * f * t) * 0.5
            + np.sin(2 * np.pi * f * 1.51 * t) * 0.25
            + np.sin(2 * np.pi * f * 2.03 * t) * 0.12
        )
        ring *= np.exp(-t * 16.0) * (0.5 + 0.5 * ((i * 13) % 7) / 6.0)
        x[s : s + length] += ring
    return loopify(x, 0.3)


def music_menu(dur=24.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    x = np.zeros(n, np.float32)
    # Am - F - C - G, 6 s each
    chords = [
        [220.0, 261.63, 329.63],
        [174.61, 220.0, 261.63],
        [261.63, 329.63, 392.0],
        [196.0, 246.94, 293.66],
    ]
    seg = dur / 4.0
    for c in range(4):
        st = c * seg
        env = np.clip((t - st) / 1.6, 0, 1) * np.clip((st + seg + 1.4 - t) / 1.4, 0, 1)
        for j, f in enumerate(chords[c]):
            det = 1.0 + 0.0015 * (j - 1)
            x += np.sin(2 * np.pi * f * det * t + c) * 0.055 * env
            x += np.sin(2 * np.pi * f * 0.5 * t) * 0.03 * env
    # sub drone
    x += np.sin(2 * np.pi * 55 * t) * 0.05 * (0.6 + 0.4 * np.sin(2 * np.pi * t / dur))
    # distant taiko every 3 s
    for k in range(int(dur / 3)):
        st = int((k * 3.0 + 0.4) * SR)
        length = min(n - st, int(1.2 * SR))
        tt = np.arange(length, dtype=np.float32) / SR
        hit = np.sin(2 * np.pi * (58 + 20 * np.exp(-tt * 8)) * tt) * np.exp(-tt * 4.0)
        hit += bandpass(np.random.default_rng(k).normal(0, 1, length).astype(np.float32), 60, 400) * np.exp(-tt * 9) * 0.3
        x[st : st + length] += hit * 0.22
    # airy noise bed
    noise = np.random.default_rng(25).normal(0, 1, n).astype(np.float32)
    x += bandpass(noise, 300, 2400) * 0.025
    x = reverb(x, 0.9, 0.42)
    # fade loop seam
    return loopify(x, 1.5)


def music_combat(dur=16.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    x = np.zeros(n, np.float32)
    bpm = 92.0
    beat = 60.0 / bpm
    # drone
    x += (np.sin(2 * np.pi * 55 * t) * 0.10 + np.sin(2 * np.pi * 82.5 * t) * 0.05)
    x *= 0.8 + 0.2 * np.sin(2 * np.pi * t / dur * 4)
    # kick + tom pattern
    steps = int(dur / beat)
    for k in range(steps):
        st = int(k * beat * SR)
        if st >= n - 100:
            break
        length = min(n - st, int(0.5 * SR))
        tt = np.arange(length, dtype=np.float32) / SR
        amp = 1.0 if k % 4 == 0 else (0.45 if k % 2 == 0 else 0.25)
        hit = np.sin(2 * np.pi * (48 + 30 * np.exp(-tt * 20)) * tt) * np.exp(-tt * 12) * amp
        x[st : st + length] += hit * 0.5
        if k % 2 == 1:
            noise = np.random.default_rng(k + 3).normal(0, 1, length).astype(np.float32)
            x[st : st + length] += bandpass(noise, 3000, 11000) * np.exp(-tt * 60) * 0.06
    # tense string-ish cluster
    for f in (110.0, 116.54, 164.81):
        x += np.sin(2 * np.pi * f * t) * 0.02 * (0.5 + 0.5 * np.sin(2 * np.pi * t / dur * 2))
    x = reverb(x, 1.2, 0.25)
    return loopify(x, 1.0)


def make_audio():
    save_wav("cannon_35.wav", gun_shot(0.8, 76.0, 1.0))
    save_wav("cannon_35_b.wav", gun_shot(0.8, 70.0, 0.9))
    save_wav("cannon_57.wav", gun_shot(1.35, 46.0, 1.25, 6.0))
    save_wav("explosion_small.wav", explosion(1.9, 44.0, 1.0))
    save_wav("explosion_big.wav", explosion(3.0, 32.0, 1.4))
    save_wav("flak.wav", flak_thump(1.4))
    save_wav("hit_metal.wav", metal_hit(0.45, 620.0))
    save_wav("ricochet.wav", metal_hit(0.32, 1250.0))
    save_wav("jet_loop.wav", jet_loop(2.0), True)
    save_wav("prop_loop.wav", prop_loop(1.5), True)
    save_wav("wind_loop.wav", wind_loop(8.0), True)
    save_wav("bells.wav", bells(4.0), True)
    save_wav("music_menu.wav", music_menu(24.0), True)
    save_wav("music_combat.wav", music_combat(16.0), True)
    # ui click
    n = int(0.09 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    click = np.sin(2 * np.pi * 1400 * t) * np.exp(-t * 90) * 0.6
    click += bandpass(np.random.default_rng(5).normal(0, 1, n).astype(np.float32), 1500, 9000) * np.exp(-t * 120) * 0.4
    save_wav("ui_click.wav", click)
    # alarm: two-tone siren, 2.4 s
    n = int(2.4 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    sweep = 480 + 220 * np.sin(2 * np.pi * 0.8 * t)
    phase = 2 * np.pi * np.cumsum(sweep) / SR
    alarm = np.sin(phase) * 0.5 * (0.6 + 0.4 * np.sin(2 * np.pi * 1.6 * t))
    alarm = reverb(alarm, 1.2, 0.3)
    save_wav("alarm.wav", alarm)
    # wave horn: low ship horn
    n = int(2.2 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    horn = np.sin(2 * np.pi * 92 * t) + 0.6 * np.sin(2 * np.pi * 138 * t) + 0.4 * np.sin(2 * np.pi * 184 * t)
    horn *= np.clip(t / 0.25, 0, 1) * np.clip((2.2 - t) / 0.8, 0, 1)
    horn += bandpass(np.random.default_rng(6).normal(0, 1, n).astype(np.float32), 40, 500) * 0.15
    save_wav("horn.wav", reverb(horn, 1.6, 0.4))
    # flyby whoosh
    n = int(1.1 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = np.random.default_rng(8).normal(0, 1, n).astype(np.float32)
    whoosh = bandpass(noise, 200, 2400) * np.exp(-((t - 0.35) / 0.18) ** 2)
    save_wav("whoosh.wav", whoosh)
    # santa sparkle
    n = int(1.6 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    sp = np.zeros(n, np.float32)
    for i in range(22):
        st = int(np.random.default_rng(30 + i).uniform(0, 1.1) * SR)
        length = min(n - st, int(0.4 * SR))
        tt = np.arange(length, dtype=np.float32) / SR
        f = 1800 + 2600 * (i % 9) / 8.0
        sp[st : st + length] += np.sin(2 * np.pi * f * tt) * np.exp(-tt * 22) * 0.25
    save_wav("sparkle.wav", sp)


if __name__ == "__main__":
    make_snow()
    make_concrete()
    make_metal()
    make_smoke()
    make_flash()
    make_tracer()
    make_spark()
    make_snowflake()
    make_flare()
    make_audio()
    print("done")
