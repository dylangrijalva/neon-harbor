// Snapshots and the native gallery use the same exposure targets. Snow
// follows the server's blend directly so a late arrival sees the same banks.
function nh_rain_strength(_sky) {
    switch (_sky) {
        case "storm": return 1;
        case "heavy": return .86;
        case "rain": return .47;
        case "drizzle": return .21;
    }
    return 0;
}

function nh_weather_update(_now, _next, _blend, _instant = false) {
    var _rain = lerp(nh_rain_strength(_now), nh_rain_strength(_next), _blend);
    snow_level = lerp(_now == "snow", _next == "snow", _blend);
    var _cloud = lerp(_now == "overcast", _next == "overcast", _blend) + .8 * snow_level;
    var _mist = lerp(_now == "fog", _next == "fog", _blend) + .35 * snow_level;
    cloud_level = lerp(cloud_level, _cloud, _instant ? 1 : min(1, elapsed * 1.2));
    rain_level = lerp(rain_level, _rain, _instant ? 1 : min(1, elapsed * 1.5));
    wet_level = lerp(wet_level, _rain > 0, _instant ? 1 : min(1, elapsed * .33));
    fog_level = lerp(fog_level, _mist, _instant ? 1 : min(1, elapsed * .5));
}

// Each row of the weather atlas has eight frames on the same native grid.
function nh_weather_frame(_row, _frame, _x, _y, _opacity = 1) {
    if (_x < -12 || _x >= 492 || _y < -16 || _y >= 286) return;
    draw_sprite_part_ext(spr_weather_particles, 0, 24 * (_frame mod 8), 32 * _row, 24, 32,
        round(_x) - 12, round(_y) - 16, 1, 1, c_white, _opacity);
}

// Underground City and the covered platform at Central keep out precipitation.
function nh_sky_exposed(_district, _room) {
    return _district != 4 && (_room < 0 || _room == 13 || (_room == 6 && _district != 6));
}

// World-space seeds keep flakes on the same trajectory when the camera pans.
// The wrap lies outside the viewport even at maximum gust and camera offset.
function nh_snowfall(_district, _cx, _cy, _near) {
    var _count = _near ? 18 + 14 * quality : 44 + 36 * quality;
    var _time = max(0, cast_time);
    var _gust = sin(_time * .73) * (_near ? 13 : 6);
    for (var _i = 0; _i < _count; _i++) {
        var _seed = _i + 89 * _district + (_near ? 193 : 0);
        var _speed = (_near ? 29 : 13) + (_seed mod 11);
        var _drift = _time * ((_near ? 12 : 5) + (_seed mod 5)) + _gust;
        var _sway = sin(_time * 1.4 + _seed * 7.1) * (_near ? 7 : 4);
        var _x = ((_seed * 239 + _drift + 1632 - _cx) mod 544) - 32 + _sway;
        var _y = ((_seed * 87 + _i * _i * 11 + _time * _speed) mod 347) - 12 - _cy;
        var _frame = _seed mod 2;
        if (_near) {
            _frame = _i mod 5 == 0 ? 4 + (floor(_time * 3) + _i) mod 4 : 2 + _frame;
        }
        nh_weather_frame(7, _frame, _x, _y, snow_level * (_near ? .92 : .64));
    }
}

