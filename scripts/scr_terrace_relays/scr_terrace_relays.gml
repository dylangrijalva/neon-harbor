function nh_kind(_d, _inside) {
    if (_inside < 0) return "";
    if (_inside == 6) return "terrace";
    return districts[_d].doors[_inside mod 7];
}
function nh_junctions(_cx, _cy) {
    for (var _i = 1;_i <= 2;_i++) {
        var _x = _i * 480 - _cx, _y = 278 - _cy;
        if (_x < -42 || _x > 522) continue;
        var _near = abs(px - _i * 480) <= 66;
        for (var _j = -3;_j <= 3;_j++) {
            draw_set_alpha(.5);
            draw_set_color(#d2d2b8);
            draw_rectangle(_x + _j * 10 - 3, _y - 4, _x + _j * 10 + 2, _y + 11, false);
        }
        draw_set_alpha(1);
        if (_near) {
            var _pos = min(217, _y - 13);
            // Keep the crossing label off the approaching traveler.
            _x += px < _i * 480 ? 65 : -65;
            nh_box(_x - 42, _pos, 84, 15, ink, yellow);
            nh_center(_x, _pos + 3, "v   TO TERRACE   v", yellow);
        }
    }
}
function nh_relay(_d, _t) {
    var _lit = snap.lights[_d], _charge = snap.charge > 0;
    var _c = _lit?sea:(_charge?yellow:#a2c1d5);
    draw_set_color(#1a113e);
    draw_ellipse(222, 200, 258, 210, false);
    draw_set_color(#866240);
    draw_ellipse(223, 198, 257, 207, false);
    draw_set_color(#e0b566);
    draw_ellipse(224, 197, 256, 205, false);
    draw_set_color(#3f2f53);
    draw_ellipse(226, 198, 254, 204, false);
    for (var _i = 0;_i < 8;_i++) {
        var _x = round(240 + lengthdir_x(14, 45 * _i));
        var _y = round(201 + lengthdir_y(4, 45 * _i));
        draw_set_color(snap.lights[_i]?sea:#573452);
        draw_rectangle(_x - 1, _y - 1, _x + 1, _y + 1, false);
        // A live contact on each of the eight inlaid sockets on the floor.
        var _socket_x = 240 + round(lengthdir_x(35, 45 * _i));
        var _socket_y = 203 + round(lengthdir_y(12, 45 * _i));
        draw_set_color(snap.lights[_i] ? #86e3b6 : #3f2f53);
        draw_line(_socket_x - 2, _socket_y, _socket_x + 2, _socket_y);
        if (snap.lights[_i]) {
            draw_set_color(#ceffff);
            draw_point(_socket_x, _socket_y - 1);
        }
    }
    draw_set_color(#17254c);
    draw_rectangle(234, 185, 246, 200, false);
    draw_set_color(#774a45);
    draw_rectangle(235, 185, 244, 199, false);
    draw_set_color(yellow);
    draw_rectangle(237, 185, 239, 198, false);
    nh_box(230, 181, 21, 7, #c28952, ink);
    draw_set_color(#e0b566);
    draw_line(232, 182, 248, 182);
    draw_line(235, 196, 244, 196);
    draw_set_color(#573452);
    draw_line(232, 185, 248, 185);
    draw_line(235, 193, 244, 193);
    draw_set_color(_c);
    draw_point(233, 184);
    draw_point(247, 184);
    draw_line(240, 188, 240, 192);
    var _v = 173 + round(2 * sin(_t * 3));
    draw_set_color(ink);
    draw_triangle(231, _v, 240, _v - 11, 249, _v, false);
    draw_triangle(231, _v, 240, _v + 11, 249, _v, false);
    draw_set_color(_c);
    draw_triangle(233, _v, 240, _v - 9, 247, _v, false);
    draw_triangle(233, _v, 240, _v + 9, 247, _v, false);
    draw_set_color(cream);
    draw_triangle(235, _v, 240, _v - 8, 240, _v, false);
    draw_set_color(_lit ? #44a091 : (_charge ? #c28952 : #517b8b));
    draw_triangle(240, _v, 247, _v, 240, _v + 8, false);
    draw_set_color(#fff6cb);
    draw_line(235, _v, 241, _v);
    nh_glow(240, _v, 33 + round(4 * sin(_t * 2)), _c, _lit?.48:.17);
    if (_lit || _charge) {
        gpu_set_blendmode(bm_add);
        draw_set_color(_c);
        for (var _i = 0;_i < 20;_i++) {
            var _p = frac(_i * .371 + _t * .4);
            var _x = round(240 + sin(_p * 5 + _i) * (_p * 23 + 4));
            draw_set_alpha(1 - _p);
            var _lift = round(70 * _p);
            draw_line(_x, _v - 6 - _lift, _x, _v - 9 - _lift);
        }
        draw_set_alpha(1);
        gpu_set_blendmode(bm_normal);
    }
}
function nh_deck_lights(_d, _t) {
    // Local sources are drawn after the outside-light pass. They stay warm
    // when the windows, water and skyline turn cool after dusk.
    var _wave = .04 * sin(_t * 2.25);
    for (var _side = -1; _side <= 1; _side += 2) {
        nh_glow(240 + 55 * _side, 119, 25, #fca055, .28 + _wave);
        switch (_d) {
            case 0:
                for (var _k = 0; _k < 9; _k++) {
                    var _r = (_k + .5) / 10;
                    var _sx = round((_side < 0 ? 0 : 238) + 242 * _r);
                    var _sy = round((_side < 0 ? 30 : 38) - 7 * _r + 4 * _r * (1 - _r) * (_side < 0 ? 39 : 29));
                    nh_glow(_sx, _sy, 17, #ff864b, .36 + _wave);
                }
                break;
            case 1:
                nh_glow(380 + 43 * _side, 117, 34, #ff864b, .31 + .08 * sin(4.2 * _t + _side));
                break;
            case 2:
                nh_glow(_side < 0 ? 83 : 352, 68, 52, #f371c7, .17 + _wave);
                break;
            case 3:
                nh_glow(240 + 174 * _side, 127, 25, #fec367, .22 + _wave);
                break;
            case 4:
                nh_glow(_side < 0 ? 153 : 426, 88, 40, #68c7cd, .18 + _wave);
                break;
            case 5:
                nh_glow(_side < 0 ? 68 : 407, 99, 32, #fec367, .32 + _wave);
                break;
            case 6:
                nh_glow(240 + 183 * _side, 69, 30, #fec367, .26 + _wave);
                break;
            case 7:
                nh_glow(_side < 0 ? 142 : 330, 75, 29, #98d4f6, .19 + _wave);
                break;
        }
    }
    if (_d == 3) nh_glow(301, 24, 43, #fec367, .29 + .13 * sin(_t * 1.6));
}
function nh_terrace(_d, _t) {
    nh_backdrop(36 + _d, 0, 0);
    nh_snow_banks(_d, 6, 0, 0);
    nh_deck_lights(_d, _t);
    nh_contact(240, 204, 23, 7);
    nh_relay(_d, _t);
    nh_box(200, 95, 80, 14, ink, sea);
    nh_center(240, 98, "^   STREET   ^", sea);
    var _label = "RELAYS   " + string(snap.restored) + " / 8";
    if (snap.charge > 0)_label = "PULSE   " + string(snap.charge) + "s";
    nh_box(193, 46, 94, 16, ink, yellow);
    nh_center(240, 50, _label, yellow);
}
