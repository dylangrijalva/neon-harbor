// Each row contains twelve hand-drawn frames, anchored 24 pixels from the
// left edge and 46 pixels from the top. Clip them with the same counter as
// the sleeves so a hand can pass behind the desk while the cup stays visible.
function nh_cast_prop(_tool, _frame, _x, _y, _flip, _edge) {
    var _h = clamp(_edge - _y + 46, 0, 48);
    if (_h > 0) draw_sprite_part_ext(spr_resident_poses, 0, _frame * 48, _tool * 48, 48, _h,
        _x - 24 * _flip, _y - 46, _flip, 1, c_white, 1);
}

// Older snapshots may lack a motion track. All consumers must choose the
// same rig before using tool, manner and pace.
function nh_cast_has_motion(_p) {
    if (!variable_struct_exists(_p, "motion") || !is_array(_p.motion)) return false;
    var _m = _p.motion;
    return array_length(_m) >= 3 && is_numeric(_m[0]) && is_numeric(_m[1]) && is_numeric(_m[2])
        && _m[0] >= 0 && _m[0] < 32 && floor(_m[0]) == _m[0]
        && _m[1] >= 0 && _m[1] < 8 && floor(_m[1]) == _m[1] && _m[2] > 0;
}

// Use the shared directional rig. Feet follow actual interpolated travel,
// while the upper body follows the owner's personal cadence and work cycle.
function nh_cast_actor(_p, _x, _y, _pose, _t, _edge = 4096) {
    if (!nh_cast_has_motion(_p)) {
        nh_actor(_x, _y, _p.look, _p.dir, _pose, _t, _edge);
        return;
    }
    var _look = _p.look, _tool = _p.motion[0], _manner = _p.motion[1];
    var _pace = _p.motion[2] * .01;
    var _seed = _look[0] + _look[1] * 7 + _look[2] * 23 + _look[6] * 31 + _look[9] * 41;
    var _age = _t * _pace + _seed * .173;
    var _clock = frac(_age / (4.2 + _manner * .35));
    var _beat = _age * 2 * pi, _pulse = sin(_beat), _breath = sin(_beat * .44);
    var _moving = _p.dx != 0 || _p.dy != 0;
    var _music = _p.job == "musician";
    var _dance = _pose == "dance" && !_music;
    var _cover = _pose == "umbrella" && !_music;
    var _opening = _clock > .62 && _clock < .87;
    var _work = (_moving ? 0.31 : 0.58) + .42 * max(0, sin((_clock - .39) * 2 * pi));
    var _dir = _p.dir;
    if (!_moving && !_dance) {
        _dir = 270;
        if (_clock < .14) _dir = (_seed mod 2 == 0 ? 225 : 315);
    }
    var _view = (round(_dir / 45) + 10) mod 8;
    var _flip = _view > 4?-1:1;
    var _d = min(_view, 8 - _view);
    var _skin = _look[0], _style = _look[1], _bag = _look[10];
    var _top = _look[5] == 0?_look[4]:5 + _look[5];

    // A stride is measured in pixels. Short steps, high knees and the
    // weight transfer of a heavy basket read differently even in profile.
    var _stride = 21 + (_manner mod 3) * 3;
    var _distance = (_p.sx * _p.dx + _p.sy * _p.dy) / max(1, point_distance(0, 0, _p.dx, _p.dy));
    var _step = frac(abs(_distance) / _stride + .013 * _seed);
    var _swing = _step * 2 * pi;
    var _phase = floor(_step * 8) mod 8, _leg = _phase mod 4;
    var _lower = 0, _upper = 16, _lift = 0;
    var _bob = -.45 - .54 * _breath, _lean = 0, _nod = 0, _reach = 0;
    var _happy = false, _show = true;
    var _blink = frac(_age / (3.1 + .19 * _manner)) < .033;
    if (_moving) {
        _lower = _leg == 0?0:_leg + (_phase > 3?3:0);
        _bob = -.75 - .75 * cos(_swing * 2);
        _nod = .6 * sin(_swing * 2 - .8);
    }
    // Eight weight shifts, each layered with the individual's hand rhythm.
    switch (_manner) {
        case 0: // drift
            _lean = .84 * sin(_beat * .46);
            _nod += .8 * sin(_beat * .41 - .6);
            break;
        case 1: // long purposeful steps
            _lean = _moving?1.6:1.3 * _work;
            _nod -= .66;
            if (_moving) _bob -= .74 * cos(_swing * 2);
            break;
        case 2: // close inspection
            _lean = _moving?1:round(_work);
            _nod += .9 * _work + .6 * cos(_beat * .67);
            if (!_moving && _opening) _upper = 15;
            break;
        case 3: // skip on alternate steps
            if (_moving) _lift = -round(2.7 * max(0, sin(_swing)));
            else _bob -= 1.9 * max(0, _pulse) * _work;
            _lean = _moving?1:sin(_beat);
            _happy = _opening;
            break;
        case 4: // quick high knees
            if (_moving && _leg != 0) _lower += 6;
            _lean = _moving?1.5:1.1 * _pulse * _work;
            _nod += .83 * sin(_beat * 1.5);
            break;
        case 5: // heel-to-toe sway
            _lean = 1.5 * (_moving?sin(_swing):sin(_beat * .55));
            _nod += .84 * sin(_beat * .55 - .75);
            if (!_moving && _opening && _pulse < 0) _lower = 15;
            break;
        case 6: // rhythmic bounce
            _bob += 1.15 * (_moving?sin(_swing * 2):_pulse * _work);
            _nod -= .68 * cos(_beat);
            _happy = _pulse > .65 && _opening;
            break;
        case 7: // steady shoulders under a load
            _bob = _bob * .56;
            _lean = _moving?1.2:-.84 * _breath;
            _nod += .65 * _breath;
            break;
    }

    // Reach, glance and settle against the proper instrument beat. Choose a
    // quieter cadence on the road, then perform the whole routine at a stop.
    var _speed = (_tool == 16 || _tool == 17 || _tool == 6)?1.28:.78;
    var _play = frac(_age * _speed);
    var _frame = floor(_play * 12);
    var _arc = sin(_play * 2 * pi);
    switch (_tool) {
        case 0: case 10: case 15: case 19:
            _reach = 1.2 * _arc * _work;
            _nod += _arc > 0.35 ? 0.65 : 0;
            break;
        case 1: case 14:
            _upper = 14;
            _reach = _moving?1:0;
            _lean -= .64;
            break;
        case 2:
            _reach = 1.8 * cos(_play * 2 * pi) * _work;
            _nod += _reach * .65;
            _upper = _frame < 2?14:16;
            break;
        case 3: case 9: case 23:
            _upper = _opening?15:14;
            _nod += _opening?1.2:.43;
            _reach = _opening?0:1;
            break;
        case 4: case 6: case 12: case 18:
            _lean += .95 * _arc;
            _reach = 1.2 * cos(_play * 2 * pi) * _work;
            break;
        case 5: case 7: case 20: case 21: case 22:
            _lean += 1.18 * _arc * _work;
            _upper = _frame < 7?16:14;
            _nod += .9 * cos(_play * 2 * pi);
            break;
        case 8: case 11: case 13:
            _reach = _opening?-1:1;
            _upper = _opening?18:14;
            _blink = _blink || (_opening && _tool == 8 && _arc < 0);
            _nod += _opening?-.85:.4;
            break;
        case 16:
            _lean += 1.25 * _arc;
            _nod += 1.1 * sin(_play * 4 * pi);
            _upper = _frame mod 6 < 3?14:16;
            _happy = _opening;
            if (!_moving) {
                _lower = _arc > .25?15:0;
                _bob -= 1.1 * abs(_arc);
            }
            break;
        case 17:
            _lean += .82 * _arc;
            _nod += cos(_play * 2 * pi);
            _upper = _arc > .5?14:16;
            break;
    }
    if (_cover) {
        _upper = 19;
        _tool = 24 + ((_seed + _manner) mod 8);
        _reach = -2;
        _frame = floor(frac(_age * .63) * 12);
    } else if (_dance) {
        _upper = _pulse > 0?12:13;
        _lower = _pulse > .35?15:0;
        _lean = _pulse * 2.3;
        _lift = -round(2.4 * abs(sin(_beat)));
        _happy = true;
        _show = false;
    } else if (!_moving && _opening) {
        if (_pose == "eat" || _pose == "phone") {
            nh_actor(_x, _y, _look, _dir, _pose, _age, _edge);
            if (_pose == "phone" && _y - 21 < _edge) nh_glow(_x - 4, _y - 21, 10, #55d6eb, .20);
            return;
        }
        if (_pose == "wave" && _tool != 16) {
            _upper = _pulse > 0?10:11;
            _happy = true;
        }
    }
    var _eye = _blink?1:(_happy?2:0);
    var _feet = _y + _lift;
    var _shoulder = _feet + round(_bob);
    var _hx = _x + round(_lean) * _flip, _hy = _shoulder + round(_nod);
    var _sway = (_moving?sin(_swing - .72):sin(_beat * .44 - .72)) > 0?1:0;
    var _hair = _style * 60 + _look[2] * 10 + _sway * 5 + _d;
    var _sleeve = _upper * 5 + _d;
    var _hand = _x + min(2, _d) * _flip;
    var _level = _tool == 7?_feet:_shoulder + round(_reach);

    if (_y <= _edge) nh_actor_layer(spr_player_faces, 960, _x, _y + 2, 1, _edge);
    if (_show && !_cover && _d > 2) nh_cast_prop(_tool, _frame, _hand, _level, _flip, _edge);
    if (_style == 1 || _style >= 3) nh_actor_layer(spr_player_faces, 600 + _hair, _hx, _hy, _flip, _edge);
    if (_bag > 0 && _d < 2) nh_actor_layer(spr_player_outfits, 2040 + _bag * 5 + _d, _x, _shoulder, _flip, _edge);
    nh_actor_layer(spr_player_footwear, _look[6] * 80 + _lower * 5 + _d, _x, _feet, _flip, _edge);
    nh_actor_layer(spr_player_footwear, (6 + _look[7]) * 80 + _lower * 5 + _d, _x, _feet, _flip, _edge);
    nh_actor_layer(spr_player_outfits, _top * 120 + _sleeve, _x, _shoulder, _flip, _edge);
    if (_bag > 0) nh_actor_layer(spr_player_outfits, 2070 + _bag * 5 + _d, _x, _shoulder, _flip, _edge);
    if (_cover) nh_actor_layer(spr_player_faces, 560 + _d, _x, _shoulder, _flip, _edge);
    nh_actor_layer(spr_player_outfits, (11 + _skin) * 120 + _sleeve, _x, _shoulder, _flip, _edge);
    nh_actor_layer(spr_player_faces, _skin * 5 + _d, _hx, _hy, _flip, _edge);
    if (_d < 3) nh_actor_layer(spr_player_faces, 30 + _eye * 30 + _look[3] * 5 + _d, _hx, _hy, _flip, _edge);
    nh_actor_layer(spr_player_faces, 120 + _hair, _hx, _hy, _flip, _edge);
    if (_look[9] > 0) nh_actor_layer(spr_player_faces, 510 + _look[9] * 5 + _d, _hx, _hy, _flip, _edge);
    if (_look[8] > 0) nh_actor_layer(spr_player_faces, 480 + _look[8] * 5 + _d, _hx, _hy, _flip, _edge);
    if (_show && (_d <= 2 || _cover)) nh_cast_prop(_tool, _frame, _cover?_x:_hand, _level, _flip, _edge);
}
