# Generates a normal map from image.
# The input image is converted to grayscale and used as a height map.

from pathlib import Path

import numpy as np
from PIL import Image


SCRIPT_DIR = Path(__file__).resolve().parent
INPUT_PATH = SCRIPT_DIR.parent / "assets" / "worldAtlas.webp" # input image
OUTPUT_PATH = INPUT_PATH.with_name(f"{INPUT_PATH.stem}_normal{INPUT_PATH.suffix}") # output image
STRENGTH = 3.0 # Higher values produce deeper relief
INVERT_Y = False # False for OpenGL (Blender), True for DirectX (Unreal Engine)


# Generate a normal map from a grayscale height map.
def generate_normal_map(
    input_path, output_path, strength=2.0, invert_y=False
):
    # 1. Load the image and convert it to grayscale (height map)
    img = Image.open(input_path).convert("L")
    height = np.asarray(img, dtype=np.float32) / 255.0

    # 2. Calculate gradients (derivatives) along the Y and X axes
    dy, dx = np.gradient(height)

    # Apply the relief strength factor
    dx *= strength
    dy *= strength

    # Invert the Y axis (required when switching between OpenGL and DirectX)
    if invert_y:
        dy = -dy

    # 3. Form normal vectors: (-dx, -dy, 1.0)
    nz = np.ones_like(height)
    normals = np.dstack((-dx, -dy, nz))

    # 4. Normalize vectors (set each vector length to 1)
    norm = np.linalg.norm(normals, axis=2, keepdims=True)
    normals /= norm

    # 5. Convert the value range from [-1, 1] to RGB [0, 255]
    normal_map = ((normals + 1.0) * 0.5 * 255.0).clip(0, 255).astype(np.uint8)

    # Save the result
    Image.fromarray(normal_map).save(output_path)
    print(f"Normal map saved to {output_path}")


# Usage example
if __name__ == "__main__":
    generate_normal_map(
        input_path=INPUT_PATH,
        output_path=OUTPUT_PATH,
        strength=STRENGTH,
        invert_y=INVERT_Y,
    )
