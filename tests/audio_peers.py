"""Exercise the actual GML packetizer and playback with two native clients.

The sender generates a short synthetic sine wave. Neither client requests access
to a microphone or starts capture. The server is private to this loopback test.
"""

import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile
import time

from audio_native import ROOT, RUNTIME, bootstrap_project, read_yy

sys.path.insert(0, str(ROOT / "tools"))
import voice_resources

CREATE = """
window_set_size(360,175);
sender=false;
for (var _i=1; _i<=parameter_count(); _i++) {
    if (string_pos("--probe=Speaker",parameter_string(_i)) > 0) sender=true;
}
window_set_caption(sender ? "Neon Harbor | Speaker" : "Neon Harbor | Listener");
window_set_position(sender ? 500 : 90, 160);
name_tag = sender ? "Speaker" : "Listener";
connected=false; joining=true; snap=undefined; hero=undefined; my_id=-1; panel="";
started=-1; sent=0; mix_ok=false; received=0; played=false; released=false; muted=0;
peer_id=-1; step_no=0; recovered=false; muted_local=false; crossed=false; seq=0;
sent_entry=false; entered=-1; leaked=false; distant=false; packets_after_clear=false;
nh_voice_init();
show_debug_message("TEST_OFF " + string(!voice_enabled && voice_channel == -1));
tx = buffer_create(2048,buffer_grow,1);
sock = network_create_socket(network_socket_ws);
network_connect_raw_async(sock,"127.0.0.1",PORT_NUMBER);
"""
NETWORK = """
var _event = async_load[? "type"];
if (_event == network_type_non_blocking_connect || _event == network_type_connect) {
    if(!connected) {
        connected=true;
        nh_send({t:"hello",v:1,room:"public",name:name_tag});
    }
}
if (_event == network_type_data) {
    var _buf=async_load[? "buffer"];
    buffer_seek(_buf, buffer_seek_start, 0);
    var _m=json_parse(buffer_read(_buf,buffer_text),undefined,true);
    if (_m.t=="welcome") {
        my_id=_m.id;
        joining=false;
        // Simulate an OS denial at the native boundary, without changing
        // the Mac's privacy database. Both clients may still listen.
        voice_preflight=external_define("libnhdenied.dylib", "nh_denied", dll_cdecl, ty_real,0);
        if (voice_preflight < 0 || external_call(voice_preflight)!=2) {game_end();exit;}
        nh_voice_toggle();
        nh_voice_press();
        show_debug_message("TEST_DENIED "+string(voice_permission==2 && voice_enabled && voice_channel==-1));
        show_debug_message("TEST_WELCOME " + name_tag);
    }
    if (_m.t=="state") {
        snap=_m;
        for (var _i=0;_i<array_length(_m.players);++_i) {
            if (_m.players[_i].id==my_id) hero=_m.players[_i];
        }
        if (!is_undefined(hero)) {
            harbor_score("volume", .04, .1, 0, 0);
            harbor_score("scene",hero.d,hero.inside>=0,snap.minutes/60,snap.weather,snap,hero.inside);
        }
        if (array_length(snap.online)==2) {
            peer_id=snap.online[0].id==my_id ? snap.online[1].id : snap.online[0].id;
            if (started<0) started=current_time;
        }
    }
    if (_m.t=="voice") {
        received++;
        nh_voice_receive(_m);
        if (muted==1) muted_local = muted_local || !variable_struct_exists(voice_peers,string(peer_id));
        if (muted==2 && variable_struct_exists(voice_peers,string(peer_id))) recovered=true;
        if (muted==3) crossed=true;
        if (muted==4 && _m.gain<.9) distant=true;
        if (muted==4 && entered<0) packets_after_clear=true;
        if (entered>=0 && current_time-entered>200) leaked=true;
    }
}
"""
SUPPORT = """
function nh_toast(_msg) { show_debug_message("TEST_INFO "+_msg); }
function nh_send(_msg) {
    if (!connected) return;
    buffer_seek(tx,buffer_seek_start,0);
    buffer_write(tx,buffer_text,json_stringify(_msg));
    network_send_raw(sock,tx,buffer_tell(tx),network_send_text);
    if (_msg.t=="voice") sent++;
}
function nh_box(_a,_b,_c,_d,_e,_f){}
function nh_text(_a,_b,_c,_d,_e,_f){}
"""
STEP = """
if(started<0 || is_undefined(hero))exit;
var _ms=current_time-started;
step_no++;
if (_ms>5700 && !mix_ok) {
    mix_ok = sender
        ? (hero.inside == -1 && audio_is_playing(snd_ambience_central_station) && !audio_is_playing(snd_ambience_indoors))
        : (hero.inside == 2 && audio_is_playing(snd_ambience_indoors) && !audio_is_playing(snd_ambience_central_station));
    if (mix_ok) show_debug_message("TEST_MIX "+name_tag+" room="+string(hero.inside));
}
if (sender) {
    if (step_no==1) {
        voice_input=buffer_create(640,buffer_fixed,1);
        tone=buffer_create(640,buffer_fixed,1);
        for(var _i=0;_i<320;++_i) {
            buffer_write(tone,buffer_s16,round(900*sin(2*pi*400*_i/16000)));
        }
        show_debug_message("TEST_FOCUS " + string(window_has_focus()));
    }
    // Split a 20 ms frame into two input callbacks. The stream still has to
    // arrive as one complete message per 320 samples.
    if (_ms>=400 && _ms < 6000 && sent<floor((_ms-400)/20)) {
        nh_voice_append(tone,320);
        nh_voice_append(tone,320);
    }
    if (_ms>6050) {
        show_debug_message("TEST_SENT " + string(sent));
        buffer_delete(tone);
        nh_voice_stop();
        game_end();
    }
} else {
    if (_ms>=1000 && muted==0) {
        muted=1;
        nh_voice_peer(peer_id,-10);
    }
    if (_ms>=1480 && muted==1) {
        muted=2;
        nh_voice_peer(peer_id,6);
    }
    // Turn input off in this fixture, including when a user types V.
    panel="diagnostics";
    nh_voice_step();
    var _key=string(peer_id);
    if(variable_struct_exists(voice_peers,_key)) {
        var _p=voice_peers[$ _key];
        if (_p.handle!=-1 && audio_is_playing(_p.handle)) played=true;
        if (array_length(_p.ready)>0) released=true;
    }
    if (_ms>=1980 && muted==2) {
        muted=3;
        nh_send({t:"social",id:peer_id,mode:"mute"});
    }
    if (_ms<2200) crossed=false;
    if (_ms>=2650 && muted==3) {
        muted=4;
        nh_send({t:"social",id:peer_id,mode:"clear"});
    }
    if (muted==4 && !sent_entry && seq<38 && seq < floor((_ms-2650)*.03)) {
        var _vertical=seq>=30;
        nh_send({t:"input",seq:++seq,dx:_vertical?0:-1,dy:_vertical?-1:0,sprint:true});
    }
    if (!sent_entry && hero.x>=565 && hero.x<=635 && hero.y<=206) {
        nh_send({t:"interact"});
        sent_entry=true;
    }
    if (entered<0 && hero.inside==2) entered=current_time;
    if (_ms>6200) {
        var _isolated=entered>=0 && current_time-entered>600 && !leaked;
        show_debug_message("TEST_BOUNDARY inside="+string(hero.inside)
            +" attenuated="+string(distant)+" clear="+string(packets_after_clear)+" isolated="+string(_isolated));
        show_debug_message("TEST_RX frames="+string(received)+" playback="+string(played)
            +" recycled="+string(released)+" localMute="+string(muted_local)
            +" resumed="+string(recovered)+" serverMute="+string(!crossed));
        if(received>25 && played && released && muted_local && recovered && !crossed && _isolated && distant && packets_after_clear)
            show_debug_message("TEST_PAIR_PASS");
        nh_voice_stop();
        game_end();
    }
}
"""


