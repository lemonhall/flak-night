"""Generate seamless terrain albedo textures for the ten map themes."""
import numpy as np
from PIL import Image

SIZE = 512


def periodic_noise(sigma: float, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    white = rng.random((SIZE, SIZE))
    fy = np.fft.fftfreq(SIZE)[:, None]
    fx = np.fft.fftfreq(SIZE)[None, :]
    filt = np.exp(-((fx * fx + fy * fy) / (sigma * sigma)))
    low = np.fft.ifft2(np.fft.fft2(white) * filt).real
    low -= low.min()
    low /= low.max()
    return low


def make(name: str, base: tuple[float, float, float], scale: float, seed: int) -> None:
    n1 = periodic_noise(0.012, seed)
    n2 = periodic_noise(0.055, seed + 1)
    n3 = periodic_noise(0.18, seed + 2)
    v = n1 * 0.55 + n2 * 0.30 + n3 * 0.15
    v = (v - v.mean()) * scale + 1.0
    rgb = np.clip(np.array(base)[None, None, :] * v[:, :, None], 0, 1)
    # a few darker pebbles / clumps
    rng = np.random.default_rng(seed + 9)
    for _ in range(900):
        x, y = rng.integers(0, SIZE, 2)
        r = rng.integers(0, 3)
        c = rgb[y, x] * rng.uniform(0.65, 0.9)
        rgb[max(0, y - r):y + r + 1, max(0, x - r):x + r + 1] = c
    img = Image.fromarray((rgb * 255).astype(np.uint8), "RGB")
    img.save(f"textures/{name}.png")
    print("wrote", name)


make("sand_albedo", (0.66, 0.52, 0.33), 0.55, 11)
make("grass_albedo", (0.33, 0.37, 0.22), 0.60, 21)
make("dry_grass_albedo", (0.48, 0.42, 0.24), 0.58, 31)
make("jungle_albedo", (0.20, 0.32, 0.16), 0.65, 41)
make("rock_albedo", (0.38, 0.36, 0.33), 0.45, 51)
