// Collision uses world-space feet. Project onto the narrower painted floor
// only when drawing. Keep the axis order in sync with world/collision.rs.
function nh_tile_blocked(_layout, _x, _y) {
    for (var _i = 0; _i < array_length(_layout.solids); _i++) {
        var _solid = _layout.solids[_i];
        var _left = _solid.col * _layout.tileWidth;
        var _top = _solid.row * _layout.tileHeight;
        if (_x >= _left && _x < _left + _solid.span * _layout.tileWidth
            && _y >= _top && _y < _top + _solid.depth) return true;
    }
    return false;
}

function nh_predict_movement(_input) {
    if (is_undefined(hero)) return;
    var _distance = point_distance(0, 0, _input.dx, _input.dy);
    if (_distance == 0) return;
    var _step = (_input.sprint ? 4 : 2) / _distance;
    var _layout = nh_room_layout(hero.inside);
    var _bounds = _layout.bounds;
    var _next_x = clamp(px + _input.dx * _step, _bounds[0], _bounds[1]);
    if (!nh_tile_blocked(_layout, _next_x, py)) px = _next_x;
    var _next_y = clamp(py + _input.dy * _step, _bounds[2], _bounds[3]);
    if (!nh_tile_blocked(_layout, px, _next_y)) py = _next_y;
}
