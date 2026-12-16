// Only the active map is resident. A hidden layer lets the lighting passes
// draw it at the same snapped origin as actors, foreground and weather.
function nh_init_tilemaps() {
    world_layouts = nh_tile_layouts();
    tileset_pages = nh_tileset_pages();
    scenery_layer = layer_create(100, "Scenery");
    layer_set_visible(scenery_layer, false);
    scenery_map = -1;
}

function nh_room_layout(_inside) {
    if (_inside < 0) return world_layouts.street;
    if (_inside == 6) return world_layouts.terrace;
    return world_layouts.indoor;
}

function nh_load_tilemap(_district, _inside) {
    var _layout = nh_room_layout(_inside);
    var _page = _district;
    var _slot = 0;
    var _bank = 0;
    var _mirror = false;
    if (_inside == 6) {
        _bank = 3;
        _page = _district div 4;
        _slot = _district mod 4;
    } else if (_inside >= 0) {
        _bank = _inside >= 7 ? 2 : 1;
        _slot = _inside mod 7;
        _mirror = _inside >= 7 && (_district + _slot) mod 2 == 1;
    }
    var _tiles = tileset_pages[_bank][_page];
    if (scenery_map != -1) layer_tilemap_destroy(scenery_map);
    scenery_map = layer_tilemap_create(scenery_layer, 0, 0, _tiles, _layout.columns, _layout.rows);

    // The first row is reserved for the empty tile. Mirror both the column
    // order and each tile so windows stay aligned with the upper-room lights.
    var _per_row = _inside < 0 ? 1 : (_inside == 6 ? 2 : 3);
    var _stride = _per_row * _layout.columns;
    var _start = (_slot div _per_row * _layout.rows + 1) * _stride + (_slot mod _per_row) * _layout.columns;
    for (var _row = 0; _row < _layout.rows; _row++) {
        for (var _col = 0; _col < _layout.columns; _col++) {
            var _index = _start + _row * _stride + _col;
            var _dest = _mirror ? _layout.columns - 1 - _col : _col;
            tilemap_set(scenery_map, _mirror ? tile_set_mirror(_index, true) : _index, _dest, _row);
        }
    }
}
