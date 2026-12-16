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
    nh_box(8, 74, 388, 188, ink, #4f5a70);
    var _names = ["Nearby", "Session"];
    for (var _i = 0;_i < 2;_i++) {
        var _x = 15 + _i * 89;
        nh_box(_x, 81, 84, 15, _i == _c?sea:slate, _i == _c?sea:slate);
        nh_text(_x + 5, 84, _names[_i] + (unread[_i]?"  +" + string(unread[_i]):""), _i == _c?ink:cream);
    }
    nh_text(201, 84, "TAB   Channel    /    Arrows   History    /    UTC", muted);
    var _lines = logbook[_c], _end = array_length(_lines) - scrollback[_c];
    if (!_end) nh_text(19, 114, _c == 0?"Only travelers nearby on this floor will hear you.":"Everyone in this session can read your message.", muted);
    for (var _i = max(0, _end - 9);_i < _end;_i++) {
        var _msg = _lines[_i], _y = 219 - 13 * (_end - _i);
        nh_text(19, _y, _msg.label, _msg.peer == my_id?sea:yellow);
        nh_text(19 + nh_len(_msg.label), _y, _msg.body, cream, 1, 362 - nh_len(_msg.label));
    }
    nh_text(18, 220, scrollback[_c]?"Earlier messages   /   Down to return":"Enter   Send     /     F2   Paste     /     Esc   Close", muted);
    nh_text(350, 220, string(string_length(keyboard_string)) + "/100", muted);
    nh_box(14, 233, 376, 22, slate, sea);
    var _shown = keyboard_string;
    while (nh_len(_shown) > 356)_shown = string_delete(_shown, 1, 1);
    nh_text(20, 239, _shown + "_", cream, 1, 363);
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
    draw_set_alpha(.37);
    draw_set_color(ink);
    draw_rectangle(0, 0, 480, 270, false);
    draw_set_alpha(1);
    for (var _i = 0;_i < 8;_i++) {
        var _r = 90 - _i * 45, _idx = _i + gesture_page * 8;
        var _x = 240 + round(lengthdir_x(133, _r)), _y = 129 + round(lengthdir_y(91, _r));
        var _act = emotes[_idx], _on = _i == selected;
        nh_box(_x - 30, _y - 28, 60, 56, _on?sea:ink, _on?cream:muted);
        nh_text(_x - 25, _y - 24, string(_i + 1), _on?ink:muted);
        if (favorite == _idx)nh_text(_x + 19, _y - 24, "*", _on?ink:yellow, 2);
        nh_actor(_x, _y + 13, look, 270, _act == "cancel"?"idle":_act, clock_s);
        nh_center(_x, _y + 15, _act == "highfive"?"High five":_act, _on?ink:cream);
    }
    // Slot 9 stays in the center on both pages, leaving saved favorites intact.
    var _picked = selected == 8;
    nh_box(181, 100, 118, 58, _picked?sea:ink, _picked?cream:yellow);
    nh_text(186, 104, favorite == 16?"9 *":"9", _picked?ink:yellow);
    nh_actor(204, 149, look, 270, "shuffle", clock_s mod 4);
    nh_center(258, 110, "Citrus Shuffle", _picked?ink:yellow);
    nh_center(258, 124, "F   Favorite", _picked?ink:cream);
    nh_center(258, 137, "G   Use", _picked?ink:muted);
    nh_center(240, 83, gesture_page == 0?"GREETINGS":"ACTIONS", cream);
    nh_center(240, 164, "TAB   Next page", cream);
    nh_box(94, 250, 292, 16);
    nh_center(240, 253, "1-9  Quick pick     /     H  High five     /     Esc  Close", cream);
}
