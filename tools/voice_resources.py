"""Compile and register the native macOS permission bridge and audio callbacks."""

import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

TOOLS = Path(__file__).resolve().parent
LIBRARY = "libnhvoice.dylib"


def build(destination):
    with tempfile.TemporaryDirectory(prefix="nh-audio-ffi-") as tmp:
        obj = Path(tmp) / "permission.o"
        library = Path(tmp) / LIBRARY
        subprocess.run(
            [
                "xcrun",
                "clang",
                "-fobjc-arc",
                "-fblocks",
                "-O2",
                "-c",
                TOOLS / "voice_permission.m",
                "-o",
                obj,
            ],
            check=True,
        )
        subprocess.run(
            [
                "rustc",
                "--edition=2024",
                "--crate-type=cdylib",
                "-O",
                "--cfg",
                'feature="permission_prompt"',
                "-C",
                f"link-arg={obj}",
                "-C",
                f"link-arg=-Wl,-install_name,@rpath/{LIBRARY}",
                TOOLS / "voice_probe.rs",
                "-o",
                library,
            ],
            check=True,
        )
        destination.parent.mkdir(parents=True, exist_ok=True)
        if not destination.exists() or destination.read_bytes() != library.read_bytes():
            shutil.copy2(library, destination)


def read(path):
    return json.loads(re.sub(r",\s*([}\]])", r"\1", path.read_text()))


def save(path, value):
    text = json.dumps(value, indent=2, ensure_ascii=False) + "\n"
    if path.read_text() != text:
        path.write_text(text)


def register(root=Path(".")):
    build(root / "datafiles" / LIBRARY)
    project = root / "Eastward-Multiplayer.yyp"
    data = read(project)
    if not any(item["name"] == LIBRARY for item in data["IncludedFiles"]):
        data["IncludedFiles"].append(
            {
                "$GMIncludedFile": "",
                "%Name": LIBRARY,
                "CopyToMask": -1,
                "filePath": "datafiles",
                "name": LIBRARY,
                "resourceType": "GMIncludedFile",
                "resourceVersion": "2.0",
            }
        )
    obj = root / "objects/obj_game_controller/obj_game_controller.yy"
    controller = read(obj)
    for event in [73, 74]:
        if not any(
            e["eventType"] == 7 and e["eventNum"] == event
            for e in controller["eventList"]
        ):
            controller["eventList"].append(
                {
                    "$GMEvent": "v1",
                    "%Name": "",
                    "collisionObjectId": None,
                    "eventNum": event,
                    "eventType": 7,
                    "isDnD": False,
                    "name": "",
                    "resourceType": "GMEvent",
                    "resourceVersion": "2.0",
                }
            )
    save(obj, controller)
    save(project, data)


if __name__ == "__main__":
    register()
