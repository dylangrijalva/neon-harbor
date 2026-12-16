"""Check the native full gallery and produce an offline, paired lighting review.

Run after tests/gallery.sh --full. Optional numbered reference JPEGs are
read locally for measurements only and never enter the client or an atlas.
"""

import argparse
import hashlib
import itertools
import json
import math
import os
import re
from pathlib import Path

import numpy as np
from PIL import Image

HOURS = ("dawn", "noon", "dusk", "night")
WEATHER = (
    "clear",
    "overcast",
    "drizzle",
    "rain",
    "heavy",
    "storm",
    "fog",
    "wind",
    "snow",
)
GRADE = range(3)
WORLD = range(8)
VIEWS = range(4)
LUMA = np.array([0.299, 0.587, 0.114])


def load(path):
    with Image.open(path) as image:
        return np.asarray(image.convert("RGB"))


def on_grid(rgb):
    # Area averages with exact coverage, including the 8:3 reference.
    height, width, _ = rgb.shape
    assert width * 270 == height * 480
    copies = 480 // math.gcd(width, 480)
    block = width * copies // 480
    grid = rgb.repeat(copies, axis=0).repeat(copies, axis=1)
    return grid.reshape(270, block, 480, block, 3).mean(axis=(1, 3))


def metrics(rgb):
    crop = rgb[36:234, 16:464]
    y = crop @ LUMA
    edges = [np.mean(abs(np.diff(y, axis=i)) > 24) for i in (0, 1)]
    return [
        *np.rint(np.percentile(y, [10, 50, 90])).astype(int).tolist(),
        round(float(np.median(np.ptp(crop, axis=2)))),
        round(100 * float(np.mean(edges)), 1),
    ]


def references(path, folder, rows):
    missing = set(Path("art/palette.hex").read_text().lower().split())
    for i in range(1, 13):
        source = path / f"{i}.jpg"
        rgb = load(source)
        pixels = np.ascontiguousarray(rgb.reshape(-1, 3)[::5])
        colors = set(pixels.view("V3").ravel().tolist())
        missing -= {c for c in missing if bytes.fromhex(c[1:]) in colors}
        rows[f"reference-{i}"] = [
            os.path.relpath(source, folder),
            metrics(on_grid(rgb)),
        ]
    assert not missing, sorted(missing)
    print("All 256 swatches occur in the twelve reference samples.")


def check_zoom(frame, tag):
    # The HUD, interaction prompt and nameplates are drawn at 1x. Sample
    # façades to either side and the road below the labels, including the
    # actor silhouettes. Every 2x block must reproduce exactly one RGB.
    for x0, y0, x1, y1 in ((0, 38, 128, 128), (360, 38, 480, 128), (0, 128, 480, 212)):
        crop = frame[y0:y1, x0:x1]
        expected = crop[::2, ::2].repeat(2, axis=0).repeat(2, axis=1)
        mismatch = np.argwhere(np.any(crop != expected, axis=2))
        if len(mismatch):
            y, x = mismatch[0]
            raise AssertionError(f"{tag} splits a world pixel at {x0+x},{y0+y}")


def check(folder, reference_dir):
    audit = json.loads((folder / "audit.json").read_text())
    assert all(row["outside"] == 0 for row in audit.values())
    rows = {}
    if reference_dir:
        references(reference_dir, folder, rows)
    zoomed = 0
    for tag, entry in audit.items():
        assert re.fullmatch(r"[A-Za-z0-9_-]+", tag)
        frame = load(folder / (tag + ".png"))
        assert frame.shape == (270, 480, 3), tag
        assert hashlib.sha256(frame.tobytes()).hexdigest() == entry["sha256"], tag
        if re.fullmatch(r"d[0-7]-(canopy-2|courtyard-2|zoom)", tag):
            check_zoom(frame, tag)
            zoomed += 1
        rows[tag] = [tag + ".png", metrics(frame)]
    assert zoomed == 24, zoomed
    print(f"Verified exact 2x world pixels in {zoomed} close-ups.")
    streets = {}
    for d, v, weather, hour, q in itertools.product(
        WORLD, VIEWS, WEATHER, HOURS, GRADE
    ):
        tag = f"light-d{d}-v{v}-{weather}-{hour}-q{q}"
        streets[d, v, weather, hour, q] = rows[tag][1]

    # Exclude HUD, text, shop signs and the sky from the floor exposure test.
    # A frozen shader can change the clock in the HUD but leave the room dark.
    def exposure(tag):
        return float((load(folder / (tag + ".png"))[152:229, 50:430] @ LUMA).mean())

    floors = []
    for d, door, upstairs, q in itertools.product(
        WORLD, range(6), (False, True), GRADE
    ):
        room = door + 7 * upstairs
        tags = [f"floor-d{d}-r{room}-{hour}-q{q}" for hour in HOURS]
        if q == 2:
            tags[1] = f"d{d}-{'upper' if upstairs else 'door'}{door}"
        assert all(tag in rows for tag in tags), tags
        fall = exposure(tags[1]) - exposure(tags[3])
        assert fall > 0, (tags, fall)
        floors.append(fall)
    # Underground City has permanent ceiling lights. Compare actual sky
    # exposures only in the seven districts with an open sky.
    changes = []
    for d, v, w, q in itertools.product(WORLD, VIEWS, WEATHER, GRADE):
        if d == 4:
            continue
        noon = streets[d, v, w, "noon", q]
        night = streets[d, v, w, "night", q]
        assert noon[1] > night[1], (d, v, w, q, noon, night)
        changes.append(noon[1] - night[1])
    # A loss of street lighting on Low used to obscure both entrances.
    gates = []
    for d, v, w in [(4, 0, "clear"), (7, 1, "storm"), (0, 2, "clear")]:
        levels = []
        for quality in GRADE:
            tag = f"light-d{d}-v{v}-{w}-night-q{quality}"
            gate = load(folder / (tag + ".png"))[72:125, 100:140]
            levels.append(round(float(np.percentile(gate @ LUMA, 90))))
        assert levels[0] >= 0.70 * levels[-1], (d, levels)
        gates.append(levels)
    print(
        f"{len(streets)} exterior combinations, {len(changes)} outdoor noon/night pairs."
    )
    print(
        f"{len(floors)} indoor noon/night pairs across 96 floors and three quality levels."
    )
    print("Entrance luminance p90 on Low, Medium and High", gates)
    print(f"Verified all {len(audit)} frame hashes and dimensions.")
    (folder / "metrics.json").write_text(json.dumps(rows, indent=1) + "\n")
    viewer = Path("tests/lighting.html").read_text()
    (folder / "review.html").write_text(
        viewer.replace("/* FRAMES */ {}", json.dumps(rows).replace("<", "\\u003c"))
    )


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("folder", type=Path)
    cli.add_argument("--references", type=Path)
    args = cli.parse_args()
    check(args.folder, args.references)
