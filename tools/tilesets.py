"""Compile district art into native GameMaker tilesets and room descriptors."""

import json
from pathlib import Path
from PIL import Image

LAYOUTS = json.loads(Path("data/tilemaps.json").read_text())
DISTRICTS = [
    "lantern_market",
    "rustworks",
    "neon_heights",
    "old_harbor",
    "underground_city",
    "green_district",
    "central_station",
    "sky_district",
]


def environment_pages():
    for district, name in enumerate(DISTRICTS):
        yield f"quay{district}", f"tiles_{name}_street", "street"
        yield f"floor{district}", f"tiles_{name}_ground_floors", "indoor"
        yield f"loft{district}", f"tiles_{name}_upper_floors", "indoor"
    yield "sheetj", "tiles_west_terraces", "terrace"
    yield "sheetk", "tiles_east_terraces", "terrace"


PAGES = {key: (name, LAYOUTS[layout]) for key, name, layout in environment_pages()}


def padded_sheet(source, layout):
    # Index zero is always empty in GameMaker. Shift by a complete row to
    # preserve artwork at (0, 0) and keep the source columns easy to inspect.
    w, h = source.size
    assert w % (layout["columns"] * layout["tileWidth"]) == 0
    assert h % (layout["rows"] * layout["tileHeight"]) == 0
    padded = Image.new("RGBA", (w, h + layout["tileHeight"]))
    padded.paste(source, (0, layout["tileHeight"]))
    return padded


def register_tileset(key, sprite, sheet, texture_group, gm, res, register):
    name, layout = PAGES[key]
    width, height = layout["tileWidth"], layout["tileHeight"]
    columns = sheet.width // width
    count = columns * (sheet.height // height)
    # The command-line compiler reads the packed tile image directly.
    # Zero separation and nearest sampling let us reuse the padded sprite.
    target = Path("tilesets") / name / "output_tileset.png"
    target.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(target)
    register(
        "tilesets",
        gm(
            "GMTileSet",
            name,
            "v1",
            autoTileSets=[],
            macroPageTiles=dict(
                SerialiseHeight=0, SerialiseWidth=0, TileSerialiseData=[]
            ),
            out_columns=columns,
            out_tilehborder=0,
            out_tilevborder=0,
            spriteId=res(sprite, "sprites"),
            spriteNoExport=True,
            textureGroupId=texture_group,
            tileAnimationFrames=[],
            tileAnimationSpeed=15.0,
            tileHeight=height,
            tileWidth=width,
            tilehsep=0,
            tilevsep=0,
            tilexoff=0,
            tileyoff=0,
            tile_count=count,
        ),
        "Tilesets",
    )


def gml_layouts():
    layout = json.dumps(LAYOUTS, indent=4)
    groups = []
    for prefix in ("quay", "floor", "loft", "sheet"):
        names = [name for key, (name, _) in PAGES.items() if key.startswith(prefix)]
        groups.append("[\n        " + ",\n        ".join(names) + "\n    ]")
    return (
        f"function nh_tile_layouts() {{ return {layout}; }}\n"
        "function nh_tileset_pages() {\n    return [" + ", ".join(groups) + "];\n}\n"
    )