def make_project(work, port):
    project = bootstrap_project()
    project["IncludedFiles"] = [
        {
            "$GMIncludedFile": "",
            "%Name": "libnhdenied.dylib",
            "CopyToMask": -1,
            "filePath": "datafiles",
            "name": "libnhdenied.dylib",
            "resourceType": "GMIncludedFile",
            "resourceVersion": "2.0",
        }
    ]
    project["resources"] = [
        r
        for r in project["resources"]
        if r["id"]["name"]
        in ("rm_neon_harbor", "obj_game_controller", "scr_audio_mixer")
        or r["id"]["path"].startswith("sounds/")
    ]
    voice = "scripts/scr_voice_chat/scr_voice_chat"
    project["resources"].append(
        {"id": {"name": "scr_voice_chat", "path": voice + ".yy"}}
    )
    (work / "Eastward-Multiplayer.yyp").write_text(json.dumps(project))
    for folder in (
        "options",
        "sounds",
        "rooms/rm_neon_harbor",
        "objects/obj_game_controller",
        "scripts/scr_voice_chat",
        "scripts/scr_audio_mixer",
    ):
        shutil.copytree(ROOT / folder, work / folder, dirs_exist_ok=True)
    (work / (voice + ".yy")).write_text(
        json.dumps(
            {
                "$GMScript": "v1",
                "%Name": "scr_voice_chat",
                "name": "scr_voice_chat",
                "resourceType": "GMScript",
                "resourceVersion": "2.0",
                "isCompatibility": False,
                "isDnD": False,
                "parent": {"name": "Scripts", "path": "folders/Scripts.yy"},
            }
        )
    )
    with (work / (voice + ".gml")).open("a") as source:
        source.write(SUPPORT)
    controller = work / "objects/obj_game_controller"
    # Room Start binds the city layers. Neither the layers nor their GML
    # belong to the one-room audio fixture. Keep the network and voice events.
    metadata = controller / "obj_game_controller.yy"
    obj = read_yy(metadata)
    obj["eventList"] = [
        event
        for event in obj["eventList"]
        if (event["eventType"], event["eventNum"]) != (7, 4)
    ]
    obj["persistent"] = False
    metadata.write_text(json.dumps(obj))
    (controller / "Other_4.gml").unlink(missing_ok=True)
    (controller / "Create_0.gml").write_text(CREATE.replace("PORT_NUMBER", str(port)))
    (controller / "Other_68.gml").write_text(NETWORK)
    (controller / "Step_0.gml").write_text(STEP)
    (controller / "Draw_0.gml").write_text(
        'draw_text(25,55,"Neon Harbor  /  "+name_tag);'
    )
    # The standalone pair deliberately omits the city renderer and scr_display_and_streaming.
    (controller / "Draw_77.gml").write_text(
        "// The runner presents this test surface automatically."
    )
    (controller / "CleanUp_0.gml").write_text(
        "nh_voice_stop(); network_destroy(sock); buffer_delete(tx);"
    )
    (work / "tools").mkdir(exist_ok=True)
    shutil.copy(ROOT / "tools/build.sh", work / "tools")
    voice_resources.register(work)
    subprocess.run(
        [
            "xcrun",
            "clang",
            "-dynamiclib",
            "-x",
            "c",
            "-",
            "-o",
            work / "datafiles/libnhdenied.dylib",
        ],
        input=b"double nh_denied(void) { return 2.0; }",
        check=True,
    )


