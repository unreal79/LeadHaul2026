# Generates a tile-safe, multi-scale normal map from a grayscale height map.

from pathlib import Path

import numpy as np
from PIL import Image

SCRIPT_DIR = Path(__file__).resolve().parent
INPUT_PATH = SCRIPT_DIR.parent / "assets" / "worldAtlas.webp"
OUTPUT_PATH = INPUT_PATH.with_name(f"{INPUT_PATH.stem}_normal{INPUT_PATH.suffix}")
TILE_SIZE = 256 # Must match the world atlas tile size.
STRENGTH = 4.0 # Higher values produce steeper normals.
DETAIL_STRENGTH = 1.25 # Higher values emphasize fine detail relative to coarse shapes.
COARSE_BLUR_PASSES = 2 # More passes smooth coarse shapes while preserving fine detail.
INVERT_Y = False # Flip the normal map's Y component for the target coordinate system.
LOSSLESS = False # Lossless WebP preserves exact normal values; lossy compression can introduce artifacts.
LOSSY_QUALITY = 90 # WebP lossy quality ranges from 0 (lowest) to 100 (highest).

# Normalized weights preserve average height.
_GAUSSIAN_1D = np.asarray([1.0, 4.0, 6.0, 4.0, 1.0], dtype=np.float32) / 16.0


def _blur(height, passes=1):
    """Blur a tile with a separable 5-tap Gaussian using reflected edges."""
    if passes < 0:
        raise ValueError("Blur passes must be zero or greater")

    blurred = height.copy()
    rows, columns = blurred.shape

    for _ in range(passes):
        padded = np.pad(blurred, ((0, 0), (2, 2)), mode="reflect")
        horizontal = np.zeros_like(blurred)
        for offset, weight in enumerate(_GAUSSIAN_1D):
            horizontal += padded[:, offset:offset + columns] * weight

        padded = np.pad(horizontal, ((2, 2), (0, 0)), mode="reflect")
        blurred = np.zeros_like(horizontal)
        for offset, weight in enumerate(_GAUSSIAN_1D):
            blurred += padded[offset:offset + rows, :] * weight

    return blurred


def _sobel(height):
    """Return normalized Sobel X/Y derivatives without sampling adjacent tiles."""
    padded = np.pad(height, 1, mode="reflect")

    dx = (
        padded[:-2, 2:]
        + 2.0 * padded[1:-1, 2:]
        + padded[2:, 2:]
        - padded[:-2, :-2]
        - 2.0 * padded[1:-1, :-2]
        - padded[2:, :-2]
    ) / 8.0

    dy = (
        padded[2:, :-2]
        + 2.0 * padded[2:, 1:-1]
        + padded[2:, 2:]
        - padded[:-2, :-2]
        - 2.0 * padded[:-2, 1:-1]
        - padded[:-2, 2:]
    ) / 8.0

    return dx, dy


def _build_tile_normal(height, strength, detail_strength, coarse_blur_passes, invert_y):
    """Build a multi-scale tangent-space normal from one atlas tile."""
    fine_height = _blur(height)
    coarse_height = _blur(fine_height, coarse_blur_passes)

    fine_dx, fine_dy = _sobel(fine_height)
    coarse_dx, coarse_dy = _sobel(coarse_height)

    dx = coarse_dx + detail_strength * (fine_dx - coarse_dx)
    dy = coarse_dy + detail_strength * (fine_dy - coarse_dy)
    dx *= strength
    dy *= strength

    if invert_y:
        dy = -dy

    normals = np.empty((*height.shape, 3), dtype=np.float32)
    normals[..., 0] = -dx
    normals[..., 1] = -dy
    normals[..., 2] = 1.0

    lengths = np.linalg.norm(normals, axis=2)
    normals /= np.maximum(lengths[..., np.newaxis], np.finfo(np.float32).eps)

    return np.rint((normals + 1.0) * 127.5).clip(0, 255).astype(np.uint8)


def _validate_options(input_path, tile_size, strength, detail_strength, coarse_blur_passes):
    if not input_path.is_file():
        raise FileNotFoundError(f"Input image not found: {input_path}")
    if tile_size < 5:
        raise ValueError("Tile size must be at least 5 pixels")
    if strength < 0.0:
        raise ValueError("Strength must be zero or greater")
    if detail_strength < 0.0:
        raise ValueError("Detail strength must be zero or greater")
    if coarse_blur_passes < 0:
        raise ValueError("Coarse blur passes must be zero or greater")


def _save_lossless_webp(
    normal_map, output_path, lossless=LOSSLESS, lossy_quality=LOSSY_QUALITY
):
    output_path.parent.mkdir(parents=True, exist_ok=True)
    temporary_path = output_path.with_name(f".{output_path.name}.tmp")

    try:
        Image.fromarray(normal_map).save(
            temporary_path,
            format="WEBP",
            lossless=lossless,
            quality=100,
            method=6,
            exact=True,
        )
        temporary_path.replace(output_path)
    finally:
        if temporary_path.exists():
            temporary_path.unlink()


def generate_normal_map(
    input_path=INPUT_PATH,
    output_path=OUTPUT_PATH,
    strength=STRENGTH,
    detail_strength=DETAIL_STRENGTH,
    coarse_blur_passes=COARSE_BLUR_PASSES,
    tile_size=TILE_SIZE,
    invert_y=INVERT_Y,
):
    """Generate a lossless normal-map atlas without gradients crossing tile borders."""
    input_path = Path(input_path)
    output_path = Path(output_path)
    _validate_options(input_path, tile_size, strength, detail_strength, coarse_blur_passes)

    print(f"Generating normal map from {input_path} to {output_path}")
    print(f"Tile size: {tile_size}x{tile_size}")

    with Image.open(input_path) as image:
        grayscale = np.array(image.convert("L"), dtype=np.uint8)

    height, width = grayscale.shape
    print(f"Image size: {width}x{height}")
    if height % tile_size != 0 or width % tile_size != 0:
        raise ValueError(
            f"Image size {width}x{height} is not divisible by tile size {tile_size}"
        )

    normal_map = np.empty((height, width, 3), dtype=np.uint8)
    tile_count = 0

    for top in range(0, height, tile_size):
        for left in range(0, width, tile_size):
            height_tile = grayscale[
                top:top + tile_size,
                left:left + tile_size,
            ].astype(np.float32) / 255.0
            normal_map[top:top + tile_size, left:left + tile_size] = _build_tile_normal(
                height_tile,
                strength,
                detail_strength,
                coarse_blur_passes,
                invert_y,
            )
            tile_count += 1

    _save_lossless_webp(normal_map, output_path)
    print(
        f"Normal map saved to {output_path} "
        f"({width}x{height}, {tile_count} tiles, "
        f"{'lossless' if LOSSLESS else 'lossy'} WebP)"
    )


if __name__ == "__main__":
    generate_normal_map()
