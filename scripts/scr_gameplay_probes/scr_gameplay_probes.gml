// Native runner integration probes only run with --probe=NAME.
// They feed the same input queue and authority as ordinary controls.
function nh_probe() {
    if (clock_s > 32) {
        show_debug_message("TIMEOUT");
        game_end();
        return;
    }
    if (is_undefined(hero) || joining) {
        nh_tick(0, 0, false);
        return;
    }
    if (test_clock < 0) {
        test_clock = clock_s;
        test_start = current_time;
        test_frames = 0;
    }
    var _t = clock_s - test_clock;
    test_frames++;
    if (floor(_t) != test_last) {
        test_last = floor(_t);
        show_debug_message("SAMPLE " + string(test_last) + " " + string(snap.tick) + " " + string(snap.ack) + " " + string(hero.x) + " " + string(hero.y) + " " + string(hero.inside) + " " + snap.weather + " " + string(fps) + " " + string(latency));
    }
    var _lead = test_mode == "Iris";
    for (var _i = 0;_i < array_length(snap.players);_i++) {
        var _p = snap.players[_i];
        if (_p.id == my_id) continue;
        if (_p.x != 720 && !saw_motion) {
            saw_motion = true;
            show_debug_message("MOTION " + _p.name + " " + string(_p.x));
        }
        if (_p.emote != "" && !saw_emote) {
            saw_emote = true;
            show_debug_message("EMOTE " + _p.name + " " + _p.emote);
        }
        if (_p.chat != "" && !saw_chat) {
            saw_chat = true;
            show_debug_message("BUBBLE " + _p.chat);
        }
    }
    if (_t < .6) {
        nh_tick(_lead?1:-1, 0, false);
    } else if (_t > 3.5 && _lead && hero.inside < 0 && test_phase < 4) {
        nh_tick(px < 838?1:0, -1, true);
    } else if (test_phase == 4 && hero.inside >= 0) {
        nh_tick(0, 1, true);
    } else nh_tick(0, 0, false);
    if (_t > 1 && test_phase == 0) {
        nh_send({t: "chat", text: _lead?"Last train home?":"Meet me at the clock!"});
        nh_send({t: "emote", emote: _lead?"wave":"dance"});
        test_phase = 1;
    }
    if (_t > 2.3 && test_phase == 1) {
        test_shot = "street";
        test_phase = 2;
    }
    if (_t > 4.7 && _lead && test_phase == 2 && hero.x > 815 && hero.y <= 176) {
        show_debug_message("COLLISION " + string(hero.y));
        nh_send({t: "interact"});
        test_phase = 3;
    }
    if (_t > 6.1 && _lead && test_phase == 3 && hero.inside == 3) {
        test_shot = "ramen";
        test_phase = 4;
    }
    if (_t > 7 && _lead && test_phase == 4 && hero.inside == 3 && hero.y > 229) {
        nh_send({t: "interact"});
        test_phase = 5;
    }
    if (_lead && _t > 8 && test_phase == 5 && hero.inside < 0) {
        show_debug_message("LOSS " + string(hero.x) + " " + string(hero.y));
        nh_close();
        outage = clock_s + .4;
        joining = true;
        test_phase = 6;
    }
    if (_t > 9 && test_phase == 6) {
        show_debug_message("RECOVER " + string(hero.x) + " " + string(hero.y));
        test_phase = 7;
        nh_menu("map");
        test_shot = "map";
    }
    if (_lead && test_phase == 7 && _t > 9.5) {
        nh_menu("");
        nh_send({t: "travel", d: 3});
        test_phase = 8;
    }
    if (_lead && test_phase == 8 && hero.d == 3 && fade <= 0) {
        test_shot = "port";
        test_phase = 9;
    }
    if (!_lead && _t > 5 && test_phase == 2) {
        nh_menu("emote");
        test_shot = "emotes";
        test_phase = 3;
    }
    if (!_lead && _t > 6 && test_phase == 3) {
        nh_menu("style");
        test_shot = "style";
        test_phase = 4;
    }
    if (!_lead && _t > 7 && test_phase == 4) {
        nh_menu("journal");
        test_shot = "journal";
        test_phase = 5;
    }
    if (!_lead && _t > 8 && test_phase == 5) {
        nh_menu("settings");
        test_shot = "settings";
        test_phase = 7;
    }
    if (!_lead && _t > 9 && test_phase == 7) {
        nh_menu("players");
        test_shot = "players";
        test_phase = 8;
    }
    if (!_lead && _t > 10 && test_phase == 8) {
        nh_menu("");
        test_phase = 9;
    }
    if (_t > 17) {
        show_debug_message("RESULT phase=" + string(test_phase) + " fps=" + string_format(test_frames * 1000 / (current_time - test_start), 1, 2) + " audio=" + string(harbor_score("status", 0, 0, 0, 0)) + " shader=" + string(shader_ok));
        game_end();
    }
}
function nh_capture() {
    if (test_shot != "") {
        for (var _a = 0;_a < array_length(loaded_atlases);_a++) {
            var _tag = loaded_atlases[_a];
            if (texturegroup_get_status(_tag) < texturegroup_status_loaded)show_debug_message("ERROR missing atlas " + _tag);
        }
        var _file = "nh-" + test_mode + "-" + test_shot + ".png";
        surface_save(application_surface, _file);
        show_debug_message("SHOT " + game_save_id + _file);
        test_shot = "";
    }
}

