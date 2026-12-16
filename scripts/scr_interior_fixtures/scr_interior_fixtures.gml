// The server's interior IDs reserve 6 for the district terrace. Street doors
// and their upstairs rooms share an address in data/buildings.json.
function nh_address(_d, _inside) {
    return buildings[6 * _d + (_inside mod 7)];
}

function nh_life_cell(_n, _x, _y, _alpha = 1) {
    if (_x < -32 || _x > 512) return;
    draw_sprite_part_ext(spr_interior_props, 0, (_n mod 16) * 64, (_n div 16) * 72,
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
            break;
    }
    nh_window_boats(_t, _flip);
    nh_interior_machines(_t);
    nh_glow(_flip ? 480 - _lamp : _lamp, _height, 43, _tint, 0.27 + 0.04 * sin(_t * 3));
}

// The same nine-stitch design appears on a family's runner and clue chest.
// The six patterns in each district follow the addresses in buildings.json.
function nh_house_stitches(_site) {
    static _patterns = [
        // Moon patch, mandarin, three bowls, song, punched pass, antenna.
        ["...122...", "..12.....", ".12......", ".12...1..", ".122...1.", "..12221..", "...111..."],
        ["....1.22.", "....122..", "..11111..", ".1211111.", ".1111111.", ".1111111.", "..11111.."],
        ["1221.1221", ".11...11.", ".........", "...212...", "..11111..", "...111...", "...222..."],
        ["....1111.", "....1..1.", "....1..1.", "....1.22.", "..221.22.", ".222.....", ".22......"],
        ["111111111", "12....2.1", ".1....2..", "11.22.2.1", ".1....2..", "12....2.1", "111111111"],
        ["1...2...1", "..1.2.1..", "..1.2.1..", "1...2...1", "...111...", "...2.2...", "..1...1.."],
        // Clock hand, mended scarf, iron flower, coal, screw, rising water.
        ["...111...", "..1...1..", ".1.....1.", ".1..22.1.", ".1..2.21.", "..1...1..", "...111..."],
        ["..11111..", "..12221..", "...111...", "..21.21..", "..11.11..", "..22.22..", "..11.11.."],
        ["...111...", ".1112111.", ".1211121.", "..11111..", "....2.11.", ".11.221..", "..122...."],
        ["..11.....", ".1221.11.", "122221221", ".1111111.", "..22222..", "...121...", "....1...."],
        ["..11211..", ".1112111.", "...222...", "..1111...", "...2111..", "...122...", "....1...."],
        ["....21...", "...2111..", "..2.21.1.", "....21...", "11..21.11", "..11.11..", "11.....11"],
        // Orchid, night train, four notes, sunset, odd sock, key to room 7.
        [".11...11.", ".121.121.", "..11211..", "..12221..", "...111...", "....2.11.", "....211.."],
        [".11......", "12....1..", "12..11111", ".11.12121", "....11111", ".....2.2.", "...111111"],
        [".......11", ".....111.", ".1111.11.", ".1.1..1..", ".1.1.22..", "21.22....", "2........"],
        ["....2....", ".2.....2.", "...111...", "..11121..", ".1111111.", "222222222", "..11.11.."],
        ["....1111.", "....2222.", "....1.21.", "....1211.", "..111111.", ".2211111.", ".111111.."],
        [".11111...", "....1....", "...1.....", "..1...22.", ".....2..2", "11111122.", "1.1......"],
        // Cork float, tide radio, cracked bowl, anchor, beacon, dock crane.
        ["....1....", "...111...", "..12221..", "..11111..", "...111...", "11..2..11", "..11.11.."],
        [".1.....1.", "..1...1..", "111111111", "12.2.2211", "1.2.2.211", "111111111", ".1.....1."],
        ["..2...2..", "...2.2...", "111111111", ".1121111.", "..11211..", "...211...", "..11111.."],
        ["...121...", "...1.1...", "....1....", "..22122..", "1...1...1", ".11.1.11.", "...111..."],
        ["....2....", "22.111.22", "...121...", "..11111..", "...212...", "...111...", "..21112.."],
        ["...1.....", "..111....", ".11111111", "...2...1.", "...2...1.", "..121..22", "..121..1."],
        // Drain float, spore cap, phantom stop, raindrop, voltmeter, picnic pot.
        ["...111...", "..1.2.1..", ".1.22..1.", ".1.....1.", "..12221..", "1..111..1", ".11...11."],
        ["...111...", "..11211..", ".1211111.", "111112111", "...222...", "...222...", "..12221.."],
        ["..11111..", ".1222221.", ".12...21.", ".1222221.", ".11.1.11.", "..11111..", ".1.....1."],
        ["....1....", "...111...", "..11211..", ".1121111.", ".1211111.", ".1111111.", "..11111.."],
        ["...111...", "..1...1..", ".12.2.21.", "1....2..1", "1...2...1", "1..111..1", "111111111"],
        ["....2....", "..11111..", "..22222..", "211111111", "1.11221.1", ".1111111.", "...111..."],
        // Pressed leaf, dye swatches, fruit, spoon, sapling, cable car.
        ["......111", ".....1121", "...111211", "..111211.", "..11211..", ".1211....", "1........"],
        ["..11..22.", ".12..21..", ".21..12..", "..22..11.", "11..11...", "..22..22.", "111111111"],
        ["..11.21..", "...112...", "..1.2.1..", ".121.121.", ".111.111.", "..1...1..", "........."],
        ["......11.", ".....1211", "....1121.", "...1.11..", "..1......", ".2.......", "1........"],
        ["....2....", "...222...", "..21222..", "...222...", ".11.2.11.", "..11211..", "....1...."],
        [".....1111", "11111....", "....2....", "..11111..", ".1212121.", ".1111111.", "..22222.."],
        // Ticket fan, headphones, return stub, paired bowls, battery, jacket.
        ["...111...", ".1.121.1.", "12.121.21", "211121112", ".1121211.", "..11211..", "...222..."],
        ["...111...", "..1...1..", ".1.....1.", "12.....21", "122...221", "122...221", ".22...22."],
        ["111111111", "12...2.21", "1..1.2..1", ".111.2.1.", "1..1.2..1", "12...2.21", "111111111"],
        [".2....2..", "..2....2.", ".2....2..", "1111.1111", "1221.1221", ".11...11.", ".22...22."],
        ["...111...", "..12221..", "..12.21..", "..1.2.1..", "..12.21..", "..12221..", "..11111.."],
        ["..12.21..", ".1112111.", "112111211", "1.11211.1", "2.11211.2", "..11211..", "..22222.."],
        // Sunrise, brass ring, wind, microphone, receiver, floating glass.
        ["....1....", ".1.....1.", "...222...", "..22122..", "112222211", "....1....", "..11111.."],
        ["...111...", "..12221..", ".12...21.", ".12...21.", ".11...11.", "..11111..", "...222..."],
        [".....111.", ".......21", "11111111.", ".........", "..222222.", "......221", ".....111."],
        ["...222...", "..12121..", "..11211..", "...111...", ".2..1..2.", "..22222..", "....1...."],
        ["1.......1", ".1.....1.", "..12221..", "..21112..", ".1222221.", ".1111121.", "..1...1.."],
        ["...111...", "..12..1..", ".12...21.", ".1...221.", "..12221..", "...111...", "....2...."]
    ];
    return _patterns[_site.d * 6 + _site.door];
}

