// Harbor Chat is keyed by profile ID, never by display name or roster index.
// Only the server saves relationships. Conversation lines stay in memory.
function nh_phone_reset() {
    phone_book = [];
    phone_threads = {};
    phone_tab = 0;
    phone_view = "list";
    phone_peer = -1;
    phone_confirm = "";
    phone_ready = false;
    if (panel == "phone")keyboard_string = "";
}

function nh_phone_find(_people, _id) {
    for (var _i = 0;_i < array_length(_people);_i++)
    if (_people[_i].id == _id)return _people[_i];
    return undefined;
}

function nh_phone_thread(_id) {
    var _key = string(_id);
    if (!variable_struct_exists(phone_threads, _key))
        phone_threads[$ _key] = {lines: [], count: 0, offset: 0};
    return phone_threads[$ _key];
}

function nh_phone_receive(_m) {
    var _mine = _m.id == my_id;
    if (!_mine && _m.recipient != my_id)return;
    var _peer = _mine?_m.recipient:_m.id;
    var _friend = nh_phone_find(phone_book, _peer);
    if (is_undefined(_friend) || _friend.status != "friend" || _friend.social != "clear")return;
    var _thread = nh_phone_thread(_peer);
    var _lines = _thread.lines;
    var _before = array_length(_lines);
    var _time = (_m.at div 60) mod 1440;
    var _stamp = nh_two(_time div 60) + ":" + nh_two(_time mod 60);
    var _line = "";
    for (var _i = 1;_i <= string_length(_m.text);_i++) {
        var _letter = string_char_at(_m.text, _i);
        if (nh_len(_line + _letter) > 146) {
            array_push(_lines, {mine: _mine, stamp: _stamp, body: _line});
            _stamp = "";
            _line = "";
        }
        _line += _letter;
    }
    array_push(_lines, {mine: _mine, stamp: _stamp, body: _line});
    if (_thread.offset > 0)_thread.offset += array_length(_lines) - _before;
    if (array_length(_lines) > 160)array_delete(_lines, 0, array_length(_lines) - 160);
    _thread.lines = _lines;
    _thread.offset = min(_thread.offset, max(0, array_length(_lines) - 8));
    if (!_mine) {
        if (panel != "phone" || phone_view != "thread" || phone_peer != _peer || _thread.offset > 0)_thread.count++;
        harbor_score("chat", 0, 0, 0, 0);
    }
}

function nh_phone_contacts(_m) {
    var _new = _m.entries;
    // A removed or muted conversation must disappear even if its panel is open.
    for (var _i = 0;_i < array_length(phone_book);_i++) {
        var _old = phone_book[_i];
        var _link = nh_phone_find(_new, _old.id);
        if (is_undefined(_link) || _link.social != "clear" || _link.status != "friend") {
            var _key = string(_old.id);
            if (variable_struct_exists(phone_threads, _key))variable_struct_remove(phone_threads, _key);
            if (_old.id == phone_peer && panel == "phone" && phone_view == "thread") {
                phone_view = "list";
                keyboard_string = "";
            }
        }
    }
    if (phone_ready)for (var _i = 0;_i < array_length(_new);_i++) {
        var _link = _new[_i];
        if (_link.status == "incoming" && _link.social == "clear" && is_undefined(nh_phone_find(phone_book, _link.id))) {
            nh_toast("Contact request from " + _link.name + "   /   P");
            harbor_score("chat", 0, 0, 0, 0);
        }
    }
    phone_book = _new;
    phone_ready = true;
}

function nh_phone_count() {
    var _n = 0;
    for (var _i = 0;_i < array_length(phone_book);_i++) {
        var _row = phone_book[_i];
        if (_row.social != "clear")continue;
        if (_row.status == "incoming")_n++;
        else if (_row.status == "friend")_n += nh_phone_thread(_row.id).count;
    }
    return _n;
}

