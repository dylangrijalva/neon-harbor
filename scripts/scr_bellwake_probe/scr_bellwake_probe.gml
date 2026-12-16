// Exercise the normal interaction keys, network snapshots and rematch path
// against a local host. The gallery separately covers all seventeen intros.
function nh_bellwake_probe() {
    static _at = 0;
    static _seen = "";
    static _before = 0;
    test_key = -1;
    if (clock_s > 40) {
        show_debug_message("TIMEOUT Bellwake stage " + string(test_phase));
        game_end();
        return;
    }
    if (is_undefined(hero) || joining) {
        nh_tick(0, 0, false);
        return;
    }
    var _dx = 0, _dy = 0;
    if (test_phase == 0 && hero.d != 3) {
        if (snap.train == 0 && clock_s > _at) {
            nh_send({t: "travel", d: 3});
            _at = clock_s + 1;
        }
    } else if (test_phase == 0 && hero.inside == -1) {
        if (abs(px - 840) > 4) _dx = sign(840 - px);
        else if (py < 250) _dy = 1;
        else if (snap.hint == "Bellwake Bay" && fade <= 0 && clock_s > _at) {
            test_shot = "ferry";
            test_key = keys[5];
            _at = clock_s + .6;
        }
    } else if (test_phase == 0 && hero.inside == 13 && fade <= 0) {
        test_phase = 1;
        _before = snap.coins;
        _at = clock_s + .35;
        test_shot = "arrived";
    } else if (test_phase == 1 && !nh_spar_active()) {
        if (px > 217) _dx = -1;
        else if (py > 206) _dy = -1;
        else if (snap.hint == "Spar Kiln" && clock_s > _at) {
            test_shot = "challenge";
            test_key = keys[5];
            _at = clock_s + .5;
        }
    } else if (nh_spar_active()) {
        var _bout = snap.spar;
        var _phase = _bout.phase;
        if (_phase != _seen) {
            show_debug_message("BOUT " + _phase + " " + string(_bout.round) + " " + string(_bout.hp) + " " + string(_bout.enemy));
            test_shot = _phase;
            _seen = _phase;
            _at = clock_s + .32;
        }
        if (clock_s >= _at) {
            _at = clock_s + 1;
            if (_phase == "intro") test_key = vk_enter;
            if (_phase == "cue") {
                if (test_phase == 1) test_key = _bout.move == "strike" ? vk_left : (_bout.move == "guard" ? vk_up : vk_right);
                else test_key = _bout.move == "guard" ? vk_left : vk_up;
            }
            if (_phase == "won" && test_phase == 1 && snap.coins == _before + 8 && nh_bellwake_won(2)) {
                test_phase = 2;
                test_key = vk_enter;
            }
            if (_phase == "lost" && test_phase == 2 && snap.coins == _before + 8) {
                test_phase = 3;
                test_key = vk_escape;
            }
        }
    } else if (test_phase == 3 && hero.inside == 13) {
        if (px < 237) _dx = 1;
        else if (py < 231) _dy = 1;
        else if (snap.hint == "Old Harbor" && clock_s > _at) {
            test_key = keys[5];
            _at = clock_s + .6;
        }
    } else if (test_phase == 3 && hero.inside == -1 && hero.d == 3 && fade <= 0) {
        show_debug_message("BELLWAKE PASS return=1 wins=1 coins=" + string(snap.coins));
        game_end();
        return;
    }
    if (test_key == -1) nh_tick(_dx, _dy, false);
    else nh_controls();
}
