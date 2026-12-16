// Keep one coherent sheet set per area. The station ticket window borrows the
// actual viaduct from the last street sheet. Other areas can release that page.
function nh_load_area(_d, _inside) {
    var _area = _d * 16 + _inside;
    if (current_area == _area)return;
    var _want = [];
    if (_inside < 0) {
        for (var _i = 0;_i < 3;_i++) {
            var _sheet = blocks[_d][_i];
            var _tag = _sheet < 0?"Station":"Atlas" + string(_sheet div 4);
            if (!array_contains(_want, _tag))array_push(_want, _tag);
        }
    }else if (_inside == 6) {
        array_push(_want, "Atlas" + string((36 + _d) div 4));
    }else if (_inside >= 7) {
        array_push(_want, "Atlas" + string((44 + nh_address(_d, _inside).layout) div 4));
    }else {
        var _type = nh_kind(_d, _inside);
        array_push(_want, "Atlas" + string(interiors[$ _type] div 4));
        if (_type == "station")array_push(_want, "Atlas5");
    }
    for (var _i = 0;_i < array_length(_want);_i++) {
        if (!array_contains(loaded_atlases, _want[_i])) {
            if (texturegroup_get_status(_want[_i]) == texturegroup_status_unloaded)texturegroup_load(_want[_i]);
        }
    }
    for (var _i = 0;_i < array_length(loaded_atlases);_i++) {
        if (!array_contains(_want, loaded_atlases[_i])) texturegroup_unload(loaded_atlases[_i]);
    }
    loaded_atlases = _want;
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
    for (var _i = 0;_i < array_length(loaded_atlases);_i++) {
        var _state = texturegroup_get_status(loaded_atlases[_i]);
        if (_state < texturegroup_status_loaded)return false;
        if (_state == texturegroup_status_loaded)texture_prefetch(loaded_atlases[_i]);
    }
    return true;
}
function nh_boarding() {
    draw_clear(#0c0e25);
    nh_center(240, 109, "TIDELINE   /   RAILWAY", #86e3b6, 2);
    draw_set_color(#435058);
    draw_rectangle(152, 150, 328, 151, false);
    var _x = 154 + floor(128 * frac(clock_s * .65));
    for (var _car = 0;_car < 3;_car++) {
        var _u = _x + _car * 16;
        draw_set_color(#f98765);
        draw_rectangle(_u, 137, _u + 13, 147, false);
        draw_set_color(#fefb9a);
        draw_rectangle(_u + 1, 135, _u + 12, 137, false);
        draw_set_color(#2b2549);
        for (var _i = 0;_i < 3;_i++)draw_rectangle(_u + 2 + _i * 4, 139, _u + 3 + _i * 4, 142, false);
        draw_rectangle(_u + 2, 147, _u + 4, 149, false);
        draw_rectangle(_u + 9, 147, _u + 11, 149, false);
    }
}
