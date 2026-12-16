function nh_plates(_cx, _cy, _z, _l, _top) {
    // Work on a separate list. The roster itself stays in feet-depth order.
    // Place the local player and speakers first, then peers and residents.
    var _plates = [], _taken = [], _portraits = [];
    if (hero.inside == 13) {
        // Idle names yield to the deck's seventeen faces and their ribbons.
        var _deck = nh_room_instances(obj_bellwake_challenger);
        for (var _i = 0; _i < array_length(_deck); _i++) {
            var _npc = _deck[_i];
            array_push(_portraits, [_npc.x - 15, _npc.y - 36, _npc.x + 15, _npc.y]);
            array_push(_portraits, [_npc.x - 28, _npc.y, _npc.x + 28, _npc.y + 15]);
        }
    }
    for (var _i = 0;_i < array_length(roster);_i++) {
        var _p = roster[_i], _local = _p.id < 0;
        if (_local && point_distance(_p.x, _p.y, px, py) > 53) continue;
        var _x = (round(_p.sx) - _cx) * _z - _l, _y = (round(_p.sy) - _cy) * _z - _top;
        if (hero.inside >= 0 && hero.inside != 6 && hero.inside != 13) {
            if (_local && _p.job != "musician") {
                var _position = nh_indoor_npc_position(_p);
                if (is_undefined(_position)) continue;
                _x = _position[0];
                _y = _position[1];
            } else {
                _x = nh_floor_x(round(_p.sx));
                _y = nh_floor_y(round(_p.sy));
            }
        }
        // Reserve the highest point of the whole animation so the label
        // doesn't bob with the hair, hat, jumping pose or canopy. Only the
        // sprite scales with the world. The label extends 7 screen px down.
        var _short = array_length(_p.look) > 8 && _p.look[8] == 0 && (_p.look[1] == 1 || _p.look[1] == 4);
        var _crown = _short ? 37 : 40;
        if (_local) {
            var _rain = hero.inside < 0 && hero.d != 4 && rain_level > .4 && _p.job != "musician";
            var _tall = nh_cast_has_motion(_p) && _p.motion[0] == 18;
            _crown = (_rain || _tall || _p.emote == "umbrella") ? 51 : 45;
        } else if (_p.emote == "umbrella" || _p.emote == "shuffle" || _p.emote == "cheer") {
            _crown = 45;
        } else if (_p.emote == "dance" || _p.emote == "five") {
            _crown = 42;
        }
        // Close-up labels stay at screen scale. Reserve the occupied space
        // behind each idle nametag for neighbors' faces and upper bodies.
        if (_z == 2) array_push(_portraits, [_x - 19, _y - _crown * _z, _x + 19, _y - 10]);
        _y -= _crown * _z + 10;
        if (_x < 0 || _x >= 480 || _y < 4) continue;
        var _rank = _p.id == my_id ? 0 : (_p.chat != "" ? 1 : (_local ? 3 : 2));
        array_push(_plates, {person: _p, rank: _rank, left: _x, anchor: _y});
    }
    array_sort(_plates, function(_a, _b) {
        if (_a.rank != _b.rank) return _a.rank - _b.rank;
        return _a.person.id - _b.person.id;
    });
    for (var _i = 0; _i < array_length(_plates); _i++) {
        var _slot = _plates[_i], _p = _slot.person;
        var _w = nh_len(_p.name) + 10;
        var _x = clamp(_slot.left, 5 + _w / 2, 475 - _w / 2), _y = _slot.anchor;
        var _speech = _p.chat != "";
        var _bw = _speech ? min(168, nh_len(_p.chat) + 12) : _w;
        var _bx = round(clamp(_x - _bw / 2, 4, 476 - _bw));
        var _h = _speech ? clamp(8 + 11 * ceil(nh_len(_p.chat) / max(1, _bw - 10)), 18, 57) : 0;
        var _rise = _speech ? _h + 9 : 4;
        var _a = min(_bx, round(_x - _w / 2)), _b = max(_bx + _bw, round(_x - _w / 2) + _w);
        // Move the entire name and bubble as one unit, with a two-pixel gap.
        // Long stacks of idle names cover the scene and lose their association
        // with the bodies below. Let those names reappear as the crowd opens.
        var _limit = _speech ? _rise + 3 : max(4, _y - 28);
        for (var _j = 0; _j < array_length(_taken); _j++) {
            var _used = _taken[_j];
            if (_a >= _used[2] + 2 || _b + 2 <= _used[0]) continue;
            if (_y - _rise >= _used[3] + 2 || _y + 10 <= _used[1]) continue;
            _y = _used[1] - 10;
            if (_y < _limit) break;
            _j = -1;
        }
        if (_y < _limit && _slot.rank > 0) continue;
        _y = max(_rise, _y);
        if (hero.inside == 13 && !_speech && _y < 41) continue;
        if ((_z == 2 && _slot.rank >= 2) || (hero.inside == 13 && !_speech)) {
            var _covered = false;
            for (var _j = 0; _j < array_length(_portraits); _j++) {
                var _body = _portraits[_j];
                if (_b < _body[0] || _a > _body[2]) continue;
                if (_y + 8 <= _body[1] || _y - _rise >= _body[3]) continue;
                _covered = true;
                break;
            }
            if (_covered) continue;
        }
        array_push(_taken, [_a, _y - _rise, _b, _y + 8]);
        if (_speech) {
            nh_box(_bx, _y - _h - 9, _bw, _h, cream, ink);
            nh_wrap(_bx + 6, _y - _h - 5, _p.chat, _bw - 8, ink);
            draw_set_color(cream);
            draw_triangle(_x - 3, _y - 10, _x + 3, _y - 10, _x, _y - 6, false);
        }
        draw_set_alpha(.87);
        nh_box(_x - _w / 2, _y - 4, _w, 12, ink, ink);
        draw_set_alpha(1);
        nh_center(_x, _y - 3, _p.name, _p.id == my_id?sea:(_p.id < 0?yellow:cream));
    }
}
