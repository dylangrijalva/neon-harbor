"""Verify exact RGB blocks against the drawable size of each native Mac view."""

import argparse
import re
from pathlib import Path

import numpy as np
from PIL import Image


def check_capture(root: Path, log: str, label: str, required: int | None) -> None:
    # The runner can keep its previous viewport while macOS changes spaces.
    # Derive the expected factor from reported geometry, never from pixel values.
    match = re.search(
        rf"^SCALE {label} (\d+)x(\d+) fullscreen=(\d) surface=480x270 smooth=0 scale=(\d+) origin=(-?\d+),(-?\d+)$",
        log,
        re.MULTILINE,
    )
    assert match, f"Missing {label} measurement. Run bash tests/profile.sh first."
    width, height, fullscreen, reported, left, top = map(int, match.groups())
    scale = min(width // 480, height // 270)
    assert scale >= 1 and reported == scale, (scale, reported)
    assert fullscreen == int(label == "fullscreen")
    assert (left, top) == ((width - 480 * scale) // 2, (height - 270 * scale) // 2)
    if required is not None:
        assert scale == required, f"{label} expected {required}x, got {scale}x"

    base = "nh-Benchmark-" + label
    frame = np.asarray(Image.open(root / (base + "-frame.png")).convert("RGB"))
    source = np.asarray(Image.open(root / (base + ".png")).convert("RGB"))
    assert source.shape == (270, 480, 3), source.shape
    # GameMaker's screen_save can omit some or all of the outer letterbox.
    y, x = np.nonzero(np.any(frame != [0, 1, 18], axis=-1))
    area = frame[y.min() : y.max() + 1, x.min() : x.max() + 1]
    expected = source.repeat(scale, 0).repeat(scale, 1)
    assert np.array_equal(area, expected), (area.shape, expected.shape)
    print(label, scale, "x", area.shape[1], area.shape[0], "exact RGB blocks")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--resized-scale", type=int, default=2)
    parser.add_argument("--fullscreen-scale", type=int)
    args = parser.parse_args()
    report = Path(".build/check/profile.log").read_text()
    captures = Path("documentation/screenshots")
    check_capture(captures, report, "resized", args.resized_scale)
    check_capture(captures, report, "fullscreen", args.fullscreen_scale)
