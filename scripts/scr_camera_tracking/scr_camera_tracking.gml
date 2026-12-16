// Coordinates are in world pixels. Keep the damped center continuous and snap
// once, at the world -> screen boundary shared by scenery, actors and labels.
function nh_camera_init() {
    view_lead_x = 0;
    view_lead_y = 0;
    view_pan = undefined;
    view_focus_x = px;
    view_focus_y = py;
    zoom = zoom > 1 ? 2 : 1; // Migrate profiles with the old fractional zoom.
}

function nh_camera_floor(_feet) {
    // At a threshold leave the upper storey visible. Move the frame down
    // with the player until the near parapet reaches the bottom of the view.
    // eaves span rows 43–79 near a doorstep. Ease into the parapet
    // before reaching the rail so the lower limit never jolts the frame.
    var _travel = clamp((_feet - 176) / 88, 0, 1);
    return 30 + 20 * _travel * (2 - _travel);
}

// A shot starts from the live camera and returns to the moving follow point.
// The hold may be zero for a single continuous arrival sweep.
function nh_camera_cue(_left, _top, _in, _hold, _out) {
    view_pan = {from_x: cx, from_y: cy, to_x: clamp(_left, 0, 960), to_y: clamp(_top, 0, 50),
        enter: _in, hold: _hold, leave: _out, age: 0};
}

function nh_camera_enter(_me, _reveal) {
    view_lead_x = 0;
    view_lead_y = 0;
    view_pan = undefined;
    view_focus_x = _me.x;
    view_focus_y = _me.y;
    if (_me.inside >= 0) {
        cx = 0;
        cy = 0;
        return;
    }
    cx = clamp(_me.x - 240, 0, 960);
    cy = nh_camera_floor(_me.y);
    if (_reveal) {
        // Arrive looking up at the platform and descend to street level.
        var _side = _me.x > 720 ? -1 : 1;
        var _reach = _me.d == 6 ? 76 : 56;
        nh_camera_cue(cx + _side * _reach, 0, 0, .13, .94);
        cx = view_pan.to_x;
        cy = view_pan.to_y;
    }
}

function nh_camera_ease(_k) {
    _k = clamp(_k, 0, 1);
    return _k * _k * (3 - 2 * _k);
}

function nh_camera_step(_dt) {
    if (hero.inside >= 0) {
        cx = 0;
        cy = 0;
        return;
    }
    var _moving = hero.dx != 0 || hero.dy != 0;
    var _turn = 1 - exp(-_dt * (_moving?7:4));
    // Ease anticipation away as the camera approaches a hard boundary.
    var _edge = hero.dx > 0 ? 1200 - px : px - 240;
    var _ahead = hero.dx * (hero.sprint ? 33 : 22) * nh_camera_ease(_edge / 108);
    view_lead_x = lerp(view_lead_x, _ahead, _turn);
    view_lead_y = lerp(view_lead_y, hero.dy * 6, _turn);
    var _tx = px + view_lead_x, _ty = py + view_lead_y;
    var _ax = 1 - exp(-_dt * 9), _ay = 1 - exp(-_dt * 7);
    view_focus_x = lerp(view_focus_x, _tx, _ax);
    view_focus_y = lerp(view_focus_y, _ty, _ay);
    var _left = clamp(_tx - 240, 0, 960), _top = clamp(nh_camera_floor(py) + view_lead_y, 0, 50);
    if (!is_undefined(view_pan)) {
        var _p = view_pan;
        // Do not spend an arrival shot waiting for a texture page.
        if (nh_area_ready()) _p.age += _dt * (_moving?2.5:1);
        var _t = _p.age - _p.enter - _p.hold;
        if (_p.age < _p.enter) {
            var _k = nh_camera_ease(_p.age / _p.enter);
            cx = lerp(_p.from_x, _p.to_x, _k);
            cy = lerp(_p.from_y, _p.to_y, _k);
        } else {
            var _k = nh_camera_ease(_t / max(.001, _p.leave));
            cx = lerp(_p.to_x, _left, _k);
            cy = lerp(_p.to_y, _top, _k);
            if (_t >= _p.leave) view_pan = undefined;
        }
        view_focus_x = _tx + cx - _left;
        view_focus_y = _ty + (cy - _top) * .5;
    } else {
        cx = lerp(cx, _left, _ax);
        cy = lerp(cy, _top, _ay);
    }
    view_focus_x = clamp(view_focus_x, px - 72, px + 72);
    view_focus_y = clamp(view_focus_y, py - 27, py + 27);
    // Keep the player in frame even across a server position correction.
    cx = clamp(cx, clamp(px - 424, 0, 960), clamp(px - 56, 0, 960));
    cy = clamp(cy, max(0, py - 239), 50);
}
