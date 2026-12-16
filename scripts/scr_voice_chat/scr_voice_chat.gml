// Opt-in, per-session push-to-talk. The only on-disk component is the
// permission bridge. Each input frame passes directly from RAM to nh_send.
function nh_voice_init() {
    voice_enabled = false;
    voice_channel = -1;
    voice_input = -1;
    voice_filled = 0;
    voice_frame_at = 0;
    voice_room = -1;
    voice_peers = {};
    voice_gains = {};
    voice_permission = -1;
    voice_waiting = false;
    voice_lib = "libnhvoice.dylib";
    voice_preflight = -1;
    voice_gate = -1;
    voice_request = -1;
    if (file_exists(voice_lib)) {
        voice_preflight = external_define(voice_lib, "nh_voice_permission", dll_cdecl, ty_real, 0);
        voice_request = external_define(voice_lib, "nh_voice_request", dll_cdecl, ty_real, 0);
        voice_gate = external_define(voice_lib, "nh_voice_gate", dll_cdecl, ty_real, 3, ty_real, ty_real, ty_real);
    }
}

function nh_voice_gain(_id) {
    var _key = string(_id);
    return variable_struct_exists(voice_gains, _key) ? voice_gains[$ _key] : 1;
}

function nh_voice_peer(_id, _step) {
    voice_gains[$ string(_id)] = clamp(nh_voice_gain(_id) + _step * .1, 0, 1);
}

// Match the local snapshot too. This drops in-flight audio at a door, even
// before new packets from the server reflect a change in room membership.
function nh_voice_allowed(_id) {
    if (!voice_enabled || !connected || joining || is_undefined(hero) || is_undefined(snap)
        || _id == my_id || nh_voice_gain(_id) < .001) return false;
    for (var _i = 0; _i < array_length(snap.online); ++_i) {
        var _p = snap.online[_i];
        if (_p.id != _id) continue;
        if (_p.d != hero.d || _p.inside != hero.inside) return false;
        if (variable_struct_exists(_p, "social") && (_p.social == "mute" || _p.social == "block")) return false;
        return true;
    }
    return false;
}

function nh_voice_release(_key) {
    var _peer = voice_peers[$ _key];
    if (_peer.handle != -1 && audio_is_playing(_peer.handle)) audio_stop_sound(_peer.handle);
    audio_free_play_queue(_peer.queue);
    for (var _i = 0; _i < array_length(_peer.pool); ++_i) buffer_delete(_peer.pool[_i]);
    variable_struct_remove(voice_peers, _key);
}

function nh_voice_quiet() {
    if (voice_channel >= 0) {
        var _channel = voice_channel;
        voice_channel = -1;
        audio_stop_recording(_channel);
    }
    if (voice_input != -1) {
        buffer_delete(voice_input);
        voice_input = -1;
    }
    voice_filled = 0;
}

function nh_voice_stop() {
    nh_voice_quiet();
    voice_enabled = false;
    voice_waiting = false;
    var _keys = variable_struct_get_names(voice_peers);
    for (var _i = 0; _i < array_length(_keys); ++_i) nh_voice_release(_keys[_i]);
}

function nh_voice_toggle() {
    if (voice_enabled) {
        nh_voice_stop();
        nh_send({t: "listen", enabled: false});
        nh_toast("Voice off");
        return;
    }
    if (voice_preflight < 0 || voice_request < 0 || voice_gate < 0) {
        nh_toast("Voice unavailable. Check the Mac voice library.");
        return;
    }
    voice_enabled = true;
    nh_send({t: "listen", enabled: true});
    voice_permission = external_call(voice_preflight);
    if (voice_permission == 0) {
        voice_permission = external_call(voice_request);
        voice_waiting = voice_permission == 0;
    }
    if (voice_permission == 3) nh_toast("Nearby voice on. Hold V to speak.");
    else if (!voice_waiting) nh_toast("Listen only. Check Microphone in Mac Privacy settings.");
}

