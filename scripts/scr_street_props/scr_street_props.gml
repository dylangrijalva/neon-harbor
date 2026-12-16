// The reflected pools in sh_environment_lighting use the same staggered mounting points.
function nh_lamp_x(_district, _block) {
    var _slot = (_district * 2 + _block * 3) mod 5;
    return 480 * _block + 54 + 53 * _slot + (_slot >= 3 ? 115 : 0);
}

// Prop cells are anchored 72 px down from the top of a 96×80 cell.
// Call the pass behind the crowd first, then the foreground pass after actors.
function nh_prop_cell(_n, _x, _y, _flip, _alpha) {
    if (_x < -48 || _x > 528 || _y < -8 || _y > 342) return;
    draw_sprite_part_ext(spr_street_furniture, 0, (_n mod 16) * 96, floor(_n / 16) * 80,
        96, 80, round(_x) - 48 * _flip, round(_y) - 72, _flip, 1, c_white, _alpha);
}

function nh_props(_d, _cx, _cy, _t, _front, _weather, _px = -999, _py = -999) {
    var _gust = _weather == "wind" || _weather == "storm";
    var _wet = _weather == "drizzle" || _weather == "rain" || _weather == "heavy" || _weather == "storm";
    var _wind = floor(_t * (_gust ? 8 : 4));
    var _gulls = _d == 3 || _d == 7;
    var _service = _d == 1 || _d == 4;
    var _begin = max(0, floor((_cx - 48) / 480));
    var _end = min(2, floor((_cx + 528) / 480));

    if (!_front) {
        static _seals = [55, 1010, 410, 1370, 650, 810, 320, 1120];
        var _spark = (_t + _d * 0.73) mod 4 < 0.25;
        nh_prop_cell(96 + _d + (_spark ? 8 : 0), _seals[_d] - _cx, 285 - _cy, 1, 1);
    }

    for (var _block = _begin; _block <= _end; _block++) {
        var _base = _block * 480;
        var _left = _base - _cx;
        var _offset = _block * 3 + _d;
        // Leave the slatted backrest behind seated players. Fade it above the
        // local player when they cross the back of the platform.
        var _behind = abs(_px - _base - 240) < 36 && _py < 269 && _py > 244;
        if (_front == _behind) {
            nh_prop_cell(_d, _left + 240, 269 - _cy, 1, _behind ? 0.4 : 1);
        }
        if (!_front) {
            // Two suspended spans, with pegs, signal pennants or shop lanterns.
            for (var _span = 0; _span < 2; _span++) {
                var _sx = _left + _span * 240;
                if (_sx < -240 || _sx > 480 || _cy > 54) continue;
                var _phase = (_wind + _offset + _span) mod 6;
                draw_sprite_part_ext(spr_street_furniture, 0, _phase * 240, 640 + _d * 48,
                    240, 48, _sx, 5 - _cy, 1, 1, c_white, 0.91);
            }
            // Cats follow the dry patches near shop awnings. The alternating
            // gait slows and reverses naturally at the ends of each patrol.
            var _stride = _t * (_wet ? 0.87 : 0.55) + _offset * 2.7;
            var _catx = _left + 134 + sin(_stride) * (_wet ? 32 : 59);
            var _caty = (_wet ? 183 : 207) - _cy + sin(_stride * 2) * 3;
            var _feet = floor(_t * 9) mod 4;
            if (abs(cos(_stride)) < 0.2) _feet = 0;
            nh_prop_cell(64 + (_offset mod 2) * 4 + _feet, _catx, _caty, cos(_stride) < 0 ? -1 : 1, 1);
            if (!_service && _weather != "storm") {
                for (var _bird = 0; _bird < 2; _bird++) {
                    var _hop = _t * 2.3 + _bird * 2 + _offset;
                    var _bx = _left + 350 + _bird * 24 + sin(_hop * 0.46) * 9;
                    var _by = (_wet ? 187 : 221) + _bird * 6 - _cy;
                    var _peck = floor(_hop * 2) mod 9;
                    nh_prop_cell((_gulls ? 76 : 72) + min(_peck, 3),
                        _bx, _by - max(0, sin(_hop * 2)) * 2, _bird == 0 ? 1 : -1, 1);
                }
            }
        }
    }

    if (!_front) return;
    nh_crossing(_d, _cx, _cy, _px, _py, _t);
    // Draw only the visible railing spans, with irregular clumps of plants
    // or rotating extractor fans. Lamplight centers are x = 60+480n, y = 255.
    var _railstart = max(0, floor(_cx / 96));
    var _railend = min(14, floor((_cx + 480) / 96));
    for (var _i = _railstart; _i <= _railend; _i++) {
        var _rx = _i * 96 + 48;
        nh_prop_cell(16 + _d + ((_i + _d) mod 3 == 0 ? 8 : 0), _rx - _cx, 316 - _cy, 1, 1);
        var _pattern = (_i * 7 + _d * 3) mod 13;
        if (_pattern < (_d == 5 ? 9 : 5)) {
            var _frame = ((_service ? floor(_t * 12) : _wind) + _i) mod 4;
            var _fade = abs(_px - _rx) < 54 && _py > 268 ? 0.44 : 1;
            nh_prop_cell(32 + _d * 4 + _frame, _rx - _cx, 318 - _cy + _pattern,
                _i mod 2 == 0 ? 1 : -1, _fade);
        }
    }
    for (var _j = _begin; _j <= _end; _j++) {
        var _lamp = nh_lamp_x(_d, _j);
        var _opacity = abs(_px - _lamp) < 23 && _py > 238 ? 0.32 : 1;
        nh_prop_cell(8 + _d, _lamp - _cx, 306 - _cy, 1, _opacity);
    }
    // Anchor foliage and gantries to the same snapped surface as the track.
    // Cross-fade only the fringe covering the local player's walking lane.
    var _feet = clamp((_py - 244) / 35, 0, 1);
    var _center = round(_px) - _cx;
    if (_feet <= 0 || is_undefined(hero)) {
        draw_sprite_part(spr_foreground_foliage, 0, _cx, _d * 96, 480, 96, 0, 224 - _cy);
    } else {
        var _l = clamp(_center - 42, 0, 480), _r = clamp(_center + 42, 0, 480);
        if (_l > 0)draw_sprite_part(spr_foreground_foliage, 0, _cx, _d * 96, _l, 96, 0, 224 - _cy);
        if (_r < 480)draw_sprite_part(spr_foreground_foliage, 0, _cx + _r, _d * 96, 480 - _r, 96, _r, 224 - _cy);
        for (var _u = _l; _u < _r; _u += 3) {
            var _alpha = 1 - .73 * _feet * (1 - nh_camera_ease((abs(_u + 1 - _center) - 13) / 28));
            draw_sprite_part_ext(spr_foreground_foliage, 0, _cx + _u, _d * 96, min(3, _r - _u), 96, _u, 224 - _cy, 1, 1, c_white, _alpha);
        }
    }
    if (!_service && !_wet) {
        var _flight = (_t * 53 + _d * 123) mod (_gulls ? 1690 : 2460);
        for (var _wing = 0; _wing < 3; _wing++) {
            var _altitude = 91 + sin(_t * 1.6 + _wing) * 7 - _wing * 10;
            nh_prop_cell(80 + ((floor(_t * 10) + _wing * 3) mod 8),
                _flight - _cx - 47 * _wing, _altitude - _cy, 1, 0.94);
        }
    }
}
