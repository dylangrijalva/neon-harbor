// Details painted before the wet-street pass also appear in reflections.
// Anchor to the same architectural plans used by tools/streets.mjs.
function nh_gates(_d, _cx, _cy, _t) {
    var _minutes = is_undefined(snap) ? 1128 : snap.minutes;
    var _doors = nh_room_instances(obj_street_door);
    for (var _n_door = 0; _n_door < array_length(_doors); _n_door++) {
        var _door = _doors[_n_door];
        var _i = _door.image_index mod 6;
        var _x = _door.x - _cx, _offset = _cy + 174 - _door.y;
        if (_x < -88 || _x > 568) continue;
        var _plan = frontages[_d * 6 + _i], _type = _plan[3];
        var _y = _plan[2] - _offset;
        if (_type == "clock") {
            var _face = 64 - _offset;
            for (var _hand = 0; _hand <= 1; _hand++) {
                var _angle = 90 - _minutes * (_hand == 0 ? .5 : 6);
                var _length = _hand == 0 ? 8 : 13;
                draw_set_color(ink);
                draw_line(_x, _face, _x + round(lengthdir_x(_length, _angle)), _face + round(lengthdir_y(_length, _angle)));
            }
            draw_set_color(#822c45);
            draw_rectangle(_x - 1, _face - 1, _x + 1, _face + 1, false);
            nh_glow(_x, _face, 32, #fec367, .22);
        }
        if (_type == "arch" || _type == "clock" || _type == "lift") {
            for (var _s = -1; _s <= 1; _s += 2) {
                var _reader = _x + 31 * _s, _v = 147 - _offset;
                draw_set_color(_s > 0 ? #f67d8c : #86e3b6);
                draw_line(_reader - 3, _v, _reader + 3, _v);
                draw_set_color(cream);
                draw_point(_reader - 3 + floor(_t * 7) mod 7, _v);
            }
        } else if (_type == "arcade") {
            for (var _n = 0; _n < 17; _n++) {
                if ((_n + floor(_t * 5)) mod 4 != 0) continue;
                var _a = _x - 48 + _n * 6, _b = min(_y + 3, 92 - _offset) + 25;
                draw_set_color(cream);
                draw_rectangle(_a - 1, _b - 1, _a + 1, _b + 1, false);
                nh_glow(_a, _b, 10, #f371c7, .26);
            }
        } else if (_type == "bowl") {
            nh_steam(_x, min(_y - 16, 70 - _offset) - 6, _t * .6, #fff6cb);
        }
    }
}