// Called only on a fresh key-down. No recorder is open while merely listening.
function nh_voice_press() {
    if (!voice_enabled || voice_preflight < 0 || voice_channel >= 0) return;
    voice_permission = external_call(voice_preflight);
    var _held = keyboard_check(ord("V")) && window_has_focus() && panel == "";
    if (!external_call(voice_gate, voice_permission, voice_enabled, _held)) {
        nh_toast("Listen only. Check Microphone in Mac Privacy settings.");
        return;
    }
    if (audio_get_recorder_count() < 1) {
        nh_toast("No microphone available. Listening only.");
        return;
    }
    var _info = audio_get_recorder_info(0);
    var _ok = _info[? "sample_rate"] == 16000 && _info[? "data_format"] == buffer_s16
        && _info[? "channels"] == audio_mono;
    ds_map_destroy(_info);
    if (!_ok) {
        nh_toast("Mic format unavailable. Listening only.");
        return;
    }
    voice_channel = audio_start_recording(0);
    if (voice_channel < 0) {
        nh_toast("Could not open microphone. Listening only.");
        return;
    }
    voice_input = buffer_create(640, buffer_fixed, 1);
    voice_frame_at = current_time;
    voice_filled = 0;
    voice_room = hero.d * 16 + hero.inside;
}

// Repack arbitrary callback lengths into exactly 320 mono samples per message.
function nh_voice_append(_data, _len) {
    var _at = 0;
    while (_at < _len) {
        var _n = min(640 - voice_filled, _len - _at);
        buffer_copy(_data, _at, _n, voice_input, voice_filled);
        voice_filled += _n;
        _at += _n;
        if (voice_filled == 640) {
            nh_send({t: "voice", data: buffer_base64_encode(voice_input, 0, 640)});
            voice_filled = 0;
        }
    }
}

function nh_voice_record(_event) {
    if (voice_channel < 0 || _event[? "channel_index"] != voice_channel) return;
    if (!voice_enabled || !connected || joining || is_undefined(hero)
        || voice_room != hero.d * 16 + hero.inside || panel != "" || !window_has_focus()
        || !keyboard_check(ord("V"))) {
        nh_voice_quiet();
        return;
    }
    var _data = _event[? "buffer_id"];
    var _len = _event[? "data_len"];
    if (_len <= 0 || _len > buffer_get_size(_data)) return;
    voice_frame_at = current_time;
    nh_voice_append(_data, _len);
}

// A bounded jitter buffer per active speaker. Playback callbacks recycle
// buffers, and a stalled consumer drops excess frames instead of falling behind.
function nh_voice_receive(_m) {
    if (!nh_voice_allowed(_m.id) || !is_string(_m.data) || string_byte_length(_m.data) != 856
        || string_copy(_m.data, 855, 2) != "==" || !is_real(_m.gain) || _m.gain <= 0) return;
    var _key = string(_m.id);
    var _room = hero.d * 16 + hero.inside;
    if (variable_struct_exists(voice_peers, _key) && voice_peers[$ _key].room_id != _room)
        nh_voice_release(_key);
    if (!variable_struct_exists(voice_peers, _key)) {
        var _q = audio_create_play_queue(buffer_s16, 16000, audio_mono);
        if (_q == -1) return;
        voice_peers[$ _key] = {player: _m.id, room_id: _room, queue: _q, handle: -1, pool: [], ready: [],
            frames: 0, last: current_time, gain: 0};
    }
    var _p = voice_peers[$ _key];
    if (array_length(_p.ready) == 0) {
        if (array_length(_p.pool) >= 10) return;
        var _new = buffer_create(644, buffer_fixed, 1);
        array_push(_p.pool, _new);
        array_push(_p.ready, _new);
    }
    var _data = array_pop(_p.ready);
    buffer_base64_decode_ext(_data, _m.data, 0);
    if (buffer_base64_encode(_data, 0, 640) != _m.data) {
        array_push(_p.ready, _data);
        return;
    }
    _p.last = current_time;
    _p.gain = clamp(_m.gain, 0, 1);
    audio_queue_sound(_p.queue, _data, 0, 640);
    ++_p.frames;
    if (_p.frames >= 3 && (_p.handle == -1 || !audio_is_playing(_p.handle))) {
        _p.handle = audio_play_sound(_p.queue, 50, false, _p.gain * nh_voice_gain(_m.id));
    }
}

