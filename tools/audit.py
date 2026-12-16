"""Verify IDE resource registration with the official GM-CLI ResourceTool MCP."""

import json
import re
import subprocess
import tempfile
from itertools import count
from pathlib import Path


def read_yy(path):
    return json.loads(re.sub(r",\s*([}\]])", r"\1", Path(path).read_text()))


project = Path("Eastward-Multiplayer.yyp").resolve()
manifest = read_yy(project)
# The server logs each RPC several times. Retain diagnostics for failed audits
# without flooding terminal output or filling a stderr pipe during room reads.
diagnostics = tempfile.TemporaryFile(mode="w+")
proc = subprocess.Popen(
    ["gm-cli", "resourcetool", "mcp", str(project)],
    text=True,
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=diagnostics,
)
identifiers = count(3)


def request(method, params, identifier=None):
    message = dict(jsonrpc="2.0", method=method, params=params)
    if identifier is not None:
        message["id"] = identifier
    proc.stdin.write(json.dumps(message) + "\n")
    proc.stdin.flush()
    if identifier is None:
        return
    for line in proc.stdout:
        result = json.loads(line)
        if result.get("id") == identifier:
            assert "error" not in result, result
            return result["result"]
    diagnostics.seek(0)
    raise RuntimeError(
        "GameMaker ResourceTool exited before replying\n" + diagnostics.read()[-2000:]
    )


def check(method, **args):
    result = request("tools/call", dict(name=method, arguments=args), next(identifiers))
    assert not result.get("isError"), result
    return result["content"][0]["text"]


def verify_room(asset, resources):
    """Compare editor placements and tile data with ResourceTool's loaded room."""
    name = asset["name"]
    room = read_yy(asset["path"])
    layers = {layer["name"]: layer for layer in room["layers"]}
    instances = [
        instance for layer in room["layers"] for instance in layer.get("instances", [])
    ]
    ids = {item["name"] for item in instances}
    order = room["instanceCreationOrder"]
    assert len(instances) == len(ids) == len(order), name
    assert ids == {item["name"] for item in order}, name
    items = check("room_item_list", ROOM=name)
    missing = [instance for instance in ids if instance not in items]
    assert not missing, (name, missing)
    for item in instances:
        obj = item["objectId"]
        assert resources[obj["name"]] == obj["path"], (name, obj)
    objects = [item["objectId"]["name"] for item in instances]
    if name == "rm_neon_harbor":
        assert objects == ["obj_game_controller"], name
        return 0

    assert "obj_game_controller" not in objects, name
    assert objects.count("obj_player_spawn") == 1, name
    for layer in ("Spawns", "Residents", "Collisions"):
        assert layers[layer]["instances"], (name, layer)
    scenery = layers["Scenery"]
    assert scenery["resourceType"] == "GMRTileLayer", name
    tileset = scenery["tilesetId"]
    assert resources[tileset["name"]] == tileset["path"], name
    # ResourceTool returns CSV, including the mirror flags on upstairs tiles.
    raw = check("room_layer_tiles_get", ROOM=name, LAYER="Scenery")
    rows = [
        [int(value) for value in line.split(",")]
        for line in raw.splitlines()
        if re.match(r"^\s*-?\d+,", line)
    ]
    tiles = scenery["tiles"]
    assert len(rows) == tiles["SerialiseHeight"], name
    assert all(len(row) == tiles["SerialiseWidth"] for row in rows), name
    cells = [tile for row in rows for tile in row]
    assert any(cells), name
    if "TileSerialiseData" in tiles:
        assert cells == tiles["TileSerialiseData"], name
    return len(instances)


def verify_rooms(resources):
    order = [node["roomId"] for node in manifest["RoomOrderNodes"]]
    registered = {k: v for k, v in resources.items() if v.startswith("rooms/")}
    # One bootstrap, then a street, a terrace and six two-floor addresses
    # in each district. Room names and their order remain editable.
    districts = read_yy("data/world.json")
    # Startup and the Bellwake ferry destination sit outside that pattern.
    expected = 2 + sum(2 + 2 * len(place["doors"]) for place in districts)
    assert len(order) == len(registered) == expected
    assert order[0]["name"] == "rm_neon_harbor"
    assert {r["name"]: r["path"] for r in order} == registered
    placed = sum(verify_room(asset, resources) for asset in order)
    print(len(order) - 1, "playable rooms with Scenery tiles and", placed, "instances")


try:
    print(
        request(
            "initialize",
            dict(
                protocolVersion="2025-06-18",
                capabilities={},
                clientInfo=dict(name="NeonHarbor", version="1.0"),
            ),
            1,
        )["serverInfo"]
    )
    request("notifications/initialized", {})
    print(len(request("tools/list", {}, 2)["tools"]), "MCP tools")
    print(check("status"))
    rows = check("resource_list")
    resources = {}
    for entry in manifest["resources"]:
        asset = entry["id"]
        path = Path(asset["path"])
        assert path.is_file() and asset["name"] in rows, asset
        assert asset["name"] not in resources
        resources[asset["name"]] = asset["path"]
    verify_rooms(resources)
    events = check("object_event_list", NAME="obj_game_controller")
    print(events)
    for event in (
        "Event_Create",
        "Event_Step",
        "Event_Draw_Draw",
        "Event_Draw_PostDraw",
        "Event_Other_RoomStart",
        "Event_Async_Networking",
        "Event_Async_AudioRecording",
        "Event_Async_AudioPlayback",
        "Event_CleanUp",
    ):
        assert event in events, event
    for prop, value in (
        ("display_name", "Neon Harbor"),
        ("allow_outgoing_network", "True"),
        ("interpolate_pixels", "False"),
        ("arm64", "True"),
    ):
        options = check("options_get", PLATFORM="mac", PROPERTY=prop)
        assert prop + " = " + value in options, prop
    controller = read_yy(resources["obj_game_controller"])
    assert controller["persistent"]
    assert Path(resources["obj_game_controller"]).with_name("Other_4.gml").is_file()
    assert {(e["eventType"], e["eventNum"]) for e in controller["eventList"]} == {
        (0, 0),
        (3, 0),
        (8, 0),
        (8, 77),
        (7, 4),
        (7, 68),
        (7, 73),
        (7, 74),
        (12, 0),
    }
    assert sum(g["loadType"] == "dynamicgroup" for g in manifest["TextureGroups"]) == 27
    assert any(item["name"] == "libnhvoice.dylib" for item in manifest["IncludedFiles"])
    print(
        len(resources),
        "unique resources, persistent controller, nine events, voice, 27 dynamic texture groups and macOS options verified",
    )
finally:
    proc.stdin.close()
    try:
        proc.wait(timeout=6)
    except subprocess.TimeoutExpired:
        proc.terminate()
    diagnostics.close()
