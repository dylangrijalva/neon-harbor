function nh_marquee(_y) {
    for (var _s = -1; _s <= 1; _s += 2) {
        var _u = 240 + 94 * _s;
        draw_set_color(ink);
        draw_rectangle(_u - 2, 0, _u + 2, _y + 23, false);
        for (var _v = _y + 21; _v > -8; _v -= 8) {
            nh_inlay(_u - 2, _v, 5, 7, #866240);
            nh_inlay(_u - 1, _v + 1, 3, 5, ink);
            draw_set_color(yellow);
            draw_rectangle(_u, _v - 2, _u, _v + 2, false);
        }
    }
    draw_sprite_part(spr_station_interface, 0, 0, 240, 352, 118, 64, _y);
    nh_center(240, _y + 80, "TIDELINE   RAILWAY", cream);
    for (var _i = 0; _i < 11; _i++) {
        draw_set_color((_i + floor(clock_s * 4)) mod 6 == 0 ? cream : yellow);
        for (var _s = -1; _s <= 1; _s += 2) {
            var _px = 240 + _s * (31 + 10 * _i);
            draw_rectangle(_px - 1, _y + 26, _px, _y + 27, false);
        }
    }
}
function nh_title() {
    nh_marquee(17);
    var _x = nh_cursor_x(), _y = nh_cursor_y();
    var _hover = test_mode == "" && _x >= 147 && _x <= 332 && _y >= 212 && _y <= 240;
    if (test_mode == "Gallery") _hover = gallery_ui == "hover" || gallery_ui == "pressed";
    var _pressed = (test_mode == "" && mouse_check_button(mb_left)) || nh_held(vk_enter);
    var _v = 211 + (_pressed ? 2 : 0);
    nh_box(147, 214, 186, 29, ink, ink);
    nh_box(147, _v, 186, 29, _hover ? sea : cream, #866240);
    nh_keycap(158, _v + 7, "ENTER", _pressed);
    nh_text(202, _v + 10, "Start your journey", ink);
    nh_stamp(303 + round(sin(clock_s * 3)), _v + 8, HarborStamp.Ticket);
    nh_actor(240, 203, look, 270, "idle", clock_s);
}
// Numbered lamps on the illustrated coast correspond to the vertical list
// in travel order. The coral arrow indicates focus, the cab marks home.
function nh_route() {
    nh_card("RAIL MAP", "Tideline loop    /    Choose a district to travel to", "Travel");
    draw_sprite_part(spr_station_interface, 0, 0, 360, 180, 146, 82, 73);
    static _stops = [[24, 48], [49, 23], [103, 23], [151, 41], [151, 87], [119, 119], [59, 119], [24, 84]];
    for (var _i = 0; _i < 8; _i++) {
        var _x = 82 + _stops[_i][0], _y = 73 + _stops[_i][1];
        var _on = selected == _i, _here = hero.d == _i;
        if (_on || _here) {
            nh_inlay(_x - 6, _y - 6, 13, 13, _on ? sea : yellow, 4);
            if (_on) {
                var _at = _y - 14 + round(sin(3 * clock_s));
                for (var _j = 0; _j < 5; _j++) {
                    draw_set_color(ink);
                    draw_rectangle(_x - 5 + _j, _at + _j, _x + 5 - _j, _at + _j, false);
                    draw_set_color(rose);
                    draw_rectangle(_x - 4 + _j, _at + _j, _x + 4 - _j, _at + _j, false);
                }
            }
        }
        nh_center(_x, _y - 4, string(_i + 1), _on || _here ? ink : cream);
        var _v = 80 + 17 * _i;
        nh_row(268, _v, 130, string(_i + 1) + "   " + districts[_i].name, _i, _here ? "HERE" : "");
    }
    nh_stamp(90, 201, HarborStamp.Cab);
    nh_text(108, 203, "TIDELINE", cream);
}
function nh_input_pass() {
    var _is_name = panel == "name", _is_server = panel == "server";
    var _title = _is_name ? "YOUR NAME" : (_is_server ? "SERVER" : "ROOM CODE");
    var _hint = _is_name ? "Choose the name above your traveler." : (_is_server ? "Enter the host and port. Use 443 for WSS." : "Enter six characters or paste an invitation.");
    nh_card(_title, _hint, _is_name ? "Continue" : (_is_server ? "Save" : "Join room"));
    nh_stamp(228, 81, _is_name ? HarborStamp.People : (_is_server ? HarborStamp.Radio : HarborStamp.Ticket), 2);
    nh_box(100, 116, 280, 38, #17254c, sea);
    var _entry = string_copy(keyboard_string, max(1, string_length(keyboard_string) - 58), 59);
    while (nh_len(_entry) > 248) _entry = string_delete(_entry, 1, 1);
    var _scale = nh_len(_entry) > 121 ? 1 : 2;
    nh_center(240, 135 - 5 * _scale, _entry, cream, _scale);
    if (frac(clock_s * 1.5) < .62) {
        var _caret = 242 + round(nh_len(_entry) * _scale * .5);
        draw_set_color(yellow);
        draw_rectangle(_caret, 127, _caret + 1, 142, false);
    }
    var _note = _is_name ? "Leave blank to keep   " + username : (_is_server ? "Only join a server you trust." : "Get an invitation from a friend in the room.");
    nh_center(240, 167, _note, muted);
    nh_center(240, 190, string(string_length(keyboard_string)) + (_is_name ? " / 16" : " / 100"), sea);
}
function nh_roster_pass() {
    nh_card("TRAVELERS", string_upper(room_code) + "    /    " + string(latency) + " ms    /    C   Copy invite    /    R   Restyle", "Harbor Chat");
    var _count = array_length(snap.online);
    if (_count <= 0) return;
    var _who = snap.online[selected mod _count];
    nh_platform(160, 134, 140);
    nh_actor(160, 134, _who.look, 270, "idle", clock_s);
    nh_center(160, 144, _who.name, sea);
    nh_center(160, 156, districts[_who.d].name, muted);
    if (_who.id != my_id) {
        var _mode = nh_social_mode(_who);
        nh_center(160, 170, _mode == "mute" ? "M  Unmute" : "M  Mute chat + voice", _mode == "mute" ? yellow : cream);
        nh_center(160, 182, _mode == "block" ? "B  Unblock" : "B  Block", _mode == "block" ? rose : cream);
        nh_center(160, 194, "<   Voice   " + string(round(100 * nh_voice_gain(_who.id))) + "%   >", sea);
    } else {
        nh_stamp(154, 174, HarborStamp.Ticket);
        nh_center(160, 190, "Your traveler", muted);
    }
    nh_center(160, 206, "P   Harbor Chat", yellow);
    var _base = max(0, selected - 8);
    for (var _i = _base; _i < min(_base + 9, _count); _i++) {
        var _peer = snap.online[_i], _mode = nh_social_mode(_peer);
        var _flag = _peer.id == my_id ? "YOU" : (_mode == "clear" ? "" : string_upper(_mode));
        nh_row(239, 76 + (_i - _base) * 16, 157, _peer.name, _i, _flag);
    }
}
function nh_log_page() {
    nh_card("FIELD NOTES", "Relays    " + string(snap.restored) + " / 8     *     Secrets    " + string(array_length(snap.secrets)) + "     *     Cosmetics    " + string(array_length(snap.unlocked)), "Close");
    var _headings = ["CURRENT DELIVERY", "SWITCH ON THE HARBOR", "AFTER HOURS"];
    var _icons = [HarborStamp.Letter, HarborStamp.Bolt, HarborStamp.Moon];
    var _notes = [
        snap.quest == "Ask a resident for a delivery." ? "Meet a resident with " + nh_key(keys[5]) + ". Ask about work, then find the recipient. Deliver as a pair for a bonus." : snap.quest,
        "Follow a glint south into a terrace. Pulse the relay with " + nh_key(keys[6]) + ". A friend can answer now, or repeat after three seconds.",
        "At 19:10 choose Dance with " + nh_key(keys[11]) + ". Invite a friend with " + nh_key(keys[10]) + ". Share ramen or chase a high score at Star Arcade."
    ];
    for (var _i = 0; _i < 3; _i++) {
        var _v = 76 + 47 * _i;
        nh_box(82, _v, 316, 44, _i == 0 ? #235755 : #17254c, _i == 0 ? #68c7cd : #335e6e);
        nh_stamp(92, _v + 10, _icons[_i], 2);
        nh_text(127, _v + 4, _headings[_i], _i == 0 ? cream : yellow);
        nh_wrap(127, _v + 16, _notes[_i], 263, #bae9df);
    }
}
function nh_speech() {
    var _count = array_length(talk.choices);
    var _height = 75 + 15 * max(1, _count), _top = 262 - _height;
    nh_box(42, _top + 2, 396, _height, ink, ink);
    nh_box(42, _top, 396, _height, ink, #c4a672);
    nh_inlay(47, _top + 5, 386, 58, cream, 4);
    nh_inlay(47, _top + 5, 386, 23, #d2d2b8, 3);
    nh_stamp(58, _top + 10, HarborStamp.Chat);
    nh_text(78, _top + 7, talk.name, #3f2f53, 2, 280);
    nh_keycap(374, _top + 9, "ENTER", nh_held(vk_enter));
    nh_wrap(57, _top + 29, talk.text, 366, ink);
    for (var _i = 0; _i < _count; _i++) nh_row(54, _top + 68 + _i * 15, 372, talk.choices[_i], _i);
    if (!_count) nh_center(240, _top + 68, "Continue", sea);
    nh_rivet(48, 254);
    nh_rivet(430, 254);
}
function nh_preferences() {
    var _adjust = selected < 6;
    nh_card("SETTINGS", "Left / right   Change      *      F11   Full screen", _adjust ? "" : (selected == 7 || selected == 8 ? "Toggle" : "Choose"));
    var _list = ["Music", "Ambience", "Effects", "Interface", "Graphics", "Zoom", "Configure controls", "Reduce flashes", "Nearby voice    /    Hold V", "Return to lobby", "Quit game"];
    for (var _i = 0; _i < 11; _i++) {
        var _s = "";
        if (_i < 4) _s = string(round(mix_levels[_i] * 100)) + " %";
        if (_i == 4) {
            var _qualities = ["Low", "Medium", "High"];
            _s = "<   " + _qualities[quality] + "   >";
        }
        if (_i == 5) _s = "<   " + string(zoom) + "x   >";
        if (_i == 7) _s = reduce_flash ? "On" : "Off";
        if (_i == 8) _s = voice_enabled ? (voice_permission == 3 ? "On" : "Listen") : "Off";
        var _v = 74 + _i * 13;
        nh_row(86, _v, 308, _list[_i], _i, _s);
        if (_i < 4) nh_meter(236, _v + 3, 20, mix_levels[_i], selected == _i);
        if (_i == 7 || _i == 8) {
            var _on = _i == 7 ? reduce_flash : voice_enabled;
            nh_inlay(313, _v + 2, 20, 9, _on ? #235755 : #4f5a70, 3);
            nh_inlay(315 + 10 * _on, _v + 3, 6, 7, _on ? sea : muted, 2);
        }
    }
}
