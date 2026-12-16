// The host owns every cue, heart and reward. A response is valid for only
// one round. Local animation can never grant damage or advance a bout.
function nh_spar_active() {
    return !is_undefined(hero) && hero.inside == 13 && variable_struct_exists(snap, "spar");
}

function nh_spar_sync(_bout) {
    if (nh_spar_active() && snap.spar.phase == _bout.phase && snap.spar.foe == _bout.foe) return;
    if (panel != "") nh_menu("");
    if (test_mode == "Gallery") return;
    switch (_bout.phase) {
        case "cue": harbor_score("ui"); break;
        case "miss": case "lost": harbor_score("buzz"); break;
        case "hit": harbor_score("emote"); break;
        default: harbor_score("bell"); break;
    }
}

function nh_spar_controls(_ok, _back) {
    var _bout = snap.spar;
    if (_back) {
        nh_send({t: "spar", move: "leave"});
        return;
    }
    if (_bout.phase == "intro" || _bout.phase == "won" || _bout.phase == "lost") {
        if (_ok) nh_send({t: "spar", move: "start"});
        return;
    }
    if (_bout.phase != "cue") return;
    var _move = "";
    if (nh_pressed(vk_left) || nh_pressed(ord("A")) || nh_button(gp_padl)) _move = "strike";
    else if (nh_pressed(vk_up) || nh_pressed(ord("W")) || nh_button(gp_padu)) _move = "guard";
    else if (nh_pressed(vk_right) || nh_pressed(ord("D")) || nh_button(gp_padr)) _move = "dodge";
    if (_move != "") nh_send({t: "spar", move: _move, round: _bout.round});
}