function nh_voice_playback(_event) {
    if (_event[? "queue_shutdown"]) return;
    var _keys = variable_struct_get_names(voice_peers);
    for (var _i = 0; _i < array_length(_keys); ++_i) {
        var _p = voice_peers[$ _keys[_i]];
        if (_p.queue != _event[? "queue_id"]) continue;
        var _buffer = _event[? "buffer_id"];
        if (array_contains(_p.pool, _buffer) && !array_contains(_p.ready, _buffer)) {
            array_push(_p.ready, _buffer);
            --_p.frames;
        }
        return;
    }
}

function nh_voice_step() {
    if (!voice_enabled) return;
    if (voice_waiting) {
        voice_permission = external_call(voice_preflight);
        voice_waiting = voice_permission == 0;
        if (!voice_waiting) nh_toast(voice_permission == 3 ? "Voice ready. Hold V to speak." : "Listening only. Mic permission denied.");
    }
    var _ready = !voice_waiting && connected && !joining && !is_undefined(hero)
        && panel == "" && window_has_focus() && !keyboard_check(vk_control);
    if (voice_channel >= 0) {
        if (!_ready || !keyboard_check(ord("V")) || voice_room != hero.d * 16 + hero.inside) nh_voice_quiet();
        else if (current_time - voice_frame_at > 1500) {
            nh_voice_quiet();
            nh_toast("No mic data. Check the input device.");
        }
    } else if (_ready && keyboard_check_pressed(ord("V"))) nh_voice_press();
    var _keys = variable_struct_get_names(voice_peers);
    for (var _i = 0; _i < array_length(_keys); ++_i) {
        var _p = voice_peers[$ _keys[_i]];
        if (current_time - _p.last > 440 || !nh_voice_allowed(_p.player)
            || _p.room_id != hero.d * 16 + hero.inside) {
            nh_voice_release(_keys[_i]);
        } else if (_p.handle != -1 && audio_is_playing(_p.handle)) {
            audio_sound_gain(_p.handle, _p.gain * nh_voice_gain(_p.player), 25);
        }
    }
}

// Status lamps also have an offline gallery view. These two renderers
// never start, stop, request, or inspect the microphone.
function nh_voice_mic_badge(_line) {
    nh_box(7, _line, 72, 17, #3f2f53, #f98765);
    draw_set_color(#ff864b);
    draw_rectangle(15, _line + 3, 17, _line + 9, false);
    draw_set_color(#fff6cb);
    draw_rectangle(13, _line + 7, 13, _line + 10, false);
    draw_rectangle(19, _line + 7, 19, _line + 10, false);
    draw_rectangle(14, _line + 11, 18, _line + 11, false);
    draw_rectangle(16, _line + 12, 16, _line + 13, false);
    nh_text(25, _line + 4, "MIC LIVE", #ffe98d);
}

function nh_voice_peer_badge(_line, _name, _beat) {
    nh_box(7, _line, 111, 16, #17254c, #68c7cd);
    draw_set_color(#86e3b6);
    for (var _bar = 0; _bar < 4; _bar++) {
        var _h = 1 + (_beat + _bar * 3) mod 4;
        draw_rectangle(13 + _bar * 3, _line + 8 - _h, 14 + _bar * 3, _line + 8 + _h, false);
    }
    nh_text(30, _line + 3, _name, #86e3b6, 1, 82);
}

function nh_voice_hud() {
    if (!voice_enabled || is_undefined(hero) || panel != "") return;
    var _line = 40;
    if (voice_channel >= 0) {
        nh_voice_mic_badge(_line);
        _line += 19;
    }
    for (var _i = 0; _i < array_length(snap.online); ++_i) {
        var _p = snap.online[_i];
        var _key = string(_p.id);
        if (!variable_struct_exists(voice_peers, _key)) continue;
        if (current_time - voice_peers[$ _key].last > 250) continue;
        nh_voice_peer_badge(_line, _p.name, floor(current_time / 100));
        _line += 18;
    }
}
