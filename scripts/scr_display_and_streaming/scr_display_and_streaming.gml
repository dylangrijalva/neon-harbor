// Each address is an independent composition. Load only the current district
// and storey, and retain a shared page when crossing doors on the same floor.
function nh_load_area(_d, _inside) {
    var _area = _d * 16 + _inside;
    if (current_area == _area)return;
    var _group;
    if (_inside < 0) _group = "Quay" + string(_d);
    else if (_inside == 6) _group = "Atlas" + string((36 + _d) div 4);
    else if (_inside == 13) _group = "Bellwake";
    else if (_inside >= 7) _group = "Loft" + string(_d);
    else _group = "Floor" + string(_d);
    var _want = [_group];
    for (var _i = 0;_i < array_length(_want);_i++) {
        if (!array_contains(loaded_atlases, _want[_i])) {
            if (texturegroup_get_status(_want[_i]) == texturegroup_status_unloaded)texturegroup_load(_want[_i]);
        }
    }
    for (var _i = 0;_i < array_length(loaded_atlases);_i++) {
        if (!array_contains(_want, loaded_atlases[_i])) texturegroup_unload(loaded_atlases[_i]);
    }
    loaded_atlases = _want;
    target_room = world_rooms[_d][_inside + 1];
    current_area = _area;
    if (test_mode != "")show_debug_message("ATLAS " + json_stringify(_want));
}
function nh_present() {
    var _w = max(1, window_get_width()), _h = max(1, window_get_height());
    var _fit = min(_w / 480, _h / 270);
    if (_fit < 1 && !window_get_fullscreen() && _w > 1 && _h > 1) {
        window_set_size(max(480, _w), max(270, _h));
    }
    display_scale = max(1, floor(_fit));
    display_left = floor((_w - 480 * display_scale) / 2);
    display_top = floor((_h - 270 * display_scale) / 2);
    draw_clear(#000112);
    if (surface_exists(application_surface)) {
        gpu_set_texfilter(false);
        gpu_set_blendenable(false);
        draw_surface_ext(application_surface, display_left, display_top, display_scale, display_scale, 0, c_white, 1);
        gpu_set_blendenable(true);
    }
    if (display_shot != "") {
        var _file = "nh-Benchmark-" + display_shot + "-frame.png";
        screen_save(_file);
        show_debug_message("SHOT " + game_save_id + _file);
        display_shot = "";
    }
}
function nh_cursor_x() {
    return (window_mouse_get_x() - display_left) / display_scale;
}
function nh_cursor_y() {
    return (window_mouse_get_y() - display_top) / display_scale;
}

// Dynamic groups are read asynchronously. Do not draw unloaded sprite pages,
// even on the first frame before the main menu has entered the station.
function nh_area_ready() {
    if (room != target_room || scenery_map == -1) return false;
    for (var _i = 0;_i < array_length(loaded_atlases);_i++) {
        var _state = texturegroup_get_status(loaded_atlases[_i]);
        if (_state < texturegroup_status_loaded)return false;
        if (_state == texturegroup_status_loaded)texture_prefetch(loaded_atlases[_i]);
    }
    return true;
}
function nh_boarding() {
    draw_clear(#0c0e25);
    nh_marquee(24);
    // The railcar loops while the texture banks load. Its distance is not
    // a progress percentage, so a stalled disk cannot indicate completion.
    for (var _i = 0; _i < 3; _i++) {
        draw_sprite_part(spr_station_interface, 0, 184, 360, 160, 62, 160 * _i, 145);
    }
    draw_set_color(#000112);
    draw_rectangle(0, 200, 479, 208, false);
    draw_set_color(#5f8697);
    draw_rectangle(0, 200, 479, 201, false);
    for (var _i = 0; _i < 60; _i++) {
        draw_set_color(#c28952);
        draw_rectangle(_i * 8, 203, _i * 8 + 3, 204, false);
    }
    var _x = floor(296 * frac(clock_s * .34)) - 104;
    for (var _i = 0; _i < 2; _i++) draw_sprite_part(spr_station_interface, 0, 184, 424, 104, 22, _x + 296 * _i, 178);
    nh_center(240, 222, "BOARDING   /   TIDELINE EXPRESS", #86e3b6);
}
