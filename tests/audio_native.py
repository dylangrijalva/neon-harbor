"""Compile and run the registered mixer in an isolated, self-closing GameMaker room.

This deliberately plays several quiet cues. No external audio devices or recordings
are needed. The test checks the native engine's playback state, not the speakers.
"""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
RUNTIME = Path(
    os.environ.get(
        "GM_RUNTIME",
        "/Users/Shared/GameMakerStudio2-LTS2026/Cache/runtimes/runtime-2026.1.1.30",
    )
)

TEST = """
harbor_score("volume", .23, .18, .21, .18);
harbor_score("scene", 6, false, 18, "rain");
harbor_score("step", 0, 0, 3, true);
var _probe = {tick:0, ok:true, run:function() {
    tick++;
    if (tick == 2) {
        ok = ok && harbor_score("status") == 1 && audio_is_playing(snd_music_central_station);
        ok = ok && audio_is_playing(snd_effect_step_wet) && audio_is_playing(snd_effect_run);
        ok = ok && audio_is_playing(snd_ambience_central_station) && audio_is_playing(snd_ambience_rain);
        ok = ok && audio_is_playing(snd_music_signals);
        ok = ok && harbor_score("cat", 500, 0) == 0 && !audio_is_playing(snd_effect_cat);
    }
    if (tick == 26) {
        harbor_score("door", -55, 0);
        ok = ok && harbor_score("bell");
        harbor_score("chat");
        harbor_score("scene", 6, true, 19, "rain");
    }
    if (tick == 28) {
        ok = ok && audio_is_playing(snd_effect_door) && audio_is_playing(snd_effect_chat);
        ok = ok && audio_is_playing(snd_music_indoors) && audio_is_playing(snd_ambience_indoors);
        ok = ok && audio_is_playing(snd_music_central_station);
    }
    if (tick == 80) harbor_score("scene", 4, false, 20, "storm");
    if (tick == 86) {
        ok = ok && audio_is_playing(snd_music_underground_city) && audio_is_playing(snd_music_windows);
        ok = ok && !audio_is_playing(snd_effect_thunder);
    }
    if (tick == 110) harbor_score("activity", 2);
    if (tick == 116) ok = ok && audio_is_playing(snd_music_social);
    if (tick == 140) harbor_score("activity", 1);
    if (tick == 146) ok = ok && audio_is_playing(snd_music_festival);
    if (tick == 162) {
        harbor_score("activity", 0);
        harbor_score("scene", 1, false, 20, "storm");
    }
    if (tick == 166) {
        ok = ok && audio_is_playing(snd_effect_thunder) && audio_is_playing(snd_ambience_wind);
        harbor_score("volume", .23, .18, 0, .18);
        ok = ok && harbor_score("coin") == 0 && harbor_score("ui") == 1;
    }
    if (tick == 282) {
        harbor_score("scene", 1, false, 20, "storm");
        ok = ok && audio_is_playing(snd_music_rustworks) && !audio_is_playing(snd_music_central_station);
        ok = ok && !audio_is_playing(snd_music_festival) && !audio_is_playing(snd_music_indoors);
        ok = ok && audio_is_playing(snd_ambience_rain) && audio_is_playing(snd_music_signals);
        test_mix = new NHScore();
        test_mix.levels = [0,.4,0,0];
        test_mix.district = 6;
        test_mix.weather = "drizzle";
        test_mix.target_weather = "heavy";
        test_mix.blend = .5;
        test_mix.tick = 243;
        nh_score_arrange(test_mix);
    }
    if (tick == 294) {
        test_mix.levels[2] = .22;
        nh_score_shuffle(test_mix, 42, 360, 1.25, .75);
        cue = test_mix.shuffle.handle;
    }
    if (tick == 306) {
        ok = ok && audio_is_playing(cue) && audio_sound_get_track_position(cue) >= 1.25;
        ok = ok && abs(audio_sound_get_gain(cue) - .165) < .005;
        nh_score_shuffle(test_mix, 42, 360, 1.45, .75);
        ok = ok && test_mix.shuffle.handle == cue;
        test_mix.levels[2] = 0;
        nh_score_arrange(test_mix);
    }
    if (tick == 319) {
        ok = ok && audio_sound_get_gain(cue) < .005;
        nh_score_shuffle(test_mix, 0, 0, 0, 0);
    }
    if (tick == 331) {
        nh_score_arrange(test_mix);
        ok = ok && !audio_is_playing(cue);
        show_debug_message(ok ? "MIXER_SHUFFLE_PASS" : "MIXER_SHUFFLE_FAIL");
    }
    if (tick == 349) {
        street_gain = audio_sound_get_gain(test_mix.layers[3].handle);
        ok = ok && abs(street_gain - .192) < .003;
        test_mix.indoor = true;
        test_mix.room_id = 3;
        nh_score_arrange(test_mix);
    }
    if (tick == 372) {
        ground_gain = audio_sound_get_gain(test_mix.layers[3].handle);
        ok = ok && abs(ground_gain - street_gain * .15) < .003;
        test_mix.room_id = 10;
        nh_score_arrange(test_mix);
    }
    if (tick == 395) {
        upper_gain = audio_sound_get_gain(test_mix.layers[3].handle);
        ok = ok && abs(upper_gain - street_gain * .31) < .003;
        show_debug_message("MIXER_EXPOSURE street="+string(street_gain)
            +" ground="+string(ground_gain)+" upstairs="+string(upper_gain));
        test_mix.blend = 0;
        test_mix.weather = "storm";
        nh_score_arrange(test_mix);
        ok = ok && test_mix.last_bolt == -1;
        test_mix.tick += 15;
        nh_score_arrange(test_mix);
        ok = ok && test_mix.last_bolt == 1;
        test_mix.weather = "overcast";
        test_mix.target_weather = "fog";
        test_mix.blend = .5;
        nh_score_arrange(test_mix);
        ok = ok && test_mix.layers[3].asset == -1 && audio_is_playing(snd_ambience_fog);
        show_debug_message(ok ? "MIXER_PASS" : "MIXER_FAIL");
        game_end();
    }
}};
call_later(1, time_source_units_frames, method(_probe, _probe.run), true);
"""


