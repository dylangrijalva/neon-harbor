"""Exercise macOS preflight and a synthetic PCM queue in a temporary GameMaker app.

The library is built locally. No microphone request, capture or device activation.
No changes are made to the game, the installed runner or the user's settings.
"""

import json
from pathlib import Path
import shutil
import subprocess
import tempfile

from audio_native import ROOT, RUNTIME, bootstrap_project, read_yy

ROOM = """
var _lib = "libnhvoice_probe.dylib";
show_debug_message("VOICE_LIBRARY " + _lib + " present " + string(file_exists(_lib)));
var _preflight = external_define(_lib,"nh_voice_permission",dll_cdecl,ty_real,0);
var _gate = external_define(_lib,"nh_voice_gate",dll_cdecl,ty_real,3,ty_real,ty_real,ty_real);
var _permission = external_call(_preflight);
show_debug_message("VOICE_AUTH " + string(_permission));
var _ok = _permission >= 0 && _permission <= 3;
// Metadata only. Never enumerate on an undetermined or denied device.
if (_permission == 3) {
    var _count = audio_get_recorder_count();
    show_debug_message("VOICE_INPUT_COUNT " + string(_count));
    if (_count > 0) {
        var _meta = audio_get_recorder_info(0);
        show_debug_message("VOICE_FORMAT " + string(_meta[? "sample_rate"])
            + " mono=" + string(_meta[? "channels"] == audio_mono)
            + " s16=" + string(_meta[? "data_format"] == buffer_s16));
        ds_map_destroy(_meta);
    }
}
for (var _p = -1; _p <= 4; _p++) {
    for (var _enabled = 0; _enabled <= 1; _enabled++) {
        for (var _held = 0; _held <= 1; _held++) {
            var _allowed = external_call(_gate, _p, _enabled, _held);
            if (_allowed != (_p == 3 && _enabled == 1 && _held == 1)) _ok = false;
        }
    }
}
external_free(_lib);

// 24 independently queued 20 ms mono PCM frames, with a short fade at both ends.
var _queue = audio_create_play_queue(buffer_s16, 16000, audio_mono);
var _buffers = [];
for (var _frame = 0; _frame < 24; _frame++) {
    var _data = buffer_create(640, buffer_fixed, 1);
    for (var _i = 0; _i < 320; _i++) {
        var _sample = _frame * 320 + _i;
        var _window = min(1, _sample / 400, (7679 - _sample) / 400);
        buffer_write(_data, buffer_s16, round(3600 * _window * sin(2*pi*440*_sample/16000)));
    }
    array_push(_buffers, _data);
    audio_queue_sound(_queue, _data, 0, 640);
}
var _play = audio_play_sound_at(_queue, -28, 0, -50, 42, 400, 1, false, 8, .4);
var _probe = {tick:0, ok:_ok, queue:_queue, handle:_play, frames:_buffers, run:function(){
    tick++;
    if (tick == 4) {
        var _active = audio_is_playing(handle);
        show_debug_message("VOICE_QUEUE_ACTIVE " + string(_active));
        ok = ok && _active;
    }
    if (tick == 55) {
        audio_stop_sound(handle);
        audio_free_play_queue(queue);
        for (var _i=0; _i<array_length(frames); _i++) buffer_delete(frames[_i]);
        show_debug_message(ok ? "VOICE_PROBE_PASS" : "VOICE_PROBE_FAIL");
        game_end();
    }
}};
call_later(1, time_source_units_frames, method(_probe, _probe.run), true);
"""


def prepare(work):
    (work / "datafiles").mkdir(parents=True, exist_ok=True)
    # A development runner can have the production bridge loaded already.
    # Keep this test-only binary under its own name in the runner cache.
    library = work / "datafiles/libnhvoice_probe.dylib"
    subprocess.run(
        [
            "rustc",
            "--edition=2024",
            "--crate-type=cdylib",
            "-O",
            ROOT / "tools/voice_probe.rs",
            "-o",
            library,
        ],
        check=True,
    )
    yyp = "Eastward-Multiplayer.yyp"
    project = bootstrap_project()
    project["IncludedFiles"] = [
        {
            "$GMIncludedFile": "",
            "%Name": library.name,
            "CopyToMask": -1,
            "filePath": "datafiles",
            "name": library.name,
            "resourceType": "GMIncludedFile",
            "resourceVersion": "2.0",
        }
    ]
    project["resources"] = [
        r for r in project["resources"] if r["id"]["name"] == "rm_neon_harbor"
    ]
    (work / yyp).write_text(json.dumps(project))
    shutil.copytree(ROOT / "options", work / "options", dirs_exist_ok=True)
    room = "rooms/rm_neon_harbor/rm_neon_harbor.yy"
    probe = read_yy(room)
    probe["roomSettings"].update({"Width": 320, "Height": 180})
    probe["instanceCreationOrder"] = []
    for layer in probe["layers"]:
        if "instances" in layer:
            layer["instances"] = []
    probe["creationCodeFile"] = "RoomCreationCode.gml"
    (work / room).parent.mkdir(parents=True, exist_ok=True)
    (work / room).write_text(json.dumps(probe))
    (work / room).with_name("RoomCreationCode.gml").write_text(ROOM)
    (work / "tools").mkdir(exist_ok=True)
    shutil.copy(ROOT / "tools/build.sh", work / "tools")


def verify(work):
    prepare(work)
    subprocess.run(["bash", "tools/build.sh"], cwd=work, timeout=120, check=True)
    runner = RUNTIME / "mac/YoYo Runner.app/Contents/MacOS/Mac_Runner"
    result = subprocess.run(
        [runner, "-game", work / ".build/tmp/game.zip"],
        cwd=work,
        timeout=20,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        check=True,
    )
    if "VOICE_PROBE_PASS" not in result.stdout:
        raise RuntimeError(result.stdout)
    print(
        "\n".join(
            line for line in result.stdout.splitlines() if line.startswith("VOICE_")
        )
    )


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="nh-voice-") as scratch:
        verify(Path(scratch))
