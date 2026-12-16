function nh_two(_v) {
    return (_v < 10 ? "0" : "") + string(_v);
}
function nh_weather_stamp(_weather, _minutes) {
    switch (_weather) {
        case "storm": return HarborStamp.Bolt;
        case "heavy": case "drizzle": case "rain": return HarborStamp.Rain;
        case "overcast": return HarborStamp.Cloud;
        case "fog": return HarborStamp.Fog;
        case "wind": return HarborStamp.Wind;
        case "snow": return HarborStamp.Snow;
    }
    return _minutes >= 1080 || _minutes < 360 ? HarborStamp.Moon : HarborStamp.Sun;
}
function nh_meter(_x, _y, _count, _amount, _on) {
    for (var _i = 0; _i < _count; _i++) {
        var _color = _on ? #6dafa3 : #335e6e;
        if (_i < round(_amount * _count)) _color = _on ? #235755 : (_i < 16 ? sea : yellow);
        draw_set_color(_color);
        draw_rectangle(_x + 5 * _i, _y, _x + 5 * _i + 3, _y + 5, false);
    }
}
function nh_coin_change(_amount) {
    return (_amount > 0 ? "+" : "") + string(_amount);
}
function nh_coin_hud() {
    // Keep the full amount in the wallet and abbreviate long balances here.
    var _total = snap.coins;
    var _suffixes = ["", "K", "M", "B", "T"];
    var _unit = 0;
    while (_total >= 10000 && _unit < array_length(_suffixes) - 1) {
        _total = floor(_total / 1000);
        ++_unit;
    }
    nh_stamp(365, 9, HarborStamp.Coin);
    nh_text(381, 10, string(_total) + _suffixes[_unit], yellow);
    if (!variable_struct_exists(snap, "coin_until") || clock_s >= snap.coin_until) return;
    var _change = nh_coin_change(snap.coin_change);
    var _tone = snap.coin_change > 0 ? sea : rose;
    var _width = nh_len(_change) + 28;
    nh_box(473 - _width, 37, _width, 17, ink, _tone);
    nh_stamp(478 - _width, 39, HarborStamp.Coin);
    nh_text(493 - _width, 41, _change, _tone);
}
function nh_hud() {
    var _name = districts[hero.d].name;
    if (hero.inside == 13) _name = "Bellwake Bay";
    else if (hero.inside == 6) _name += "   /   Terrace";
    else if (hero.inside >= 0) _name = (hero.inside >= 7 ? "2F   " : "1F   ") + snap.place;
    var _hour = nh_two(floor(snap.minutes / 60)) + ":" + nh_two(floor(snap.minutes) mod 60);
    var _time = _hour + "    " + string_upper(snap.weather);
    var _w = 36 + max(nh_len(_time), nh_len(_name));
    // Weather dial, brass bezel, and a two-line enamel district sign.
    nh_box(7, 6, _w, 29, ink, #c4a672);
    nh_inlay(11, 10, 21, 21, #866240, 6);
    nh_inlay(12, 11, 19, 19, #17254c, 5);
    nh_stamp(15, 14, nh_weather_stamp(snap.weather, snap.minutes));
    nh_text(36, 10, _name, cream);
    nh_text(36, 21, _time, sea);
    nh_box(360, 6, 113, 29, ink, #c4a672);
    nh_coin_hud();
    var _online = string(array_length(snap.online)) + " ONLINE";
    var _at = 465 - nh_len(_online);
    nh_text(_at, 10, _online, sea);
    draw_set_color(sea);
    for (var _j = 0; _j < 3; _j++) draw_rectangle(_at - 11 + _j * 3, 16 - _j * 2, _at - 10 + _j * 3, 18, false);
    // The six stops mirror the six doors along the active street.
    draw_set_color(#5f8697);
    draw_rectangle(368, 27, 464, 27, false);
    for (var _i = 0; _i < 6; _i++) {
        var _u = 376 + 16 * _i, _station = districts[hero.d].doors[_i] == "station";
        nh_inlay(_u - 3, 24, 7, 7, _station ? yellow : #8ea4bc, 2);
        nh_inlay(_u - 1, 26, 3, 3, _station ? #822c45 : ink);
    }
    var _mx = hero.inside == 6 ? 416 : 368 + round((hero.inside >= 0 ? 120 + 240 * (hero.inside mod 7) : px) * 96 / 1440);
    if (hero.inside == 13) _mx = 424;
    draw_set_color(sea);
    for (var _j = 0; _j < 3; _j++) draw_rectangle(_mx - 2 + _j, 20 + _j, _mx + 2 - _j, 20 + _j, false);
    if (hero.inside == 13) nh_bellwake_record();
    else if (snap.train > 0 || snap.event != "") {
        var _event = snap.train > 0 ? "DEPARTING   " + string(snap.train) + "s" : string_upper(snap.event) + "    /    " + nh_key(keys[11]);
        var _l = 240 - round(nh_len(_event) / 2) - 15;
        // The station's in-room departure board starts on scanline 24.
        nh_box(_l, 4, nh_len(_event) + 30, 18, ink, yellow);
        nh_stamp(_l + 5, 7, snap.train > 0 ? HarborStamp.Cab : HarborStamp.Ticket);
        nh_text(_l + 21, 8, _event, yellow);
    }
    if (panel != "") return;
    nh_phone_badge();
    if (unread[0] + unread[1] > 0) {
        var _new = nh_key(keys[7]) + "    " + string(unread[0]) + " nearby   " + string(unread[1]) + " session";
        nh_box(7, 220, nh_len(_new) + 29, 18, ink, sea);
        nh_stamp(12, 223, HarborStamp.Letter);
        nh_text(28, 224, _new, sea);
    }
    var _show = snap.hint != "" && snap.hint != snap.action;
    var _prompt = (_show ? nh_key(keys[5]) + "  " + snap.hint + "     " : "") + (snap.action != "" ? nh_key(keys[6]) + "  " + snap.action : "");
    if (_prompt != "") {
        nh_box(7, 242, nh_len(_prompt) + 30, 21, ink, #86c6b6);
        nh_stamp(13, 246, HarborStamp.Chat);
        nh_text(30, 248, _prompt, sea);
    }
    var _labels = ["Map", "Bag", "Journal", "Emotes"], _keys = [9, 8, 13, 11];
    var _left = 469;
    for (var _i = 3; _i >= 0; _i--) _left -= nh_len(nh_key(keys[_keys[_i]])) + nh_len(_labels[_i]) + 17;
    if (_left > nh_len(_prompt) + 46) {
        nh_box(_left - 4, 243, 477 - _left, 19, ink, #5f8697);
        for (var _i = 0; _i < 4; _i++) {
            var _key = keys[_keys[_i]];
            _left += nh_keycap(_left, 245, nh_key(_key), nh_held(_key)) + 2;
            nh_text(_left, 248, _labels[_i], cream);
            _left += nh_len(_labels[_i]) + 5;
        }
    }
    if (snap.arcade.active) {
        var _g = snap.arcade;
        nh_box(118, 52, 244, 46, ink, yellow);
        nh_center(240, 58, "HIT " + nh_key(keys[6]) + " IN THE GOLD    /    " + string(_g.seconds) + "s    BEST " + string(_g.best), cream);
        nh_box(136, 72, 208, 16, slate, #5f8697);
        var _gold = 140 + round(200 * _g.target), _pos = 140 + round(200 * _g.marker);
        nh_inlay(_gold - 26, 74, 53, 12, yellow, 2);
        nh_inlay(_pos - 2, 70, 5, 20, ink);
        nh_inlay(_pos - 1, 71, 3, 18, sea);
    }
}
