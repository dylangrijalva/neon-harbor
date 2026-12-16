// Continuous street panoramas share the collision threshold at world y=174.
function nh_init_world() {
    cast_time = -1;
    frontages = nh_frontages();
    nh_init_tilemaps();
    interiors = {station: 24, ramen: 25, shop: 26, apartment: 27, arcade: 28, hotel: 29, laundry: 30, workshop: 31, cafe: 32, library: 33, greenhouse: 34, hidden: 35};
    u_time = shader_get_uniform(sh_environment_lighting, "u_time");
    u_place = shader_get_uniform(sh_environment_lighting, "u_place");
    u_air = shader_get_uniform(sh_environment_lighting, "u_air");
    shader_ok = shaders_are_supported() && shader_is_compiled(sh_environment_lighting);
    loaded = 0;
    rain_level = 0.65;
    snow_level = 0;
    fog_level = 0;
    wet_level = 0.8;
    if (test_mode != "") show_debug_message("SHADER " + string(shader_ok));
}
function nh_backdrop(_index, _x, _y, _flip = false) {
    draw_tilemap(scenery_map, _x, _y);
    nh_backdrop_light(hero.d, 0, 0, clock_s, _index, _flip);

}
function nh_glow(_x, _y, _r, _c, _intensity) {
    if (quality == 0 || _x < -_r || _x > 480 + _r) return;
    gpu_set_blendmode(bm_add);
    draw_set_alpha(_intensity);
    draw_circle_color(round(_x), round(_y), _r, _c, c_black, false);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}
function nh_steam(_x, _y, _t, _color) {
    draw_set_color(_color);
    for (var _i = 0;_i < 9;_i++) {
        var _r = frac(_t * .51 + _i / 9);
        var _l = round(_x + sin(_r * 8 + _t * 2) * 4 + _r * 6), _b = round(_y - 36 * _r);
        nh_weather_frame(5, floor(_r * 8), _l, _b, .39 * (1 - _r));
    }
    draw_set_alpha(1);
}
// Resolve the pavement before compositing people. Otherwise a puddle can
// reflect a shop right through an actor, a passing cab or a foreground rail.
function nh_backdrop_light(_d, _cx, _cy, _t, _plate, _flip = false) {
    if (!shader_ok || !surface_exists(surface)) return;
    if (!surface_exists(ink_surface)) ink_surface = surface_create(480, 270);
    if (!surface_exists(ink_surface)) return;
    surface_reset_target();
    surface_set_target(ink_surface);
    gpu_set_blendenable(false);
    shader_set(sh_environment_lighting);
    shader_set_uniform_f(u_time, _t, is_undefined(snap) ? 18.8 : snap.minutes / 60, wet_level, quality);
    shader_set_uniform_f(u_place, _cx, _cy, _d, _flip ? 1 : 0);
    shader_set_uniform_f(u_air, cloud_level, 1, rain_level, _plate);
    draw_surface(surface, 0, 0);
    shader_reset();
    surface_reset_target();
    surface_set_target(surface);
    draw_surface(ink_surface, 0, 0);
    gpu_set_blendenable(true);
}

