"""Seed native rooms once. Their checked-in .yy layers are the runtime maps.

Regular imports update shared sprites and register new locations. They never
replace an existing room, so normal IDE edits survive subsequent art builds.
"""

from copy import deepcopy
import json
from pathlib import Path
import re
import unicodedata

import tilesets
from room_assets import Placeables, collision_ink

DISTRICTS = json.loads(Path("data/world.json").read_text())
SITES = json.loads(Path("data/buildings.json").read_text())
# Top to bottom in the Layer Properties panel.
STACK = [
    "Collisions",
    "Foreground",
    "Spawns",
    "Residents",
    "Signs",
    "Wildlife",
    "StreetFurniture",
    "Crossings",
    "Frontage",
    "Relay",
    "Fixtures",
    "Stairs",
    "Exits",
    "Furnishings",
]
TILE_MIRROR = 1 << 28
# Keep each pair of floors next to its neighbors in the Room Manager.
AREA_ORDER = (-1, 6, *(i for door in range(6) for i in (door, door + 7)))


def district_areas(district):
    # The ferry is an extra destination, outside the six numbered door pairs.
    return (*AREA_ORDER, 13) if district == 3 else AREA_ORDER


def slug(label):
    latin = unicodedata.normalize("NFKD", label).encode("ascii", "ignore").decode()
    return re.sub("[^a-z0-9]+", "_", latin.lower()).strip("_")


def room_name(district, inside):
    prefix = "rm_" + tilesets.DISTRICTS[district] + "_"
    if inside == 13:
        return prefix + "bellwake_bay"
    if inside == -1:
        return prefix + "street"
    if inside == 6:
        return prefix + "terrace"
    door = inside % 7
    site = SITES[district * 6 + door]
    floor, title = ("2f", site["upper"]) if inside >= 7 else ("1f", site["name"])
    return f"{prefix}{door+1:02}_{floor}_{slug(title)}"


def known_rooms():
    return {
        room_name(d, inside)
        for d in range(len(DISTRICTS))
        for inside in district_areas(d)
    }


def gml_directory():
    rows = []
    for d in range(len(DISTRICTS)):
        cells = [room_name(d, i) for i in sorted(district_areas(d))]
        rows.append(
            "        [\n            " + ",\n            ".join(cells) + "\n        ]"
        )
    return (
        "// Index by district, then server inside + 1. Slot 0 is the street.\n"
        "function nh_room_directory() {\n    return [\n"
        + ",\n".join(rows)
        + "\n    ];\n}\n"
    )


