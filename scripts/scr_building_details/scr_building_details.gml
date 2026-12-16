// Eight frames per strip. tools/details.py reads these cell heights and
// size keys, then draws each variant directly on its own pixel grid.
function nh_detail_strips() {
    var _strips = [
        [64, [68, 75, 78, 102]],                         // Gear
        [26, [71, 75, 78, 80, 82, 83, 86, 96, 100, 112]], // Fan
        [30, [48, 60, 68, 93]],                         // Washer
        [20, [79, 100]],                                 // Conveyor
        [28, [80, 93, 100], [82, 95, 100]],              // Two crates, six signs
        [44, [85, 87, 104]],                             // Turbine
        [26, [73, 75, 82, 83, 85, 86]],                 // Clothesline
        [36, [45, 48, 52, 69, 84]],                     // Harbor boat
        [10, [72]],                                      // Fish
        [34, [84, 88, 90, 93, 96, 98, 100]],             // Chef
        [32, [87, 90, 91, 93, 94, 100]],                 // Clerk
        [18, [95]],                                      // Window
        [36, [100, 120]],                                // Pipe
        [8, [80]],                                       // Butterfly
        [88, [123]],                                     // Jellyfish panel
        [18, [46, 86, 90]]                               // Burner
    ];
    var _top = 0;
    for (var _i = 0; _i < array_length(_strips); _i++) {
        var _strip = _strips[_i];
        _strips[_i] = {top: _top, h: _strip[0], sizes: _strip[1],
            signs: _i == 4 ? _strip[2] : undefined};
        _top += _strip[0] * array_length(_strip[1]);
    }
    return _strips;
}

function nh_detail_frame(_cell, _x, _y, _size = 1, _alpha = 1) {
    static _strips = nh_detail_strips();
    if (_x < -64 || _x > 544 || _y < -54 || _y > 324) return;
    var _strip = _strips[_cell div 8];
    var _keys = _cell >= 34 && _cell < 40 ? _strip.signs : _strip.sizes;
    var _row = array_get_index(_keys, round(_size * 100));
    if (_row < 0) show_error("No detail variant for " + string(_cell) + " at " + string(_size), true);
    draw_sprite_part_ext(spr_animated_fixtures, 0, (_cell mod 8) * 96, _strip.top + _row * _strip.h,
        96, _strip.h, round(_x) - 48, round(_y) - _strip.h div 2, 1, 1, c_white, _alpha);
}

function nh_detail_window(_x, _y, _t, _w) {
    // Residents cross the window, disappearing into the dark jambs.
    var _p = (_t * 0.13) mod 1;
    if (_p > 0.58) return;
    var _fade = min(0.62, min(_p, 0.58 - _p) * 6);
    nh_detail_frame(88 + floor(_t * 6) mod 8, _x + (0.5 - _p / 0.58) * _w, _y, 0.95, _fade);
}