// The guided test drives the normal menu handlers, then rides every line.
function nh_tour() {
    test_key = -1;
    if (test_phase == 0 && !nh_area_ready())return;
    if (clock_s > 82) {
        show_debug_message("TIMEOUT " + panel);
        game_end();
        return;
    }
    if (clock_s >= test_clock) {
        test_clock = clock_s + .44;
        switch (test_phase) {
            case 0: test_shot = "title";break;
            case 1: test_key = vk_enter;break;
            case 2: keyboard_string = "Mango";test_shot = "name";break;
            case 3: test_key = vk_enter;break;
            case 4: test_key = vk_right;break;
            case 5: test_key = vk_enter;test_shot = "lobby";break;
            case 6: test_key = vk_down;break;
            case 7: test_key = vk_enter;break;
            case 8:
                if (is_undefined(hero)) {
                    test_phase--;
                    break;
                }
                show_debug_message("PRIVATE " + room_code + " " + hero.name + " " + string(hero.look[0]));
                test_key = vk_enter;break;
            case 9: keyboard_string = "Lanterns at eight";test_shot = "chat";break;
            case 10: test_key = vk_enter;break;
            case 11: test_key = keys[8];test_shot = "bag";break;
            case 12: test_key = vk_escape;break;
            case 13: test_key = keys[12];break;
            case 14: selected = 6;test_key = vk_enter;test_shot = "controls";break;
            case 15: test_key = vk_escape;break;
            case 16: test_key = vk_escape;break;
            default:
                var _dest = (test_phase - 17) div 3;
                if (_dest >= 8) {
                    show_debug_message("TOUR DONE");
                    game_end();
                    return;
                }
                switch ((test_phase - 17) mod 3) {
                    case 0:test_key = keys[9];break;
                    case 1:selected = _dest;test_key = vk_enter;break;
                    case 2:
                        if (hero.d != _dest || fade > 0 || clock_s < ttl) {
                            test_phase--;
                            break;
                        }
                        test_shot = "line" + string(_dest);
                        break;
                }
        }
        test_phase++;
    }
    nh_controls();
}

function nh_relay_probe() {
    if (clock_s > 24) {
        show_debug_message("TIMEOUT");
        game_end();
        return;
    }
    if (is_undefined(hero) || joining) {
        nh_tick(0, 0, false);
        return;
    }
    var _first = test_mode == "Sol";
    if (test_phase == 0 && hero.inside == -1) {
        nh_tick(px > 484?-1:0, px <= 510?1:0, true);
        return;
    }
    if (test_phase == 0 && hero.inside == 6) {
        test_phase = 1;
        test_clock = clock_s;
        show_debug_message("ENTERED TERRACE");
    }
    if (test_phase == 1 && clock_s - test_clock < .52) {
        nh_tick(_first?-1:1, 1, true);
        return;
    }
    if (test_phase == 1 && array_length(snap.players) == 2 && (_first || snap.charge > 0)) {
        test_phase = 2;
        nh_send({t: "action"});
    }
    if (test_phase == 2 && snap.lights[6] && snap.coins >= 27) {
        test_phase = 3;
        test_clock = clock_s;
        test_shot = "relay";
        show_debug_message("DUET " + string(snap.coins) + " " + string(snap.restored));
    }
    if (test_phase == 3 && clock_s - test_clock > 1.8) {
        if (hero.inside < 0) {
            show_debug_message("BACK IN STREET");
            game_end();
            return;
        }
        nh_tick(abs(px - 240) > 4?sign(240 - px):0, -1, true);
        return;
    }
    nh_tick(0, 0, false);
}

