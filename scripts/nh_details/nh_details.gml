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
    draw_sprite_part_ext(spr_details, 0, (_cell mod 8) * 96, _strip.top + _row * _strip.h,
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
            nh_detail_frame(120 + _fast, 410, 123, 0.86, 0.78);
            nh_glow(412, 119, 30, #e1682f, 0.31 + 0.09 * sin(_t * 13));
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
    var _first = clamp(floor(_cx / 480), 0, 2);
    var _last = clamp(floor((_cx + 479) / 480), 0, 2);
    for (var _k = _first; _k <= _last; _k++) {
        var _x = _k * 480 - _cx;
        var _y = -_cy;
        // Artwork sheet order. Central's large clock and noodle shop use
        // their own panoramic source, indicated by the negative index.
        var _block = blocks[_d][_k];
        switch (_block) {
            case -1:
                nh_detail_frame(72 + _f, _x + 397, _y + 145, 0.93);
                nh_detail_frame(48 + _wind, _x + 310, _y + 33, 0.82);
                nh_detail_frame(8 + _fast, _x + 218, _y + 11, 0.71);
                nh_detail_window(_x + 290, _y + 56, _t + 2, 28);
                nh_detail_window(_x + 96, _y + 143, _t, 18);
                break;
            case 0:
                nh_detail_frame(8 + _fast, _x + 231, _y + 24, 0.83);
                nh_detail_frame(48 + _wind, _x + 116, _y + 51, 0.86);
                nh_detail_window(_x + 223, _y + 65, _t, 20);
                nh_glow(_x + 366, _y + 46, 40, #885fec, 0.17 + 0.11 * sin(_t * 2.5));
                break;
            case 1:
                nh_detail_frame(8 + _fast, _x + 209, _y + 42);
                nh_detail_window(_x + 178, _y + 16, _t, 23);
                nh_detail_frame(80 + _f, _x + 165, _y + 139, 0.94);
                for (var _j = 0;_j < 2;_j++) {
                    nh_detail_frame(16 + (_fast + 3 * _j) mod 8, _x + 297 + 29 * _j, _y + 136, 0.68, 0.86);
                }
                nh_detail_frame(16 + _fast, _x + 416, _y + 136, 0.68, 0.83);
                break;
            case 2:
                nh_detail_frame(8 + _fast, _x + 326, _y + 26, 0.75);
                nh_detail_frame(80 + _f, _x + 301, _y + 135, 0.93);
                nh_detail_window(_x + 387, _y + 16, _t + 1, 27);
                nh_glow(_x + 136, _y + 92, 31, #e1682f, 0.24 + 0.05 * sin(_t * 6));
                break;
            case 3:
                nh_detail_frame(72 + _f, _x + 184, _y + 131, 0.98);
                nh_detail_frame(8 + _fast, _x + 239, _y + 35, 0.82);
                nh_detail_frame(72 + ((_f + 3) mod 8), _x + 432, _y + 143, 0.84);
                nh_detail_window(_x + 310, _y + 13, _t, 24);
                nh_glow(_x + 109, _y + 39, 22, #f7860c, 0.21 + 0.1 * sin(_t * 3));
                break;
            case 4:
                nh_detail_window(_x + 355, _y + 36, _t, 21);
                nh_detail_frame(8 + _fast, _x + 423, _y + 64, 0.78);
                nh_detail_frame(48 + _wind, _x + 374, _y + 88, 0.73);
                break;
            case 5:
                // Only the hub is uncovered beneath the overhead gantry.
                nh_detail_frame(_f, _x + 142, _y + 52, 0.78);
                nh_detail_frame(8 + _fast, _x + 311, _y + 75, 0.8);
                nh_detail_frame(48 + _wind, _x + 397, _y + 59, 0.75);
                nh_detail_frame(24 + _fast, _x + 226, _y + 165, 0.79);
                nh_detail_frame(32 + floor(_t * 0.36) mod 2, _x + 206 + (_t * 17) mod 56, _y + 157, 0.8);
                nh_detail_frame(96 + _f, _x + 193, _y + 108);
                break;
            case 6:
                nh_detail_frame(24 + _fast, _x + 204, _y + 158);
                for (var _j = 0;_j < 2;_j++) {
                    nh_detail_frame(32 + _j, _x + 177 + ((_t * 20 + 39 * _j) mod 78), _y + 148);
                }
                nh_detail_frame(120 + _fast, _x + 185, _y + 126, 0.9, 0.77);
                nh_glow(_x + 189, _y + 124, 26, #f17503, 0.25 + 0.17 * sin(_t * 12));
                nh_detail_frame(96 + _f, _x + 267, _y + 92, 1);
                break;
            case 7:
                nh_detail_frame(8 + _fast, _x + 253, _y + 127, 1.12);
                nh_detail_frame(96 + _f, _x + 403, _y + 87, 1.2);
                nh_detail_frame(80 + _f, _x + 162, _y + 131, 0.9);
                nh_glow(_x + 348, _y + 80, 18, #ff864b, 0.21 + 0.11 * sin(_t * 4));
                break;
            case 8:
                nh_detail_frame(112 + _f, _x + 438, _y + 106, 1.23);
                nh_detail_window(_x + 193, _y + 129, _t, 26);
                nh_detail_frame(8 + _fast, _x + 203, _y + 71, 0.80);
                break;
            case 9:
                nh_detail_frame(8 + _fast, _x + 209, _y + 34);
                nh_detail_frame(72 + _f, _x + 305, _y + 147, 0.9);
                nh_detail_window(_x + 362, _y + 23, _t, 36);
                nh_glow(_x + 120, _y + 81, 28, #f371c7, 0.24 + 0.1 * sin(_t * 5));
                break;
            case 10:
                nh_detail_frame(8 + _fast, _x + 69, _y + 60, 0.8);
                nh_detail_frame(16 + _fast, _x + 156, _y + 155, 0.48);
                nh_detail_frame(16 + ((_fast + 3) mod 8), _x + 172, _y + 155, 0.48);
                nh_detail_frame(34 + _f mod 6, _x + 230, _y + 61 + sin(_t) * 4, 0.95);
                nh_detail_window(_x + 410, _y + 129, _t, 22);
                break;
            case 11:
                nh_detail_frame(56 + _f, _x + 206 + sin(_t * 0.35) * 47, _y + 67 + sin(_t * 1.9), 0.84);
                nh_detail_frame(80 + _f, _x + 170, _y + 139, 0.87);
                nh_detail_frame(8 + _fast, _x + 284, _y + 96, 0.86);
                break;
            case 12:
                nh_detail_frame(48 + _wind, _x + 194, _y + 11, 0.83);
                nh_detail_frame(72 + _f, _x + 185, _y + 127, 0.96);
                nh_detail_frame(56 + _f, _x + 455 + sin(_t * 0.5) * 4, _y + 128 + sin(_t * 1.8), 0.69);
                nh_detail_frame(64 + _fast, _x + 197 + sin(_t * 1.2) * 19, _y + 147, 0.72);
                nh_detail_window(_x + 299, _y + 124, _t, 24);
                break;
            case 13:
                nh_detail_window(_x + 195, _y + 134, _t, 38);
                nh_detail_frame(96 + _f, _x + 311, _y + 111);
                nh_glow(_x + 359, _y + 142, 25, #55d6eb, 0.21 + sin(_t * 3) * 0.12);
                break;
            case 14:
                nh_detail_frame(8 + _fast, _x + 238, _y + 47, 0.96);
                nh_detail_frame(96 + _f, _x + 186, _y + 123);
                for (var _j = 0;_j < 3;_j++) {
                    nh_detail_frame(16 + (_fast + 3 * _j) mod 8, _x + 279 + 24 * _j, _y + 128, 0.6);
                }
                nh_glow(_x + 122, _y + 137, 28, #55d6eb, 0.16 + sin(_t * 2) * 0.09);
                break;
            case 15:
                nh_detail_frame(80 + _f, _x + 307, _y + 129);
                for (var _j = 0;_j < 4;_j++) {
                    nh_glow(_x + 81 + 39 * _j, _y + 135, 9, #86e3b6, (_j == (_f div 2)) ? 0.5 : 0.12);
                }
                break;
            case 16:
                nh_detail_frame(_f, _x + 153, _y + 63, 0.75);
                nh_detail_water(_x + 271, _y + 86, _t, 48);
                nh_detail_frame(56 + _f, _x + 256 + sin(_t * 0.52) * 12, _y + 137 + sin(_t * 1.7), 0.45);
                nh_detail_window(_x + 363, _y + 58, _t, 17);
                break;
            case 17:
                nh_detail_frame(80 + _f, _x + 76, _y + 152, 0.94);
                nh_detail_window(_x + 395, _y + 59, _t, 16);
                if (!_damp) nh_detail_garden(_x + 299, _y + 136, _t, 3);
                break;
            case 18:
                nh_detail_frame(72 + _f, _x + 306, _y + 141, 0.9);
                nh_detail_garden(_x + 152, _y + 93, _t, 4);
                nh_detail_window(_x + 409, _y + 125, _t, 20);
                break;
            case 19:
                if (!_damp) nh_detail_garden(_x + 332, _y + 113, _t, 3);
                nh_glow(_x + 355, _y + 141, 18, #fec367, 0.24 + sin(_t * 2) * 0.09);
                nh_detail_frame(80 + _f, _x + 75, _y + 137, 0.91);
                break;
            case 20:
                nh_detail_frame(8 + _fast, _x + 35, _y + 158, 0.86);
                nh_detail_window(_x + 179, _y + 131, _t, 37);
                nh_detail_frame(72 + _f, _x + 305, _y + 143, 0.88);
                nh_detail_frame(34 + _f mod 6, _x + 306 + sin(_t * 0.5) * 27, _y + 41 + sin(_t * 2) * 3, 0.82);
                break;
            case 21:
                nh_detail_frame(34 + _f mod 6, _x + 162 + sin(_t * 0.6) * 19, _y + 114 + sin(_t * 1.6) * 4);
                nh_detail_frame(48 + _wind, _x + 381, _y + 64, 0.85);
                nh_detail_window(_x + 341, _y + 38, _t + 3, 23);
                break;
            case 22:
                nh_detail_frame(40 + _wind, _x + 384, _y + 25, 1.04);
                nh_detail_frame(40 + (_wind + 4) mod 8, _x + 418, _y + 16, 0.87);
                nh_detail_frame(40 + (_wind + 2) mod 8, _x + 454, _y + 10, 0.85);
                nh_detail_frame(8 + _fast, _x + 40, _y + 167, 0.78);
                nh_glow(_x + 365, _y + 143, 22, #2ad6fa, 0.21 + sin(_t * 3) * 0.08);
                nh_glow(_x + 208, _y + 64, 13, #f83600, _f < 3 ? 0.49 : 0.06);
                break;
        }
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
        case "apartment":  _x = clamp(_x, 205, 231); _feet = 188; break;
        case "arcade":     _x = clamp(_x, 224, 257); _feet = 186; break;
        case "hotel":      _edge = 146; break;
        case "laundry":    _x = clamp(_x, 219, 264); _feet = 174; break;
        case "workshop":   _x = clamp(_x, 215, 256); _feet = 173; break;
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