function nh_detail_water(_x, _y, _t, _length) {
    for (var _i = 0; _i < 11; _i++) {
        var _p = frac(_t * 0.81 + _i * 0.45);
        var _a = round(_x + ((_i * 7) mod 11) - 5);
        var _b = round(_y + _p * _length);
        draw_set_alpha(0.26 + 0.5 * (1 - _p));
        draw_set_color(_i mod 2 == 0 ? #a3fdff : #3e9dfb);
        draw_line(_a, _b, _a, _b + 4);
    }
    draw_set_alpha(1);
}

function nh_detail_garden(_x, _y, _t, _n) {
    for (var _i = 0; _i < _n; _i++) {
        var _a = _x + sin(_t * 0.74 + _i * 2.7) * (32 + _i * 6);
        var _b = _y + cos(_t * 1.11 + _i * 1.9) * 13 + sin(_t * 2.7 + _i) * 3;
        nh_detail_frame(104 + (floor(_t * 13) + _i) mod 8, _a, _b, 0.8);
    }
}

function nh_window_boats(_t, _flip) {
    var _boats = nh_room_instances(obj_window_boat);
    for (var _i = 0; _i < array_length(_boats); _i++) {
        var _boat = _boats[_i];
        if (_boat.image_index == 0) {
            nh_detail_frame(56 + floor(_t * 5) mod 8, _boat.x + sin(_t * .2) * 21, _boat.y + sin(_t * 1.5), .48);
        } else {
            // The mirrored loft reverses the view through its window.
            var _drift = round(16 * sin(_t * .28));
            nh_detail_frame(56 + floor(_t * 4) mod 8, _boat.x + (_flip ? -_drift : _drift), _boat.y, .52);
        }
    }
}

// The room sprite is a still pose. Sample the original eight-frame strips
// here so the editor and the live world share origins and variant sizes.
function nh_interior_machines(_t) {
    var _f = floor(_t * 5) mod 8;
    var _fast = floor(_t * 11) mod 8;
    var _chefs = nh_room_instances(obj_counter_chef);
    for (var _i = 0; _i < array_length(_chefs); _i++) {
        nh_detail_frame(72 + _f, _chefs[_i].x, _chefs[_i].y);
    }
    var _clerks = nh_room_instances(obj_counter_clerk);
    for (var _i = 0; _i < array_length(_clerks); _i++) {
        nh_detail_frame(80 + _f, _clerks[_i].x, _clerks[_i].y);
    }
    var _drums = nh_room_instances(obj_laundry_drum);
    // Two idle washers break up the rhythm of the four active drums.
    static _phases = [0, 6, 4, 7];
    for (var _i = 0; _i < array_length(_drums); _i++) {
        var _pose = (_fast + _phases[_i mod 4]) mod 8;
        nh_detail_frame(16 + _pose, _drums[_i].x, _drums[_i].y, .93, .87);
    }
    var _gears = nh_room_instances(obj_workshop_gear);
    for (var _i = 0; _i < array_length(_gears); _i++) {
        var _gear = _gears[_i];
        var _large = _gear.image_index == 1;
        nh_detail_frame(_large ? _f : 7 - _f, _gear.x, _gear.y, _large ? 1.02 : .68);
    }
    var _flames = nh_room_instances(obj_stove_flame);
    for (var _i = 0; _i < array_length(_flames); _i++) {
        var _fire = _flames[_i];
        if (_fire.image_index == 0) {
            nh_detail_frame(120 + _fast, _fire.x, _fire.y, .46, .82);
            nh_glow(_fire.x, _fire.y - 6, 19, #ff6a59, .16 + .08 * sin(_t * 10));
        } else {
            nh_detail_frame(120 + _fast, _fire.x, _fire.y, .86, .78);
            nh_glow(_fire.x + 2, _fire.y - 4, 30, #e1682f, .31 + .09 * sin(_t * 13));
        }
    }
}

function nh_detail_interior(_kind, _t) {
    nh_window_boats(_t, false);
    nh_interior_machines(_t);
    switch (_kind) {
        case "station":
            // The destination board and train already move in nh_scene.
            nh_detail_window(434, 112, _t, 22);
            break;
        case "shop":
            // The refrigerator changes status as the compressor cycles.
            for (var _i = 0; _i < 3; _i++) {
                nh_glow(65 + _i * 28, 113, 19, #55d6eb, 0.14 + 0.05 * sin(_t * 3 + _i));
            }
            break;
        case "apartment":
            nh_glow(364, 107, 26, #fec367, 0.23 + sin(_t * 3.4) * 0.04);
            break;
        case "arcade":
            for (var _i = 0; _i < 4; _i++) {
                var _screen = 114 + _i * 54 + (_i > 1 ? 102 : 0);
                nh_glow(_screen, 125, 22, _i mod 2 == 1 ? #55d6eb : #f371c7,
                    0.2 + sin(_t * 4 + _i) * 0.09);
                draw_set_alpha(0.28);
                draw_set_color(#ceffff);
                var _scan = 115 + floor(_t * 15 + _i * 3) mod 21;
                draw_line(_screen - 14, _scan, _screen + 14, _scan);
            }
            draw_set_alpha(1);
            break;
        case "hotel":
            for (var _i = 0; _i < 3; _i++) {
                nh_glow(211 + 29 * _i, 35 + (_i == 1 ? 11 : 0), 20, #fca055, 0.22 + 0.1 * sin(_t * 3 + _i));
            }
            break;
        case "cafe":
            nh_steam(436, 181, _t + 1, #fff6cb);
            nh_detail_garden(37, 72, _t, 1);
            break;
        case "library":
            // Brass armillary on the desk.
            var _angle = _t * 22;
            draw_set_color(#fec367);
            var _x = round(311 + lengthdir_x(14, _angle));
            var _y = round(128 + lengthdir_y(8, _angle));
            draw_circle(_x, _y, 1, false);
            nh_glow(_x, _y, 6, #ffe98d, 0.37);
            break;
        case "greenhouse":
            nh_detail_garden(143, 87, _t, 3);
            nh_detail_garden(362, 96, _t + 1, 2);
            nh_glow(365, 114, 20, #fdb427, 0.2 + sin(_t * 2) * 0.06);
            break;
        case "hidden":
            nh_detail_water(80, 95, _t, 51);
            nh_detail_water(401, 95, _t + 1, 51);
            nh_glow(240, 66, 50, #2ad6fa, 0.31 + 0.09 * sin(_t * 5));
            for (var _i = 0; _i < 11; _i++) {
                var _a = round(241 + sin(_i + _t * 3) * 15);
                var _b = 102 - floor(_t * 18 + _i * 7) mod 66;
                draw_set_color(#ceffff);
                draw_line(_a, _b, _a + 1, _b - 3);
            }
            break;
    }
}

// Wind phase changes every 240 pixels so adjacent façades do not move in sync.
function nh_roof_animation(_type, _cell, _wind, _cx, _cy) {
    var _items = nh_room_instances(_type);
    for (var _i = 0; _i < array_length(_items); _i++) {
        var _item = _items[_i];
        var _phase = (_wind + 3 * (_item.x div 240)) mod 8;
        var _scale = _type == obj_roof_turbine ? .87 : (_item.image_index == 1 ? .83 : .75);
        nh_detail_frame(_cell + _phase, _item.x - _cx, _item.y - _cy, _scale);
    }
}

function nh_frontage_fixtures(_cx, _cy, _t, _weather) {
    var _fans = nh_room_instances(obj_roof_fan);
    for (var _i = 0; _i < array_length(_fans); _i++) {
        var _fan = _fans[_i];
        nh_detail_frame(8 + floor(_t * 11) mod 8, _fan.x - _cx, _fan.y - _cy, 1.12);
    }
    var _boats = nh_room_instances(obj_harbor_skiff);
    for (var _i = 0; _i < array_length(_boats); _i++) {
        var _boat = _boats[_i];
        var _sway = round(sin(_t * .7) * 6);
        nh_detail_frame(56 + floor(_t * 5) mod 8, _boat.x + _sway - _cx, _boat.y - _cy, .45);
    }
    var _gust = _weather == "wind" || _weather == "storm";
    var _wind = floor(_t * (_gust ? 9 : 4)) mod 8;
    nh_roof_animation(obj_roof_turbine, 40, _wind, _cx, _cy);
    nh_roof_animation(obj_clothesline, 48, _wind, _cx, _cy);
    if (_weather == "rain" || _weather == "heavy" || _weather == "storm") return;
    var _gardens = nh_room_instances(obj_butterfly_patch);
    for (var _i = 0; _i < array_length(_gardens); _i++) {
        var _patch = _gardens[_i];
        nh_detail_garden(_patch.x - _cx, _patch.y - _cy, _t + 3 * (_patch.x div 240), 3);
    }
}

function nh_details(_d, _inside, _kind, _cx, _cy, _t, _weather) {
    if (_inside >= 0) {
        nh_detail_interior(_kind, _t);
        return;
    }
    nh_frontage_fixtures(_cx, _cy, _t, _weather);
    // Window silhouettes, steam and drainage are part of the building itself.
    var _doors = nh_room_instances(obj_street_door);
    for (var _n = 0; _n < array_length(_doors); _n++) {
        var _door = _doors[_n];
        var _i = _door.image_index mod 6;
        var _x = _door.x - _cx, _offset = _cy + 174 - _door.y;
        if (_x < -128 || _x >= 608) continue;
        var _plan = frontages[6 * _d + _i];
        switch (_plan[3]) {
            case "bay":
            case "hotel":
                nh_detail_window(_x + 45, 134 - _offset, _t + _i, 15);
                break;
            case "stack":
            case "forge":
            case "lift":
                nh_steam(_x - _plan[0] + 53, _plan[2] - _offset - 67, _t + 6, #add08e);
                break;
            case "arch":
            case "clock":
                nh_detail_window(_x - 46, 139 - _offset, _t + 3, 12);
                break;
        }
        if (_d == 4 && _i mod 2 == 0) nh_detail_water(_x + _plan[1] + 16, 64 - _offset, _t + _i, 95);
    }
}

// The server walks indoor NPCs from 218 to 262. Anchor this same motion
// around the placed feet, leaving the server's interaction point unchanged.
// Nameplates and actors must always use the same visible position.
function nh_indoor_npc_position(_p) {
    var _up = _p.job == "resident";
    var _anchors = nh_room_instances(_up ? obj_upstairs_resident : obj_shopkeeper);
    if (array_length(_anchors) == 0) return undefined;
    var _anchor = _anchors[0];
    var _offset = round(_p.sx) - 240;
    if (_up) {
        _offset = nh_floor_x(round(_p.sx)) - nh_floor_x(240);
    } else {
        // Limit the idle walk to the clear section of each service counter.
        switch (_p.job) {
            case "apartment": _offset = round(clamp((_offset + 22) / 44, 0, 1) * 12) - 6; break;
            case "arcade":    _offset = clamp(_offset, -11, 11); break;
            case "laundry":   _offset = clamp(_offset, -7, 10); break;
            case "workshop":  _offset = clamp(_offset, -20, 16); break;
        }
    }
    return [_anchor.x + _offset, _anchor.y];
}

function nh_host(_kind, _p, _pose, _t) {
    var _position = nh_indoor_npc_position(_p);
    if (is_undefined(_position)) return;
    // Hosts stand twelve pixels behind the lip. Apartments have an open aisle.
    var _edge = 4096;
    if (_kind != "apartment") {
        _edge = _position[1] - 12;
        if (_pose == "idle" && (_t mod 8) < 1.2) _pose = "interact";
    }
    nh_cast_actor(_p, _position[0], _position[1], _pose, _t, _edge);
}
