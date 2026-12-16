// Native mixer. A sound's asset ID is distinct from its active playback handle.
// Each layer owns a loop and releases old handles after their fade has finished.
function NHScore() constructor {
    district = -2;
    indoor = false;
    hour = 12;
    weather = "clear";
    activity = 0;
    entered = current_time;
    room_id = -1;
    target_weather = "clear";
    blend = 0;
    tick = -1;
    last_bolt = -1;
    accent = -1;
    bell = -1;
    bell_buffer = -1;
    shuffle = {handle: -1, dancer: 0, until_tick: 0, strength: 0};
    levels = [.76, .68, .84, .78];
    music = [snd_music_lantern_market, snd_music_rustworks, snd_music_neon_heights, snd_music_old_harbor,
        snd_music_underground_city, snd_music_green_district, snd_music_central_station, snd_music_sky_district];
    ambience = [snd_ambience_lantern_market, snd_ambience_rustworks, snd_ambience_neon_heights, snd_ambience_old_harbor,
        snd_ambience_underground_city, snd_ambience_green_district, snd_ambience_central_station, snd_ambience_sky_district];
    transposition = [2, -2, 1, 0, -3, 4, 0, 3];
    steps = [snd_effect_step_street, snd_effect_step_wood, snd_effect_step_metal,
        snd_effect_step_wet, snd_effect_step_tile];
    effects = {
        door: snd_effect_door, lift: snd_effect_lift, train: snd_effect_train, vend: snd_effect_vending_machine,
        car: snd_effect_car, crowd: snd_effect_crowd, buzz: snd_effect_buzz, thunder: snd_effect_thunder,
        water: snd_effect_water, cook: snd_effect_cook, machine: snd_effect_machine, bird: snd_effect_bird,
        cat: snd_effect_cat, talk: snd_effect_talk, ui: snd_effect_menu_select, chat: snd_effect_chat,
        join: snd_effect_join, emote: snd_effect_emote, coin: snd_effect_coin,
        eat: snd_effect_eat, drink: snd_effect_drink
    };
    // Main score, counterpoint, neighborhood bed, precipitation, wind and fog.
    layers = array_create(6);
    for (var _i = 0; _i < array_length(layers); ++_i) {
        layers[_i] = {asset: -1, handle: -1, level: 0, rate: 1};
    }
    retired = [];
    audio_falloff_set_model(audio_falloff_linear_distance_clamped);
}

function nh_score_layer(_mix, _slot, _asset, _level, _rate = 1) {
    var _layer = _mix.layers[_slot];
    var _fade = _slot < 2 ? 1400 : 850;
    if (_layer.asset != _asset || (_asset != -1 && !audio_is_playing(_layer.handle))) {
        if (_layer.handle != -1 && audio_is_playing(_layer.handle)) {
            audio_sound_gain(_layer.handle, 0, _fade);
            array_push(_mix.retired, {handle: _layer.handle, deadline: current_time + _fade + 40});
        }
        _layer.asset = _asset;
        _layer.level = 0;
        _layer.rate = _rate;
        _layer.handle = -1;
        if (_asset != -1) {
            _layer.handle = audio_play_sound(_asset, 80 - _slot, true, 0, 0, _rate);
        }
    }
    if (_layer.handle == -1) return;
    if (_rate != _layer.rate) {
        audio_sound_pitch(_layer.handle, _rate);
        _layer.rate = _rate;
    }
    if (_level != _layer.level) {
        audio_sound_gain(_layer.handle, _level, _level == 0 ? 55 : (_layer.level == 0 ? _fade : 175));
        _layer.level = _level;
    }
}

// Rain on glass, wind in the railings and the distant foghorn blend on
// separate channels. The server sends the same transition progress to everyone.
function nh_weather_levels(_weather) {
    switch (_weather) {
        case "drizzle":  return [.19, .035, 0];
        case "rain":     return [.43, .07, 0];
        case "heavy":    return [.77, .18, 0];
        case "storm":    return [.94, .52, 0];
        case "wind":     return [0, .52, 0];
        case "snow":     return [0, .23, 0];
        case "overcast": return [0, .10, 0];
        case "fog":      return [0, .03, .42];
    }
    return [0, 0, 0];
}

// One shared counter bell, struck twice with slightly inharmonic partials.
// Buffer and native sound live for the same lifetime as the mixer.
function nh_counter_bell(_mix) {
    if (_mix.bell == -1) {
        _mix.bell_buffer = buffer_create(23040, buffer_fixed, 1);
        for (var _i = 0; _i < 11520; ++_i) {
            var _t = _i / 16000;
            var _s = (sin(2 * pi * 1276 * _t) + .36 * sin(2 * pi * 2923 * _t)) * exp(-9 * _t);
            if (_t > .077) {
                var _b = _t - .077;
                _s += (sin(2 * pi * 1705 * _b) + .18 * sin(2 * pi * 3740 * _b)) * exp(-8 * _b) * .69;
            }
            buffer_write(_mix.bell_buffer, buffer_s16, round(4600 * _s));
        }
        _mix.bell = audio_create_buffer_sound(_mix.bell_buffer, buffer_s16, 16000, 0, 23040, audio_mono);
    }
    if (_mix.bell != -1) audio_play_sound(_mix.bell, 12, false, _mix.levels[2] * .88);
}