// Snow rests on horizontal edges behind the cast. Keep door signs, the
// crossing and the relay clear. Each ledge catches its own pattern of snow.
function nh_snow_banks(_district, _room, _cx, _cy) {
    if (snow_level <= 0 || !nh_sky_exposed(_district, _room)) return;
    var _cover = snow_level * snow_level;
    if (_room == 6 || _room == 13) {
        for (var _i = 0; _i < 22; _i++) {
            var _x = 9 + _i * 22;
            if (abs(_x - 240) < 66) continue;
            var _shape = (_district + _i * 3) mod 8;
            nh_weather_frame(8, _shape, _x, _room == 13 ? 55 : 154, _cover * .88);
            nh_weather_frame(8, 7 - _shape, _x, 252 + (_i mod 3), _cover * .75);
        }
    } else {
        for (var _bay = 0; _bay < 6; _bay++) {
            var _door = 120 + 240 * _bay - _cx;
            if (_door < -120 || _door > 600) continue;
            var _plan = frontages[_district * 6 + _bay];
            for (var _offset = -_plan[0] + 12; _offset < _plan[1] - 6; _offset += 19) {
                var _shape = (_district * 3 + _bay + 120 + _offset) mod 8;
                var _x = _door + _offset;
                if (abs(_offset) > 48) {
                    nh_weather_frame(8, _shape, _x, _plan[2] - 5 - _cy, _cover);
                    nh_weather_frame(8, 7 - _shape, _x, 178 - _cy, _cover * .88);
                }
                nh_weather_frame(8, _shape, _x, 292 - _cy, _cover * .84);
            }
        }
    }
    nh_snowfall(_district, _cx, _cy, false);
}
// Fixed budgets, deterministic placement. Lanterns rise in the same phase for
// everyone in the district, even if they enter halfway through the festival.
function nh_festival(_cx, _cy, _tick) {
    var _t = _tick / 30;
    for (var _i = 0;_i < 18;_i++) {
        var _a = round((_i * 241 + 55) mod 1440 + sin(_t * .6 + _i * 2) * 9) - _cx;
        var _b = round(169 - ((_i * 83 + _t * (5 + _i mod 3)) mod 192)) - _cy;
        if (_a < -10 || _a > 490 || _b < -12)continue;
        var _col = _i mod 3 == 0?yellow:rose;
        nh_weather_frame(1, floor(_t * 5) + _i, _a, _b);
        nh_glow(_a, _b, 21, _col, .43 + .11 * sin(_t * 8 + _i));
    }
}
function nh_atmosphere(_d, _inside, _cx, _cy, _t, _weather) {
    var _out = _inside < 0 || _inside == 6 || _inside == 13;
    var _shelter = !nh_sky_exposed(_d, _inside);
    if (!_out)return;
    if (!_shelter && snow_level > 0) nh_snowfall(_d, _cx, _cy, true);
    if (_inside < 0 && !is_undefined(snap) && snap.event != "") nh_festival(_cx, _cy, snap.tick);
    if (_weather == "wind" || _weather == "storm" || _d == 5) {
        var _wind = _weather == "wind"?96:42;
        for (var _i = 0;_i < 10 + quality * 10;_i++) {
            var _u = round((_i * 153 + _t * (_wind + _i)) mod 510) - 16;
            var _v = round(10 + (_i * 113 + _t * 9) mod 270 + 6 * sin(_t * 3 + _i));
            nh_weather_frame(2, floor(_t * 8) + _i, _u, _v);
        }
    }
    if (_shelter && rain_level > .2) {
        // Water dripping down from a skylight or an overhead pipe.
        for (var _i = 0;_i < 8;_i++) {
            var _a = (_i * 189 + 1098 - _cx) mod 480, _b = frac(_t * .54 + _i * .33);
            draw_set_alpha(.5);
            draw_set_color(#bae9df);
            if (_b < .68) draw_line(_a, 27 + round(300 * _b * _b), _a, 28 + round(300 * _b * _b + 9 * _b));
            else draw_ellipse(_a - round(11 * (_b - .68)), 166, _a + round(11 * (_b - .68)), 167, true);
        }
        draw_set_alpha(1);
    }
    if (!shader_ok) {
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
    // Draw one shadow span per row to avoid overlapping alpha seams.
    for (var _j = 0; _j <= 8; _j++) {
        var _foot = _x + round(_offset * _j / 8);
        var _w = _j < 2 ? 6 : (_j < 7 ? 5 : 3);
        draw_line(_foot - _w, _y + _j, _foot + _w, _y + _j);
    }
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
