// Animated poses share a 96 × 80 atlas. Static props use the exact room sprite.
function nh_prop_cell(_n, _x, _y, _flip, _alpha) {
    if (_x < -48 || _x > 528 || _y < -8 || _y > 342) return;
    draw_sprite_part_ext(spr_street_furniture, 0, (_n mod 16) * 96, floor(_n / 16) * 80,
        96, 80, round(_x) - 48 * _flip, round(_y) - 72, _flip, 1, c_white, _alpha);
}

function nh_street_sprite(_item, _cx, _cy, _alpha = 1) {
    var _x = round(_item.x) - _cx;
    if (_x < -48 || _x > 528) return;
    draw_sprite_ext(_item.sprite_index, _item.image_index, _x, round(_item.y) - _cy,
        1, 1, 0, c_white, _alpha);
}

// Three mounted lamps per street. Off-map coordinates suppress missing pools.
function nh_lamp_pools() {
    var _lamps = nh_room_instances(obj_street_lamp);
    var _count = array_length(_lamps);
    shader_set_uniform_f(u_lamp_x,
        _count > 0 ? _lamps[0].x : -4096,
        _count > 1 ? _lamps[1].x : -4096,
        _count > 2 ? _lamps[2].x : -4096);
    shader_set_uniform_f(u_lamp_y,
        _count > 0 ? _lamps[0].y - 36 : 0,
        _count > 1 ? _lamps[1].y - 36 : 0,
        _count > 2 ? _lamps[2].y - 36 : 0);
}

function nh_street_contacts(_kind, _cx, _cy, _width, _height) {
    var _items = nh_room_instances(_kind);
    for (var _i = 0; _i < array_length(_items); _i++) {
        var _item = _items[_i];
        nh_contact(_item.x - _cx, _item.y - _cy, _width, _height);
    }
}

function nh_street_decor(_cx, _cy, _t, _wind, _d) {
    var _seals = nh_room_instances(obj_district_seal);
    for (var _i = 0; _i < array_length(_seals); _i++) {
        var _seal = _seals[_i];
        var _spark = (_t + _seal.image_index * .73) mod 4 < .25;
        nh_prop_cell(96 + _seal.image_index + (_spark ? 8 : 0), _seal.x - _cx, _seal.y - _cy, 1, 1);
    }
    var _spans = nh_room_instances(obj_festoon);
    for (var _i = 0; _i < array_length(_spans); _i++) {
        var _span = _spans[_i];
        var _sx = _span.x - _cx;
        if (_sx < -240 || _sx > 480 || _span.y + 48 < _cy) continue;
        var _phase = (_wind + _d + (_i div 2) * 3 + (_i mod 2)) mod 6;
        draw_sprite_part_ext(spr_street_furniture, 0, _phase * 240, 640 + _span.image_index * 48,
            240, 48, _sx, _span.y - _cy, 1, 1, c_white, .91);
    }
}

function nh_street_wildlife(_cx, _cy, _t, _d, _wet, _storm) {
    // The room shows the center of each patrol. Rain moves it under the awning.
    var _cats = nh_room_instances(obj_cat);
    for (var _i = 0; _i < array_length(_cats); _i++) {
        var _cat = _cats[_i];
        var _stride = _t * (_wet ? .87 : .55) + (_i * 3 + _d) * 2.7;
        var _x = _cat.x - _cx + sin(_stride) * (_wet ? 32 : 59);
        var _y = _cat.y - _cy - (_wet ? 24 : 0) + sin(_stride * 2) * 3;
        var _feet = abs(cos(_stride)) < .2 ? 0 : floor(_t * 9) mod 4;
        nh_prop_cell(64 + _cat.image_index * 4 + _feet, _x, _y, cos(_stride) < 0 ? -1 : 1, 1);
    }
    if (_storm) return;
    var _birds = nh_room_instances(obj_seabird);
    for (var _i = 0; _i < array_length(_birds); _i++) {
        var _bird = _birds[_i];
        var _side = _bird.image_index mod 2;
        var _hop = _t * 2.3 + _side * 2 + (_i div 2) * 3 + _d;
        var _x = _bird.x - _cx + sin(_hop * .46) * 9;
        var _y = _bird.y - _cy - (_wet ? 34 : 0) - max(0, sin(_hop * 2)) * 2;
        var _peck = min(floor(_hop * 2) mod 9, 3);
        nh_prop_cell((_bird.image_index >= 2 ? 76 : 72) + _peck, _x, _y, _side == 0 ? 1 : -1, 1);
    }
}

