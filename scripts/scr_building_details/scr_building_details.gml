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

function nh_detail_interior(_kind, _t, _f, _fast) {
    switch (_kind) {
        case "station":
            // The destination board and train already move in nh_scene.
            nh_detail_frame(80 + _f, 164, 145);
            nh_detail_window(434, 112, _t, 22);
            break;
        case "ramen":
            nh_detail_frame(72 + _f, 171, 138);
            nh_detail_frame(120 + _fast, 206, 132, 0.46, 0.82);
            nh_glow(206, 126, 19, #ff6a59, 0.16 + 0.08 * sin(_t * 10));
            break;
        case "shop":
            // The refrigerator changes status as the compressor cycles.
            for (var _i = 0; _i < 3; _i++) {
                nh_glow(65 + _i * 28, 113, 19, #55d6eb, 0.14 + 0.05 * sin(_t * 3 + _i));
            }
            nh_detail_frame(80 + _f, 282, 127);
            break;
        case "apartment":
            nh_detail_frame(56 + _f, 203 + sin(_t * 0.2) * 21, 102 + sin(_t * 1.5), 0.48);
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
            nh_detail_frame(80 + _f, 283, 137);
            for (var _i = 0; _i < 3; _i++) {
                nh_glow(211 + 29 * _i, 35 + (_i == 1 ? 11 : 0), 20, #fca055, 0.22 + 0.1 * sin(_t * 3 + _i));
            }
            break;
        case "laundry":
            static _drums = [82, 131, 180, 314, 364, 414];
            for (var _i = 0; _i < 6; _i++) {
                if (_i == 3 || _i == 1) continue;
                nh_detail_frame(16 + (_fast + _i * 3) mod 8, _drums[_i], 128, 0.93, 0.87);
            }
            break;
        case "workshop":
            nh_detail_frame(_f, 242, 12, 1.02);
            nh_detail_frame(7 - _f, 176, 15, 0.68);
            nh_detail_frame(120 + _fast, 410, 88, 0.86, 0.78);
            nh_glow(412, 84, 30, #e1682f, 0.31 + 0.09 * sin(_t * 13));
            break;
        case "cafe":
            nh_detail_frame(72 + _f, 145, 126);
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
            nh_detail_frame(80 + _f, 192, 145);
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

function nh_details(_d, _inside, _kind, _cx, _cy, _t, _weather) {
    var _f = floor(_t * 5) mod 8;
    var _fast = floor(_t * 11) mod 8;
    if (_inside >= 0) {
        nh_detail_interior(_kind, _t, _f, _fast);
        return;
    }
    var _gust = _weather == "wind" || _weather == "storm";
    var _wind = floor(_t * (_gust ? 9 : 4)) mod 8;
    var _damp = _weather == "rain" || _weather == "heavy" || _weather == "storm";
    for (var _i = 0; _i < 6; _i++) {
        var _x = 120 + 240 * _i - _cx;
        if (_x < -128 || _x >= 608) continue;
        var _plan = frontages[6 * _d + _i];
        var _left = _x - _plan[0], _right = _x + _plan[1], _eave = _plan[2] - _cy;
        var _style = _plan[3];
        var _phase = (_wind + 3 * _i) mod 8;
        switch (_style) {
            case "bay":
            case "wash":
            case "hotel":
                nh_detail_frame(8 + _fast, _right - 36, _eave - 31, 1.12);
                if (_style != "wash") nh_detail_window(_x + 45, 134 - _cy, _t + _i, 15);
                if (_style == "wash") nh_detail_frame(48 + _phase, _left + 39, _eave - 23, .83);
                break;
            case "stack":
            case "forge":
            case "lift":
                nh_steam(_left + 53, _eave - 67, _t + 6, #add08e);
                if (_style != "forge") nh_detail_frame(8 + _fast, round((_left + _x - 10) * .5), _eave + 30, 1.12);
                break;
            case "glass":
            case "terrace":
            case "books":
                if (!_damp) nh_detail_garden(_x + 53, 155 - _cy, _t + 3 * _i, 3);
                if (_style == "terrace") nh_detail_frame(48 + _phase, _right - 26, _eave - 29, .75);
                break;
            case "arch":
            case "clock":
                nh_detail_window(_x - 46, 139 - _cy, _t + 3, 12);
                break;
            case "market":
                if (_d == 3) nh_detail_frame(56 + _f, _x - 111 + round(sin(_t * .7) * 6), 116 - _cy, .45);
                break;
        }
        if (_d == 4 && _i mod 2 == 0) nh_detail_water(_right + 16, 64 - _cy, _t + _i, 95);
        if (_d == 7 && _i mod 2 == 1) nh_detail_frame(40 + _phase, _x + 116, 51 - _cy, .87);
    }
}

// Indoor hosts stand in the center gap or behind the visible service counter.
// Keep the network position intact for interactions and peer interpolation.
function nh_host(_kind, _p, _pose, _t) {
    var _x = round(_p.sx);
    var _feet = 180;
    var _edge = 4096;
    switch (_kind) {
        case "station":    _edge = 154; break;
        case "ramen":      _edge = 146; break;
        case "shop":       _edge = 136; break;
        case "apartment":
            // The strip between bed and desk lies left of the entry aisle.
            _x = 202 + round(clamp((_x - 218) / 44, 0, 1) * 12);
            _feet = 196;
            break;
        // Use the service edges drawn by tools/ground.mjs. Aisles and
        // workstation props stay visible at both extremes of the idle walk.
        case "arcade":     _x = clamp(_x, 229, 251); _edge = 150; break;
        case "hotel":      _edge = 146; break;
        case "laundry":    _x = clamp(_x, 233, 250); _edge = 142; break;
        case "workshop":   _x = clamp(_x, 220, 256); _edge = 145; break;
        case "cafe":       _edge = 120; break;
        case "library":    _edge = 153; break;
        case "greenhouse": _edge = 141; break;
        case "hidden":     _edge = 141; break;
    }
    if (_edge < 4096) {
        _feet = _edge + 12;
        if (_pose == "idle" && (_t mod 8) < 1.2) _pose = "interact";
    }
    nh_cast_actor(_p, _x, _feet, _pose, _t, _edge);
}