function nh_score_arrange(_mix) {
    for (var _i = array_length(_mix.retired) - 1; _i >= 0; --_i) {
        var _old = _mix.retired[_i];
        if (current_time >= _old.deadline) {
            if (audio_is_playing(_old.handle)) audio_stop_sound(_old.handle);
            array_delete(_mix.retired, _i, 1);
        }
    }
    var _d = _mix.district;
    var _inside = _mix.indoor;
    var _upper = _mix.room_id >= 7 && _mix.room_id <= 12;
    var _terrace = _mix.room_id == 6 || _mix.room_id == 13;
    var _sheltered = _d == 4 || _d < 0;
    var _weather = _sheltered ? "clear" : _mix.weather;
    var _from = nh_weather_levels(_weather);
    var _to = nh_weather_levels(_sheltered ? "clear" : _mix.target_weather);
    var _rain = lerp(_from[0], _to[0], _mix.blend);
    var _wind = lerp(_from[1], _to[1], _mix.blend);
    var _fog = lerp(_from[2], _to[2], _mix.blend);
    var _night = _mix.hour < 6 || _mix.hour >= 19;
    var _wet = _rain > .12;
    var _music = _mix.levels[0], _amb = _mix.levels[1];
    var _cue = _mix.shuffle;
    if (_cue.handle != -1 && audio_is_playing(_cue.handle)) {
        var _level = _cue.strength * _mix.levels[2];
        audio_sound_gain(_cue.handle, _level, 55);
        _music *= 1 - .82 * _level;
    }
    var _theme = snd_music_title, _key = 0, _texture = -1, _bed = -1;
    if (_d == -1) {
        _theme = snd_music_character_creation;
    } else if (_d >= 0) {
        _theme = _mix.music[_d];
        _bed = _inside ? snd_ambience_indoors : _mix.ambience[_d];
        _key = _mix.transposition[_d];
        // Introduce the district first. Late-night and rain interludes alternate
        // with it, so they never permanently mask a neighborhood's own theme.
        var _section = floor((current_time - _mix.entered) / 44000) mod 4;
        if (_mix.activity == 2) {
            _theme = snd_music_social;
            _key = 1;
        } else if (_mix.activity == 1 && !_inside) {
            _theme = snd_music_festival;
            _key = 2;
        } else if (_inside) {
            _theme = snd_music_indoors;
            _key = 2;
        } else if (_section == 1 || _section == 3) {
            if (_wet && (!_night || _section == 1)) {
                _theme = snd_music_rain;
                _key = 0;
            } else if (_night) {
                _theme = snd_music_night;
                _key = 0;
            }
        }
        if (_wet || _mix.activity == 2) _texture = snd_music_signals;
        else if (_night || _fog > .1 || _upper) _texture = snd_music_windows;
    }
    nh_score_layer(_mix, 0, _theme, _music);
    nh_score_layer(_mix, 1, _texture, _music * (_inside ? .18 : .4), power(2, _key / 12));
    var _bed_gain = _upper ? .16 : (_inside ? .24 : (_terrace ? .37 : .56));
    nh_score_layer(_mix, 2, _bed, _amb * _bed_gain);
    // Upper windows hear more rain than the shop floor downstairs.
    var _exposure = _amb * (_upper ? .31 : (_inside ? .15 : ((_d == 6 && _terrace) ? .34 : 1)));
    nh_score_layer(_mix, 3, _rain > .001 ? snd_ambience_rain : -1, _exposure * _rain);
    nh_score_layer(_mix, 4, _wind > .001 ? snd_ambience_wind : -1, _exposure * _wind);
    nh_score_layer(_mix, 5, _fog > .001 ? snd_ambience_fog : -1, _exposure * _fog);

    // Flash every 243 simulation ticks. Let the sound arrive half a second
    // later. The window spans a missed snapshot and also works indoors.
    var _tick = _mix.tick < 0 ? 15 : _mix.tick;
    var _bolt = floor(_tick / 243), _phase = _tick mod 243;
    if (_weather == "storm" && _phase >= 15 && _phase < 32 && _mix.last_bolt != _bolt) {
        audio_play_sound_at(snd_effect_thunder, 72 * sin(_bolt * 3.85), 0, -94,
            72, 420, 1, false, 20, _exposure * .9, 0, .93 + .075 * sin(_bolt * .74));
        _mix.last_bolt = _bolt;
    }
}