function nh_phone_rows() {
    var _rows = [], _rest = [];
    var _source = phone_tab == 0?phone_book:snap.online;
    for (var _i = 0;_i < array_length(_source);_i++) {
        var _p = _source[_i];
        if (_p.id == my_id)continue;
        var _link = nh_phone_find(phone_book, _p.id);
        var _online = nh_phone_find(snap.online, _p.id);
        var _actor = nh_phone_find(snap.players, _p.id);
        var _near = !is_undefined(_actor) && point_distance(hero.x, hero.y, _actor.x, _actor.y) <= 240;
        var _present = !is_undefined(_online);
        var _person = _present?_online:_p;
        var _item = {id: _p.id, name: _person.name, look: _person.look,
            where_text: _near?"Nearby":(_present?districts[_online.d].name:"Away"),
            online: _present, nearby: _near,
            status: is_undefined(_link)?"new":_link.status,
            social: is_undefined(_link)?nh_social_mode(_p):_link.social};
        if (phone_tab == 1 && !_near)array_push(_rest, _item);else array_push(_rows, _item);
    }
    return array_concat(_rows, _rest);
}

function nh_phone_index(_rows) {
    for (var _i = 0;_i < array_length(_rows);_i++)if (_rows[_i].id == phone_peer)return _i;
    return -1;
}

function nh_phone_open(_id = -1) {
    nh_menu("phone");
    phone_view = "list";
    phone_tab = array_length(phone_book) > 0?0:1;
    if (_id > 0 && is_undefined(nh_phone_find(phone_book, _id)))phone_tab = 1;
    phone_peer = _id;
    var _rows = nh_phone_rows();
    if (nh_phone_index(_rows) < 0 && array_length(_rows) > 0) {
        phone_peer = _rows[0].id;
        for (var _i = 0;_i < array_length(_rows);_i++) {
            if (_rows[_i].status == "friend" && nh_phone_thread(_rows[_i].id).count > 0) {
                phone_peer = _rows[_i].id;
                break;
            }
        }
    }
    nh_send({t: "emote", emote: "phone"});
}

function nh_phone_chat(_id) {
    var _link = nh_phone_find(phone_book, _id);
    if (is_undefined(_link) || _link.status != "friend" || _link.social != "clear")return;
    if (panel != "phone")nh_phone_open(_id);
    // Keep the selected conversation visible even when its traveler leaves the room.
    phone_tab = 0;
    phone_peer = _id;
    phone_view = "thread";
    var _thread = nh_phone_thread(_id);
    _thread.offset = 0;
    _thread.count = 0;
    keyboard_string = "";
}

