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
    }
    draw_set_color(#17254c);
    draw_rectangle(234, 185, 246, 200, false);
    draw_set_color(#774a45);
    draw_rectangle(235, 185, 244, 199, false);
    draw_set_color(yellow);
    draw_rectangle(237, 185, 239, 198, false);
    nh_box(230, 181, 21, 7, #c28952, ink);
    var _v = 173 + round(2 * sin(_t * 3));
    draw_set_color(ink);
    draw_triangle(231, _v, 240, _v - 11, 249, _v, false);
    draw_triangle(231, _v, 240, _v + 11, 249, _v, false);
    draw_set_color(_c);
    draw_triangle(233, _v, 240, _v - 9, 247, _v, false);
    draw_triangle(233, _v, 240, _v + 9, 247, _v, false);
    draw_set_color(cream);
    draw_triangle(235, _v, 240, _v - 8, 240, _v, false);
    nh_glow(240, _v, 35 + 4 * sin(_t * 2), _c, _lit?0.75:.22);
    if (_lit || _charge) {
        gpu_set_blendmode(bm_add);
        draw_set_color(_c);
        for (var _i = 0;_i < 20;_i++) {
            var _p = frac(_i * .371 + _t * .4);
            var _x = round(240 + sin(_p * 5 + _i) * (_p * 23 + 4));
            draw_set_alpha(1 - _p);
            draw_line(_x, _v - 6 - 70 * _p, _x, _v - 9 - 70 * _p);
        }
        draw_set_alpha(1);
        gpu_set_blendmode(bm_normal);
    }
}
function nh_terrace(_d, _t) {
    nh_backdrop(36 + _d, 0, 0);
    nh_contact(240, 204, 23, 7);
    nh_relay(_d, _t);
    nh_box(200, 95, 80, 14, ink, sea);
    nh_center(240, 98, "^   STREET   ^", sea);
    var _label = "RELAYS   " + string(snap.restored) + " / 8";
    if (snap.charge > 0)_label = "PULSE   " + string(snap.charge) + "s";
    nh_box(193, 46, 94, 16, ink, yellow);
    nh_center(240, 50, _label, yellow);
}
