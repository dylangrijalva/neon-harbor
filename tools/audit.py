"""Verify IDE resource registration with the official GM-CLI ResourceTool MCP."""

import json
import re
import subprocess
from pathlib import Path

project = Path("Eastward-Multiplayer.yyp").resolve()
manifest = json.loads(re.sub(r",\s*([}\]])", r"\1", project.read_text()))
proc = subprocess.Popen(
    ["gm-cli", "resourcetool", "mcp", str(project)],
    text=True,
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
)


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
    raise RuntimeError("GameMaker ResourceTool exited before replying")


def check(method, idx, **args):
    result = request("tools/call", dict(name=method, arguments=args), idx)
    assert not result.get("isError"), result
    return result["content"][0]["text"]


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
    print(check("status", 3))
    rows = check("resource_list", 4)
    names = set()
    for entry in manifest["resources"]:
        asset = entry["id"]
        path = Path(asset["path"])
        assert path.is_file() and asset["name"] in rows, asset
        assert asset["name"] not in names
        names.add(asset["name"])
    assert "inst_A071DE20" in check("room_item_list", 5, ROOM="rm_neon_harbor")
    events = check("object_event_list", 6, NAME="obj_game_controller")
    print(events)
    for event in (
        "Event_Create",
        "Event_Step",
        "Event_Draw_Draw",
        "Event_Async_Networking",
        "Event_CleanUp",
    ):
        assert event in events, event
    for i, (prop, value) in enumerate(
        [
            ("display_name", "Neon Harbor"),
            ("allow_outgoing_network", "True"),
            ("interpolate_pixels", "False"),
            ("arm64", "True"),
        ],
        7,
    ):
        assert prop + " = " + value in check(
            "options_get", i, PLATFORM="mac", PROPERTY=prop
        )
    controller = json.loads(Path("objects/obj_game_controller/obj_game_controller.yy").read_text())
    assert {(e["eventType"], e["eventNum"]) for e in controller["eventList"]} == {
        (0, 0),
        (3, 0),
        (8, 0),
        (8, 77),
        (7, 68),
        (7, 73),
        (7, 74),
        (12, 0),
    }
    assert sum(g["loadType"] == "dynamicgroup" for g in manifest["TextureGroups"]) == 26
    assert any(item["name"] == "libnhvoice.dylib" for item in manifest["IncludedFiles"])
    print(
        len(names),
        "unique resources, controller, eight events, voice, 26 dynamic texture groups and macOS options verified",
    )
finally:
    proc.stdin.close()
    try:
        proc.wait(timeout=6)
    except subprocess.TimeoutExpired:
        proc.terminate()