def run_game(work):
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        port = probe.getsockname()[1]
    make_project(work, port)
    subprocess.run(["bash", "tools/build.sh"], cwd=work, timeout=120, check=True)
    command = [
        RUNTIME / "mac/YoYo Runner.app/Contents/MacOS/Mac_Runner",
        "-game",
        work / ".build/tmp/game.zip",
    ]
    env = dict(os.environ, HOST="127.0.0.1", PORT=str(port), DB_PATH=":memory:")
    server = subprocess.Popen(
        ["bash", "tools/server.sh"], cwd=ROOT, env=env, stdout=subprocess.DEVNULL
    )
    clients = []
    lines = []
    try:
        for _ in range(100):
            if server.poll() is not None:
                raise RuntimeError("Loopback server stopped")
            try:
                with socket.create_connection(("127.0.0.1", port), timeout=0.2):
                    break
            except OSError:
                time.sleep(0.1)
        else:
            raise TimeoutError("Loopback server not ready")
        for name in ("Listener", "Speaker"):
            clients.append(
                subprocess.Popen(
                    command + ["--probe=" + name],
                    cwd=work,
                    text=True,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                )
            )
            time.sleep(0.7)
        for p in clients:
            try:
                output = p.communicate(timeout=22)[0]
            except subprocess.TimeoutExpired as error:
                if error.output:
                    print(error.output.decode(errors="replace")[-1600:])
                raise
            lines.extend(
                line for line in output.splitlines() if line.startswith("TEST_")
            )
    finally:
        for p in clients + [server]:
            if p.poll() is None:
                p.terminate()
                try:
                    p.wait(timeout=2)
                except subprocess.TimeoutExpired:
                    p.kill()
                    p.wait()
    print("\n".join(lines))
    if (
        lines.count("TEST_DENIED 1") != 2
        or lines.count("TEST_OFF 1") != 2
        or "TEST_MIX Speaker room=-1" not in lines
        or "TEST_MIX Listener room=2" not in lines
        or "TEST_PAIR_PASS" not in lines
    ):
        raise RuntimeError("Native voice pair failed")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="nh-voice-pair-") as scratch:
        run_game(Path(scratch))
