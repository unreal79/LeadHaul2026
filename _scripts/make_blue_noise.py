"""
Bakes a tileable RGBA blue-noise texture used by the SSAO pass.

Each channel is an independent, rank-normalised high-frequency (blue) noise
pattern in 0..255. The SSAO denoise pass uses a different channel per
iteration so consecutive blur passes do not align, which keeps the result
free of visible structure.

Usage:
    python misc/make_blue_noise.py
"""

import numpy as np
from PIL import Image

SIZE = 64
OUTPUT = "../assets/textures/blueNoise.png"


def blue_noise(size, seed):
    """Returns a tileable, rank-normalised blue-noise pattern as uint8."""
    rng = np.random.default_rng(seed)
    white = rng.standard_normal((size, size))

    spectrum = np.fft.fft2(white)
    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    radius = np.sqrt(fx * fx + fy * fy)

    # High-pass filter: suppresses low frequencies, boosts high ones (blue noise).
    kernel = 1.0 - np.exp(-((radius / 0.10) ** 2))
    noise = np.real(np.fft.ifft2(spectrum * kernel))

    # Rank normalise so the histogram is perfectly uniform over 0..1.
    order = np.argsort(noise.ravel(), kind="stable")
    ranks = np.empty(size * size, dtype=np.float64)
    ranks[order] = np.arange(size * size)
    ranks /= (size * size - 1)

    return np.round(ranks.reshape(size, size) * 255.0).astype(np.uint8)


def main():
    channels = [blue_noise(SIZE, seed) for seed in (1337, 2027, 4099, 7919)]
    rgba = np.dstack(channels)
    Image.fromarray(rgba, mode="RGBA").save(OUTPUT)
    print(f"wrote {OUTPUT} ({SIZE}x{SIZE}, {len(channels)} blue-noise channels)")


if __name__ == "__main__":
    main()
