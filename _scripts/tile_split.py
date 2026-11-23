# Splits a tileset image into sequentially numbered PNG tiles.

import os
from PIL import Image

IMAGE_PATH = "worldAtlas.png"
OUTPUT_DIR = "splitted_tiles"
ROWS = 16
COLS = 16


def split_tileset(image_path, rows, cols, output_dir=OUTPUT_DIR):
    # Create a folder to save tiles if it doesn't exist
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)

    # Open the source image
    with Image.open(image_path) as img:
        img_width, img_height = img.size

        # Calculate the size of one tile
        tile_width = img_width // cols
        tile_height = img_height // rows

        print(f"Source image size: {img_width}x{img_height}")
        print(f"Calculated size of one tile: {tile_width}x{tile_height}")

        tile_count = 0
        # Iterate through rows and columns
        for r in range(rows):
            for c in range(cols):
                # Determine the boundaries of the current tile (left, top, right, bottom)
                left = c * tile_width
                top = r * tile_height
                right = left + tile_width
                bottom = top + tile_height

                # Crop the tile
                tile = img.crop((left, top, right, bottom))

                # Form the filename as a zero-padded sequential number, e.g. 0001.png
                tile_count += 1
                tile_name = f"{tile_count:04d}.png"
                tile_path = os.path.join(output_dir, tile_name)

                # Save the tile
                tile.save(tile_path, "PNG")

        print(f"Successfully saved {tile_count} tiles to folder '{output_dir}'")


os.chdir(os.path.dirname(os.path.abspath(__file__)))

split_tileset(
    image_path=IMAGE_PATH,
    rows=ROWS,
    cols=COLS
)