function nh_street(_d, _cx, _cy, _t, _weather) {
    var _first = clamp(floor(_cx / 480), 0, 2), _last = clamp(floor((_cx + 479) / 480), 0, 2);
    loaded = 1;
    draw_tilemap(scenery_map, -_cx, -_cy);
    nh_gates(_d, _cx, _cy, _t);
    nh_backdrop_light(_d, _cx, _cy, _t, 1);
    nh_snow_banks(_d, -1, _cx, _cy);
    for (var _k = _first;_k <= _last;_k++) {
        var _base = _k * 480 - _cx;
        nh_contact(_base + 240, 269 - _cy, 32, 6);
        nh_contact(nh_lamp_x(_d, _k) - _cx, 306 - _cy, 10, 5);
    }
    for (var _k = 0;_k < 6;_k++) {
        var _a = 120 + 240 * _k - _cx;
        if (_a < -116 || _a > 596) continue;
        var _shop = districts[_d].doors[_k];
        var _night = is_undefined(snap) ? .65 : clamp(.54 + cos(snap.minutes * pi / 720), 0, 1);
        if (_d == 4) _night = 1;
        var _pulse = .04 + .115 * _night + .015 * sin(_t * 2 + _k);
        if (!reduce_flash && sin(_t * 14 + _k) > .91) _pulse -= .05;
        var _col = (_shop == "arcade" || _d == 2)?#f371c7:((_shop == "laundry" || _d == 4)?#55d6eb:#fca055);
        nh_glow(_a, 98 - _cy, 65, _col, _pulse);
        nh_glow(_a, 172 - _cy, 39, _col, _pulse + .06);
        if (_shop == "ramen" || _shop == "workshop" || _shop == "cafe") nh_steam(_a - 50, 142 - _cy, _t, _d == 1?#e6ab7f:#fff6cb);
        if (_shop == "workshop") {
            for (var _i = 0;_i < 8;_i++) {
                var _r = frac(_t + _i * .015);
                draw_set_color(#fca055);
                if (_r < .5) draw_point(round(_a - 53 + _r * (13 + _i * 4)), round(140 - _cy - _r * (31 + _i * 6) + 144 * _r * _r));
            }
        }
    }
    if (!is_undefined(hero))nh_junctions(_cx, _cy);
    nh_props(_d, _cx, _cy, _t, false, _weather, px, py);
    if (!is_undefined(snap)) for (var _i = 0;_i < array_length(snap.drops);_i++) {
        var _drop = snap.drops[_i], _a = round(_drop.x) - _cx, _b = round(_drop.y) - _cy;
        var _spin = floor(_t * 9 + _i) mod 8;

        nh_contact(_a, _b, 6, 2);
        _b += round(2 * sin(_t * 3)) - 7;
        nh_glow(_a, _b, 13, #ffe98d, .45);
        nh_weather_frame(0, _spin, _a, _b);
    }
}
function nh_particles(_d, _t, _cy, _shelter) {
    var _n = _shelter?0:round((quality + 1) * 70 * rain_level);
    for (var _i = 0;_i < _n;_i++) {
        var _x = floor(((_i * 991.7 + 1000 - _t * 46) mod 520 + 520) mod 520) - 20;
        var _y = floor((_i * 411.1 + _t * (160 + (_i mod 7) * 18)) mod 294) - 14;
        nh_weather_frame(3, _i, _x, _y, .24 + (_i mod 3) * .1);
        if (_i mod 4 == 0) {
            var _r = frac(_t * 1.9 + _i * .013);
            var _sy = 181 + (_i * 47 mod 126) - _cy;

            var _sx = (_i * 213 + floor(_t * 1.9 + _i * .013) * 43) mod 480;
            // Splash rings stay on the same world tile during a camera pan.
            _sx = (_sx + 480 - (round(cx) mod 480)) mod 480;
            nh_weather_frame(4, floor(_r * 8), _sx, _sy, .57 * (1 - _r));
        }
    }
    for (var _i = 0;_i < (quality + 1) * 12;_i++) {
        var _alpha = .38 + .31 * sin(_i + _t * 2);
        var _x = round((_i * 131 + _t * (_d == 5?22:9)) mod 480), _y = round((_i * 233 + _t * 6 + 8 * sin(_i + _t) + 30) mod 270);
        nh_weather_frame(_d == 5 ? 2 : 6, floor(_t * 6) + _i, _x, _y, _alpha);
    }
    draw_set_alpha(1);
}
function nh_people(_cx, _cy) {
    // Ease the shared room clock between snapshots, preserving a common beat.
    var _server_time = snap.tick / 30;
    if (abs(cast_time - _server_time) > .25) cast_time = _server_time;
    else cast_time = lerp(cast_time + elapsed, _server_time, min(1, elapsed * 5));
    array_sort(roster, function(_a, _b) {
        return sign(_a.sy - _b.sy);
    });
    for (var _i = 0;_i < array_length(roster);_i++) {
        var _p = roster[_i], _x = round(_p.sx) - _cx, _y = round(_p.sy) - _cy;
        if (_x < -30 || _x > 510)continue;
        var _indoor = hero.inside >= 0 && hero.inside != 6;
        var _local = _p.id < 0;
        if (_indoor && (!_local || _p.job == "musician" || _p.job == "resident")) {
            _y = nh_floor_y(_y);
            _x = nh_floor_x(_x);
        }
        var _moving = _p.dx != 0 || _p.dy != 0;
        var _pose = _p.emote != ""?_p.emote:(_moving?(_p.sprint?"run":"walk"):"idle");
        if (_moving && _p.turn_end > clock_s) _pose = "turn";
        if (_local && _pose == "idle" && rain_level > .4 && hero.inside < 0 && hero.d != 4) _pose = "umbrella";
        if (hero.inside >= 0 && hero.inside < 6 && _local && _p.job != "musician") {
            nh_host(nh_kind(hero.d, hero.inside), _p, _pose, cast_time);
            continue;
        }
        if (_local && _p.job == "resident") {
            _x = nh_resident_x(_x);
            _y = nh_floor_y(138) - 2;
        }
        if (hero.inside < 0 || hero.inside == 6)nh_cast_shadow(_x, _y, snap.minutes, hero.d);
        if (_local) {
            nh_cast_actor(_p, _x, _y, _pose, cast_time);
            nh_job_detail(_p, _x, _y, cast_time);
        } else {
            var _synced = _p.emote != "";
            var _phase = _pose == "shuffle"?clock_s - _p.shuffle_at:(_synced?snap.tick / 30:clock_s + abs(_p.id) * .317);
            nh_actor(_x, _y, _p.look, _p.dir, _pose, _phase);
        }
        // Cast members time their own phone use. For the player rig the
        // screen follows the near hand, hidden on the three rear views.
        if (_pose == "phone" && (!_local || !nh_cast_has_motion(_p))) {
            var _view = (round(_p.dir / 45) + 10) mod 8;
            var _side = min(_view, 8 - _view);
            if (_side < 3) {
                var _screen = (2 * _side - 3) * (_view > 4 ? -1 : 1) - 1;
                nh_glow(_x + _screen, _y - 21, 10, #55d6eb, .20);
            }
        }
        if (_p.id == my_id)nh_glow(_x, _y - 17, 26, #fca055, .085);
    }
}
function nh_scene() {
    var _menu = is_undefined(hero), _d = _menu?6:hero.d, _in = _menu?-1:hero.inside;
    var _cx = round(cx), _cy = round(cy), _t = clock_s;
    var _weather = _menu?"rain":snap.weather;
    if (!surface_exists(surface)) surface = surface_create(480, 270);
    if (surface_exists(surface)) surface_set_target(surface);
    draw_clear(#1a113e);
    if (_in < 0) {
        nh_street(_d, _cx, _cy, _t, _weather);
    } else if (_in == 6) {
        loaded = 1;
        nh_terrace(_d, _t);
    } else if (_in >= 7) {
        loaded = 1;
        nh_upper(nh_address(_d, _in), _t);
    } else {
        loaded = 1;
        var _shop = districts[_d].doors[_in];
        nh_backdrop(variable_struct_get(interiors, _shop), 0, 0);
        if (_shop == "station") {
            // Platform windows behind the ticket counter. Clip the passing
            // train to the opening so the arch, timetable and columns stay in front.
            var _phase = (snap.tick mod 90) * 14 / 90;
            var _offset = round(310 * (power(max(0, (_phase - 10) / 4), 2) - power(max(0, (4 - _phase) / 4), 2)));
            var _origin = 118 + _offset;
            var _left = max(158, _origin), _right = min(321, _origin + 282);
            if (_left < _right) {
                draw_sprite_part(spr_station_train, 0, _left - _origin, 0,
                    _right - _left, 37, _left, 99);
                draw_set_color(#2b2549);
                draw_line(157, 136, 321, 136);
                for (var _i = 0;_i < 5;_i++) {
                    var _bar = 157 + 41 * _i;
                    draw_rectangle(_bar, 99, _bar + 2, 136, false);
                }
                if (_origin > 158 && _origin < 320)nh_glow(_origin + 5, 128, 21, #ffd4a7, .49);
            }
            nh_box(165, 24, 150, 19, #1a113e, #a9784d);
            nh_center(240, 30, "NEXT   /   " + string_upper(districts[(_d + 1 + floor(snap.tick / 90)) mod 8].name), #f6d86a);
        }
        if (_shop == "ramen" || _shop == "cafe") nh_steam(165, 110, _t, #fff6cb);
        nh_glow(240, 97, 75, #fca055, .22 + .05 * sin(_t));

    }
    if (_in < 6)nh_details(_d, _in, nh_kind(_d, _in), _cx, _cy, _t, _weather);
    if (_in >= 0 && _in != 6)nh_fixtures(nh_address(_d, _in), _in >= 7, _t);
    if (!_menu && _in < 0)nh_door_activity(_d, _cx, _cy);
    if (!_menu)nh_people(_cx, _cy);
    if (_in < 0) {
        nh_props(_d, _cx, _cy, _t, true, _weather, px, py);
        var _dim = _menu || _d == 4 ? 1 : clamp(.45 + cos(snap.minutes * pi / 720), 0, 1);
        for (var _i = 0; _i < 3; _i++) {
            var _glow = .13 + .28 * _dim + .018 * sin(_t * 4 + _i);
            nh_glow(nh_lamp_x(_d, _i) - _cx, 253 - _cy, 39, #f6d86a, _glow);
        }
        nh_particles(_d, _t, _cy, !nh_sky_exposed(_d, _in));
    } else if (_in == 6) {
        nh_particles(_d, _t, 0, !nh_sky_exposed(_d, _in));
    }
    if (surface_exists(surface)) {
        nh_atmosphere(_d, _in, _cx, _cy, _t, _weather);
        surface_reset_target();
        // Even Low uses the color grade. It skips reflected samples, bloom,
        // heat waves and additive lights, keeping the same exposure.
        var _fx = shader_ok;
        if (_fx) {
            shader_set(sh_environment_lighting);
            shader_set_uniform_f(u_time, _t, _menu?18.8:snap.minutes / 60, (_in < 0 || _in == 6)?wet_level:0, quality);
            var _outdoor = _in < 0 || _in == 6;
            shader_set_uniform_f(u_place, _cx, _cy, _outdoor?_d:-1, _outdoor?fog_level:0);
            shader_set_uniform_f(u_air, cloud_level, reduce_flash?1:0, rain_level, 0);
        }
        var _zoom = _menu || _in >= 0 ? 1 : zoom;
        var _l = 0, _top = 0;
        if (_zoom == 2) {
            _l = 2 * clamp(round(view_focus_x) - _cx - 120, 0, 240);
            _top = 2 * clamp(round(view_focus_y) - _cy - 88, 0, 135);
        }
        draw_surface_ext(surface, -_l, -_top, _zoom, _zoom, 0, c_white, 1);
        if (_fx)shader_reset();
        if (!_menu)nh_plates(_cx, _cy, _zoom, _l, _top);
    }
    if (!reduce_flash && _weather == "storm" && _in < 0 && _d != 4 && snap.tick mod 243 < 4) {
        draw_set_alpha(.28);
        draw_set_color(#e6e9de);
        draw_rectangle(0, 0, 480, 270, false);
        draw_set_alpha(1);
    }
}

// Map the common interior movement bounds onto each room's walkable floor.
function nh_floor_bounds() {
    if (hero.inside >= 7) return nh_upper_bounds(nh_address(hero.d, hero.inside).layout);
    static _floors = {
        station: [73, 407, 196], ramen: [50, 431, 218], shop: [46, 417, 198], apartment: [77, 399, 205],
        arcade: [40, 440, 194], hotel: [42, 438, 198], laundry: [58, 394, 177], workshop: [53, 427, 179],
        cafe: [103, 399, 190], library: [48, 424, 202], greenhouse: [78, 398, 182], hidden: [106, 374, 185]
    };
    return variable_struct_get(_floors, nh_kind(hero.d, hero.inside));
}
function nh_floor_y(_y) {
    var _bounds = nh_floor_bounds();
    return round(lerp(_bounds[2], 244, clamp((_y - 138) / 100, 0, 1)));
}
function nh_floor_x(_x) {
    var _bounds = nh_floor_bounds();
    return round(lerp(_bounds[0], _bounds[1], clamp((_x - 50) / 380, 0, 1)));
}

// Stand at the side of the central aisle, clear of the visitor's nameplate.
// The offset stays inside the same conversational radius on both floor plans.
function nh_resident_x(_x) {
    return _x + ((hero.d + hero.inside) mod 2 == 0 ? 29 : -29);
}
