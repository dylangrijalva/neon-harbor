// Each channel has an independent reading position. A busy room cannot move
// the line being read. Only already-delivered messages are kept in RAM.
function nh_chat_receive(_m) {
    var _c = _m.channel == "nearby"?0:1;
    var _lines = logbook[_c];
    var _time = (_m.at div 60) mod 1440;
    var _prefix = nh_two(_time div 60) + ":" + nh_two(_time mod 60) + "    " + _m.name + "   ";
    var _text = _m.text, _line = "", _before = array_length(_lines);
    for (var _i = 1;_i <= string_length(_text);_i++) {
        var _ch = string_char_at(_text, _i);
        if (nh_len(_prefix + _line + _ch) > 359) {
            array_push(_lines, {peer: _m.id, label: _prefix, body: _line});
            _prefix = "             ";
            _line = "";
        }
        _line += _ch;
    }
    array_push(_lines, {peer: _m.id, label: _prefix, body: _line});
    if (scrollback[_c] > 0)scrollback[_c] += array_length(_lines) - _before;
    if (array_length(_lines) > 180)array_delete(_lines, 0, array_length(_lines) - 180);
    logbook[_c] = _lines;
    if (_m.id != my_id) {
        if (panel != "chat" || chat_channel != _c || scrollback[_c] > 0)unread[_c]++;
        harbor_score("chat", 0, 0, 0, 0);
    }
    if (test_mode != "") show_debug_message("CHAT " + _m.name + " " + _text + " [" + _m.channel + "]");
}
function nh_chat_controls() {
    if (nh_pressed(vk_tab))chat_channel = 1 - chat_channel;
    var _n = chat_channel;
    var _shift = nh_pressed(vk_up) - nh_pressed(vk_down) + 7 * (nh_pressed(vk_pageup) - nh_pressed(vk_pagedown));
    _shift += 2 * (mouse_wheel_up() - mouse_wheel_down());
    scrollback[_n] = clamp(scrollback[_n] + _shift, 0, max(0, array_length(logbook[_n]) - 9));
    if (scrollback[_n] == 0)unread[_n] = 0;
}
function nh_chat_draw() {
    var _c = chat_channel;
    nh_box(7, 66, 400, 197, #5e4b4d, #c4a672);
    nh_box(10, 69, 394, 191, ink, #5f8697);
    nh_inlay(14, 73, 386, 21, #235755, 3);
    nh_stamp(20, 77, HarborStamp.Radio);
    var _names = ["Nearby", "Session"];
    for (var _i = 0; _i < 2; _i++) {
        var _x = 36 + _i * 76, _on = _i == _c;
        var _label = _names[_i] + (unread[_i] ? "  +" + string(unread[_i]) : "");
        nh_box(_x, 75, 73, 17, _on ? sea : #17254c, _on ? #bae9df : #335e6e);
        nh_center(_x + 36, 79, _label, _on ? ink : cream);
    }
    nh_text(195, 79, "TAB   Channel    /    Arrows   History    /    UTC", cream);
    var _lines = logbook[_c], _end = array_length(_lines) - scrollback[_c];
    if (!_end) {
        nh_stamp(194, 122, HarborStamp.Letter, 2);
        nh_center(207, 158, _c == 0 ? "Only travelers nearby on this floor will hear you." : "Everyone in this session can read your message.", muted);
    }
    for (var _i = max(0, _end - 9); _i < _end; _i++) {
        var _msg = _lines[_i], _y = 215 - 13 * (_end - _i), _mine = _msg.peer == my_id;
        nh_inlay(18, _y - 2, 376, 12, _mine ? #235755 : #17254c, 2);
        nh_text(25, _y, _msg.label, _mine ? sea : yellow);
        nh_text(25 + nh_len(_msg.label), _y, _msg.body, cream, 1, 362 - nh_len(_msg.label));
    }
    nh_text(20, 218, scrollback[_c] ? "Earlier messages   /   Down to return" : "Enter   Send     /     F2   Paste     /     Esc   Close", muted);
    nh_text(354, 218, string(string_length(keyboard_string)) + "/100", muted);
    nh_field(16, 232, 382, keyboard_string, _c == 0 ? "Write to nearby travelers..." : "Write to the whole session...");
}
function nh_social_mode(_p) {
    return variable_struct_exists(_p, "social")?_p.social:"clear";
}
function nh_per_player(_adjust) {
    var _peer = snap.online[selected mod array_length(snap.online)];
    if (_peer.id == my_id)return;
    if (_adjust)nh_voice_peer(_peer.id, _adjust);
    var _mode = nh_pressed(ord("B"))?"block":(nh_pressed(ord("M"))?"mute":"");
    if (_mode != "") {
        if (_mode == nh_social_mode(_peer))_mode = "clear";
        nh_send({t: "social", id: _peer.id, mode: _mode});
        if (_mode != "clear")for (var _c = 0;_c < 2;_c++) {
            var _lines = logbook[_c];
            for (var _i = array_length(_lines) - 1;_i >= 0;_i--)if (_lines[_i].peer == _peer.id)array_delete(_lines, _i, 1);
            logbook[_c] = _lines;
            scrollback[_c] = 0;
        }
    }
}
function nh_gesture(_index) {
    nh_send({t: "emote", emote: emotes[_index]});
    nh_menu("");
}
function nh_wheel_input(_ok) {
    if (nh_pressed(vk_tab)) {
        gesture_page = 1 - gesture_page;
        selected = 0;
    }
    var _mx = nh_cursor_x() - 240, _my = nh_cursor_y() - 129;
    if (_mx != wheel_x || _my != wheel_y || mouse_check_button_pressed(mb_left)) {
        wheel_x = _mx;
        wheel_y = _my;
        if (abs(_mx) <= 59 && abs(_my) <= 29)selected = 8;
        else selected = round((450 - point_direction(0, 0, _mx / 133, _my / 91)) / 45) mod 8;
    }
    var _stick_x = nh_axis(gp_axislh), _stick_y = nh_axis(gp_axislv);
    if (point_distance(0, 0, _stick_x, _stick_y) > .6)selected = round((450 - point_direction(0, 0, _stick_x, _stick_y)) / 45) mod 8;
    for (var _k = 0;_k < 9;_k++)if (nh_pressed(ord("1") + _k)) {
        selected = _k;
        _ok = true;
    }
    var _idx = selected == 8?16:selected + 8 * gesture_page;
    if (nh_pressed(ord("F"))) {
        favorite = _idx;
        nh_save();
        nh_toast("Favorite saved. Press G to use it.");
    }
    if (_ok || mouse_check_button_pressed(mb_left))nh_gesture(_idx);
    else if (nh_pressed(keys[11]) || mouse_check_button_pressed(mb_right))nh_menu("");
}
function nh_wheel() {
    nh_shade();
    // A copper ring between eight pushbuttons, with the same hit regions
    // as the analog stick and the mouse wheel selector.
    for (var _i = 0; _i < 8; _i++) {
        var _a = 90 - _i * 45, _b = _a - 45;
        var _x = 240 + round(lengthdir_x(133, _a)), _y = 129 + round(lengthdir_y(91, _a));
        var _u = 240 + round(lengthdir_x(133, _b)), _v = 129 + round(lengthdir_y(91, _b));
        for (var _j = 1; _j < 14; _j++) {
            var _f = _j / 14;
            nh_inlay(round(lerp(_x, _u, _f)) - 2, round(lerp(_y, _v, _f)) - 2, 5, 5, ink);
            nh_inlay(round(lerp(_x, _u, _f)) - 1, round(lerp(_y, _v, _f)) - 1, 3, 3, _j == 7 ? cream : #c28952);
        }
    }
    var _press = nh_held(vk_enter) || (test_mode == "" && mouse_check_button(mb_left));
    for (var _i = 0; _i < 8; _i++) {
        var _r = 90 - _i * 45, _idx = _i + gesture_page * 8;
        var _x = 240 + round(lengthdir_x(133, _r)), _y = 129 + round(lengthdir_y(91, _r));
        var _act = emotes[_idx], _on = _i == selected;
        var _tone = _on ? (_press ? yellow : sea) : ink;
        nh_box(_x - 34, _y - 29, 68, 58, _tone, _on ? cream : #c4a672);
        nh_inlay(_x - 31, _y - 26, 62, 41, _on ? #308089 : #17254c, 4);
        nh_inlay(_x - 30, _y - 25, 12, 12, _on ? cream : slate, 2);
        nh_center(_x - 24, _y - 24, string(_i + 1), _on ? ink : muted);
        if (favorite == _idx) nh_stamp(_x + 17, _y - 25, HarborStamp.Star);
        if (_on) nh_stamp(_x - 30, _y - 7, HarborStamp.Arrow);
        nh_actor(_x, _y + 13, look, 270, _act == "cancel" ? "idle" : _act, clock_s);
        nh_center(_x, _y + 16, _act == "highfive" ? "High five" : _act, _on ? ink : cream);
    }
    // Slot 9 stays in the center on both pages, leaving saved favorites intact.
    var _picked = selected == 8;
    nh_box(181, 100, 118, 58, _picked ? (_press ? yellow : sea) : ink, _picked ? cream : yellow);
    nh_inlay(184, 103, 37, 51, #235755, 4);
    nh_text(187, 105, "9", cream);
    if (favorite == 16) nh_stamp(185, 136, HarborStamp.Star);
    nh_actor(204, 149, look, 270, "shuffle", clock_s mod 4);
    nh_center(258, 110, "Citrus Shuffle", _picked ? ink : yellow);
    nh_center(258, 124, "F   Favorite", _picked ? ink : cream);
    nh_center(258, 137, "G   Use", _picked ? ink : muted);
    nh_box(193, 78, 94, 17, ink, #335e6e);
    nh_center(240, 82, gesture_page == 0 ? "GREETINGS" : "ACTIONS", sea);
    nh_box(193, 163, 94, 17, ink, #335e6e);
    nh_center(240, 167, "TAB   Next page", cream);
    nh_box(94, 251, 292, 16, ink, #c4a672);
    if (clock_s < ttl) nh_text(102, 254, notice, yellow, 1, 276);
    else nh_center(240, 254, "1-9  Quick pick     /     H  High five     /     Esc  Close", cream);
}
