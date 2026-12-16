"""Keep layered room-editor artwork inside the shared Neon Harbor palette."""

from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PALETTE = [
    tuple(bytes.fromhex(line[1:]))
    for line in (ROOT / "art/palette.hex").read_text().split()
]


@lru_cache(maxsize=None)
def palette_pixel(pixel):
    """Restore the authored palette where translucent art layers overlap."""
    rgb, alpha = pixel[:3], pixel[3]
    if not alpha or rgb in PALETTE:
        return pixel
    nearest = min(
        PALETTE, key=lambda color: sum((a - b) ** 2 for a, b in zip(rgb, color))
    )
    return (*nearest, alpha)


def restore_palette(image):
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            pixels[x, y] = palette_pixel(pixels[x, y])
    return image
