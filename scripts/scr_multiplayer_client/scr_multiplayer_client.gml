function nh_save() {
    if (test_mode != "") return;
    ini_open(profile_file);
    if (!nh_discord_active()) {
        ini_write_string("profile", "name", username);
        ini_write_string("session", server, token);
        ini_write_string("profile", "look", json_stringify(look));
    }
    ini_write_string("settings", "keys", json_stringify(keys));
    ini_write_string("settings", "audio", json_stringify(mix_levels));
    ini_write_real("settings", "quality", quality);
    ini_write_real("settings", "favorite", favorite);
    ini_write_real("settings", "reduce_flash", reduce_flash);
    ini_write_real("settings", "zoom", zoom);
    ini_close();
}
function nh_toast(_s) {
    notice = _s;
    ttl = clock_s + 3.8;
    if (test_mode != "") show_debug_message("NOTICE " + _s);
}
function nh_send(_msg) {
    if (!connected || sock < 0) return;
    buffer_seek(tx, buffer_seek_start, 0);
    buffer_write(tx, buffer_text, json_stringify(_msg));
    bytes_tx += buffer_tell(tx);
    network_send_raw(sock, tx, buffer_tell(tx), network_send_text);
}
function nh_close() {
    harbor_score("shuffle");
    if (sock >= 0) network_destroy(sock);
    sock = -1;
    connected = false;
}
function nh_join(_room) {
    room_code = _room;
    joining = true;
    seq = 0;
    pending = [];
    last_rx = clock_s;
    outage = clock_s + 5;
    nh_connect();
}
function nh_connect() {
    nh_close();
    var _parts = string_split(server, ":");
    var _port = array_length(_parts) > 1 ? real(_parts[1]) : 8787;
    sock = network_create_socket(_port == 443 ? network_socket_wss : network_socket_ws);
    if (sock < 0 || network_connect_raw_async(sock, _parts[0], _port) < 0) {
        nh_close();
        if (panel == "discord") nh_discord_exit();
        nh_toast("Could not reach " + server);
    }
    if (test_mode != "") show_debug_message("CONNECT " + string(sock) + " " + server);
}
// Receipts are private and requested only while the wallet is open. The HUD
// displays the net change from confirmed snapshots, including shared rewards.
function nh_wallet_sync(_s) {
    if (is_undefined(snap)) return;
    var _delta = _s.coins - snap.coins;
    if (_delta != 0) {
        _s.coin_change = _delta;
        _s.coin_until = clock_s + 1.8;
        if (_delta > 0) harbor_score("coin", 0, 0, 0, 0);
        if (panel == "wallet") nh_send({t: "wallet"});
    } else if (variable_struct_exists(snap, "coin_until") && clock_s < snap.coin_until) {
        _s.coin_change = snap.coin_change;
        _s.coin_until = snap.coin_until;
    }
    if (panel == "wallet" && variable_struct_exists(snap, "receipts")) _s.receipts = snap.receipts;
}
function nh_snapshot(_s) {
    var _me = undefined;
    for (var _k = 0;_k < array_length(_s.players);_k++) if (_s.players[_k].id == my_id) _me = _s.players[_k];
    if (is_undefined(_me)) return;
    if (_me.inside == 13 && variable_struct_exists(_s, "spar")) nh_spar_sync(_s.spar);
    var _changed = is_undefined(hero) || hero.d != _me.d || hero.inside != _me.inside;
    if (_changed) {
        nh_load_area(_me.d, _me.inside);
        if (!is_undefined(hero)) {
            var _rail = hero.d != _me.d;
            harbor_score(_rail?"train":"door", 0, 0, 0, 0);

        }
        if (panel == "phone")keyboard_string = "";
        if (_me.inside == 13) ttl = 0;
        pending = [];
        roster = [];
        fade = 1;
        panel = "";
        selected = 0;
        nh_camera_enter(_me, is_undefined(hero) || hero.d != _me.d);
        if (test_mode != "") show_debug_message("PLACE " + string(_me.d) + " " + string(_me.inside) + " " + string(_me.x) + " " + string(_me.y));
    }
    nh_wallet_sync(_s);
    if (!is_undefined(snap) && array_length(_s.online) > array_length(snap.online)) harbor_score("join", 0, 0, 0, 0);
    if (!array_equals(look, _me.look)) {
        look = _me.look;
        nh_save();
    }
    hero = _me;
    look = _me.look;
    px = _me.x;
    py = _me.y;
    while (array_length(pending) > 0 && pending[0].seq <= _s.ack) array_delete(pending, 0, 1);
    for (var _k = 0;_k < array_length(pending);_k++) nh_predict_movement(pending[_k]);
    // Only the nearest audible dancer owns the beat, even in a packed room.
    // Nearby snapshots share a server clock, including arrivals mid-phrase.
    var _dancer = undefined, _distance = 220;
    var _all = array_concat(_s.players, _s.npcs);
    for (var _k = 0;_k < array_length(_all);_k++) {
        var _p = _all[_k];
        _p.sx = _p.x;
        _p.sy = _p.y;
        _p.turn_end = 0;
        if (_p.emote == "shuffle") {
            _p.shuffle_at = clock_s - 4 + (_p.shuffleEnd - _s.tick) / 30;
            var _dist = point_distance(px, py, _p.x, _p.y);
            if (_dist < _distance || _p.id == my_id) {
                var _hear = true;
                for (var _j = 0; _j < array_length(_s.online); ++_j) {
                    var _peer = _s.online[_j];
                    if (_peer.id == _p.id) {
                        _hear = nh_social_mode(_peer) == "clear";
                        break;
                    }
                }
                if (_hear) {
                    _dancer = _p;
                    _distance = (_p.id == my_id)?0:_dist;
                }
            }
        }
        for (var _j = 0;_j < array_length(roster);_j++) {
            var _old = roster[_j];
            if (_p.id == _old.id) {
                _p.sx = _old.sx;
                _p.sy = _old.sy;
                _p.turn_end = abs(angle_difference(_p.dir, _old.dir)) > 60?clock_s + 0.09:_old.turn_end;
                if (_p.emote != "" && _p.emote != "shuffle" && _p.emote != _old.emote) harbor_score((_p.emote == "eat" || _p.emote == "drink")?_p.emote:"emote", _p.x - px, _p.y - py, 0, 0);
                break;
            }
        }
    }
    if (is_undefined(_dancer)) harbor_score("shuffle");
    else harbor_score("shuffle", _dancer.id, _dancer.shuffleEnd, clock_s - _dancer.shuffle_at, clamp((220 - _distance) / 184, 0, 1));
    roster = _all;
    snap = _s;
}
function nh_message(_m) {
    if (panel == "discord") {
        nh_discord_message(_m);
        return;
    }
    switch (_m.t) {
        case "replaced": nh_leave(); nh_toast("Opened on another device");break;
        case "welcome":
            if (nh_discord_active() && (!nh_discord_valid_key(_m.token) || _m.token != token)) {
                nh_leave();
                nh_discord_restore_guest();
                nh_toast("Invalid session. Sign in again.");
                break;
            }
            if (!variable_struct_exists(_m, "v") || _m.v != 1) {
                nh_leave();
                nh_toast("This server needs an update to protocol v1");
                break;
            }
            if (my_id != _m.id || room_code != _m.room)nh_phone_reset();
            nh_send({t: "listen", enabled: voice_enabled});
            my_id = _m.id; token = _m.token; room_code = _m.room; joining = false; nh_save();
            if (test_mode != "") show_debug_message("WELCOME " + string(my_id) + " " + room_code);
            break;
        case "state": nh_snapshot(_m); break;
        case "wallet":
            if (panel == "wallet" && !is_undefined(snap)) snap.receipts = _m.entries;
            break;
        case "notice": nh_toast(_m.text); break;
        case "error":
            if (variable_struct_exists(_m, "reason") && _m.reason == "discord_expired") nh_discord_restore_guest();
            nh_toast(_m.text);
            if (joining) {
                nh_leave();
            }
            break;
        case "voice": nh_voice_receive(_m); break;
        case "contacts": nh_phone_contacts(_m); break;
        case "dm": nh_phone_receive(_m); break;
        case "chat": nh_chat_receive(_m); break;
        case "dialogue": talk = _m; panel = "dialogue"; selected = 0; harbor_score("talk", 0, 0, 0, 0); break;
        case "pong": latency = round(current_time - _m.at); break;
    }
}
function nh_receive(_ev) {
    var _type = _ev[? "type"];
    if (_ev[? "id"] != sock) return;
    if (_type == network_type_non_blocking_connect || _type == network_type_connect) {
        if (test_mode != "") show_debug_message("HANDSHAKE " + string(_type));
        if (_type == network_type_non_blocking_connect && !_ev[? "succeeded"]) {
            nh_close();
            if (panel == "discord") nh_discord_exit();
            nh_toast("Cannot reach " + server + ". Check address and port.");
            return;
        }
        if (!connected) {
            connected = true;
            if (panel == "discord") {
                nh_discord_handshake();
            } else {
                nh_send({t: "hello", v: 1, name: username, room: room_code, token: token, look: look,
                    provider: nh_discord_active() ? "discord" : "guest"});
            }
        }
    } else if (_type == network_type_disconnect) {
        if (panel == "discord") {
            nh_discord_exit("Discord sign-in ended. Try again.");
            return;
        }
        nh_close();
        outage = clock_s + 1;
        joining = true;
        nh_toast("Lost connection to " + server + ". Retrying...");
    } else if (_type == network_type_data) {
        var _buf = _ev[? "buffer"];
        buffer_seek(_buf, buffer_seek_start, 0);
        var _raw = buffer_read(_buf, buffer_text);
        bytes_rx += string_byte_length(_raw);
        last_rx = clock_s;
        try {
            var _m = json_parse(_raw, undefined, true);
            nh_message(_m);
        } catch (_err) {
            if (panel == "discord") nh_discord_exit("Invalid sign-in response.");
            else show_debug_message("Invalid server response.");
        }
    }
}
function nh_tick(_dx, _dy, _run) {
    if (joining || !is_undefined(hero)) {
        if (clock_s - last_rx > 5 || (sock < 0 && clock_s > outage)) nh_join(room_code);
    }
    if (!connected || joining || is_undefined(hero)) return;
    if (clock_s > ping_at) {
        nh_send({t: "ping", at: current_time});
        ping_at = clock_s + 2;
    }
    sim_time += elapsed;
    while (sim_time >= 1 / 30) {
        sim_time -= 1 / 30;
        var _cmd = {t: "input", seq: ++seq, dx: _dx, dy: _dy, sprint: _run};
        nh_send(_cmd);
        if (array_length(pending) < 90) array_push(pending, _cmd);
        nh_predict_movement(_cmd);
    }
}