function nh_street_foreground(_cx, _cy, _px, _py, _wind, _t) {
    var _rails = nh_room_instances(obj_railing);
    for (var _i = 0; _i < array_length(_rails); _i++) {
        nh_street_sprite(_rails[_i], _cx, _cy);
    }
    var _plants = nh_room_instances(obj_verge_plant);
    for (var _i = 0; _i < array_length(_plants); _i++) {
        var _plant = _plants[_i];
        var _style = _plant.image_index div 4;
        var _fan = _style == 1 || _style == 4;
        var _frame = ((_fan ? floor(_t * 12) : _wind) + _plant.image_index) mod 4;
        // Fade from the curb line, independent of each plant's staggered height.
        var _fade = abs(_px - _plant.x) < 54 && _py > 268 ? .44 : 1;
        nh_prop_cell(32 + _style * 4 + _frame, _plant.x - _cx, _plant.y + 8 - _cy,
            _plant.image_index mod 2 == 0 ? 1 : -1, _fade);
    }
    var _lamps = nh_room_instances(obj_street_lamp);
    for (var _i = 0; _i < array_length(_lamps); _i++) {
        var _lamp = _lamps[_i];
        var _fade = abs(_px - _lamp.x) < 23 && _py > _lamp.y - 68 ? .32 : 1;
        nh_street_sprite(_lamp, _cx, _cy, _fade);
    }
}

// Draw only the visible portion of the room strip. Fade the fringe just over
// the local player's walking lane, even when the strip has been moved.
function nh_street_fringe(_strip, _cx, _cy, _px, _py) {
    var _sx = _cx - _strip.x, _sy = _strip.image_index * 96;
    var _y = _strip.y - _cy;
    var _start = max(0, -_sx), _end = min(480, 1440 - _sx);
    if (_end <= _start) return;
    var _feet = clamp((_py - _strip.y - 20) / 35, 0, 1);
    var _center = round(_px) - _cx;
    if (_feet <= 0 || is_undefined(hero)) {
        draw_sprite_part(spr_foreground_foliage, 0, _sx + _start, _sy, _end - _start, 96, _start, _y);
        return;
    }
    var _l = clamp(_center - 42, _start, _end), _r = clamp(_center + 42, _start, _end);
    if (_l > _start) draw_sprite_part(spr_foreground_foliage, 0, _sx + _start, _sy, _l - _start, 96, _start, _y);
    if (_r < _end) draw_sprite_part(spr_foreground_foliage, 0, _sx + _r, _sy, _end - _r, 96, _r, _y);
    for (var _u = _l; _u < _r; _u += 3) {
        var _fade = 1 - .73 * _feet * (1 - nh_camera_ease((abs(_u + 1 - _center) - 13) / 28));
        draw_sprite_part_ext(spr_foreground_foliage, 0, _sx + _u, _sy, min(3, _r - _u), 96,
            _u, _y, 1, 1, c_white, _fade);
    }
}

function nh_props(_d, _cx, _cy, _t, _front, _weather, _px = -999, _py = -999) {
    var _gust = _weather == "wind" || _weather == "storm";
    var _wet = _weather == "drizzle" || _weather == "rain" || _weather == "heavy" || _weather == "storm";
    var _wind = floor(_t * (_gust ? 8 : 4));
    if (!_front) nh_street_decor(_cx, _cy, _t, _wind, _d);

    // A passerby behind the bench remains visible through its slatted back.
    var _benches = nh_room_instances(obj_bench);
    for (var _i = 0; _i < array_length(_benches); _i++) {
        var _bench = _benches[_i];
        var _behind = abs(_px - _bench.x) < 36 && _py < _bench.y && _py > _bench.y - 25;
        if (_front == _behind) nh_street_sprite(_bench, _cx, _cy, _behind ? .4 : 1);
    }
    if (!_front) {
        nh_street_wildlife(_cx, _cy, _t, _d, _wet, _weather == "storm");
        return;
    }
    nh_crossing(_cx, _cy, _px, _py, _t);
    nh_street_foreground(_cx, _cy, _px, _py, _wind, _t);
    var _strips = nh_room_instances(obj_foreground_strip);
    for (var _i = 0; _i < array_length(_strips); _i++) {
        nh_street_fringe(_strips[_i], _cx, _cy, _px, _py);
    }
    if (!_wet) {
        var _flight = (_t * 53 + _d * 123) mod ((_d == 3 || _d == 7) ? 1690 : 2460);
        var _flock = nh_room_instances(obj_flock);
        for (var _i = 0; _i < array_length(_flock); _i++) {
            var _wing = _flock[_i];
            var _altitude = _wing.y + sin(_t * 1.6 + _wing.image_index) * 7;
            nh_prop_cell(80 + ((floor(_t * 10) + _wing.image_index * 3) mod 8),
                _wing.x + _flight - 180 - _cx, _altitude - _cy, 1, .94);
        }
    }
    var _dim = is_undefined(hero) || _d == 4 ? 1 : clamp(.45 + cos(snap.minutes * pi / 720), 0, 1);
    var _lamps = nh_room_instances(obj_street_lamp);
    for (var _i = 0; _i < array_length(_lamps); _i++) {
        var _lamp = _lamps[_i];
        var _glow = .13 + .28 * _dim + .018 * sin(_t * 4 + _i);
        nh_glow(_lamp.x - _cx, _lamp.y - 53 - _cy, 39, #f6d86a, _glow);
    }
}