def read_yy(path):
    return json.loads(re.sub(r",\s*([}\]])", r"\1", (ROOT / path).read_text()))


def bootstrap_project():
    """The isolated probes copy only the bootstrap room, never the world."""
    project = read_yy("Eastward-Multiplayer.yyp")
    project["RoomOrderNodes"] = [
        node
        for node in project["RoomOrderNodes"]
        if node["roomId"]["name"] == "rm_neon_harbor"
    ]
    assert len(project["RoomOrderNodes"]) == 1
    return project


def setup(work):
    yyp = "Eastward-Multiplayer.yyp"
    project = bootstrap_project()
    project["IncludedFiles"] = []
    project["resources"] = [
        res
        for res in project["resources"]
        if res["id"]["path"].startswith("sounds/")
        or res["id"]["name"] in ("scr_audio_mixer", "rm_neon_harbor")
    ]
    (work / yyp).write_text(json.dumps(project))
    for folder in (
        "options",
        "sounds",
        "scripts/scr_audio_mixer",
        "rooms/rm_neon_harbor",
    ):
        shutil.copytree(ROOT / folder, work / folder)
    room = "rooms/rm_neon_harbor/rm_neon_harbor.yy"
    probe = read_yy(room)
    probe["roomSettings"].update({"Width": 320, "Height": 180})
    probe["instanceCreationOrder"] = []
    for layer in probe["layers"]:
        if "instances" in layer:
            layer["instances"] = []
    probe["creationCodeFile"] = "RoomCreationCode.gml"
    (work / room).write_text(json.dumps(probe))
    (work / room).with_name("RoomCreationCode.gml").write_text(TEST)
    (work / "tools").mkdir()
    shutil.copy(ROOT / "tools/build.sh", work / "tools")


def verify():
    with tempfile.TemporaryDirectory(prefix="nh-mixer-") as scratch:
        work = Path(scratch)
        setup(work)
        subprocess.run(["bash", "tools/build.sh"], cwd=work, timeout=120, check=True)
        runner = RUNTIME / "mac/YoYo Runner.app/Contents/MacOS/Mac_Runner"
        result = subprocess.run(
            [runner, "-game", work / ".build/tmp/game.zip"],
            cwd=work,
            timeout=30,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            check=True,
        )
        if (
            "MIXER_PASS" not in result.stdout
            or "MIXER_SHUFFLE_PASS" not in result.stdout
        ):
            raise RuntimeError(result.stdout)
        for line in result.stdout.splitlines():
            if line.startswith(("MIXER_EXPOSURE", "MIXER_SHUFFLE_PASS")):
                print(line)
        print(
            "MIXER_PASS — native music, crossfades, floor-specific rain, thunder, shop bell and UI"
        )


if __name__ == "__main__":
    verify()