function nh_stitch(_tile, _x, _y, _thread, _trim, _width = 1) {
    for (var _j = 0; _j < 7; _j++) {
        for (var _i = 0; _i < 9; _i++) {
            var _n = string_ord_at(_tile[_j], _i + 1);
            if (_n == 46) continue;
            draw_set_color(_n == 49 ? _thread : _trim);
            var _left = _x + (_i - 4) * _width;
            draw_rectangle(_left, _y + _j - 3, _left + _width - 1, _y + _j - 3, false);
        }
    }
}

function nh_house_runner(_runner) {
    // One frame per address, with the upstairs set immediately after it.
    var _frame = floor(_runner.image_index);
    var _site = buildings[_frame mod array_length(buildings)];
    var _up = _frame >= array_length(buildings);
    var _tile = nh_house_stitches(_site);
    // A 2:1 stitch on the floor matches a square on a vertical cabinet face.
    static _cloth = [(#6a2631), #532f19, #38275d, #2d4463, #1d3738, #2f4b35, #17254c, #47366c];
    static _trim = [(#ff864b), #db995f, #f89ba5, #68c7cd, #86c6b6, #a4b870, #83abdc, #b5aefc];
    var _d = _site.d;
    var _edge = _trim[_d], _thread = _up ? #e0b566 : #ffd4a7;
    var _w = 61 + 6 * (_site.door mod 3);
    var _x = _runner.x, _y = _runner.y;
    draw_set_alpha(.67);
    draw_set_color(ink);
    draw_rectangle(_x - _w, _y - 10, _x + _w, _y + 11, false);
    draw_set_color(_cloth[_d]);
    draw_rectangle(_x - _w, _y - 10, _x + _w, _y + 9, false);
    draw_set_alpha(.53);
    draw_set_color(_edge);
    draw_rectangle(_x - _w + 2, _y - 8, _x + _w - 2, _y + 7, true);
    for (var _side = -1; _side <= 1; _side += 2) {
        var _end = _x + _side * _w;
        draw_set_color(_thread);
        for (var _i = -8; _i <= 8; _i += 3) draw_line(_end, _y + _i, _end + _side * 3, _y + _i);
        nh_stitch(_tile, _x + _side * (_w - 18), _y, _thread, _edge, 2);
    }
    draw_set_color(_edge);
    for (var _i = -2; _i <= 2; _i++) {
        var _u = _x + 12 * _i;
        draw_line(_u - 6, _y, _u, _y - 4);
        draw_line(_u, _y - 4, _u + 6, _y);
        draw_line(_u - 6, _y, _u, _y + 4);
        draw_line(_u, _y + 4, _u + 6, _y);
    }
    draw_set_alpha(1);
}

function nh_draw_staircase(_stair, _site, _up, _close) {
    var _x = _stair.x, _y = _stair.y;
    var _label_y = _y - (_up ? 54 : 74);
    var _light = _close ? sea : yellow;
    if (_stair.image_index == 16) {
        // Flat threshold. Keep the painted stairs and machine fronts unobscured.
        _label_y = _y - nh_floor_y(158) + (_site.kind == "hotel" ? 102 : nh_floor_y(138) - 10);
        draw_set_color(ink);
        draw_rectangle(_x - 21, _y - 5, _x + 21, _y + 4, false);
        draw_set_color(#2d4463);
        draw_rectangle(_x - 20, _y - 4, _x + 20, _y + 3, false);
        draw_set_color(_light);
        for (var _k = -1; _k <= 1; _k++) {
            var _u = _x + 12 * _k;
            draw_line(_u - 4, _y + 1, _u, _y - 2);
            draw_line(_u, _y - 2, _u + 4, _y + 1);
        }
        nh_glow(_x, _y, 21, _light, _close ? .41 : .13);
    } else {
        nh_contact(_x, _y, 26, 6);
        draw_sprite(_stair.sprite_index, _stair.image_index, _x, _y);
        nh_glow(_x, _y - 20, 31, _light, _close ? .49 : .19);
    }
    if (!_close) {
        nh_box(_x - 16, _label_y, 32, 12, ink, slate);
        nh_center(_x, _label_y + 2, _up ? "1F  v" : "2F  ^", cream);
    }
}

function nh_draw_clue(_display, _inspect, _t) {
    var _x = _display.x, _y = _display.y;
    nh_contact(_x, _y, 23, 5);
    // Keep translucent props separate until the scene's final palette pass.
    var _frame = floor(_display.image_index);
    var _site = buildings[_frame mod array_length(buildings)];
    var _up = _frame >= array_length(buildings);
    nh_life_cell(16 + (_site.d + _site.door * 3) mod 8, _x, _y);
    nh_life_cell(24 + (_up ? _site.upperProp : _site.groundProp), _x, _y);
    nh_inlay(_x - 6, _y - 16, 13, 11, ink, 2);
    nh_stitch(nh_house_stitches(_site), _x, _y - 11, #e0b566, sea);
    var _yf = _y - 52 + round(sin(_t * 2) * 2);
    var _c = _inspect ? sea : yellow;
    draw_set_color(ink);
    draw_circle(_x, _yf, 4, false);
    draw_set_color(_c);
    draw_line(_x - 3, _yf, _x + 3, _yf);
    draw_line(_x, _yf - 3, _x, _yf + 3);
    nh_glow(_x, _yf, 16, _c, .37);
}

function nh_fixtures(_site, _up, _t) {
    // Server interaction radii use logical floor coordinates. The native
    // instances are projected positions and can be moved in the room editor.
    var _close = point_distance(px, py, 392, 158) <= 38;
    var _inspect = point_distance(px, py, 96, 168) <= 35;
    var _busker = !_up && _site.kind == "station" && (snap.weather == "heavy" || snap.weather == "storm");
    var _runners = nh_room_instances(obj_house_runner);
    for (var _i = 0; _i < array_length(_runners); _i++) nh_house_runner(_runners[_i]);

    var _stairs = nh_room_instances(obj_staircase);
    for (var _i = 0; _i < array_length(_stairs); _i++) nh_draw_staircase(_stairs[_i], _site, _up, _close);

    if (!_busker) {
        var _displays = nh_room_instances(obj_clue_display);
        for (var _i = 0; _i < array_length(_displays); _i++) nh_draw_clue(_displays[_i], _inspect, _t);
    }
    var _exits = nh_room_instances(obj_room_exit);
    for (var _i = 0; _i < array_length(_exits); _i++) {
        var _sign = _exits[_i];
        var _label = _sign.image_index == 1 ? "v   DOWNSTAIRS   v" : "v   EXIT   v";
        var _w = nh_len(_label) + 16;
        nh_box(_sign.x - _w * .5, _sign.y, _w, 14, ink, #866240);
        nh_center(_sign.x, _sign.y + 2, _label, #ffe98d);
    }
}

function nh_door_activity(_d, _cx, _cy) {
    if (is_undefined(snap) || !variable_struct_exists(snap, "doors")) return;
    var _doors = nh_room_instances(obj_street_door);
    for (var _n = 0; _n < array_length(_doors); _n++) {
        var _door = _doors[_n];
        var _i = _door.image_index mod 6;
        var _x = _door.x - _cx, _y = _door.y - _cy;
        if (_x < -50 || _x > 530) continue;
        var _count = snap.occupancy[_i];
        if (snap.doors[_i]) {
            // Occupied entrances open onto a lit sill and a recessed landing.
            draw_set_color(ink);
            draw_rectangle(_x - 12, _y - 43, _x + 12, _y - 6, false);
            draw_set_color(#3f2f53);
            draw_rectangle(_x - 10, _y - 41, _x + 8, _y - 13, false);
            for (var _j = 0; _j < 4; _j++) {
                draw_set_color(_j == 3 ? #e0b566 : #91725d);
                draw_rectangle(_x - 10, _y - 16 + 3 * _j, _x + 10, _y - 15 + 3 * _j, false);
            }
            draw_set_color(yellow);
            draw_line(_x - 11, _y - 41, _x - 11, _y - 6);
            for (var _j = 0; _j < 16; _j++) {
                draw_set_alpha(.37 - .02 * _j);
                draw_line(_x - 10 + (_j div 3), _y - 5 + _j, _x + 10 + _j, _y - 5 + _j);
            }
            draw_set_alpha(1);
            nh_glow(_x, _y, 27, yellow, .48);
        }
        if (_count > 0) {
            nh_box(_x + 17, _y - 48, 19, 11, ink, sea);
            nh_center(_x + 26, _y - 47, string(_count), sea);
        }
        if (abs(px - _door.x) <= 42 && py <= _door.y + 39) {
            var _label = buildings[_d * 6 + _i].name;
            var _w = nh_len(_label) + 15;
            // Allow for a raised canopy with a plate above it. At 2× the
            // name stays at screen scale and the world sign is magnified.
            var _sign = _y - (zoom == 1 ? 73 : 67);
            nh_box(_x - (_w div 2), _sign, _w, 14, ink, yellow);
            nh_center(_x, _sign + 3, _label, cream);
        }
    }
    // The two market passages open only for the evening shift.
    if (snap.minutes >= 1020 && snap.minutes < 1380) {
        var _gates = nh_room_instances(obj_courtyard_gate);
        for (var _k = 0; _k < array_length(_gates); _k++) {
            var _gate = _gates[_k];
            var _x = _gate.x - _cx, _y = _gate.y - _cy;
            if (_x < -42 || _x > 522) continue;
            nh_street_sprite(_gate, _cx, _cy);
            nh_glow(_x, _y - 21, 26, yellow, .26);
            if (abs(px - _gate.x) < 83) {
                var _sy = _y - (zoom == 1 ? 74 : 68);
                nh_box(_x - 32, _sy, 64, 13, ink, yellow);
                nh_center(_x, _sy + 2, "COURTYARD", yellow);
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
            // Leave the vendor's face and hands clear of the display.
            var _case = _x + (_p.sx > 1390 ? -25 : 25);
            nh_contact(_case, _y + 10, 21, 5);
            nh_life_cell(16 + _p.d, _case, _y + 10);
            nh_life_cell(24 + (_p.d mod 2 == 0 ? 2 : 4), _case, _y + 10);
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
function nh_crossing(_cx, _cy, _px, _py, _t) {
    if (!is_undefined(snap) && variable_struct_exists(snap, "signal")) {
        var _s = snap.signal == "green" ? 2 : (snap.signal == "amber" ? 1 : 0);
        var _signals = nh_room_instances(obj_traffic_signal);
        for (var _i = 0; _i < array_length(_signals); _i++) {
            var _signal = _signals[_i];
            var _x = _signal.x - _cx, _y = _signal.y - _cy;
            if (_x < -18 || _x > 498) continue;
            var _alpha = abs(_px - _signal.x) < 17 && _py >= _signal.y - 55 && _py <= _signal.y ? .34 : 1;
            nh_life_cell(34 + _s, _x, _y, _alpha);
            nh_glow(_x, _y - 38 + _s * 8, 10, _s == 2 ? sea : (_s == 1 ? yellow : rose), .35 * _alpha);
        }
        _t = snap.tick / 30;
    }
    var _cars = nh_room_instances(obj_traffic);
    var _p = min(1, (_t mod 10) / 6);
    var _travel = 480 * _p * _p * (3 - 2 * _p);
    for (var _i = 0; _i < array_length(_cars); _i++) {
        var _car = _cars[_i];
        var _world_x = _car.x + _travel;
        // Alternate departures. In the opposite phase the easternmost
        // car enters from the west, one street-width behind its room anchor.
        var _west = (_i + floor(_t / 10)) mod 2 != 0;
        var _x = _world_x - _cx - (_west ? 1440 : 0), _y = _car.y - _cy;
        if (_x < -48 || _x > 528) continue;
        var _fade = abs(_px - _cx - _x) < 60 && _py > _car.y - 48 ? .34 : 1;
        draw_sprite_ext(_car.sprite_index, _car.image_index, round(_x), _y, 1, 1, 0, c_white, _fade);
        nh_glow(_x + 39, _y - 20, 22, yellow, .27 * _fade);
    }
}