function nh_phone_controls(_ok, _back, _move, _adjust) {
    var _rows = nh_phone_rows();
    var _index = nh_phone_index(_rows);
    if (_back) {
        if (phone_view != "list") {
            phone_view = "list";
            keyboard_string = "";
        } else {
            nh_send({t: "emote", emote: "cancel"});
            nh_menu("");
        }
        return;
    }
    // Resolve the same ID again on every step. A departure must never redirect a draft.
    if (phone_view == "thread") {
        if (_index < 0) {
            phone_view = "list";
            keyboard_string = "";
            return;
        }
        var _thread = nh_phone_thread(phone_peer);
        var _delta = -_move + 8 * (nh_pressed(vk_pageup) - nh_pressed(vk_pagedown)) + 2 * (mouse_wheel_up() - mouse_wheel_down());
        _thread.offset = clamp(_thread.offset + _delta, 0, max(0, array_length(_thread.lines) - 8));
        if (!_thread.offset)_thread.count = 0;
        if (nh_pressed(vk_f2) || (keyboard_check(vk_control) && nh_pressed(ord("V"))))keyboard_string = clipboard_get_text();
        keyboard_string = string_copy(keyboard_string, 1, 100);
        if (_ok && string_trim(keyboard_string) != "") {
            if (!_rows[_index].online) {
                nh_toast("They must join this room to chat.");
                return;
            }
            nh_send({t: "dm", id: phone_peer, text: string_trim(keyboard_string)});
            keyboard_string = "";
            _thread.offset = 0;
            _thread.count = 0;
        }
        return;
    }
    keyboard_string = "";
    if (phone_view == "remove") {
        if (_index < 0 || _rows[_index].status == "new")phone_view = "list";
        else if (_ok) {
            nh_send({t: "contact", op: "remove", id: phone_peer});
            phone_view = "list";
        }
        return;
    }
    if (_adjust || nh_pressed(vk_tab)) {
        phone_tab = 1 - phone_tab;
        _rows = nh_phone_rows();
        _index = -1;
        harbor_score("ui", 0, 0, 0, 0);
    }
    if (nh_pressed(ord("P"))) {
        nh_send({t: "emote", emote: "cancel"});
        nh_menu("");
        return;
    }
    var _count = array_length(_rows);
    if (!_count) {
        phone_peer = -1;
        return;
    }
    if (_index < 0) {
        phone_peer = _rows[0].id;
        return;
    }
    if (_move) {
        phone_peer = _rows[nh_adjust(_index, _move, _count)].id;
        harbor_score("ui", 0, 0, 0, 0);
        return;
    }
    var _peer = _rows[_index];
    if (nh_pressed(ord("D")) && _peer.status != "new") {
        phone_confirm = _peer.status == "friend"?"Remove contact?":(_peer.status == "incoming"?"Decline request?":"Cancel request?");
        phone_view = "remove";
    }else if (nh_pressed(ord("B")) || nh_pressed(ord("M"))) {
        var _mode = nh_pressed(ord("B"))?"block":"mute";
        if (_peer.social == "block" && _mode == "mute") {
            nh_toast("Unblock first with B.");
            return;
        }
        nh_send({t: "social", id: phone_peer, mode: _peer.social == _mode?"clear":_mode});
    }else if (_ok) {
        if (_peer.social != "clear") {
            nh_toast(_peer.social == "mute"?"Press M to unmute.":"Press B to unblock.");
            return;
        }
        switch (_peer.status) {
            case "new":nh_send({t: "contact", op: "request", id: phone_peer});break;
            case "incoming":nh_send({t: "contact", op: "accept", id: phone_peer});break;
            case "friend":nh_phone_chat(phone_peer);break;
            case "outgoing":nh_toast("Waiting for their reply.");break;
        }
    }
}

