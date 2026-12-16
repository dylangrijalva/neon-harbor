function nh_key(_k) {
    switch (_k) {
        case vk_escape:return "Esc";
        case vk_enter:return "Enter";
        case vk_tab:return "Tab";
        case vk_shift:return "Shift";
        case vk_space:return "Space";
        case vk_control:return "Ctrl";
        default:return (_k >= 48 && _k <= 90)?chr(_k):string(_k);
    }
}
function nh_menu(_panel, _index = 0) {
    panel = _panel;
    selected = _index;
    keyboard_string = "";
    if (panel == "style") wardrobe = array_copy_look(look);
    if (panel == "emote") {
        gesture_page = 0;
        wheel_x = nh_cursor_x() - 240;
        wheel_y = nh_cursor_y() - 129;
    }
    if (panel == "chat") {
        scrollback[chat_channel] = 0;
        unread[chat_channel] = 0;
    }
    harbor_score("ui", 0, 0, 0, 0);
}
function array_copy_look(_a) {
    return array_concat([], _a);
}
function nh_leave() {
    nh_phone_reset();
    nh_close();
    joining = false;
    snap = undefined;
    hero = undefined;
    roster = [];
    my_id = -1;
    nh_voice_stop();
    logbook = [[], []];
    scrollback = [0, 0];
    unread = [0, 0];
    room_code = "public";
    nh_menu("lobby");
    px = 720;
    py = 218;
    cx = 480;
    cy = 16;
}
function nh_adjust(_v, _inc, _n) {
    return (_v + _inc + _n) mod _n;
}
function nh_volume() {
    harbor_score("volume", mix_levels[0], mix_levels[1], mix_levels[2], mix_levels[3]);
}
function nh_button(_button) {
    return pad >= 0 && gamepad_button_check_pressed(pad, _button);
}
function nh_axis(_n) {
    return pad < 0?0:gamepad_axis_value(pad, _n);
}
function nh_option_count(_i) {
    if (_i != 8 && _i != 9)return 6;
    if (is_undefined(snap))return 5;
    return array_contains(snap.unlocked, _i == 8?"Copper cap":"Indigo flower")?6:5;
}
function nh_pressed(_key) {
    return (test_mode == "Tour" || test_mode == "Pen" || test_mode == "Pal" || test_mode == "ShuffleA" || test_mode == "ShuffleB") ? test_key == _key : keyboard_check_pressed(_key);
}
function nh_controls() {
    var _kp = nh_pressed;
    if (panel != "chat" && panel != "phone" && _kp(vk_f3)) overlay = !overlay;
    if (panel != "chat" && panel != "phone" && _kp(vk_f11)) window_set_fullscreen(!window_get_fullscreen());
    if (!gamepad_is_connected(max(0, pad)))pad = -1;
    if (pad == -1)for (var _p = 0;_p < gamepad_get_device_count();_p++)if (gamepad_is_connected(_p)) {
        pad = _p;
        break;
    }
    var _ok = _kp(vk_enter) || nh_button(gp_face1);
    var _back = _kp(vk_escape) || nh_button(gp_face2);
    var _move = (_kp(vk_down) || nh_button(gp_padd)) - (_kp(vk_up) || nh_button(gp_padu));
    var _adjust = (_kp(vk_right) || nh_button(gp_padr)) - (_kp(vk_left) || nh_button(gp_padl));
    var _in_game = !is_undefined(hero);
    var _dx = 0, _dy = 0, _fast = false;
    if (joining) {
        if (_back) nh_leave();
    } else if (panel == "phone") {
        nh_phone_controls(_ok, _back, _move, _adjust);
    } else if (panel == "" && _kp(ord("P"))) {
        nh_phone_open();
    } else if (panel == "") {
        _dx = (keyboard_check(keys[3]) || keyboard_check(vk_right) || nh_axis(gp_axislh) > .36) - (keyboard_check(keys[1]) || keyboard_check(vk_left) || nh_axis(gp_axislh) < -.36);
        _dy = (keyboard_check(keys[2]) || keyboard_check(vk_down) || nh_axis(gp_axislv) > .36) - (keyboard_check(keys[0]) || keyboard_check(vk_up) || nh_axis(gp_axislv) < -.36);
        _fast = keyboard_check(keys[4]) || (pad >= 0 && gamepad_button_check(pad, gp_shoulderr));
        if (_kp(ord("G")))nh_gesture(favorite);
        if (_kp(ord("H")))nh_send({t: "emote", emote: "highfive"});
        if (_kp(ord("X")))nh_send({t: "emote", emote: "cancel"});
        if (_kp(keys[5]) || nh_button(gp_face1))nh_send({t: "interact"});
        if (_kp(keys[6]) || nh_button(gp_face3))nh_send({t: "action"});
        if (_kp(keys[7]))nh_menu("chat");
        if (_kp(keys[8]) || nh_button(gp_face4))nh_menu("bag");
        if (_kp(keys[9]) || nh_button(gp_select))nh_menu("map", hero.d);
        if (_kp(keys[10]))nh_menu("players");
        if (_kp(keys[11]) || nh_button(gp_shoulderl))nh_menu("emote");
        if (_kp(keys[12]) || nh_button(gp_start))nh_menu("settings");
        if (_kp(keys[13]))nh_menu("journal");
    } else if (rebinding) {
        if (_back)rebinding = false;
        else if (_kp(vk_anykey)) {
            var _k = keyboard_lastkey;
            if (!array_contains([vk_f3, vk_f11, ord("G"), ord("H"), ord("V"), ord("X"), ord("P")], _k)) {
                for (var _i = 0;_i < array_length(keys);_i++)if (keys[_i] == _k) keys[_i] = keys[selected];
                keys[selected] = _k;
                rebinding = false;
                nh_save();
            }
        }
    } else if (_back && panel != "title") {
        if (panel == "bindings")nh_menu("settings", 6);
        else if (panel == "lobby")nh_menu("title");
        else nh_menu(_in_game?"":"lobby");
    } else {
        var _count = 1;
        switch (panel) {
            case "lobby":_count = 6;break;
            case "style":_count = 11;break;
            case "settings":_count = 11;break;
            case "bindings":_count = 14;break;
            case "map":_count = 8;break;
            case "emote":_count = 9;_move += _adjust;break;
            case "bag":_count = max(1, array_length(snap.items));break;
            case "players":_count = array_length(snap.online);break;
            case "dialogue":_count = max(1, array_length(talk.choices));break;
        }
        if (_move || _adjust)harbor_score("ui", 0, 0, 0, 0);
        selected = nh_adjust(selected, _move, max(1, _count));
        switch (panel) {
            case "title":
                if (_ok || mouse_check_button_pressed(mb_left))nh_menu(token == ""?"name":"lobby");
                if (_back)game_end();
                break;
            case "invite":
                if (_ok && nh_switch_server(invite_host)) nh_join(invite_room);
                break;
            case "name": case "chat": case "code": case "server":
                if (panel == "chat")nh_chat_controls();
                if ( ((keyboard_check(vk_control) && _kp(ord("V"))) || _kp(vk_f2)))keyboard_string = clipboard_get_text();
                keyboard_string = string_copy(keyboard_string, 1, panel == "name"?16:100);
                if (_ok) {
                    var _text = string_trim(keyboard_string);
                    if (panel == "name") {
                        if (_text != "")username = _text;
                        nh_menu("style");
                    } else if (panel == "code") {
                        nh_open_invite(_text);
                    } else if (panel == "server") {
                        if (nh_switch_server(_text))nh_menu("lobby");
                    } else {
                        if (_text != "")nh_send({t: "chat", text: _text, channel: chat_channel == 0?"nearby":"session"});
                        nh_menu("");
                    }
                }
                break;
            case "style":
                if (_kp(vk_space)) {
                    traveler = (traveler + 1) mod 4;
                    wardrobe = array_copy_look(crew_looks[traveler]);
                }
                if (_adjust) wardrobe[selected] = nh_adjust(wardrobe[selected], _adjust, nh_option_count(selected));
                if (_kp(ord("R"))) for (var _i = 0;_i < 11;_i++) wardrobe[_i] = irandom(nh_option_count(_i) - 1);
                if (_ok) {
                    look = wardrobe;
                    if (_in_game)nh_send({t: "look", look: look});
                    nh_save();
                    nh_menu(_in_game?"":"lobby");
                }
                break;
            case "lobby":
                if (_ok) {
                    if (selected < 2)nh_join(selected == 1?"create":room_code);
                    else {
                        var _menus = ["", "", "code", "style", "name", "server"];
                        nh_menu(_menus[selected]);
                    }
                }
                break;
            case "players":
                if (_kp(ord("P")) || _ok) {
                    var _peer = snap.online[selected mod array_length(snap.online)];
                    nh_phone_open(_peer.id == my_id?-1:_peer.id);
                    break;
                }
                nh_per_player(_adjust);
                if (_kp(ord("C"))) {
                    clipboard_set_text("neonharbor://" + (advertised != ""?advertised:server) + "/" + room_code);
                    nh_toast("Invitation copied   /   " + room_code);
                }
                if (_kp(ord("R")))nh_menu("style");else if (_kp(keys[10]))nh_menu("");
                break;
            case "map":
                if (_ok) {
                    nh_send({t: "travel", d: selected});
                    nh_menu("");
                } else if (_kp(keys[9]))nh_menu("");
                break;
            case "emote":
                nh_wheel_input(_ok);
                break;
            case "journal":if (_ok || _kp(keys[13]))nh_menu("");break;
            case "bag":
                if (_ok && array_length(snap.items) > 0) {
                    nh_send({t: "use", item: snap.items[selected]});
                    nh_menu("");
                } else if (_kp(keys[8]))nh_menu("");
                break;
            case "dialogue":
                if (_ok) {
                    nh_send({t: "choice", id: talk.id, choice: selected});
                    nh_menu("");
                }
                break;
            case "settings":
                if (_adjust) {
                    if (selected < 4) {
                        mix_levels[selected] = clamp(mix_levels[selected] + _adjust * .05, 0, 1);
                        nh_volume();
                    }
                    if (selected == 4) quality = nh_adjust(quality, _adjust, 3);
                    if (selected == 5) zoom = zoom == 1?2:1;
                    nh_save();
                }
                if (_ok) {
                    if (selected == 6)nh_menu("bindings");
                    if (panel == "settings" && selected == 7) {
                        reduce_flash = !reduce_flash;
                        nh_save();
                    }
                    if (panel == "settings" && selected == 8)nh_voice_toggle();
                    if (panel == "settings" && selected == 9)nh_leave();
                    if (panel == "settings" && selected == 10)game_end();
                }
                break;
            case "bindings":if (_ok)rebinding = true;break;
        }
    }
    nh_tick(_dx, _dy, _fast);
}
function nh_rain_strength(_w) {
    switch (_w) {case "storm":return 1;case "heavy":return .86;case "rain":return .47;case "drizzle":return .21;}
    return 0;
}
function nh_update() {
    var _menu = is_undefined(hero);
    var _weather = _menu?"rain":snap.weather;
    var _d = _menu?6:hero.d;
    var _in = _menu?false:(hero.inside >= 0 && hero.inside != 6);
    var _next = _menu?"rain":snap.nextWeather, _blend = _menu?0:snap.blend;
    var _r = lerp(nh_rain_strength(_weather), nh_rain_strength(_next), _blend);
    cloud_level = lerp(cloud_level, lerp(_weather == "overcast", _next == "overcast", _blend), elapsed * 1.2);
    rain_level = lerp(rain_level, _r, elapsed * 1.5);
    wet_level = lerp(wet_level, _r > 0?1:0, elapsed * .33);
    fog_level = lerp(fog_level, lerp(_weather == "fog", _next == "fog", _blend), elapsed * .5);
    if (clock_s >= next_beat) {
        next_beat = clock_s + .22;
        harbor_score("scene", _menu?(panel == "style"?-1:-2):_d, _in, _menu?18:snap.minutes / 60, _weather, _menu?undefined:snap, _menu?-1:hero.inside);
        harbor_score("activity", _menu?0:(hero.emote == "dance" || snap.arcade.active?2:(snap.event != ""?1:0)), 0, 0, 0);
    }
    nh_load_area(_d, _menu?-1:hero.inside);
    if (_menu) {
        cx = 480 + round(9 * sin(clock_s * .34));
        cy = 10;
        return;
    }
    nh_foley(_d, hero.inside, nh_kind(_d, hero.inside), px, py, clock_s, _weather);
    for (var _i = 0;_i < array_length(roster);_i++) {
        var _p = roster[_i];
        _p.sx = lerp(_p.sx, _p.id == my_id?px:_p.x, min(1, elapsed * (_p.id == my_id?32:15)));
        _p.sy = lerp(_p.sy, _p.id == my_id?py:_p.y, min(1, elapsed * (_p.id == my_id?32:15)));
    }
    nh_camera_step(elapsed);
    if (nh_area_ready())fade = max(0, fade - elapsed * 3.2);
    if ((hero.dx != 0 || hero.dy != 0) && clock_s > step_at) {
        step_at = clock_s + (hero.sprint?0.205:.305);
        var _mat = _in?4:(_d == 3?1:((_d == 1 || _d == 7)?2:(rain_level > .2?3:0)));
        harbor_score("step", 0, 0, _mat, hero.sprint);
    }
}