function nh_skywatch() {
    nh_tick(0, 0, false);
    if (clock_s > 43) {
        show_debug_message("TIMEOUT");
        game_end();
        return;
    }
    if (is_undefined(snap))return;
    static _seen = {};
    if (test_clock < 0)test_clock = clock_s;
    var _time = clock_s - test_clock;
    // A full nine-state cycle at 40x lasts 20.25 s. Keep an extra
    // interval for clients that connect near the end of the first sky.
    quality = _time < 24 ? 2 : (_time < 28 ? 1 : 0);
    var _phase = (snap.minutes div 60);
    var _key = snap.weather + string(quality);
    if (!variable_struct_exists(_seen, _key))_seen[$ _key] = clock_s;
    if (clock_s - _seen[$ _key] > .9) {
        _seen[$ _key] = 1000000;
        show_debug_message("SKY " + snap.weather + " " + string(_phase) + " " + string(quality) + " " + string(fps));
        test_shot = _key;
    }
    if (_time > 32) {
        show_debug_message("SKY DONE");
        game_end();
    }
}

// Travel by rail and walk up to each type of door. Only the authority
// changes the building, district, inventory, and position in this run.
function nh_doors() {
    static _route = [[6, 3], [6, 4], [6, 5], [2, 1], [2, 0], [2, 2], [2, 3], [3, 4], [3, 5], [1, 2], [5, 2], [5, 0]];
    static _stage = 0;
    static _at = 0;
    if (clock_s > 130) {
        show_debug_message("TIMEOUT");
        game_end();
        return;
    }
    if (is_undefined(hero) || joining) {
        nh_tick(0, 0, false);
        return;
    }
    if (test_phase >= array_length(_route)) {
        show_debug_message("DOORS DONE");
        game_end();
        return;
    }
    var _stop = _route[test_phase], _d = _stop[0], _door = _stop[1];
    var _goal = 120 + _door * 240;
    var _kind = districts[_d].doors[_door];
    var _dx = 0, _dy = 0;
    if (hero.d != _d) {
        if (snap.train == 0 && clock_s >= _at) {
            nh_send({t: "travel", d: _d});
            _at = clock_s + 1;
        }
    } else if (_stage == 0) {
        if (abs(px - _goal) > 5)_dx = sign(_goal - px);
        if (py > 184)_dy = -1;
        if (abs(hero.x - _goal) < 10 && hero.y <= 196 && clock_s >= _at) {
            nh_send({t: "interact"});
            _at = clock_s + .5;
        }
        if (hero.inside == _door) {
            _stage = 1;
            _at = clock_s + .7;
            _dx = 0;
            _dy = 0;
        }
    } else if (_stage == 1 && clock_s >= _at) {
        test_shot = _kind;
        show_debug_message("VISIT " + _kind + " " + string(hero.d) + " " + string(hero.inside));
        nh_send({t: "interact"});
        _stage = 2;
        _at = clock_s + 1;
    } else if (_stage == 2) {
        if (panel == "dialogue") {
            show_debug_message("COUNTER " + _kind);
            if (_kind == "ramen")test_shot = "dialogue";
            if (_kind == "arcade" || _kind == "ramen")nh_send({t: "choice", id: talk.id, choice: 0});
            _at = clock_s + .55;
            _stage = 3;
        } else if (clock_s > _at) {
            _dy = -1;
            nh_send({t: "interact"});
            _at = clock_s + .24;
        }
    } else if (_stage == 3 && clock_s >= _at) {
        panel = "";
        _stage = 4;
        if (_kind == "arcade" && snap.arcade.active)test_shot = "pulse";
    } else if (_stage == 4) {
        _dy = 1;
        if (hero.y > 225 && clock_s >= _at) {
            nh_send({t: "interact"});
            _at = clock_s + .4;
        }
        if (hero.inside < 0) {
            _dy = 0;
            test_phase++;
            _stage = 0;
            _at = clock_s + .25;
        }
    }
    nh_tick(_dx, _dy, true);
}

