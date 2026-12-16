// Each logical 32x40 cell is anchored at the feet. tools/actors.py removes
// transparent rows from body and leg sheets to keep them on one texture page.
function nh_actor_layer(_atlas, _cell, _cx, _cy, _flip, _clip) {
    var _stride = 40, _top = _cy - 40;
    if (_atlas == spr_player_outfits) {
        _stride = 21;
        _top += 13;
    } else if (_atlas == spr_player_footwear) {
        _stride = 12;
        _top += 28;
    }
    // Counter edges clip every layer at exactly the same screen-space row,
    // including the bobbing sleeves. No changes to the GPU scissor state.
    var _height = _cy <= _clip ? _stride : min(_stride, _clip - _top);
    if (_height <= 0) return;
    draw_sprite_part_ext(_atlas, 0, (_cell mod 48) * 32, (_cell div 48) * _stride,
        32, _height, _cx - 16 * _flip, _top, _flip, 1, c_white, 1);
}

// Citrus Shuffle. One pose per sixteenth at 120 BPM. Facing is in eighth
// turns from the camera. The sign mirrors the three-quarter and side views.
function nh_shuffle_pose(_step) {
    // Arms, legs, shoulder drop, jump, side step, head lean, facing.
    static _poses = [
        // Dip, heel flick and shoulder pop to the right.
        [14, 15, 2, 0, 0, 0, 0], [12, 3, 0, 0, 1, 1, 1],
        [12, 9, -1, 1, 3, 1, 1], [16, 1, 0, 0, 5, 0, 1],
        [22, 15, 1, 0, 6, -2, 0], [13, 6, -1, 0, 6, -1, 0],
        [13, 12, 0, 0, 4, -1, -1], [14, 0, 1, 0, 2, 0, 0],
        // Return across center, then a double tap on the left.
        [15, 15, 2, 0, 0, -1, 0], [13, 3, 0, 0, -2, 1, -1],
        [13, 9, -1, 1, -4, 1, -1], [16, 1, 0, 0, -5, 0, -1],
        [22, 15, 1, 0, -6, 2, 0], [12, 6, -1, 0, -6, 1, 0],
        [14, 15, 1, 0, -4, 0, 0], [12, 12, 0, 0, -2, 1, 1],
        // Wind up, pivot on a toe, land with palms open.
        [16, 15, 2, 0, 0, -1, -1], [21, 6, 0, 0, 1, 1, 0],
        [21, 9, -1, 1, 2, 1, 1], [14, 1, 0, 3, 3, 0, 2],
        [20, 0, -1, 4, 3, 0, 4], [14, 4, 0, 2, 2, 0, -2],
        [22, 15, 1, 0, 1, 0, -1], [22, 0, 0, 0, 0, 0, 0],
        // Two quick knee lifts, spring and a held final accent.
        [12, 9, -1, 0, 2, 1, 0], [14, 0, 1, 0, 0, 0, 0],
        [13, 12, -1, 0, -2, -1, 0], [15, 14, 2, 0, -1, 0, 0],
        [20, 15, -1, 4, 0, 0, 0], [20, 15, -1, 2, 0, 0, 0],
        [22, 15, 1, 0, 0, 0, 0], [22, 0, 0, 0, 0, 0, 0]
    ];
    return _poses[_step];
}

