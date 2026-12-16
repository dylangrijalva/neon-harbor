// The server's interior IDs reserve 6 for the district terrace. Street doors
// and their upstairs rooms share an address in data/buildings.json.
function nh_address(_d, _inside) {
    return buildings[6 * _d + (_inside mod 7)];
}

function nh_life_cell(_n, _x, _y, _alpha = 1) {
    if (_x < -32 || _x > 512) return;
    draw_sprite_part_ext(spr_life, 0, (_n mod 16) * 64, (_n div 16) * 72,
        64, 72, round(_x) - 32, round(_y) - 64, 1, 1, c_white, _alpha);
}

function nh_upper_bounds(_layout) {
    static _limits = [[32, 433, 196], [55, 430, 197], [49, 426, 184], [63, 422, 194],
        [46, 410, 186], [70, 412, 181], [57, 413, 174], [54, 427, 174]];
    return _limits[_layout];
}

function nh_upper(_site, _t) {
    var _layout = _site.layout;
    var _flip = (_site.d + _site.door) mod 2 == 1;
    nh_backdrop(44 + _layout, 0, 0, _flip);

    // A different piece of the harbor is visible in the windows of each loft.
    // Mirror the window lights along with the room and its furniture.
    var _lamp = 0, _height = 0, _tint = yellow;
    switch (_layout) {
        case 0:
            _lamp = 240; _height = 33;
            nh_detail_window(242, 114, _t, 50);
            break;
        case 1:
            _lamp = 155; _height = 142; _tint = sea;
            for (var _i = 0;_i < 5;_i++) {
                var _pin = 121 + _i * 17;
                draw_set_color((floor(_t * 1.5) + _i) mod 5 == 0 ? sea : yellow);
                draw_rectangle(_flip?478 - _pin:_pin, 131, _flip?480 - _pin:_pin + 2, 132, false);
            }
            nh_glow(_flip?438:42, 56, 20, sea, .32);
            break;
        case 2:
            _lamp = 363; _height = 116; _tint = sea;
            draw_set_color(sea);
            for (var _i = -11;_i <= 11;_i++) {
                var _sx = (_flip?121:359) + _i;
                draw_point(_sx, 114 + round(4 * sin(_t * 5 + _i * .56)));
            }
            break;
        case 3:
            _lamp = 409; _height = 87;
            nh_detail_window(241, 106, _t, 35);
            break;
        case 4:
            _lamp = 155; _height = 46; _tint = rose;
            nh_detail_garden(_flip?136:344, 92, _t, 1);
            break;
        case 5:
            _lamp = 371; _height = 127; _tint = sea;
            nh_detail_garden(130, 105, _t, 3);
            nh_detail_garden(352, 123, _t + 1, 2);
            break;
        case 6:
            _lamp = 356; _height = 63; _tint = #55d6eb;
            for (var _i = 0;_i < 8;_i++) {
                var _sx = (_flip?102:334) + _i * 5;
                var _h = 3 + abs(round(9 * sin(_i * .64 + _t * 4)));
                draw_set_color(_i mod 2 == 0?sea:#83abdc);
                draw_rectangle(_sx, 67 - _h, _sx + 2, 67, false);
            }
            break;
        case 7:
            _lamp = 349; _height = 99;_tint = #98d4f6;
            nh_detail_frame(56 + floor(_t * 4) mod 8, 240 + 26 * sin(_t * .28), 114, 0.52);
            break;
    }
    nh_glow(_flip ? 480 - _lamp : _lamp, _height, 43, _tint, 0.27 + 0.04 * sin(_t * 3));
    // Flat woven rug pattern, keyed by address. This stays below the players.
    var _rx = 183 + (_site.door * 13 + _site.d * 19) mod 116;
    var _ry = 222 + (_site.door mod 3) * 3;
    var _edge = _site.d mod 2 == 0 ? #e0b566 : #68c7cd;
    draw_set_alpha(.46);
    draw_set_color(_site.door mod 2 == 0 ? #6a2631 : #2d4463);
    draw_rectangle(_rx - 63, _ry - 11, _rx + 63, _ry + 11, false);
    draw_set_color(_edge);
    draw_rectangle(_rx - 61, _ry - 9, _rx + 61, _ry + 9, true);
    for (var _i = -2;_i <= 2;_i++) {
        var _x = _rx + 21 * _i;
        draw_line(_x - 9, _ry, _x, _ry - 6);
        draw_line(_x, _ry - 6, _x + 9, _ry);
        draw_line(_x - 9, _ry, _x, _ry + 6);
        draw_line(_x, _ry + 6, _x + 9, _ry);
    }
    draw_set_alpha(1);
}

function nh_fixtures(_site, _up, _t) {
    var _style = (_site.d + _site.door * 3) mod 8;
    var _x = nh_floor_x(96), _y = nh_floor_y(138);
    var _steps = nh_floor_x(392);
    var _close = point_distance(px, py, 392, 158) <= 38;
    var _inspect = point_distance(px, py, 96, 168) <= 35;
    var _busker = !_up && _site.kind == "station" && (snap.weather == "heavy" || snap.weather == "storm");
    nh_contact(_steps, _y, 26, 6);
    nh_life_cell((_up?8:0) + _style, _steps, _y);
    nh_glow(_steps, _y - 20, 31, _close ? sea : yellow, _close ? 0.49 : 0.19);
    if (!_busker) {
        nh_contact(_x, _y, 23, 5);
        nh_life_cell(16 + _style, _x, _y);
        nh_life_cell(24 + (_up?_site.upperProp:_site.groundProp), _x, _y);
        var _yf = _y - 52 + round(sin(_t * 2) * 2);
        var _c = _inspect ? sea : yellow;
        draw_set_color(ink);
        draw_circle(_x, _yf, 4, false);
        draw_set_color(_c);
        draw_line(_x - 3, _yf, _x + 3, _yf);
        draw_line(_x, _yf - 3, _x, _yf + 3);
        nh_glow(_x, _yf, 16, _c, .37);
    }
    if (!_close) {
        // Tiny floor sign. The nearby contextual prompt uses the bound key.
        var _ly = _y - (_up ? 54 : 74);
        nh_box(_steps - 16, _ly, 32, 12, ink, slate);
        nh_center(_steps, _ly + 2, _up ? "1F  v" : "2F  ^", cream);
    }
    nh_center(240, 248, _up ? "v   DOWNSTAIRS   v" : "v   EXIT   v", #ffe98d);
}

function nh_door_activity(_d, _cx, _cy) {
    if (is_undefined(snap) || !variable_struct_exists(snap, "doors")) return;
    for (var _i = 0; _i < 6; _i++) {
        var _x = 120 + _i * 240 - _cx;
        if (_x < -50 || _x > 530) continue;
        var _y = 174 - _cy;
        var _count = snap.occupancy[_i];
        if (snap.doors[_i]) {
            draw_set_alpha(.5);
            draw_set_color(#1a113e);
            draw_rectangle(_x - 11, _y - 32, _x + 11, _y, false);
            draw_set_color(yellow);
            draw_line(_x - 11, _y - 31, _x - 11, _y);
            draw_set_color(cream);
            draw_triangle(_x - 11, _y, _x + 12, _y, _x + 21, _y + 8, false);
            draw_set_alpha(1);
            nh_glow(_x, _y, 27, yellow, .5);
        }
        if (_count > 0) {
            nh_box(_x + 17, _y - 48, 19, 11, ink, sea);
            nh_center(_x + 26, _y - 47, string(_count), sea);
        }
        if (abs(px - _cx - _x) <= 42 && py <= 213) {
            var _label = buildings[_d * 6 + _i].name;
            var _w = nh_len(_label) + 15;
            nh_box(_x - _w * .5, _y - 67, _w, 14, ink, yellow);
            nh_center(_x, _y - 64, _label, cream);
        }
    }
    // The two market passages open only for the evening shift.
    if (snap.minutes >= 1020 && snap.minutes < 1380) {
        for (var _k = 0; _k < 2; _k++) {
            var _wx = 240 + 960 * _k;
            var _x = _wx - _cx;
            if (_x < -42 || _x > 522) continue;
            nh_life_cell(40 + _d, _x, 175 - _cy);
            nh_glow(_x, 154 - _cy, 26, yellow, .26);
            if (abs(px - _wx) < 83) {
                nh_box(_x - 32, 114 - _cy, 64, 13, ink, yellow);
                nh_center(_x, 116 - _cy, "COURTYARD", yellow);
            }
        }
    }
}

function nh_job_detail(_p, _x, _y, _t) {
    if (_p.job == "musician") {
        var _step = floor(_t * 4) mod 2;
        nh_life_cell(37 + _step, _x + 9, _y - 7 + round(sin(_t * 3) * 3));
        nh_glow(_x + 11, _y - 36, 11, sea, .19);
    }
    if (_p.id > -500) return;
    switch (_p.job) {
        case "vendor":
            nh_life_cell(16 + _p.d, _x, _y + 3);
            nh_life_cell(24 + (_p.d mod 2 == 0 ? 2 : 4), _x, _y + 3);
            break;
        case "porter":
            nh_detail_frame(32 + abs(_p.id) mod 2, _x + 14, _y - 5, .93);
            break;
        case "diner":
            nh_steam(_x + 4, _y - 17, _t, #fff6cb);
            break;
    }
}

// All clients use the same deceleration curve and signal phases. At red the
// bumper waits just short of the crossing until the next cycle begins.
function nh_crossing(_d, _cx, _cy, _px, _py, _t) {
    if (!is_undefined(snap) && variable_struct_exists(snap, "signal")) {
        var _s = snap.signal == "green" ? 2 : (snap.signal == "amber" ? 1 : 0);
        for (var _i = 0; _i < 3; _i++) {
            var _wx = 240 + 480 * _i + 40;
            var _x = _wx - _cx;
            if (_x < -18 || _x > 498) continue;
            var _alpha = abs(_px - _wx) < 17 && _py >= 209 && _py < 265 ? .34 : 1;
            nh_life_cell(34 + _s, _x, 264 - _cy, _alpha);
            nh_glow(_x, 226 - _cy + _s * 8, 10, _s == 2 ? sea : (_s == 1 ? yellow : rose), .35 * _alpha);
        }
        _t = snap.tick / 30;
    }
    if (_d == 0 || _d == 1 || _d == 2 || _d == 6) {
        var _p = min(1, (_t mod 10) / 6);
        var _dist = _p * _p * (3 - 2 * _p);
        var _vehicle = 185 + 480 * _dist - _cx;
        for (var _i = -1; _i <= 2; _i++) {
            if ((_i + floor(_t / 10)) mod 2 != 0) continue;
            var _x = _vehicle + 480 * _i;
            if (_x < -48 || _x > 528) continue;
            var _fade = abs(_px - _cx - _x) < 60 && _py > 254 ? .34 : 1;
            nh_prop_cell(88 + _d, _x, 302 - _cy, 1, _fade);
            nh_glow(_x + 39, 282 - _cy, 22, yellow, .27 * _fade);
        }
    }
}
