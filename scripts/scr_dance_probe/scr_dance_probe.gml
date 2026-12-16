// --probe=ShuffleA / ShuffleB. Use real movement, wheel controls, network
// snapshots and the mixer. nh_capture saves the unmodified application surface.
function nh_dance_test() {
    static _frame = 0;
    static _duet = false;
    static _heard = false;
    static _elapsed = 0;
    var _lead = test_mode == "ShuffleA";
    test_key = -1;
    if (clock_s > 24) {
        show_debug_message("TIMEOUT shuffle phase " + string(test_phase));
        game_end();
        return;
    }
    if (joining || is_undefined(hero)) {
        nh_tick(0, 0, false);
        return;
    }
    var _other = undefined;
    for (var _i = 0; _i < array_length(snap.players); ++_i) {
        if (snap.players[_i].id != my_id) _other = snap.players[_i];
    }
    switch (test_phase) {
        case 0:
            // Walk to the station marquee, then turn to face the street.
            if (px > (_lead?556:612)) {
                nh_tick(-1, 0, true);
                return;
            }
            if (py < 234) {
                nh_tick(0, 1, false);
                return;
            }
            if (!is_undefined(_other) && _other.y >= 234 && fade <= 0 && nh_area_ready()) {
                test_key = keys[11];
                test_phase = 1;
                nh_controls();
                return;
            }
            break;
        case 1:
            selected = 8;
            wheel_x = nh_cursor_x() - 240;
            wheel_y = nh_cursor_y() - 129;
            test_shot = "wheel";
            test_key = ord("F");
            nh_controls();
            if (favorite == 16) test_phase = 2;
            return;
        case 2:
            // Both readers choose the same downbeat from the server clock.
            if (snap.tick mod 180 >= 141 && snap.tick mod 180 < 153) {
                test_key = ord("9");
                nh_controls();
                test_phase = 3;
                return;
            }
            break;
        case 3:
            if (hero.emote == "shuffle") {
                if (test_clock < 0) test_clock = hero.shuffle_at;
                if (!_duet && !is_undefined(_other) && _other.emote == "shuffle") {
                    var _skew = abs(hero.shuffleEnd - _other.shuffleEnd);
                    show_debug_message("SHUFFLE DUET skew_ticks=" + string(_skew));
                    _duet = _skew <= 4;
                }
                if (audio_is_playing(snd_effect_citrus_shuffle)) _heard = true;
                if (_lead && _frame < 64 && clock_s - test_clock >= _frame / 16) {
                    test_shot = "frame-" + nh_two(_frame);
                    ++_frame;
                }
                if (!_lead && !saw_emote && clock_s - test_clock > .52) {
                    test_shot = "dance";
                    saw_emote = true;
                }
            } else if (test_clock >= 0 && _duet && _heard && !audio_is_playing(snd_effect_citrus_shuffle)) {
                _elapsed = clock_s - test_clock;
                show_debug_message("SHUFFLE PHRASE seconds=" + string_format(_elapsed, 1, 3) + " frames=" + string(_frame));
                if (_elapsed < 3.7 || _elapsed > 4.5 || (_lead && _frame != 64)) {
                    show_debug_message("ERROR shuffle timing");
                    game_end();
                    return;
                }
                test_clock = clock_s;
                test_phase = 4;
            }
            break;
        case 4:
            // A replays the favorite. B must hear it while standing still.
            if (_lead && clock_s - test_clock > .55) {
                test_key = ord("G");
                nh_controls();
                test_phase = 5;
                return;
            }
            if (!_lead) test_phase = 5;
            break;
        case 5:
            var _solo = _lead?hero:_other;
            if (!is_undefined(_solo) && _solo.emote == "shuffle" && audio_is_playing(snd_effect_citrus_shuffle)) {
                if (!_lead && hero.emote != "") break;
                show_debug_message("SHUFFLE SOLO " + (_lead?"local":"remote"));
                test_clock = clock_s;
                test_phase = 6;
            }
            break;
        case 6:
            if (_lead && clock_s - test_clock > .58 && hero.emote == "shuffle") {
                test_key = ord("X");
                nh_controls();
                test_phase = 7;
                return;
            }
            if (!_lead) test_phase = 7;
            break;
        case 7:
            if (clock_s - test_clock > 1.6) {
                show_debug_message("ERROR shuffle cancel");
                game_end();
                return;
            }
            if (hero.emote == "" && !audio_is_playing(snd_effect_citrus_shuffle)) {
                show_debug_message("SHUFFLE PASS " + test_mode + " cancel=1");
                game_end();
                return;
            }
            break;
    }
    nh_tick(0, 0, false);
}
