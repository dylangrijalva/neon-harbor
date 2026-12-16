// Short, localized accents over the continuous neighborhood bed. The closest
// audible source gets a turn, then rests while the other sources can answer.
function nh_foley(_d, _inside, _kind, _x, _y, _t, _weather) {
    static _location = -1;
    static _next = 0;
    static _rest = {};
    static _taxi = -1;
    static _motor = -1;
    static _pass = -1;
    var _here = _d * 16 + _inside + 1;
    var _street = _inside < 0;
    var _change = _here != _location;
    if (_change) {
        if (_location == _d * 16 && _inside >= 0 && _inside < 6
            && (_kind == "shop" || _kind == "cafe" || _kind == "ramen" || _kind == "laundry")) {
            harbor_score("bell");
        }
        _location = _here;
        _next = _t + 1.1;
        _pass = -1;
    }

    // Follow the exact taxi path in nh_props. A one-shot fixed to the point of
    // first contact would keep sounding on the left after it passed the player.
    var _travel = _t * 143 + _d * 157;
    var _dx = (_travel mod 2050) - 180 - _x;
    if (_taxi != -1) {
        if (_change || _motor == -1 || !audio_is_playing(_motor)) {
            if (_motor != -1 && audio_is_playing(_motor)) audio_stop_sound(_motor);
            audio_emitter_free(_taxi);
            _taxi = -1;
            _motor = -1;
        } else {
            audio_emitter_position(_taxi, _dx, 0, 322 - _y);
            audio_emitter_gain(_taxi, .59 * mix_levels[1]);
            return;
        }
    }
    if (_t < _next) return;
    _next = _t + .15;
    if (mix_levels[1] <= 0 || audio_is_playing(snd_effect_train) || audio_is_playing(snd_effect_door)) return;
    if (_street && (_d == 0 || _d == 1 || _d == 2 || _d == 6)
        && _dx > -154 && _dx < -38 && _pass != floor(_travel / 2050)) {
        _pass = floor(_travel / 2050);
        _taxi = audio_emitter_create();
        if (_taxi != -1) {
            audio_emitter_falloff(_taxi, 48, 350, 1);
            audio_emitter_position(_taxi, _dx, 0, 322 - _y);
            audio_emitter_gain(_taxi, .59 * mix_levels[1]);
            _motor = audio_play_sound_on(_taxi, snd_effect_car, false, 4);
            _next = _t + 3.7;
            return;
        }
    }

    var _wet = _weather == "drizzle" || _weather == "rain" || _weather == "heavy" || _weather == "storm";
    var _spots = [];
    if (_street) {
        var _block = clamp(floor(_x / 480), 0, 2);
        var _base = 480 * _block;
        var _offset = _block * 3 + _d;
        var _stride = _t * (_wet ? .87 : .55) + _offset * 2.7;
        var _cat = _base + 134 + sin(_stride) * (_wet ? 32 : 59);
        array_push(_spots, ["cat", _cat, (_wet ? 183 : 207) + sin(_stride * 2) * 3, 83, 33]);
        if (_d != 1 && _d != 4 && _weather != "storm") {
            var _bird = _base + 350 + sin((_t * 2.3 + _offset) * .46) * 9;
            array_push(_spots, ["bird", _bird, _wet ? 187 : 221, 120, 21]);
        }
        // Door-aligned details from nh_street. Check both halves of the block
        // so the vending machine remains audible just past the shop threshold.
        for (var _i = _block * 2; _i < _block * 2 + 2; _i++) {
            var _door = 120 + 240 * _i;
            switch (districts[_d].doors[_i]) {
                case "shop": case "laundry":
                    array_push(_spots, ["vend", _door + 76, 163, 72, 23]);
                    break;
                case "cafe": case "ramen":
                    array_push(_spots, ["cook", _door - 50, 142, 115, 15]);
                    break;
                case "station":
                    array_push(_spots, ["crowd", _door, 155, 131, 20]);
                    break;
                case "arcade":
                    array_push(_spots, ["buzz", _door, 111, 129, 22]);
                    break;
                case "workshop":
                    array_push(_spots, ["machine", _door - 50, 142, 134, 16]);
                    break;
            }
        }
        if (_d == 1) {
            // Rustworks gantries and the suspended freight cage.
            static _lifts = [183, 276, 428];
            array_push(_spots, ["lift", _base + _lifts[_block], 108, 162, 26]);
        }
        if (_d == 3 || _d == 5) array_push(_spots, ["water", _base + 182, 304, 161, 17]);
        if (_d == 4) {
            array_push(_spots, ["water", 1248, 134, 157, 18]);
            array_push(_spots, ["buzz", _base + 60, 255, 92, 22]);
        }
        if (_d == 7) array_push(_spots, ["machine", 1378, 36, 211, 25]);
    } else {
        // The room art is drawn in screen space. Convert the listener to that
        // same space before computing the relative position of a counter or fan.
        if (_inside != 6) {
            _x = nh_floor_x(_x);
            _y = nh_floor_y(_y);
        }
        if (_inside >= 7) {
            // Align the source with the mirrored workbench or window upstairs.
            // The platform, kitchen and laundry room are on the floor below.
            var _site = nh_address(_d, _inside);
            var _flip = (_site.d + _site.door) mod 2 == 1;
            static _loft_sounds = ["cat", "buzz", "buzz", "crowd", "machine", "water", "emote", "water"];
            static _loft_x = [242, 155, 359, 241, 344, 130, 356, 162];
            var _source_x = _loft_x[_site.layout];
            if (_flip) _source_x = 480 - _source_x;
            array_push(_spots, [_loft_sounds[_site.layout], _source_x, 120, 179, 24]);
        } else switch (_kind) {
            case "station":
                // Arrival in nh_scene takes four seconds of the 14 second cycle.
                // Suppress platform sounds during a player's own boarding cue.
                if (snap.train > 0) return;
                if (((snap.tick / 30) mod 14) < 1.4) array_push(_spots, ["train", 118, 95, 300, 25]);
                else array_push(_spots, ["crowd", 164, 145, 186, 19]);
                break;
            case "ramen": array_push(_spots, ["cook", 206, 132, 166, 13]); break;
            case "cafe": array_push(_spots, ["cook", 145, 126, 167, 16]); break;
            case "shop": array_push(_spots, ["buzz", 93, 113, 152, 22]); break;
            case "laundry":
                array_push(_spots, ["machine", _x < 240 ? 131 : 364, 128, 166, 15]);
                break;
            case "arcade": array_push(_spots, ["buzz", _x < 240 ? 168 : 324, 125, 140, 22]); break;
            case "workshop": array_push(_spots, ["machine", 410, 123, 171, 14]); break;
            case "hidden": array_push(_spots, ["water", _x < 240 ? 80 : 401, 146, 175, 14]); break;
            case "greenhouse": array_push(_spots, ["water", 143, 119, 149, 19]); break;
            case "terrace":
                if (!_wet) array_push(_spots, ["bird", 315, 124, 203, 23]);
                break;
        }
    }

    var _best = -1, _range = 1;
    for (var _i = 0; _i < array_length(_spots); ++_i) {
        var _s = _spots[_i];
        if (variable_struct_exists(_rest, _s[0]) && _rest[$ _s[0]] > _t) continue;
        var _r = point_distance(_x, _y, _s[1], _s[2]) / _s[3];
        if (_r < _range) {
            _best = _i;
            _range = _r;
        }
    }
    if (_best < 0) return;
    var _cue = _spots[_best];
    if (harbor_score("spot", _cue[0], _cue[1] - _x, _cue[2] - _y)) {
        _rest[$ _cue[0]] = _t + _cue[4] + random(5);
        _next = _t + random_range(4.1, 6.2);
    }
}
