// Fixed budgets, deterministic placement. Lanterns rise in the same phase for
// everyone in the district, even if they enter halfway through the festival.
function nh_festival(_cx, _cy, _tick) {
    var _t = _tick / 30;
    for (var _i = 0;_i < 18;_i++) {
        var _a = round((_i * 241 + 55) mod 1440 + sin(_t * .6 + _i * 2) * 9) - _cx;
        var _b = round(169 - ((_i * 83 + _t * (5 + _i mod 3)) mod 192)) - _cy;
        if (_a < -10 || _a > 490 || _b < -12)continue;
        var _col = _i mod 3 == 0?yellow:rose;
        draw_set_color(ink);
        draw_rectangle(_a - 3, _b - 5, _a + 3, _b + 5, false);
        draw_rectangle(_a - 4, _b - 3, _a + 4, _b + 3, false);
        draw_set_color(_col);
        draw_rectangle(_a - 3, _b - 3, _a + 3, _b + 3, false);
        draw_set_color(cream);
        draw_rectangle(_a - 2, _b - 2, _a - 1, _b + 1, false);
        draw_set_color(yellow);
        draw_line(_a - 2, _b - 4, _a + 2, _b - 4);
        draw_line(_a - 2, _b + 4, _a + 2, _b + 4);
        draw_set_color(#a3453b);
        draw_line(_a + 2, _b - 2, _a + 2, _b + 2);
        var _tail = round(2 * sin(_t * 5 + _i));
        draw_set_color(rose);
        draw_line(_a, _b + 5, _a + _tail, _b + 8);
        draw_set_color(yellow);
        draw_rectangle(_a + _tail - 1, _b + 8, _a + _tail + 1, _b + 9, false);
        nh_glow(_a, _b, 21, _col, .43 + .11 * sin(_t * 8 + _i));
    }
}
function nh_atmosphere(_d, _inside, _cx, _cy, _t, _weather) {
    var _out = _inside < 0 || _inside == 6;
    var _shelter = (_d == 4 || (_d == 6 && _inside == 6));
    if (!_out)return;
    if (_inside < 0 && !is_undefined(snap) && snap.event != "") nh_festival(_cx, _cy, snap.tick);
    if (_weather == "wind" || _weather == "storm" || _d == 5) {
        var _wind = _weather == "wind"?96:42;
        for (var _i = 0;_i < 10 + quality * 10;_i++) {
            var _u = round((_i * 153 + _t * (_wind + _i)) mod 510) - 16;
            var _v = round(10 + (_i * 113 + _t * 9) mod 270 + 6 * sin(_t * 3 + _i));
            draw_set_color(_i mod 2 == 0?#c2c760:#db995f);
            var _fold = round(2 * sin(_t * 7 + _i));
            draw_line(_u, _v, _u + 3, _v + _fold);
            draw_set_color(#798d58);
            draw_line(_u + 1, _v + 1, _u + 3, _v + _fold + 1);
        }
    }
    if (_shelter && rain_level > .2) {
        // Water dripping down from a skylight or an overhead pipe.
        for (var _i = 0;_i < 8;_i++) {
            var _a = (_i * 189 + 138) mod 480, _b = frac(_t * .54 + _i * .33);
            draw_set_alpha(.5);
            draw_set_color(#bae9df);
            if (_b < .68) draw_line(_a, 27 + round(300 * _b * _b), _a, 28 + round(300 * _b * _b + 9 * _b));
            else draw_ellipse(_a - round(11 * (_b - .68)), 166, _a + round(11 * (_b - .68)), 167, true);
        }
        draw_set_alpha(1);
    }
    if (quality == 0 || !shader_ok) {
        var _hour = is_undefined(snap)?18.8:snap.minutes / 60;
        draw_set_alpha(.13 + .12 * cos(_hour * pi / 12));
        draw_set_color(#2b2549);
        draw_rectangle(0, 0, 480, 270, false);
        draw_set_alpha(fog_level * .18 + cloud_level * .12);
        draw_set_color(#ccceff);
        draw_rectangle(0, 0, 480, 270, false);
        draw_set_alpha(1);
    }
}

// Sunlit silhouettes drift with the clock. Artificial light takes over at night.
function nh_cast_shadow(_x, _y, _minutes, _district) {
    if (quality == 0 || _district == 4 || _minutes < 348 || _minutes > 1140) return;
    var _offset = round(17 * sin((_minutes - 720) * pi / 815));
    var _sun = 1 - 0.76 * cloud_level;
    draw_set_color(#0c0e25);
    draw_set_alpha(.26 * _sun);
    draw_triangle(_x - 6, _y - 1, _x + 5, _y, _x + _offset, _y + 6, false);
    draw_ellipse(_x + _offset - 5, _y + 2, _x + _offset + 5, _y + 7, false);
    draw_set_alpha(1);
}

// Three nested contact bands retain an opaque core where an object meets
// the floor. These do not move with the sun or disappear in low quality.
function nh_contact(_x, _y, _rx, _ry) {
    draw_set_color(#1a113e);
    for (var _n = 0; _n < 3; _n++) {
        draw_set_alpha(.12 + .09 * _n);
        draw_ellipse(_x - _rx, _y - _ry, _x + _rx, _y + _ry, false);
        _rx = round(_rx * .79);
        _ry = max(1, _ry - 2);
    }
    draw_set_alpha(1);
}
