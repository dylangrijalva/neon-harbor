"""Register the project's authored assets. Run at the project root after changing resources."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json, re, uuid, shutil, struct, soundfile
from fontTools.ttLib import TTFont
from lettering import draw_lettering
import tilesets
import rooms as world_rooms
import argparse
from io import BytesIO


def read(p):
    return json.loads(re.sub(r",\s*([}\]])", r"\1", Path(p).read_text()))


def save(p, data):
    p = Path(p)
    p.parent.mkdir(parents=True, exist_ok=True)
    value = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
    if not p.exists() or read(p) != data:
        p.write_text(value)


def update(p, **kw):
    save(p, read(p) | kw)


def uid(s):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, "neonharbor/" + s))


def gm(tag, name="", ver="", **kw):
    return {
        "$" + tag: ver,
        **({"%Name": name, "name": name} if name else {}),
        "resourceType": tag,
        "resourceVersion": "2.0",
        **kw,
    }


def ref(name, path):
    return dict(name=name, path=path)


def res(name, folder):
    return ref(name, f"{folder}/{name}/{name}.yy")


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument(
    "--reset-room",
    metavar="NAME",
    help="Replace this room's edited layers with the original layout.",
)
args = parser.parse_args()
if args.reset_room and args.reset_room not in world_rooms.known_rooms():
    parser.error(
        f"Unknown room {args.reset_room}. Use the exact resource name from the Room Editor."
    )

project = Path("Eastward-Multiplayer.yyp")
yyp = read(project)
resource_names = read("data/resource-names.json")


def register(folder, data, category=None):
    r = res(data["name"], folder)
    category = category or folder.title()
    data["parent"] = ref(category, "folders/" + category + ".yy")
    if not any(i["name"] == category for i in yyp["Folders"]):
        yyp["Folders"].append(
            gm("GMFolder", category, folderPath=data["parent"]["path"])
        )
    if not any(i["id"] == r for i in yyp["resources"]):
        yyp["resources"].append({"id": r})
    save(r["path"], dict(sorted(data.items(), key=lambda x: x[0].lower())))


def group(g):
    if not any(i["name"] == g for i in yyp["TextureGroups"]):
        yyp["TextureGroups"].append(
            yyp["TextureGroups"][0] | {"name": g, "%Name": g, "autocrop": False}
        )
    if g.startswith(("Atlas", "Floor", "Loft", "Quay", "Bellwake")):
        for i in yyp["TextureGroups"]:
            if i["name"] == g:
                i.update(loadType="dynamicgroup", directory="harbor")
    return ref(g, "texturegroups/" + g)


update(
    "options/mac/options_mac.yy",
    option_mac_display_name="Neon Harbor",
    option_mac_app_id="studio.neonharbor.game",
    option_mac_allow_fullscreen=True,
    option_mac_allow_outgoing_network=True,
    option_mac_resize_window=True,
    option_mac_vsync=True,
    option_mac_enable_retina=True,
)
obj = "obj_game_controller"
events = [(0, 0), (3, 0), (8, 0), (8, 77), (7, 4), (7, 68), (12, 0)]
register(
    "objects",
    gm(
        "GMObject",
        obj,
        "",
        eventList=[
            {
                "$GMEvent": "v1",
                "%Name": "",
                "collisionObjectId": None,
                "eventNum": n,
                "eventType": t,
                "isDnD": False,
                "name": "",
                "resourceType": "GMEvent",
                "resourceVersion": "2.0",
            }
            for t, n in events
        ],
        managed=True,
        overriddenProperties=[],
        parentObjectId=None,
        persistent=True,
        physicsAngularDamping=0.1,
        physicsDensity=0.5,
        physicsFriction=0.2,
        physicsGroup=1,
        physicsKinematic=False,
        physicsLinearDamping=0.1,
        physicsObject=False,
        physicsRestitution=0.1,
        physicsSensor=False,
        physicsShape=1,
        physicsShapePoints=[],
        physicsStartAwake=True,
        properties=[],
        solid=False,
        spriteId=None,
        spriteMaskId=None,
        visible=True,
    ),
)
room = Path("rooms/rm_neon_harbor/rm_neon_harbor.yy")
rm = read(room)
rm["parent"] = ref("Rooms", "folders/Rooms.yy")
rm["roomSettings"].update(Width=480, Height=270)
inst = "inst_A071DE20"
if not any(i["name"] == inst for i in rm["instanceCreationOrder"]):
    rm["instanceCreationOrder"].append(ref(inst, str(room)))
    rm["layers"][0]["instances"].append(
        gm(
            "GMRInstance",
            inst,
            "v4",
            colour=4294967295,
            frozen=False,
            hasCreationCode=False,
            ignore=False,
            imageIndex=0,
            imageSpeed=1.0,
            inheritCode=False,
            inheritedItemId=None,
            inheritItemSettings=False,
            isDnd=False,
            objectId=res(obj, "objects"),
            properties=[],
            rotation=0,
            scaleX=1,
            scaleY=1,
            x=0,
            y=0,
        )
    )
save(room, rm)
cfg = Path("scripts/scr_city_data/scr_city_data.gml")
cfg.parent.mkdir(exist_ok=True)


def data_function(name, value):
    literal = json.dumps(value, ensure_ascii=False, indent=4)
    return f"function {name}() {{ return {literal}; }}\n"


plans = read("data/frontages.json")
assert len(plans) == 8 and all(len(row) == 6 for row in plans)
anchors = [
    [left, right, eaves, design]
    for district in plans
    for left, right, eaves, roof, wall, sign, design in district
]
generated = [
    "// Generated by tools/resources.py. Edit data/ or the font source.\n",
    data_function("nh_districts", read("data/world.json")),
    data_function("nh_buildings", read("data/buildings.json")),
    data_function("nh_frontages", anchors),
    data_function("nh_tile_layouts", tilesets.LAYOUTS),
    data_function("nh_bellwake_cast", read("data/bellwake.json")),
    world_rooms.gml_directory(),
]
for p in sorted(Path("scripts").glob("*/*.gml")):
    cat = {
        "scr_multiplayer_client": "Networking",
        "scr_discord_sign_in": "Networking",
        "scr_voice_chat": "Networking",
        "scr_contacts_and_messages": "Networking",
        "scr_bellwake": "World",
        "scr_sparring": "UI",
        "scr_bellwake_probe": "Tools",
        "scr_world_tiles": "World",
        "scr_tile_collision": "World",
        "scr_world_rendering": "World",
        "scr_weather_effects": "World",
        "scr_building_details": "World",
        "scr_interior_fixtures": "World",
        "scr_street_props": "World",
        "scr_terrace_relays": "World",
        "scr_shopfront_lighting": "World",
        "scr_gallery_capture": "Tools",
        "scr_dance_probe": "Tools",
        "scr_head_up_display": "UI",
        "scr_nameplates": "UI",
        "scr_menu_screens": "UI",
        "scr_satchel_and_wallet": "UI",
        "scr_interface_router": "UI",
        "scr_interface_components": "UI",
        "scr_city_data": "Data",
        "scr_gameplay_probes": "Tools",
    }.get(p.stem)
    register(
        "scripts", gm("GMScript", p.stem, "v1", isCompatibility=False, isDnD=False), cat
    )
for p in sorted(Path("shaders").glob("*/*.vsh")):
    register("shaders", gm("GMShader", p.stem, type=1))
# Rasterize the licensed font once. Widths are generated alongside its 16-column atlas.
font = ImageFont.truetype("fonts/Tiny5.ttf", 8)
points = list(range(32, 256)) + sorted(
    k for k in TTFont("fonts/Tiny5.ttf").getBestCmap() if k >= 256
)
glyphs = Image.new("RGBA", (192, 12 * ((len(points) + 15) // 16)))
draw = ImageDraw.Draw(glyphs)
draw.fontmode = "1"
widths = []
for j, code in enumerate(points):
    ch = chr(code)
    draw.text((j % 16 * 12 + 1, j // 16 * 12), ch, font=font, fill="#f9fffd")
    widths.append(max(2, round(font.getlength(ch))))
draw_lettering(glyphs, points, widths)
glyphs.save("art/type.png")
generated.append(data_function("nh_codes", points[224:]))
generated.append(data_function("nh_widths", widths))
cfg.write_text("\n".join(generated))

for p in sorted(Path("art").glob("*.png")):
    name = resource_names["sprites"][p.stem]
    # Keep frame IDs independent of the display name in the Asset Browser.
    source_id = "spr_" + p.stem
    frame = uid(source_id)
    layer = uid(source_id + "/layer")
    sheet = Image.open(p)
    if p.stem in tilesets.PAGES:
        sheet = tilesets.padded_sheet(sheet, tilesets.PAGES[p.stem][1])
        output = BytesIO()
        sheet.save(output, format="PNG")
        pixels = output.getvalue()
    else:
        pixels = p.read_bytes()
    w, h = sheet.size
    assert max(w, h) < 2044
    dest = Path("sprites") / name
    (dest / "layers" / frame).mkdir(parents=True, exist_ok=True)
    for f in [dest / (frame + ".png"), dest / "layers" / frame / (layer + ".png")]:
        if not f.exists() or f.read_bytes() != pixels:
            f.write_bytes(pixels)
    kind = "SpriteFrameKeyframe"
    channel = gm(kind, Id=res(name, "sprites"))
    channel["Id"]["name"] = frame

    def keys(k, frames):
        return gm("KeyframeStore<" + k + ">", Keyframes=frames)

    key = gm(
        "Keyframe<" + kind + ">",
        Channels={"0": channel},
        Disabled=False,
        id=uid(source_id + "/key"),
        IsCreationKey=False,
        Key=0.0,
        Length=1.0,
        Stretch=False,
    )
    track = gm(
        "GMSpriteFramesTrack",
        "frames",
        builtinName=0,
        events=[],
        inheritsTrackColour=True,
        interpolation=1,
        isCreationTrack=False,
        keyframes=keys(kind, [key]),
        modifiers=[],
        spriteId=None,
        trackColour=0,
        tracks=[],
        traits=0,
    )
    track.pop("%Name")
    track = dict(sorted(track.items(), key=lambda pair: pair[0].lower()))
    seq = gm(
        "GMSequence",
        name,
        "v1",
        autoRecord=True,
        backdropHeight=768,
        backdropWidth=1366,
        backdropImageOpacity=0.5,
        backdropImagePath="",
        backdropXOffset=0.0,
        backdropYOffset=0.0,
        events=keys("MessageEventKeyframe", []),
        eventStubScript=None,
        eventToFunction={},
        length=1.0,
        lockOrigin=False,
        moments=keys("MomentsEventKeyframe", []),
        playback=1,
        playbackSpeed=30.0,
        playbackSpeedType=0,
        showBackdrop=True,
        showBackdropImage=False,
        timeUnits=1,
        tracks=[track],
        visibleRange=None,
        volume=1.0,
        xorigin=0,
        yorigin=0,
    )
    grp = "Details"
    if p.stem.startswith("actors"):
        grp = "Actors"
    elif p.stem.startswith(("quay", "floor", "loft")):
        grp = p.stem.capitalize()
    elif p.stem in ("bellwake", "bellwake_cast"):
        grp = "Bellwake"
    elif p.stem in ("sheetj", "sheetk"):
        grp = "Atlas9" if p.stem == "sheetj" else "Atlas10"
    register(
        "sprites",
        gm(
            "GMSprite",
            name,
            "v2",
            bboxMode=0,
            bbox_bottom=h - 1,
            bbox_left=0,
            bbox_right=w - 1,
            bbox_top=0,
            collisionKind=1,
            collisionTolerance=0,
            DynamicTexturePage=False,
            edgeFiltering=False,
            For3D=False,
            frames=[gm("GMSpriteFrame", frame, "v1")],
            gridX=0,
            gridY=0,
            height=h,
            HTile=False,
            layers=[
                gm(
                    "GMImageLayer",
                    layer,
                    blendMode=0,
                    displayName="Ink",
                    isLocked=False,
                    opacity=100.0,
                    visible=True,
                )
            ],
            nineSlice=None,
            origin=0,
            preMultiplyAlpha=False,
            sequence=seq,
            swatchColours=None,
            swfPrecision=2.525,
            textureGroupId=group(grp),
            type=0,
            VTile=False,
            width=w,
        ),
    )
    if p.stem in tilesets.PAGES:
        tilesets.register_tileset(p.stem, name, sheet, group(grp), gm, res, register)
for p in sorted(Path("audio").glob("*.*")):
    if p.suffix not in [".ogg", ".wav"]:
        continue
    name = resource_names["sounds"][p.stem]
    loop = p.suffix == ".ogg"
    # Leave the IDE's native encoding metadata in place on unrelated art imports.
    meta = Path("sounds") / name / (name + ".yy")
    dest = meta.parent / p.name
    if (
        meta.exists()
        and dest.exists()
        and p.read_bytes() == dest.read_bytes()
        and any(r["id"] == res(name, "sounds") for r in yyp["resources"])
    ):
        continue
    register(
        "sounds",
        gm(
            "GMSound",
            name,
            "",
            audioGroupId=ref("audiogroup_default", "audiogroups/audiogroup_default"),
            bitDepth=1,
            bitRate=160,
            compression=1 if loop else 0,
            conversionMode=0,
            duration=soundfile.info(p).duration,
            preload=False,
            sampleRate=44100,
            soundFile=p.name,
            type=1 if loop else 0,
            volume=1.0,
        ),
    )
    dest = Path("sounds") / name / p.name
    if not dest.exists() or dest.read_bytes() != p.read_bytes():
        shutil.copyfile(p, dest)
world_rooms.install(
    yyp, rm, read, save, gm, ref, res, uid, group, register, args.reset_room
)
save(project, yyp)

import voice_resources

voice_resources.register()