// Real clients on opposite sides of the dinner rush. All waypoints are normal
// 30 Hz movement commands, including floors, boarding and socket recovery.
function nh_social_probe() {
    static _done = {};
    static _last_action = -1;
    static _first_id = 0;
    static _before = 0;
    if (clock_s > 75) {
        show_debug_message("TIMEOUT");
        game_end();
        return;
    }
    if (is_undefined(hero) || joining) {
        nh_tick(0, 0, false);
        return;
    }
    if (_first_id == 0) {
        _first_id = my_id;
        show_debug_message("ARRIVAL " + string(snap.tick) + " " + string(array_length(snap.online)));
    }
    var _a = test_mode == "Maple", _t = snap.tick / 30 - 6, _dx = 0, _dy = 0;
    if (_t > 8 && _t < 8.22)_dx = _a?-1:1;
    if (_t > 8.9 && !variable_struct_exists(_done, "chat")) {
        _done.chat = true;
        nh_send({t: "chat", text: _a?"¿Café? Привет!":"Καλό ταξίδι!", channel: "nearby"});
    }
    if (_a && _t > 9.3 && !variable_struct_exists(_done, "offer")) {
        _done.offer = true;
        nh_send({t: "emote", emote: "highfive"});
    }
    if (!_a && _t > 9.5 && !variable_struct_exists(_done, "accept")) {
        for (var _i = 0;_i < array_length(snap.players);_i++) if (snap.players[_i].emote == "offer") {
            nh_send({t: "emote", emote: "highfive"});
            _done.accept = true;
        }
    }
    if (hero.emote == "five" && !variable_struct_exists(_done, "five")) {
        _done.five = true;
        test_shot = "five";
        show_debug_message("PARTNER " + string(snap.tick));
    }
    if (_t > 11.8 && _t < 15.8 && hero.inside < 0) {
        var _x = _a?840:600;
        _dx = abs(_x - px) > 4?sign(_x - px):0;
        _dy = py > 185?-1:0;
        if (abs(hero.x - _x) < 12 && hero.y <= 196 && clock_s > _last_action) {
            nh_send({t: "interact"});
            _last_action = clock_s + .5;
        }
    }
    if (_t > 15.0 && !variable_struct_exists(_done, "split")) {
        _done.split = true;
        test_shot = "split";
        show_debug_message("SPLIT " + string(hero.inside) + " " + string(array_length(snap.players)) + " " + string(array_length(snap.online)));
        nh_send({t: "chat", text: "Floor only", channel: "nearby"});
        nh_send({t: "chat", text: _a?"Meet above the ramen shop":"Leaving the station", channel: "session"});
    }
    if (_t > 16 && _t < 18.5 && !_a && hero.inside == 2) {
        if (py < 226)_dy = 1;
        if (hero.y >= 213 && clock_s > _last_action) {
            nh_send({t: "interact"});
            _last_action = clock_s + .55;
        }
    }
    if (_t > 17.5 && _t < 22 && !_a && hero.inside == -1) {
        if (abs(840 - px) > 4)_dx = sign(840 - px);
        if (py > 185)_dy = -1;
        if (abs(hero.x - 840) < 14 && hero.y <= 196 && clock_s > _last_action) {
            nh_send({t: "interact"});
            _last_action = clock_s + .55;
        }
    }
    if (_t > (_a?16.5:21.6) && _t < 26 && hero.inside == 3) {
        if (abs(px - 392) > 4)_dx = sign(392 - px);
        if (abs(py - 158) > 4)_dy = sign(158 - py);
        if (point_distance(hero.x, hero.y, 392, 158) < 19 && clock_s > _last_action) {
            nh_send({t: "interact"});
            _last_action = clock_s + .55;
        }
    }
    if (hero.inside == 10 && _t < 25) {
        var _x = _a?165:294;
        _dx = abs(px - _x) > 5?sign(_x - px):0;
    }
    if (_t > 25 && !variable_struct_exists(_done, "together")) {
        _done.together = true;
        test_shot = "upstairs";
        show_debug_message("UPSTAIRS " + string(hero.inside) + " " + string(array_length(snap.players)));
        nh_send({t: "chat", text: _a?"Found the ticket!":"I see it too", channel: "nearby"});
        nh_send({t: "emote", emote: _a?"cheer":"point"});
    }
    if (_t > 26 && !variable_struct_exists(_done, "view")) {
        _done.view = true;
        chat_channel = 0;
        nh_menu("chat");
        test_shot = "chat";
    }
    if (_t > 27 && _t < 28)panel = "";
    if (_t > 28 && !variable_struct_exists(_done, "loss")) {
        _done.loss = true;
        _before = hero.x;
        nh_close();
        outage = clock_s + .25;
        joining = true;
        return;
    }
    if (_t > 30 && !variable_struct_exists(_done, "restored")) {
        _done.restored = true;
        if (my_id == _first_id && hero.inside == 10 && hero.x == _before && array_length(snap.players) == 2)show_debug_message("REUNITED " + string(my_id));
    }
    if (_t > 31 && !variable_struct_exists(_done, "market")) {
        _done.market = true;
        nh_send({t: "travel", d: 0});
    }
    if (_t > 35 && hero.d == 0 && !variable_struct_exists(_done, "visit")) {
        _done.visit = true;
        test_shot = "market";
        show_debug_message("MARKET " + string(array_length(snap.players)));
    }
    if (_t > 36 && !variable_struct_exists(_done, "water")) {
        _done.water = true;
        nh_send({t: "travel", d: 3});
    }
    if (_t > 40.5 && hero.d == 3 && !variable_struct_exists(_done, "finished")) {
        _done.finished = true;
        test_shot = "harbor";
        show_debug_message("HARBOR " + string(array_length(snap.players)));
    }
    nh_tick(_dx, _dy, true);
    if (_t > 42)game_end();
}
function nh_measure(_scene, _running) {
    static _start = -1;
    static _rx = 0;
    static _tx = 0;
    static _count = 0;
    if (_running) {
        if (_start < 0) {
            _start = current_time;
            _rx = bytes_rx;
            _tx = bytes_tx;
            _count = 0;
            show_debug_message("BEGIN " + _scene);
        }
        _count++;
    }else if (_start >= 0) {
        var _sec = (current_time - _start) / 1000;
        show_debug_message("PROFILE " + _scene + " " + string_format(_sec, 1, 2) + "s fps=" + string_format(_count / _sec, 1, 2) + " rxKiBps=" + string_format((bytes_rx - _rx) / (_sec * 1024), 1, 2) + " txKiBps=" + string_format((bytes_tx - _tx) / (_sec * 1024), 1, 2) + " window=" + string(window_get_width()) + "x" + string(window_get_height()) + " players=" + string(array_length(snap.players)) + " npcs=" + string(array_length(snap.npcs)) + " weather=" + snap.weather + " minutes=" + string(floor(snap.minutes)));
        _start = -1;
    }
}
function nh_benchmark() {
    if (clock_s > 55) {
        show_debug_message("TIMEOUT");
        game_end();
        return;
    }
    if (is_undefined(hero) || joining) {
        nh_tick(0, 0, false);
        return;
    }
    if (test_clock < 0)test_clock = clock_s;
    var _t = clock_s - test_clock, _dx = 0, _dy = 0;
    if (_t > 2 && _t < 12) {
        _dx = (floor((_t - 2) * 1.2) mod 2 == 0)?1:-1;
        if (test_phase == 0) {
            test_phase = 1;
            test_shot = "crowd";
        }
        nh_measure("street", true);
    }
    if (_t >= 12 && _t < 18) {
        nh_measure("street", false);
        if (hero.inside < 0) {
            if (abs(px - 840) > 4)_dx = sign(840 - px);
            if (py > 185)_dy = -1;
            if (abs(hero.x - 840) < 10 && hero.y < 200 && _t > test_last) {
                nh_send({t: "interact"});
                test_last = _t + .5;
            }
        }
    }
    if (_t >= 18 && _t < 28 && hero.inside == 3) {
        if (test_phase == 1) {
            test_phase = 2;
            test_shot = "dinner";
        }
        nh_measure("interior", true);
        _dx = (floor((_t - 18) * 1.4) mod 2 == 0)?1:-1;
    }
    if (_t >= 28 && test_phase == 2) {
        nh_measure("interior", false);
        test_phase = 3;
        window_set_size(1240, 768);
    }
    if (_t >= 30 && test_phase == 3) {
        test_phase = 4;
        nh_scale_report("resized");
        test_shot = "resized";
    }
    if (_t >= 31 && test_phase == 4) {
        test_phase = 5;
        window_set_fullscreen(true);
    }
    if (_t >= 34 && test_phase == 5) {
        test_phase = 6;
        nh_scale_report("fullscreen");
        test_shot = "fullscreen";
    }
    if (_t >= 35.5 && test_phase == 6) {
        test_phase = 7;
        window_set_fullscreen(false);
    }
    if (_t >= 38.5) {
        nh_scale_report("restored");
        game_end();
        return;
    }
    nh_tick(_dx, _dy, true);
}
function nh_scale_report(_label) {
    display_shot = _label;
    show_debug_message("SCALE " + _label + " " + string(window_get_width()) + "x" + string(window_get_height()) + " fullscreen=" + string(window_get_fullscreen()) + " surface=" + string(surface_get_width(application_surface)) + "x" + string(surface_get_height(application_surface)) + " smooth=" + string(gpu_get_texfilter()) + " scale=" + string(display_scale) + " origin=" + string(display_left) + "," + string(display_top));
}
