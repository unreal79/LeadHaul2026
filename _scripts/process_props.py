# Cleans up the alpha channel of props_.webp and writes a lossless props.webp into assets/props.
# This fixes AO (SSAO) artifacts caused by semi-transparent pixels in the alpha channel.

from pathlib import Path

from PIL import Image

LOW_THRESHOLD = 128
HIGH_THRESHOLD = 128

SCRIPT_DIR = Path(__file__).resolve().parent
INPUT_PATH = SCRIPT_DIR / "props_.webp" # input image
OUTPUT_PATH = SCRIPT_DIR.parent / "assets" / "props" / "props.webp" # output image


def clean_alpha(image):
    """Forces near-transparent pixels to 0 and near-opaque pixels to 255."""
    alpha = image.getchannel("A")
    cleaned = alpha.point(lambda a: 0 if a < LOW_THRESHOLD else (255 if a > HIGH_THRESHOLD else a))
    image.putalpha(cleaned)
    return image


def main():
    if not INPUT_PATH.is_file():
        raise SystemExit(f"Input image not found: {INPUT_PATH}")

    with Image.open(INPUT_PATH) as opened:
        image = opened.convert("RGBA")

    original = image.getchannel("A").tobytes()
    image = clean_alpha(image)
    cleaned = image.getchannel("A").tobytes()

    cleared = sum(1 for before, after in zip(original, cleaned) if after == 0 and before != 0)
    solidified = sum(1 for before, after in zip(original, cleaned) if after == 255 and before != 255)

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    image.save(OUTPUT_PATH, format="WEBP", lossless=True, quality=100, method=6, exact=True)

    print(f"Saved {OUTPUT_PATH}")
    print(f"Pixels cleared to alpha 0: {cleared}")
    print(f"Pixels solidified to alpha 255: {solidified}")


if __name__ == "__main__":
    main()
