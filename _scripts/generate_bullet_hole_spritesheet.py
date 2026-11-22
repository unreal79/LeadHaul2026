# Generates a one-row sheet of procedural bullet-hole decals.

from __future__ import annotations

import argparse
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SPRITE_SIZE = 64
SPRITE_COUNT = 8
SCALE = 4
CENTER = SPRITE_SIZE // 2
SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_OUTPUT = SCRIPT_DIR.parent / "assets" / "particles" / "bullet_holes.webp"


def polar_point(cx: float, cy: float, angle: float, radius: float) -> tuple[float, float]:
    """Converts a polar coordinate into a point."""
    return cx + math.cos(angle) * radius, cy + math.sin(angle) * radius


def draw_rough_core(mask: Image.Image, rng: random.Random, scale: int) -> None:
    """Draws the irregular central part of the bullet hole."""
    cx = cy = CENTER * scale
    point_count = rng.randint(13, 18)
    points: list[tuple[float, float]] = []

    for index in range(point_count):
        angle = (2 * math.pi * index / point_count) + rng.uniform(-0.075, 0.075)
        radius = rng.uniform(8.2, 12.8) * scale
        x, y = polar_point(cx, cy, angle, radius)
        points.append((x, y))

    draw = ImageDraw.Draw(mask)
    draw.polygon(points, fill=255)

    # The small central mark makes the geometric center unmistakably opaque.
    inner_radius = rng.uniform(3.2, 5.0) * scale
    draw.ellipse(
        (cx - inner_radius, cy - inner_radius, cx + inner_radius, cy + inner_radius),
        fill=255,
    )


def draw_crack_rays(mask: Image.Image, rng: random.Random, scale: int) -> None:
    """Draws jagged branching cracks around the central hole."""
    cx = cy = CENTER * scale
    ray_count = rng.randint(9, 12)
    base_angle = rng.uniform(0, 2 * math.pi)

    draw = ImageDraw.Draw(mask)
    for ray_index in range(ray_count):
        angle = base_angle + 2 * math.pi * ray_index / ray_count
        angle += rng.uniform(-0.16, 0.16)

        start_radius = rng.uniform(7.0, 10.5) * scale
        end_radius = rng.uniform(20.5, 29.0) * scale
        segments = rng.randint(3, 5)

        points: list[tuple[float, float]] = []
        for segment in range(segments + 1):
            progress = segment / segments
            radius = start_radius + (end_radius - start_radius) * progress
            jitter = rng.uniform(-1.8, 1.8) * scale
            if segment == 0:
                jitter = rng.uniform(-0.7, 0.7) * scale

            point_angle = angle + rng.uniform(-0.055, 0.055) * progress
            x = cx + math.cos(point_angle) * radius - math.sin(point_angle) * jitter
            y = cy + math.sin(point_angle) * radius + math.cos(point_angle) * jitter
            points.append((x, y))

        width = rng.randint(3, 5) * scale // 4
        width = max(scale // 2, width)
        draw.line(points, fill=255, width=width, joint="curve")

        branch_index = rng.randint(1, segments - 1)
        branch_point = points[branch_index]
        branch_angle = angle + rng.choice((-1, 1)) * rng.uniform(0.42, 0.78)
        branch_length = rng.uniform(3.5, 7.5) * scale
        branch_segments = rng.randint(2, 3)
        branch_points = [branch_point]

        for branch_segment in range(1, branch_segments + 1):
            progress = branch_segment / branch_segments
            radius = branch_length * progress
            lateral = rng.uniform(-1.0, 1.0) * scale
            x = branch_point[0] + math.cos(branch_angle) * radius - math.sin(branch_angle) * lateral
            y = branch_point[1] + math.sin(branch_angle) * radius + math.cos(branch_angle) * lateral
            branch_points.append((x, y))

        draw.line(branch_points, fill=255, width=max(scale // 2, width - scale // 4), joint="curve")


def draw_small_flecks(mask: Image.Image, rng: random.Random, scale: int) -> None:
    """Adds a few disconnected chips around the central starburst."""
    cx = cy = CENTER * scale
    draw = ImageDraw.Draw(mask)

    for _ in range(rng.randint(3, 7)):
        angle = rng.uniform(0, 2 * math.pi)
        radius = rng.uniform(15.0, 27.0) * scale
        x = cx + math.cos(angle) * radius
        y = cy + math.sin(angle) * radius
        fleck_radius = rng.uniform(0.55, 1.15) * scale

        draw.ellipse(
            (
                x - fleck_radius,
                y - fleck_radius,
                x + fleck_radius,
                y + fleck_radius,
            ),
            fill=255,
        )


def create_sprite(seed: int) -> Image.Image:
    """Creates one 64x64 transparent bullet-hole sprite."""
    rng = random.Random(seed)
    mask = Image.new("L", (SPRITE_SIZE * SCALE, SPRITE_SIZE * SCALE), 0)

    draw_crack_rays(mask, rng, SCALE)
    draw_small_flecks(mask, rng, SCALE)
    draw_rough_core(mask, rng, SCALE)

    # A light blur only softens the supersampled edge before it is reduced.
    mask = mask.filter(ImageFilter.GaussianBlur(0.25 * SCALE))
    mask = mask.resize((SPRITE_SIZE, SPRITE_SIZE), Image.Resampling.LANCZOS)

    sprite = Image.new("RGBA", (SPRITE_SIZE, SPRITE_SIZE), (0, 0, 0, 0))
    sprite.putalpha(mask)
    return sprite


def validate_sheet(sheet: Image.Image) -> None:
    """Checks the output geometry and that every tile is anchored centrally."""
    expected_size = (SPRITE_SIZE * SPRITE_COUNT, SPRITE_SIZE)
    if sheet.size != expected_size:
        raise RuntimeError(f"Unexpected sprite sheet size: {sheet.size}")

    for sprite_index in range(SPRITE_COUNT):
        left = sprite_index * SPRITE_SIZE
        center_pixel = sheet.getpixel((left + CENTER, CENTER))
        if center_pixel[3] == 0: # pyright: ignore[reportIndexIssue, reportOptionalSubscript]
            raise RuntimeError(f"Sprite {sprite_index} is not opaque at its center")
        if center_pixel[:3] != (0, 0, 0): # pyright: ignore[reportIndexIssue, reportOptionalSubscript]
            raise RuntimeError(f"Sprite {sprite_index} center is not black")


def generate(output_path: Path, seed: int) -> Image.Image:
    """Generates and saves the bullet-hole sprite sheet."""
    sheet = Image.new("RGBA", (SPRITE_SIZE * SPRITE_COUNT, SPRITE_SIZE), (0, 0, 0, 0))

    for sprite_index in range(SPRITE_COUNT):
        sprite = create_sprite(seed + sprite_index)
        sheet.paste(sprite, (sprite_index * SPRITE_SIZE, 0), sprite)

    validate_sheet(sheet)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(output_path, format="WEBP", lossless=True, quality=100, method=6, exact=True)
    return sheet


def parse_args() -> argparse.Namespace:
    """Parses command-line options."""
    parser = argparse.ArgumentParser(description="Generate an 8-frame bullet-hole decal sprite sheet.")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--seed", type=int, default=2026)
    return parser.parse_args()


def main() -> None:
    """Generates the sprite sheet and prints its path."""
    args = parse_args()
    sheet = generate(args.output, args.seed)
    print(f"Saved {args.output.resolve()} ({sheet.width}x{sheet.height})")


if __name__ == "__main__":
    main()