// One non-looping cue. Walk into earshot halfway through a bar and the
// playback offset matches the pose, without replaying a new downbeat.
function nh_score_shuffle(_mix, _dancer, _end, _elapsed, _strength) {
    var _cue = _mix.shuffle;
    if (_cue.dancer == _dancer && _cue.until_tick == _end) {
        _cue.strength = _strength;
        return;
    }
    if (_cue.handle != -1 && audio_is_playing(_cue.handle)) {
        audio_sound_gain(_cue.handle, 0, 30);
        array_push(_mix.retired, {handle: _cue.handle, deadline: current_time + 45});
    }
    _cue.handle = -1;
    _cue.dancer = _dancer;
    _cue.until_tick = _end;
    _cue.strength = _strength;
    if (_dancer > 0 && _elapsed < 4) {
        _cue.handle = audio_play_sound(snd_effect_citrus_shuffle, 25, false, 0, max(_elapsed, 0));
    }
    nh_score_arrange(_mix);
}

// scene(district or -2 title / -1 creation, indoor flag, fractional hour, weather, optional world snapshot, room ID)
// activity(0 ordinary, 1 festival, 2 social), volume(music, ambience, effects, UI)
// step(relative x, relative y, surface 0..4, running), other cues use relative x,y.
function harbor_score(_cmd, _a = 0, _b = 0, _c = 0, _d = 0, _snapshot = undefined, _room_id = -1) {
    static _mix = new NHScore();
    switch (_cmd) {
        case "shuffle":
            nh_score_shuffle(_mix, _a, _b, _c, _d);
            return _mix.shuffle.handle != -1;
        case "scene":
            if (_mix.district != _a || _mix.indoor != (_b > 0) || _mix.room_id != _room_id) {
                _mix.entered = current_time;
                if (_mix.accent != -1 && audio_is_playing(_mix.accent)) audio_stop_sound(_mix.accent);
                _mix.accent = -1;
            }
            _mix.room_id = _room_id;
            _mix.district = clamp(floor(_a), -2, 7);
            _mix.indoor = _b > 0;
            _mix.hour = _c;
            if (is_string(_d)) _mix.weather = _d;
            else {
                var _names = ["clear", "rain", "heavy", "storm", "fog", "wind"];
                _mix.weather = _names[clamp(floor(_d), 0, 5)];
            }
            _mix.target_weather = is_undefined(_snapshot) ? _mix.weather : _snapshot.nextWeather;
            _mix.blend = is_undefined(_snapshot) ? 0 : clamp(_snapshot.blend, 0, 1);
            _mix.tick = is_undefined(_snapshot) ? -1 : _snapshot.tick;
            nh_score_arrange(_mix);
            return 1;
        case "bell":
            if (_mix.levels[2] > 0) nh_counter_bell(_mix);
            return _mix.bell != -1;
        case "spot":
            if (_mix.levels[1] <= 0 || !variable_struct_exists(_mix.effects, _a)) return 0;
            var _source = variable_struct_get(_mix.effects, _a);
            _mix.accent = audio_play_sound_at(_source, _b, 0, _c - 18, 42, 410, 1, false, 6,
                _mix.levels[1] * .84, 0, random_range(.97, 1.03));
            return _mix.accent != -1;
        case "activity":
            if (_mix.activity != _a) {
                _mix.activity = _a;
                nh_score_arrange(_mix);
            }
            return 1;
        case "volume":
            _mix.levels = [clamp(_a, 0, 1), clamp(_b, 0, 1), clamp(_c, 0, 1), clamp(_d, 0, 1)];
            nh_score_arrange(_mix);
            return 1;
        case "status":
            var _handle = _mix.layers[0].handle;
            return (_handle != -1 && audio_is_playing(_handle)) ? 1 : 0;
    }
    var _ui = _cmd == "ui" || _cmd == "chat" || _cmd == "join";
    var _gain = _mix.levels[_ui ? 3 : 2];
    if (_gain <= 0 || (!_ui && point_distance(0, 0, _a, _b) > 410)) return 0;
    var _sound = -1;
    var _pitch = random_range(.97, 1.03);
    if (_cmd == "step") {
        _sound = _mix.steps[clamp(floor(_c), 0, 4)];
        _pitch = random_range(.9, 1.07) * (_d ? 1.16 : 1);
        _gain *= _d ? .76 : .59;
        if (_d) audio_play_sound_at(snd_effect_run, _a, 0, _b - 18, 42, 410, 1, false, 2, _gain, 0, _pitch);
    } else if (variable_struct_exists(_mix.effects, _cmd)) {
        _sound = variable_struct_get(_mix.effects, _cmd);
    }
    if (_sound == -1) return 0;
    if (_ui) audio_play_sound(_sound, 30, false, _gain);
    else audio_play_sound_at(_sound, _a, 0, _b - 18, 42, 410, 1, false, 9, _gain, 0, _pitch);
    return 1;
}