// The pocket receiver's counter combines invitations and private messages.
function nh_phone_badge() {
    var _count = nh_phone_count();
    var _label = "Harbor Chat" + (_count > 0 ? "   +" + string(min(99, _count)) : "");
    var _width = nh_len(_label) + 46, _x = 473 - _width;
    nh_box(_x, 220, _width, 18, ink, _count > 0 ? yellow : #335e6e);
    nh_stamp(_x + 5, 222, _count > 0 ? HarborStamp.Letter : HarborStamp.Phone);
    nh_keycap(_x + 19, 222, "P", nh_held(ord("P")));
    nh_text(_x + 38, 224, _label, _count > 0 ? yellow : sea);
}

function nh_phone_status(_row) {
    if (_row.social == "block")return "Blocked";
    if (_row.social == "mute")return "Muted";
    if (_row.status == "incoming")return "Wants to connect";
    if (_row.status == "outgoing")return "Request sent";
    return _row.where_text;
}

function nh_phone_list(_rows, _index) {
    nh_box(55, 43, 149, 178, ink, #335e6e);
    for (var _tab = 0; _tab < 2; _tab++) {
        var _left = 58 + 71 * _tab, _active = phone_tab == _tab;
        nh_box(_left, 46, 70, 16, _active ? sea : #17254c, _active ? #bae9df : #335e6e);
        nh_center(_left + 35, 49, _tab == 0 ? "Contacts" : "Travelers", _active ? ink : muted);
    }
    var _count = array_length(_rows);
    if (!_count) {
        nh_stamp(117, 95, HarborStamp.People, 2);
        nh_center(129, 131, phone_tab == 0 ? "No contacts yet" : "Just you here", muted);
        nh_center(129, 145, phone_tab == 0 ? "Tab for travelers" : "Invite a friend", sea);
        return;
    }
    var _start = clamp(_index - 2, 0, max(0, _count - 6));
    for (var _i = _start; _i < min(_start + 6, _count); _i++) {
        var _row = _rows[_i], _y = 65 + 25 * (_i - _start), _on = _i == _index;
        nh_box(59, _y, 139, 24, _on ? #235755 : #17254c, _on ? sea : #17254c);
        var _tone = _row.social != "clear" ? rose : (_row.online ? sea : muted);
        if (_on) nh_stamp(62, _y + 5, HarborStamp.Arrow);
        else nh_inlay(65, _y + 8, 6, 6, _tone, 2);
        nh_text(78, _y + 2, _row.name, _on ? cream : muted, 1, 94);
        nh_text(78, _y + 12, nh_phone_status(_row), _row.status == "incoming" ? yellow : _tone, 1, 114);
        var _new = _row.status == "friend" ? nh_phone_thread(_row.id).count : 0;
        if (_new > 0) {
            nh_box(173, _y + 3, 21, 14, yellow, yellow);
            nh_center(183, _y + 5, string(min(99, _new)), ink);
        }
    }
    if (_count > 6) {
        var _bar = round(150 * 6 / _count), _top = 64 + round((150 - _bar) * _start / (_count - 6));
        draw_set_color(sea);
        draw_rectangle(200, _top, 201, _top + _bar, false);
    }
}

function nh_phone_card(_row) {
    var _status = _row.status;
    var _action = "ENTER    Add contact";
    var _help = "Send a request to chat privately.";
    if (_status == "outgoing") {
        _action = "Request sent";
        _help = "Waiting for them to accept.";
    }
    if (_status == "incoming") {
        _action = "ENTER    Accept request";
        _help = "Connect to exchange messages.";
    }
    if (_status == "friend") {
        _action = "ENTER    Open chat";
        _help = _row.online?"Only you two see these messages.":"Chat live in the same room.";
    }
    if (_row.social != "clear") {
        _action = _row.social == "mute"?"M    Unmute":"B    Unblock";
        _help = "Private messages are paused.";
    }
    if (phone_view == "remove") {
        _action = "ENTER    Confirm      ESC    Back";
        _help = phone_confirm;
    }
    nh_platform(317, 107, 200);
    nh_actor(317, 107, _row.look, 270, _row.online ? "wave" : "idle", clock_s);
    nh_center(317, 118, _row.name, cream);
    nh_center(317, 131, "#" + string(_row.id) + "    /    " + _row.where_text, _row.online ? sea : muted);
    nh_center(317, 152, _help, phone_view == "remove" ? rose : muted);
    var _waiting = _status == "outgoing" && _row.social == "clear" && phone_view != "remove";
    var _button = phone_view == "remove" ? rose : (_waiting ? #2d4463 : sea);
    var _down = !_waiting && nh_held(vk_enter);
    nh_box(225, 174 + _down, 183, 23, _down ? yellow : _button, _waiting ? #5f8697 : cream);
    if (_waiting) nh_stamp(233, 179, HarborStamp.Lock);
    nh_center(317, 180 + _down, _action, _waiting ? muted : ink);
    nh_center(317, 204, _row.social == "clear" ? (_status == "friend" ? "Saved contact" : "Contact request") : nh_phone_status(_row), muted);
}

function nh_phone_conversation(_row) {
    var _thread = nh_phone_thread(_row.id);
    nh_inlay(214, 46, 205, 16, #235755, 2);
    nh_text(220, 49, _row.name, cream, 1, 118);
    nh_text(349, 49, _row.online ? "Live   /   UTC" : "Away", _row.online ? sea : muted);
    var _end = array_length(_thread.lines) - _thread.offset;
    var _start = max(0, _end - 8);
    if (!_end) {
        nh_stamp(305, 81, HarborStamp.Letter, 2);
        nh_center(317, 117, "Say hello to your contact.", sea);
        nh_center(317, 131, "History clears when you leave.", muted);
    }
    for (var _i = _start; _i < _end; _i++) {
        var _line = _thread.lines[_i];
        var _w = nh_len(_line.body) + 12 + (_line.stamp != "" ? 34 : 0);
        var _x = _line.mine ? 417 - _w : 216;
        var _y = 185 - 15 * (_end - _i);
        var _fill = _line.mine ? #235755 : #3f2f53;
        nh_inlay(_x, _y, _w, 14, _fill, 3);
        var _tip = _line.mine ? _x + _w - 3 : _x;
        draw_rectangle(_tip, _y + 9, _tip + 2, _y + 13, false);
        nh_text(_x + 5, _y + 2, _line.body, cream);
        if (_line.stamp != "") nh_text(_x + _w - 34, _y + 2, _line.stamp, _line.mine ? sea : muted);
    }
    nh_field(216, 192, 201, keyboard_string, _row.online ? "Write a message..." : "Waiting for this traveler", _row.online);
}

function nh_phone_draw() {
    var _rows = nh_phone_rows(), _index = nh_phone_index(_rows);
    nh_shade();
    nh_box(42, 8, 396, 254, #5e4b4d, #c4a672);
    nh_box(45, 10, 390, 249, #2d4463, #c28952);
    nh_box(49, 13, 382, 242, ink, #5f8697);
    nh_inlay(55, 18, 369, 22, #235755, 4);
    nh_stamp(63, 23, HarborStamp.Phone);
    nh_text(84, 19, "HARBOR CHAT", cream, 2);
    for (var _i = 0; _i < 7; _i++) nh_inlay(222 + 6 * _i, 23, 3, 11, ink);
    for (var _i = 0; _i < 3; _i++) {
        draw_set_color(sea);
        draw_rectangle(402 + _i * 5, 30 - _i * 4, 404 + _i * 5, 33, false);
    }
    var _status = string(array_length(snap.online) - 1) + " others in room";
    if (array_length(snap.online) == 2) _status = "1 other in room";
    if (_index >= 0) _status = string(_index + 1) + " / " + string(array_length(_rows)) + "     " + _status;
    nh_text(395 - nh_len(_status), 24, _status, cream);
    nh_phone_list(_rows, _index);
    nh_box(209, 43, 215, 178, ink, #335e6e);
    if (_index < 0) {
        nh_platform(317, 110, 200);
        nh_actor(317, 110, look, 270, "phone", clock_s);
        nh_center(317, 121, "Meet another traveler", sea);
        nh_center(317, 141, "Choose a traveler to add them.", cream);
        nh_center(317, 156, "Both of you must agree to chat.", muted);
        nh_center(317, 183, "Invite a friend from the roster", muted);
        nh_center(317, 196, "Close this, then press " + nh_key(keys[10]) + " and C.", yellow);
    } else if (phone_view == "thread") nh_phone_conversation(_rows[_index]);
    else nh_phone_card(_rows[_index]);
    var _line1 = "TAB   Switch list      UP / DOWN   Select      ENTER   Choose      ESC   Close";
    var _line2 = "M   Mute      B   Block      D   Remove or decline";
    if (phone_view == "thread") {
        _line1 = "ENTER   Send      F2   Paste      UP / DOWN   Scroll      ESC   Back";
        _line2 = "Live chat   /   " + string(string_length(keyboard_string)) + " of 100   /   History clears on exit";
        if (_index < 0 || !_rows[_index].online) {
            _line1 = "UP / DOWN   Scroll      ESC   Back";
            _line2 = "Away   /   You can send messages when they return.";
        }
        var _scroll = nh_phone_thread(phone_peer);
        if (_scroll.offset > 0)_line2 = string(_scroll.offset) + " lines above latest    /    " + string(_scroll.count) + " new";
    }
    if (phone_view == "remove") {
        _line1 = "ENTER   Confirm        ESC   Keep this contact";
        _line2 = "This removes the request or contact for both players.";
    }
    if (_index < 0 && phone_view == "list") {
        _line1 = "TAB   Switch list      ESC   Close";
        _line2 = "Find other players in the Travelers list.";
    }
    nh_inlay(55, 224, 369, 13, #d2d2b8, 2);
    nh_text(61, 226, _line1, ink, 1, 360);
    nh_text(59, 239, clock_s < ttl?notice:_line2, clock_s < ttl?yellow:muted, 1, 363);
}

// Two native test clients exercise the same key bindings and network replies as play.
function nh_phone_probe() {
    if (clock_s > 28) {
        show_debug_message("TIMEOUT Harbor Chat phase " + string(test_phase));
        game_end();
        return;
    }
    test_key = -1;
    if (joining || is_undefined(hero) || !phone_ready) {
        nh_tick(0, 0, false);
        return;
    }
    var _lead = test_mode == "Pen";
    if (test_phase == 0 && array_length(snap.online) < 2) {
        nh_tick(0, 0, false);
        return;
    }
    if (clock_s >= test_clock) {
        test_clock = clock_s + .32;
        var _peer = array_length(phone_book)?phone_book[0]:undefined;
        var _status = is_undefined(_peer)?"new":_peer.status;
        var _lines = is_undefined(_peer)?[]:nh_phone_thread(_peer.id).lines;
        var _n = array_length(_lines);
        switch (test_phase) {
            case 0:
                if (!_lead && _status != "incoming")break;
                if (!_lead && nh_phone_count() != 1)break;
                test_key = ord("P");test_phase++;break;
            case 1:
                if (panel != "phone" || phone_peer <= 0)break;
                show_debug_message("PHONE CHOOSE " + _status);
                test_shot = _lead?"travelers":"request";test_phase++;break;
            case 2:
                test_key = vk_enter;test_phase++;break;
            case 3:
                if (_status != "friend")break;
                if (!_lead && nh_phone_count() != 1)break;
                show_debug_message("PHONE FRIEND unread=" + string(nh_phone_count()));
                test_key = vk_enter;test_phase++;break;
            case 4:
                if (phone_view != "thread" || nh_phone_count() != 0)break;
                if (_n != (_lead?0:1))break;
                keyboard_string = _lead?"Last train at nine?":"Yes! Meet at the pier.";
                test_key = vk_enter;test_phase++;break;
            case 5:
                if (_n != (_lead?2:3))break;
                keyboard_string = _lead?"Bring an umbrella!":"Already packed it.";
                test_key = vk_enter;test_phase++;break;
            case 6:
                if (_n != 4 || clock_s < ttl)break;
                if (_lines[0].body != "Last train at nine?" || _lines[3].body != "Already packed it." ||
                    _lines[0].mine != _lead || _lines[1].mine == _lead || string_length(_lines[3].stamp) != 5 ||
                    array_length(logbook[0]) + array_length(logbook[1]) != 0) {
                    show_debug_message("ERROR Harbor Chat routing");
                    game_end();
                    return;
                }
                test_shot = "messages";
                show_debug_message("PHONE PRIVATE 4");
                test_phase++;break;
            case 7:test_key = vk_escape;test_phase++;break;
            case 8:
                if (phone_tab == 1)test_key = vk_tab;
                test_phase++;break;
            case 9:
                if (phone_tab != 0 || phone_view != "list" || _status != "friend")break;
                test_shot = "contacts";test_phase++;break;
            case 10:test_key = vk_escape;test_phase++;break;
            case 11:
                if (panel == "" && !nh_phone_count()) {
                    show_debug_message("PHONE DONE");
                    game_end();
                    return;
                }
                break;
        }
    }
    nh_controls();
}