function nh_actor(_x, _y, _look, _dir, _act, _t, _clip = 4096) {
    var _view = (round(_dir / 45) + 10) mod 8;
    var _flip = _view > 4 ? -1 : 1;
    var _d = min(_view, 8 - _view);
    var _skin = _look[0];
    var _style = _look[1];
    var _top = _look[5] == 0 ? _look[4] : 5 + _look[5];
    var _bag = _look[10];

    // Separate feet, shoulders and head are offset at different phases of the
    // stride. The fringe and ponytail settle one frame after the head.
    var _ticks = floor(_t * 12);
    var _breath = sin(_t * 3.2 + _style);
    var _eye = ((_t + _skin * 0.54 + _style * 0.1) mod 3.7 < 0.13) ? 1 : 0;
    var _upper = 0;
    var _lower = 0;
    var _bob = _breath > 0.45 ? -1 : 0;
    var _lean = 0;
    var _nod = 0;
    var _sway = sin(_t * 3.2 + _style - 0.8) > 0.4 ? 1 : 0;
    var _prop = -1;
    var _air = 0;
    var _beat = _ticks mod 12;
    var _sixteenth = clamp(floor(_t * 8), 0, 31);
    switch (_act) {
        case "idle":
            // A brief glance, stretch or pocket check between breaths.
            var _rest = (_ticks + 13 * _style + 7 * _top) mod 118;
            if (_rest < 12) {
                if (_style mod 3 == 0) _lean = _rest < 8 ? 1 : 0;
                if (_style mod 3 == 1) _upper = _rest < 8 ? 14 : 0;
                if (_style mod 3 == 2) {
                    _upper = 15;
                    _nod = _rest < 8 ? 1 : 0;
                }
            }
            break;
        case "walk":
        case "run":
            var _run = _act == "run";
            var _phase = floor(_t * (_run ? 16 : 11)) mod 8;
            var _swing = _phase mod 4;
            _lower = _swing == 0 ? 0 : _swing + (_phase > 3 ? 3 : 0) + (_run ? 6 : 0);
            _upper = _swing == 0 ? 0 : (_swing == 2 ? 2 : 1) + (_phase > 3 ? 2 : 0) + (_run ? 4 : 0);
            _bob = _swing == 2 ? 0 : -1;
            _air = _run && _swing == 3 ? -1 : 0;
            _lean = (_d == 2 && _run) ? 2 : 0;
            _nod = (_swing == 3) ? 1 : 0;
            _sway = _swing < 2 ? 1 : 0;
            break;
        case "turn":
            _lean = 1;
            _nod = 1;
            _sway = 1;
            break;
        case "sit":
            _lower = 13;
            _upper = 9;
            _bob += 4;
            break;
        case "wave":
            _upper = _beat < 2 ? 16 : 10 + (floor(_beat / 2) mod 2);
            _lean = _upper == 10 ? 1 : 0;
            _nod = _beat < 2 ? 1 : 0;
            break;
        case "cheer":
            _upper = _beat < 3 ? 14 : 20;
            _lower = _beat < 3 ? 14 : 0;
            _air = _beat < 3 ? 1 : -round(5 * sin((_beat - 3) * pi / 9));
            _eye = 2;
            break;
        case "point":
            _upper = _beat < 2 ? 16 : 21;
            _lean = _beat < 4 ? 2 : 1;
            break;
        case "shrug":
            _upper = _beat < 3 ? 15 : 22;
            _bob = (_beat >= 4 && _beat < 9) ? -2 : 0;
            _nod = 1; _lean = 1;
            break;
        case "offer": case "highfive": case "five":
            _upper = (_act == "offer" || _beat > 1) ? 23 : 16;
            _lean = (_act == "five" && _beat < 6) ? 2 : 0;
            if (_act == "five") {
                _air = -round(abs(sin(pi * _beat / 12)) * 2);
                _eye = 2;
            }
            break;
        case "shuffle":
            var _key = nh_shuffle_pose(_sixteenth);
            _upper = _key[0];
            _lower = _key[1];
            _bob = _key[2];
            _air = -_key[3];
            _x += _key[4];
            _lean = _key[5];
            _d = abs(_key[6]);
            _flip = _key[6] < 0 ? -1 : 1;
            _nod = _bob > 0 ? 1 : 0;
            _sway = _air < 0 || _sixteenth mod 4 == 1 ? 1 : 0;
            _eye = (_sixteenth mod 8 == 4 || _sixteenth >= 28) ? 2 : 0;
            break;
        case "dance":
            _upper = _beat < 6 ? 12 : 13;
            _lower = _beat mod 6 < 3 ? 15 : 0;
            _air = _beat mod 6 == 4 ? -2 : 0;
            _lean = _upper == 12 ? 2 : -2;
            _bob = _beat mod 6 < 2 ? 1 : -1;
            _sway = _beat mod 6 < 4 ? 1 : 0;
            _eye = 2;
            break;
        case "laugh":
            _upper = 14;
            _eye = 2;
            _bob = _beat mod 3 == 1 ? -1 : 0;
            _nod = _beat mod 3 == 2 ? 1 : 0;
            break;
        case "sleep":
            _upper = 15;
            _lower = 14;
            _bob += 4;
            _eye = 1;
            _nod = 2;
            _lean = 1;
            break;
        case "interact":
            _upper = _beat < 3 ? 14 : 16;
            _lean = _beat < 3 ? 0 : 1;
            _nod = 1;
            break;
        case "pickup":
            _upper = _beat < 5 ? 17 : 14;
            _lower = _beat < 5 ? 14 : 0;
            _bob = _beat < 5 ? 3 : 0;
            _nod = _beat < 5 ? 2 : 0;
            _prop = _beat < 3 ? -1 : 3;
            break;
        case "phone":
        case "eat":
        case "drink":
            _upper = 18;
            _prop = _act == "phone" ? 0 : (_act == "drink" ? 1 : 2);
            _nod = _prop == 0 ? 1 : (_beat < 4 ? -1 : 0);
            if (_prop > 0 && _beat < 4) _eye = 1;
            break;
        case "umbrella": _upper = 19; break;
    }
    _x = round(_x);
    _y = round(_y);
    var _feet = _y + _air;
    var _shoulder = _feet + _bob;
    var _hx = _x + _lean * _flip;
    var _hy = _shoulder + _nod;
    var _hair = _style * 60 + _look[2] * 10 + _sway * 5 + _d;
    var _pose = _upper * 5 + _d;

    if (_y <= _clip) nh_actor_layer(spr_player_faces, 960, _x, _y + 2, 1, _clip);
    if (_style == 1 || _style >= 3) nh_actor_layer(spr_player_faces, 600 + _hair, _hx, _hy, _flip, _clip);
    if (_bag > 0 && _d < 2) nh_actor_layer(spr_player_outfits, 2040 + _bag * 5 + _d, _x, _shoulder, _flip, _clip);
    nh_actor_layer(spr_player_footwear, _look[6] * 80 + _lower * 5 + _d, _x, _feet, _flip, _clip);
    nh_actor_layer(spr_player_footwear, (6 + _look[7]) * 80 + _lower * 5 + _d, _x, _feet, _flip, _clip);
    nh_actor_layer(spr_player_outfits, _top * 120 + _pose, _x, _shoulder, _flip, _clip);
    if (_bag > 0) nh_actor_layer(spr_player_outfits, 2070 + _bag * 5 + _d, _x, _shoulder, _flip, _clip);
    if (_upper == 19) nh_actor_layer(spr_player_faces, 560 + _d, _x, _shoulder, _flip, _clip);
    nh_actor_layer(spr_player_outfits, (11 + _skin) * 120 + _pose, _x, _shoulder, _flip, _clip);
    nh_actor_layer(spr_player_faces, _skin * 5 + _d, _hx, _hy, _flip, _clip);
    if (_d < 3) nh_actor_layer(spr_player_faces, 30 + _eye * 30 + _look[3] * 5 + _d, _hx, _hy, _flip, _clip);
    nh_actor_layer(spr_player_faces, 120 + _hair, _hx, _hy, _flip, _clip);
    if (_look[9] > 0) nh_actor_layer(spr_player_faces, 510 + _look[9] * 5 + _d, _hx, _hy, _flip, _clip);
    if (_look[8] > 0) nh_actor_layer(spr_player_faces, 480 + _look[8] * 5 + _d, _hx, _hy, _flip, _clip);
    if (_prop >= 0 && _d < 3) {
        var _reach = (_prop == 1 || _prop == 2) && _beat >= 4 ? 3 : 0;
        nh_actor_layer(spr_player_faces, 540 + _prop * 5 + _d, _x, _shoulder + _reach, _flip, _clip);
    }
    if (_upper == 19) nh_actor_layer(spr_player_faces, 565 + _d, _x, _shoulder - 5, _flip, _clip);
    if (_act == "five" && _beat >= 2 && _beat < 8) {
        var _a = _x + 14 * _flip;
        draw_set_color(#fec367);
        draw_line(_a, _y - 33, _a, _y - 29);
        draw_line(_a - 4, _y - 31, _a - 2, _y - 29);
        draw_line(_a + 4, _y - 31, _a + 2, _y - 29);
    }
    if (_act == "sleep") nh_actor_layer(spr_player_faces, 961, _x, _shoulder - floor(_beat / 2), 1, _clip);
    if (_upper == 10) nh_actor_layer(spr_player_faces, 962, _x, _shoulder, _flip, _clip);
    if (_act == "dance" && _beat mod 6 < 3) {
        nh_actor_layer(spr_player_faces, 963, _x, _shoulder, _upper == 12 ? 1 : -1, _clip);
    }
    // A few orange and mint pixels trace the shoulder accents.
    if (_act == "shuffle" && _sixteenth mod 8 >= 4 && _sixteenth mod 8 < 7) {
        var _rise = _sixteenth mod 4;
        for (var _side = -1; _side <= 1; _side += 2) {
            var _sx = _x + _side * (13 + _rise * 2);
            var _sy = _shoulder - 21 - _rise * 3;
            if (_sy + 2 >= _clip) continue;
            draw_set_color(_side < 0 ? #fec367 : #86e3b6);
            draw_rectangle(_sx - 1, _sy, _sx + 1, _sy, false);
            draw_rectangle(_sx, _sy - 1, _sx, _sy + 1, false);
            draw_point(_sx - 3 * _side, _sy - 4);
        }
    }
}