// A heart takes eleven native columns, including the dark edge.
function nh_spar_hearts(_x, _y, _value, _max, _tone) {
    for (var _i = 0; _i < _max; _i++) {
        var _left = _x + 14 * _i;
        draw_set_color(_i < _value ? _tone : #335e6e);
        draw_rectangle(_left + 1, _y, _left + 3, _y, false);
        draw_rectangle(_left + 6, _y, _left + 8, _y, false);
        draw_rectangle(_left, _y + 1, _left + 9, _y + 3, false);
        for (var _j = 1; _j <= 4; _j++) draw_rectangle(_left + _j, _y + 3 + _j, _left + 9 - _j, _y + 3 + _j, false);
        if (_i < _value) {
            draw_set_color(cream);
            draw_rectangle(_left + 1, _y + 1, _left + 2, _y + 2, false);
        }
    }
}

function nh_spar_fighters(_bout) {
    var _hit = _bout.phase == "hit" || _bout.phase == "won";
    var _miss = _bout.phase == "miss" || _bout.phase == "lost";
    var _impact = _bout.phase == "hit" || _bout.phase == "miss";
    var _progress = 1 - clamp(_bout.remaining / max(1, _bout.duration), 0, 1);
    var _step = _impact ? round(28 * sin(pi * _progress)) : 0;
    var _left = 126 + (_hit ? _step : -_step div 3);
    var _right = 354 + (_miss ? -_step : _step div 3);
    var _pose = _hit ? "highfive" : (_miss ? "shrug" : "idle");
    if (_bout.phase == "won") _pose = "cheer";
    if (_bout.phase == "hit" && _bout.move == "dodge") _pose = "run";
    if (_bout.phase == "hit" && _bout.move == "guard") _pose = "interact";
    // Integer scaling preserves the player's equipped outfit and animation.
    var _world = matrix_get(matrix_world);
    matrix_set(matrix_world, matrix_build(_left, 155, 0, 0, 0, 0, 2, 2, 1));
    nh_actor(0, 0, hero.look, 0, _pose, clock_s);
    matrix_set(matrix_world, _world);
    var _frame = _hit ? 2 : ((_miss || _bout.phase == "cue") ? 1 : 0);
    var _bob = round(2 * sin(clock_s * 4));
    draw_sprite_part_ext(spr_bellwake_challengers, 0, _bout.foe * 32, _frame * 40, 32, 40,
        _right - 32, 83 + _bob, 2, 2, c_white, 1);
    if (_impact) nh_spar_echo(_bout.move, _hit, _progress, _left, _right);
    if (_impact && !reduce_flash && _progress > .60) {
        var _cx = _hit ? _right : _left;
        draw_set_color(_hit ? yellow : rose);
        for (var _i = 0; _i < 8; _i++) {
            var _radius = 14 + round(24 * _progress);
            var _dx = round(lengthdir_x(_radius, _i * 45));
            var _dy = round(lengthdir_y(_radius, _i * 45));
            draw_rectangle(_cx + _dx - 1, 119 + _dy, _cx + _dx + 1, 120 + _dy, false);
        }
    }
}

// A wave from the ship's bell travels between the two fighters during
// feedback. Its timing comes from the host so repeated frames stay aligned.
function nh_spar_echo(_move, _hit, _progress, _left, _right) {
    var _from = _hit ? _left + 16 : _right - 16;
    var _to = _hit ? _right - 8 : _left + 8;
    var _tone = _hit ? #55d6eb : rose;
    var _arc = _move == "dodge" ? 29 : (_move == "guard" ? -17 : 9);
    var _count = reduce_flash ? 3 : 9;
    for (var _i = _count; _i >= 0; _i--) {
        var _u = _progress * 1.45 - _i * .043;
        if (_u < 0 || _u > 1) continue;
        var _x = round(lerp(_from, _to, _u));
        var _y = 123 + round(_arc * sin(_u * pi));
        var _r = max(1, 5 - (_i div 2));
        nh_inlay(_x - _r, _y - _r, 2 * _r + 1, _r * 2 + 1, _tone, _r);
        if (_i == 0) nh_inlay(_x - 2, _y - 2, 5, 5, cream, 2);
    }
}

function nh_spar_buttons(_bout) {
    static _moves = ["strike", "guard", "dodge"];
    static _labels = ["Left   /   A", "Up   /   W", "Right   /   D"];
    for (var _i = 0; _i < 3; _i++) {
        var _active = _bout.phase == "cue" && _bout.move == _moves[_i];
        var _x = 60 + 122 * _i;
        nh_box(_x, 185, 116, 34, _active ? yellow : #17254c, _active ? cream : #5f8697);
        nh_center(_x + 58, 191, string_upper(_moves[_i]), _active ? ink : cream);
        nh_center(_x + 58, 204, _labels[_i], _active ? slate : muted);
    }
}

function nh_spar_card(_bout) {
    static _cast = nh_bellwake_cast();
    var _rival = _cast[_bout.foe], _tone = nh_rival_tone(_rival);
    var _intro = _bout.phase == "intro", _win = _bout.phase == "won", _lost = _bout.phase == "lost";
    var _cue = _bout.phase == "cue";
    nh_shade();
    nh_box(44, 18, 392, 234, ink, _tone);
    nh_inlay(50, 24, 380, 46, #17254c, 3);
    nh_text(63, 31, "YOU", sea);
    nh_spar_hearts(63, 48, _bout.hp, 3, sea);
    nh_center(240, 31, string_upper(_rival.group), _tone);
    nh_stamp(234, 47, HarborStamp.Bell);
    nh_text(417 - nh_len(_rival.name), 31, _rival.name, cream);
    nh_spar_hearts(420 - 14 * _bout.maxEnemy, 48, _bout.enemy, _bout.maxEnemy, rose);
    // Capture the lit tiles from before any figures were drawn. Compiled
    // tileset pages are packed independently from ordinary sprite pages.
    if (shader_ok && surface_exists(ink_surface)) {
        draw_surface_part(ink_surface, 50, 101, 380, 101, 50, 70);
    } else {
        nh_inlay(50, 70, 380, 101, slate, 2);
        draw_set_color(#335e6e);
        for (var _y = 79; _y < 170; _y += 11) draw_line(51, _y, 428, _y);
    }
    nh_spar_fighters(_bout);
    var _headline = _intro ? "SPAR" : (_win ? "VICTORY" : (_lost ? "DEFEAT" : string_upper(_bout.phase)));
    if (_cue) _headline = string_upper(_bout.move);
    var _text = (_lost || _bout.phase == "miss") ? rose : (_cue ? yellow : sea);
    var _caption_y = (_bout.phase == "hit" || _bout.phase == "miss") ? 72 : 99;
    nh_box(183, _caption_y, 114, 36, ink, _text);
    nh_center(240, _caption_y + 8, _headline, _text, 2);
    if (_cue) {
        var _width = ceil(370 * clamp(_bout.remaining / max(1, _bout.duration), 0, 1));
        nh_inlay(55, 174, 370, 6, slate);
        if (_width > 1) nh_inlay(55, 174, _width, 6, _width < 100 ? rose : yellow);
    }
    if (_intro || _win || _lost) {
        var _line = _intro ? _rival.line : (_win ? "The bell rings for you!" : "Take a breath. Catch the next beat.");
        nh_center(240, 178, _line, cream);
        var _payout = _bout.reward > 0 ? "+" + string(_bout.reward) + " coins" : "Practice match";
        var _tip = _intro ? "Match the cue with Left, Up or Right before time runs out." : (_win ? _payout : "Each missed cue costs one heart.");
        nh_center(240, 194, _tip, muted);
        if (_intro) nh_center(240, 209, _payout, yellow);
    } else nh_spar_buttons(_bout);
    draw_set_color(#335e6e);
    draw_rectangle(55, 224, 424, 224, false);
    nh_keycap(62, 228, "ESC");
    nh_text(93, 231, "Leave", cream);
    if (_intro || _win || _lost) {
        nh_keycap(318, 228, "ENTER");
        nh_text(360, 231, _intro ? "Fight" : "Rematch", yellow);
    } else nh_center(363, 231, "ROUND   " + string(_bout.round), muted);
}
