#macro ink #0c0e25
#macro slate #2b2549
#macro sea #86e3b6
#macro cream #fff6cb
#macro yellow #fec367
#macro muted #a2c1d5
#macro rose #f98765

// Draw on the same pixel grid as the type atlas. The small version is also
// used by shop signs and name tags, where a second rim would obscure the text.
function nh_inlay(_x, _y, _w, _h, _tone, _cut = 1) {
    draw_set_color(_tone);
    var _r = _x + _w - 1, _b = _y + _h - 1;
    draw_rectangle(_x, _y + _cut, _r, _b - _cut, false);
    for (var _i = 0; _i < _cut; _i++) {
        var _d = _cut - _i;
        draw_rectangle(_x + _d, _y + _i, _r - _d, _y + _i, false);
        draw_rectangle(_x + _d, _b - _i, _r - _d, _b - _i, false);
    }
}
// The bars on each side are the brass clips that hold the dark station glass.
function nh_box(_x, _y, _w, _h, _fill = ink, _edge = #335e6e) {
    _x = round(_x);
    _y = round(_y);
    _w = round(_w);
    var _cut = min(_w div 3, (_h >= 26 ? 4 : (_h >= 15 ? 3 : 2)));
    nh_inlay(_x, _y, _w, _h, _edge, _cut);
    nh_inlay(_x + 1, _y + 1, _w - 2, _h - 2, _fill, max(0, _cut - 1));
    if (_w < 14) return;
    if (_h == 12 && _edge == ink) {
        draw_set_color(#335e6e);
        draw_rectangle(_x + 1, _y + 4, _x + 1, _y + 7, false);
        draw_rectangle(_x + _w - 2, _y + 4, _x + _w - 2, _y + 7, false);
        return;
    }
    if (_h < 15 || _fill == _edge) return;
    var _light = _fill == sea || _fill == cream || _fill == yellow || _fill == rose;
    draw_set_color(_light ? #f9fffd : (_fill == ink ? #2d4463 : #5f8697));
    draw_rectangle(_x + 4, _y + 1, _x + _w - 5, _y + 1, false);
    draw_set_color(_light ? (_fill == sea ? #44a091 : #c4a672) : #000112);
    draw_rectangle(_x + 4, _y + _h - 2, _x + _w - 5, _y + _h - 2, false);
    if (_h < 22 || _w < 46) return;
    for (var _i = 0; _i < 2; _i++) {
        var _a = _x + _i * (_w - 2), _b = _y + (_h div 2);
        draw_set_color(#866240);
        draw_rectangle(_a, _b - 3, _a + 1, _b + 3, false);
        draw_set_color(yellow);
        draw_rectangle(_a, _b - 2, _a + 1, _b, false);
    }
}

// A stamp is centered on the original 12 px sign grid. Its two-pixel
// overhang is reserved for the border and the tips of individual ornaments.
enum HarborStamp {
    Cab, Map, Satchel, Notes, People, Coat, Gear, Ticket, Chat, Coin,
    Sun, Moon, Cloud, Rain, Bolt, Fog, Wind, Ramen, Tea,
    Cap, Apple, Bell, Flower, Core, Knot, Cog, Prism, Glass, Quartz, Seed, Pin, Shell,
    Atlas, Phone, Star, Pointer, Letter, Radio, Lock, Arrow, Snow
}
function nh_stamp(_x, _y, _id, _size = 1) {
    draw_sprite_part_ext(spr_station_interface, 0, (_id mod 32) * 16, 512 + (_id div 32) * 16, 16, 16,
        round(_x) - 2 * _size, round(_y) - 2 * _size, _size, _size, c_white, 1);
}
function nh_item_stamp(_item) {
    switch (_item) {
        case "Miso bowl": return HarborStamp.Ramen;
        case "Mint tea": return HarborStamp.Tea;
        case "Copper cap": return HarborStamp.Cap;
        case "Star apple": return HarborStamp.Apple;
        case "Brass bell": return HarborStamp.Bell;
        case "Indigo flower": return HarborStamp.Flower;
        case "Sky atlas": return HarborStamp.Atlas;
        case "Core prism": return HarborStamp.Core;
        case "Silk knot": return HarborStamp.Knot;
        case "Brass cog": return HarborStamp.Cog;
        case "Prism": return HarborStamp.Prism;
        case "Sea glass": return HarborStamp.Glass;
        case "Quartz": return HarborStamp.Quartz;
        case "Fern seed": return HarborStamp.Seed;
        case "Rail pin": return HarborStamp.Pin;
        case "Sky shell": return HarborStamp.Shell;
    }
    return HarborStamp.Satchel;
}
function nh_rivet(_x, _y) {
    draw_set_color(ink);
    draw_rectangle(_x - 1, _y - 1, _x + 2, _y + 2, false);
    draw_set_color(#866240);
    draw_rectangle(_x, _y, _x + 1, _y + 1, false);
    draw_set_color(cream);
    draw_point(_x, _y);
}
function nh_keycap(_x, _y, _key, _pressed = false, _enabled = true) {
    var _w = nh_len(_key) + 10, _drop = _pressed ? 2 : 0;
    nh_inlay(_x, _y, _w, 14, ink, 2);
    nh_inlay(_x + 1, _y + 2, _w - 2, 11, #866240);
    nh_inlay(_x + 1, _y + 1 + _drop, _w - 2, 10, _enabled ? (_pressed ? yellow : cream) : #8ea4bc);
    nh_text(_x + 5, _y + 1 + _drop, _key, _enabled ? ink : #2d4463);
    return _w;
}
function nh_held(_key) {
    if (test_mode == "Gallery") return gallery_ui == "pressed" && _key == vk_enter;
    if (keyboard_check(_key)) return true;
    if (pad < 0) return false;
    if (_key == vk_enter) return gamepad_button_check(pad, gp_face1);
    if (_key == vk_escape) return gamepad_button_check(pad, gp_face2);
    if (_key == vk_up) return gamepad_button_check(pad, gp_padu);
    if (_key == vk_down) return gamepad_button_check(pad, gp_padd);
    if (_key == vk_left) return gamepad_button_check(pad, gp_padl);
    if (_key == vk_right) return gamepad_button_check(pad, gp_padr);
    return false;
}
// Hide the system arrow only on screens that actually accept clicks.
// Previewing a gallery state must never move or replace the real cursor.
function nh_pointer() {
    static _hidden = false;
    var _enabled = (panel == "title" || panel == "emote") && !joining;
    if (test_mode == "Gallery") {
        if (_enabled && (gallery_ui == "hover" || gallery_ui == "pressed")) {
            if (panel == "title") nh_stamp(299, 231, HarborStamp.Pointer);
            else nh_stamp(391, 135, HarborStamp.Pointer);
        }
        return;
    }
    if (test_mode != "" || (!_enabled && !_hidden)) return;
    var _x = floor(nh_cursor_x()), _y = floor(nh_cursor_y());
    var _inside = _enabled && _x >= 0 && _x < 480 && _y >= 0 && _y < 270;
    if (_inside != _hidden) {
        window_set_cursor(_inside ? cr_none : cr_default);
        _hidden = _inside;
    }
    if (_inside) nh_stamp(_x + 1, _y + 1, HarborStamp.Pointer);
}
function nh_shade() {
    draw_set_alpha(.55);
    draw_set_color(#000112);
    draw_rectangle(0, 0, 479, 269, false);
    draw_set_alpha(1);
}
function nh_field(_x, _y, _w, _draft, _placeholder, _enabled = true) {
    nh_box(_x, _y, _w, 22, _enabled ? #17254c : slate, _enabled ? sea : #5f8697);
    while (nh_len(_draft) > _w - 20) _draft = string_delete(_draft, 1, 1);
    if (_draft == "") nh_text(_x + 11, _y + 6, _placeholder, muted, 1, _w - 17);
    else nh_text(_x + 7, _y + 6, _draft, cream);
    if (_enabled && frac(clock_s * 1.4) < .6) {
        var _at = _x + 7 + nh_len(_draft);
        draw_set_color(yellow);
        draw_rectangle(_at, _y + 6, _at + 1, _y + 15, false);
    }
}
function nh_glyph(_s, _i) {
    var _n = ord(string_char_at(_s, _i)) - 32;
    if (_n >= 0 && _n < 224)return _n;
    var _key = string(_n + 32);
    return variable_struct_exists(unicode_glyphs, _key)?unicode_glyphs[$ _key]:31;
}
function nh_len(_s) {
    var _w = 0;
    for (var _i = 1;_i <= string_length(_s);_i++) _w += widths[nh_glyph(_s, _i)];
    return _w;
}
function nh_text(_x, _y, _s, _c = cream, _scale = 1, _max = 480) {
    var _a = round(_x);
    for (var _i = 1;_i <= string_length(_s);_i++) {
        var _n = nh_glyph(_s, _i);
        if (_a + widths[_n] * _scale > _x + _max)break;
        if (_n != 0)draw_sprite_part_ext(spr_pixel_glyphs, 0, (_n mod 16) * 12, (_n div 16) * 12, 12, 12, _a - _scale, round(_y), _scale, _scale, _c, 1);
        _a += widths[_n] * _scale;
    }
}
function nh_center(_x, _y, _s, _c = cream, _scale = 1) {
    nh_text(_x - nh_len(_s) * _scale * .5, _y, _s, _c, _scale);
}
// Hosts can be up to 90 letters plus a port. Preserve the entire address
// when asking a traveler to confirm a server change.
function nh_host_label(_y, _address) {
    var _host = string_trim(_address);
    if (nh_len(_host) <= 290) {
        nh_center(240, _y, _host, sea);
        return;
    }
    var _cut = ceil(string_length(_host) / 2);
    nh_center(240, _y - 6, string_copy(_host, 1, _cut), sea);
    nh_center(240, _y + 6, string_delete(_host, 1, _cut), sea);
}
function nh_wrap(_x, _y, _s, _max, _c = cream) {
    var _words = string_split(_s, " "), _line = "";
    for (var _i = 0;_i < array_length(_words);_i++) {
        if (nh_len(_line + _words[_i]) > _max) {
            nh_text(_x, _y, _line, _c, 1, _max);
            _line = "";
            _y += 11;
        }
        _line += _words[_i] + " ";
    }
    nh_text(_x, _y, _line, _c, 1, _max);
}
// A moving brass needle, deep end caps and a punched trailing edge mark
// focus. Only the controls which already accept a mouse display hover.
function nh_row(_x, _y, _w, _s, _index, _right = "") {
    var _on = selected == _index;
    var _held = _on && (nh_held(vk_enter) || (panel == "settings" || panel == "style") && (nh_held(vk_left) || nh_held(vk_right)));
    if (_on) {
        nh_inlay(_x, _y, _w, 13, _held ? #c28952 : #308089, 2);
        nh_inlay(_x, _y + _held, _w, 12, _held ? yellow : sea, 2);
        draw_set_color(_held ? cream : #bae9df);
        draw_rectangle(_x + 3, _y + _held, _x + _w - 4, _y + _held, false);
        nh_inlay(_x + 1, _y + 1, 13, 11, #17254c, 2);
        nh_stamp(_x + 2 + floor(frac(clock_s * 1.5) * 2), _y - 1, HarborStamp.Arrow);
        for (var _k = 2; _k < 11; _k += 3) {
            draw_set_color(#235755);
            draw_point(_x + _w - 5, _y + _k);
        }
    } else {
        nh_inlay(_x, _y, _w, 12, (_index mod 2) ? #17254c : #2b2549, 2);
        nh_inlay(_x + 5, _y + 4, 4, 4, #335e6e);
        draw_set_color(muted);
        draw_point(_x + 6, _y + 5);
    }
    var _end = _x + _w - 9 - nh_len(_right);
    nh_text(_x + 17, _y + 2 + _held, _s, _on ? ink : cream, 1, _end - _x - 18);
    nh_text(_end, _y + 2 + _held, _right, _on ? #17254c : yellow);
}
function nh_card_stamp() {
    switch (panel) {
        case "map": return HarborStamp.Map;
        case "style": return HarborStamp.Coat;
        case "journal": return HarborStamp.Notes;
        case "settings": case "bindings": return HarborStamp.Gear;
        case "players": case "name": return HarborStamp.People;
        case "bag": return HarborStamp.Satchel;
        case "wallet": return HarborStamp.Coin;
        case "lobby": return HarborStamp.Cab;
        case "server": return HarborStamp.Radio;
        case "invite": return HarborStamp.Letter;
    }
    return HarborStamp.Ticket;
}
function nh_platform(_x, _feet, _w) {
    var _half = _w div 2;
    nh_box(_x - _half - 2, _feet - 58, _w + 4, 66, ink, #c4a672);
    draw_sprite_part(spr_station_interface, 0, 284 - _half, 360, _w, 62, _x - _half, _feet - 56);
}
function nh_card(_title, _sub, _action = "Confirm") {
    nh_shade();
    draw_sprite_part(spr_station_interface, 0, 0, 0, 352, 240, 64, 15);
    nh_stamp(86, 34, nh_card_stamp());
    nh_text(115, 32, _title, ink, 2, 165);
    nh_text(115, 30, _title, cream, 2, 165);
    nh_text(85, 60, _sub, #bae9df, 1, 309);
    var _x = 86;
    if (panel == "name" || panel == "server" || panel == "code" || (panel == "discord" && discord_stage == "code")) {
        _x += nh_keycap(_x, 227, "F2", nh_held(vk_f2));
        nh_text(_x + 5, 229, "Paste", ink);
    } else if (panel == "wallet") {
        _x += nh_keycap(_x, 227, "< / >", nh_held(vk_left) || nh_held(vk_right));
        nh_text(_x + 5, 229, "Satchel", ink);
    } else if (panel == "journal" || panel == "invite" || panel == "discord") {
        nh_stamp(86, 228, HarborStamp.Ticket);
        nh_text(105, 229, "TIDELINE", #5e4b4d);
    } else {
        _x += nh_keycap(_x, 227, "UP / DOWN", nh_held(vk_up) || nh_held(vk_down));
        nh_text(_x + 5, 229, "Select", ink);
    }
    var _enabled = !joining && _action != "" && (panel != "discord" || discord_stage == "code");
    if (panel == "settings" && selected < 6) {
        _x = 194 + nh_keycap(194, 227, "LEFT / RIGHT", nh_held(vk_left) || nh_held(vk_right));
        nh_text(_x + 5, 229, "Change", ink);
    } else if (panel == "bindings" && rebinding) {
        nh_stamp(200, 228, HarborStamp.Gear);
        nh_text(220, 229, "Press a new key", ink);
    } else {
        _x = 194 + nh_keycap(194, 227, "ENTER", nh_held(vk_enter), _enabled);
        nh_text(_x + 5, 229, _action == "" ? "Use item" : _action, _enabled ? ink : #4f5a70);
    }
    _x = 329 + nh_keycap(329, 227, "ESC", nh_held(vk_escape));
    nh_text(_x + 5, 229, "Back", ink);
}