def scenery(d, inside):
    if inside < 0:
        key, slot, across = f"quay{d}", 0, 1
    elif inside == 13:
        key, slot, across = "bellwake", 0, 1
    elif inside == 6:
        key, slot, across = ("sheetj" if d < 4 else "sheetk"), d % 4, 2
    else:
        key = ("loft" if inside >= 7 else "floor") + str(d)
        slot, across = inside % 7, 3
    name, layout = tilesets.PAGES[key]
    w, h = layout["columns"], layout["rows"]
    stride = w * across
    first = (1 + (slot // across) * h) * stride + (slot % across) * w
    mirror = 7 <= inside <= 12 and (d + slot) % 2 == 1
    cells = []
    for y in range(h):
        row = range(first + y * stride, first + y * stride + w)
        cells.extend([tile | TILE_MIRROR for tile in reversed(row)] if mirror else row)
    return (
        name,
        layout,
        dict(SerialiseWidth=w, SerialiseHeight=h, TileSerialiseData=cells),
    )


def place_collisions(d, inside, layout, add):
    # Authoritative footprints live in simulation space. In the IDE the
    # guides are projected onto exactly the same floor as the actors.
    def project(x, y):
        if inside in (-1, 6, 13):
            return x, y
        from interior_layout import floor_bounds

        left, right, top = floor_bounds(d, inside)
        x = min(430, max(50, x))
        y = min(238, max(138, y))
        return round(left + (right - left) * (x - 50) / 380), round(
            top + (244 - top) * (y - 138) / 100
        )

    ink = collision_ink()

    def rect(x, y, right, bottom):
        left, top = project(x, y)
        right, bottom = project(right, bottom)
        if right > left and bottom > top:
            scale = ((right - left) / ink[0].width, (bottom - top) / ink[0].height)
            add(
                "Collisions", "collision_footprint", left, top, ink, (0, 0), scale=scale
            )

    for solid in layout["solids"]:
        x = solid["col"] * layout["tileWidth"]
        y = solid["row"] * layout["tileHeight"]
        rect(x, y, x + solid["span"] * layout["tileWidth"], y + solid["depth"])


def install(project, bootstrap, read, save, gm, ref, res, uid, group, register, reset):
    import actor_layout
    import bellwake_layout
    import interior_layout
    import street_layout

    objects = Placeables(read, register, group, uid, res)
    layer_template = deepcopy(bootstrap["layers"][0])
    instance_template = layer_template.pop("instances")[0]
    order = project["RoomOrderNodes"]
    folders = project["Folders"]

    def folder(label, path):
        if not any(f["folderPath"] == path for f in folders):
            folders.append(gm("GMFolder", label, folderPath=path))
        return ref(label, path)

    folder("Rooms", "folders/Rooms.yy")
    for d, district in enumerate(DISTRICTS):
        label = district["name"]
        parent = folder(label, f"folders/Rooms/{label}.yy")
        for inside in district_areas(d):
            name = room_name(d, inside)
            resource = res(name, "rooms")
            path = Path(resource["path"])
            if not any(r["id"] == resource for r in project["resources"]):
                project["resources"].append(dict(id=resource))
            if not any(node["roomId"] == resource for node in order):
                order.append(dict(roomId=resource))
            # Existing rooms are user-authored. Still register every type and
            # export the latest sprite frames, even for rarely used variants.
            write_room = not path.exists() or reset == name
            bank, layout, tiles = scenery(d, inside)
            raw = deepcopy(bootstrap)
            raw.update(
                {
                    "%Name": name,
                    "name": name,
                    "parent": parent,
                    "layers": [],
                    "instanceCreationOrder": [],
                }
            )
            raw["roomSettings"].update(
                Width=tiles["SerialiseWidth"] * layout["tileWidth"],
                Height=tiles["SerialiseHeight"] * layout["tileHeight"],
            )
            raw["viewSettings"]["enableViews"] = True
            raw["views"][0].update(
                visible=True, wport=480, hport=270, wview=480, hview=270
            )
            by_layer = {}
            counts = {}

            def add(layer, kind, x, y, frames, origin, frame=0, *, scale=(1, 1)):
                assert layer in STACK, layer
                objects.ensure(kind, frames, origin, frame)
                if not write_room:
                    return
                index = counts.get(kind, 0)
                counts[kind] = index + 1
                instance = (
                    "inst_"
                    + uid(f"{name}/{kind}/{index}").replace("-", "")[:12].upper()
                )
                item = instance_template | {
                    "name": instance,
                    "%Name": instance,
                    "objectId": res("obj_" + kind, "objects"),
                    "x": x,
                    "y": y,
                    "imageSpeed": 0.0,
                    "imageIndex": frame,
                    "scaleX": scale[0],
                    "scaleY": scale[1],
                }
                by_layer.setdefault(layer, []).append(item)
                raw["instanceCreationOrder"].append(ref(instance, str(path)))

            if inside == -1:
                street_layout.populate(d, add)
                if d == 3:
                    bellwake_layout.ferry(add)
            elif inside == 13:
                bellwake_layout.challengers(add)
            else:
                interior_layout.populate(d, inside, add)
            actor_layout.populate(d, inside, add)
            place_collisions(d, inside, layout, add)
            if not write_room:
                continue

            def layer_data(layer):
                return layer_template | {
                    "name": layer,
                    "%Name": layer,
                    "gridX": layout["tileWidth"],
                    "gridY": layout["tileHeight"],
                    "depth": 100 * (1 + len(raw["layers"])),
                    "visible": layer != "Collisions",
                }

            for layer in STACK:
                if layer in by_layer:
                    raw["layers"].append(
                        layer_data(layer) | {"instances": by_layer[layer]}
                    )
            tile_layer = layer_data("Scenery")
            tile_layer.pop("$GMRInstanceLayer")
            tile_layer.update(
                {
                    "$GMRTileLayer": "",
                    "resourceType": "GMRTileLayer",
                    "tiles": tiles,
                    "tilesetId": res(bank, "tilesets"),
                    "x": 0,
                    "y": 0,
                }
            )
            raw["layers"].append(
                dict(sorted(tile_layer.items(), key=lambda kv: kv[0].lower()))
            )
            save(path, raw)
