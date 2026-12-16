"""GameMaker resources shared by the Room Editor and game renderer."""

from copy import deepcopy
from io import BytesIO
from pathlib import Path
import re

from PIL import Image, ImageDraw


def collision_ink():
    """A high-contrast hatch on a separately toggleable guide layer."""
    ink = Image.new("RGBA", (8, 8), "#f9876555")
    brush = ImageDraw.Draw(ink)
    for offset in (-8, 0, 8):
        brush.line((offset, 7, offset + 7, 0), fill="#fec367cb")
    return [ink]


class Placeables:
    def __init__(self, read, register, group, uid, res):
        self.register = register
        self.uid = uid
        self.res = res
        self.group = group("RoomObjects")
        self.object = read(res("obj_game_controller", "objects")["path"])
        self.object.update(eventList=[], persistent=False)
        self.sprite = read(res("spr_station_train", "sprites")["path"])
        self.kinds = {}
        self.install_object("obj_room_placement", None, None)

    def install_object(self, name, sprite, parent):
        obj = self.object | {
            "%Name": name,
            "name": name,
            "spriteId": self.res(sprite, "sprites") if sprite else None,
            "parentObjectId": self.res(parent, "objects") if parent else None,
        }
        self.register("objects", obj, "Room Objects")

    def ensure(self, kind, frames, origin, frame):
        assert re.fullmatch("[a-z][a-z0-9_]*", kind), kind
        assert 0 <= frame < len(frames), (kind, frame)
        signature = (len(frames), frames[0].size, origin)
        if kind in self.kinds:
            assert signature == self.kinds[kind], (kind, signature, self.kinds[kind])
            return
        self.kinds[kind] = signature
        sprite = "spr_room_" + kind
        self.write_sprite(sprite, frames, origin)
        self.install_object("obj_" + kind, sprite, "obj_room_placement")

    def write_sprite(self, name, frames, origin):
        # Room subimages are selectable, stationary variants. Frame IDs are
        # stable so moving an instance or changing its subimage survives import.
        sprite = deepcopy(self.sprite)
        width, height = frames[0].size
        sprite.update(
            name=name,
            width=width,
            height=height,
            bbox_right=width - 1,
            bbox_bottom=height - 1,
            origin=9,
            textureGroupId=self.group,
        )
        sprite["%Name"] = name
        sequence = sprite["sequence"]
        sequence.update(
            name=name,
            length=len(frames),
            playbackSpeed=0.0,
            xorigin=origin[0],
            yorigin=origin[1],
        )
        sequence["%Name"] = name
        layer_id = self.uid(name + "/layer")
        sprite["layers"][0].update({"name": layer_id, "%Name": layer_id})
        keys = sequence["tracks"][0]["keyframes"]["Keyframes"]
        template = keys.pop()
        frame_template = sprite["frames"].pop()
        dest = Path("sprites") / name
        for index, image in enumerate(frames):
            assert image.size == (width, height), (name, index, image.size)
            frame_id = self.uid(f"{name}/{index}")
            sprite["frames"].append(
                frame_template | {"name": frame_id, "%Name": frame_id}
            )
            key = deepcopy(template)
            key.update(id=self.uid(frame_id + "/key"), Key=float(index))
            key["Channels"]["0"]["Id"] = dict(
                name=frame_id, path=self.res(name, "sprites")["path"]
            )
            keys.append(key)
            output = BytesIO()
            image.convert("RGBA").save(output, format="PNG")
            for path in (
                dest / f"{frame_id}.png",
                dest / "layers" / frame_id / f"{layer_id}.png",
            ):
                if not path.exists() or path.read_bytes() != output.getvalue():
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_bytes(output.getvalue())
        self.register("sprites", sprite, "Room Sprites")