// Native links are pasted at the station. The host is shown before connection.
// Never send a saved profile credential to a different host.
function nh_endpoint(_value) {
    var _parts = string_split(string_lower(string_trim(_value)), ":");
    if (array_length(_parts) > 2 || !string_length(_parts[0]) || string_length(_parts[0]) > 90) return "";
    for (var _i = 1;_i <= string_length(_parts[0]);_i++)
    if (!string_pos(string_char_at(_parts[0], _i), "abcdefghijklmnopqrstuvwxyz0123456789.-")) return "";
    var _port = "8787";
    if (array_length(_parts) == 2) _port = _parts[1];
    if (_port == "" || string_digits(_port) != _port || string_length(_port) > 5)return "";
    if (real(_port) < 1 || real(_port) > 65535)return "";
    return _parts[0] + ":" + string(real(_port));
}
function nh_switch_server(_address) {
    var _addr = nh_endpoint(_address);
    if (_addr == "") {
        nh_toast("Use a host and port, e.g. localhost:8787");
        return false;
    }
    if (_addr != server) {
        nh_discord_restore_guest();
        server = _addr;
        advertised = "";
        token = "";
        room_code = "public";
        if (test_mode == "") {
            ini_open(profile_file);
            token = ini_read_string("session", server, "");
            ini_close();
        }
    }
    return true;
}
function nh_open_invite(_text) {
    var _parts = string_split(_text, "/");
    var _code = _parts[array_length(_parts) - 1];
    if (string_lower(_code) == "public") _code = "public";else _code = string_upper(_code);
    if (string_length(_code) != 6) {
        nh_toast("Enter the six-character code");
        return;
    }
    if (array_length(_parts) == 4 && _parts[0] == "neonharbor:") {
        if (nh_endpoint(_parts[2]) == "") {
            nh_toast("Invitation address is invalid");
            return;
        }
        if (_parts[2] != server) {
            invite_host = _parts[2];
            invite_room = _code;
            nh_menu("invite");
            return;
        }
    }
    nh_join(_code);
}
