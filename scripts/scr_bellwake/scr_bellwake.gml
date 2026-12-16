// Room 13 is the ferry deck in Old Harbor. Each placed challenger's
// subimage is also their stable roster slot and bit in the host's win mask.
function nh_bellwake_ferry(_cx, _cy) {
    var _stops = nh_room_instances(obj_bellwake_ferry);
    for (var _i = 0; _i < array_length(_stops); _i++) {
        var _stop = _stops[_i];
        var _x = round(_stop.x) - _cx, _y = round(_stop.y) - _cy;
        if (_x < -54 || _x > 534) continue;
        draw_sprite(_stop.sprite_index, 0, _x, _y);
        nh_glow(_x, _y - 17, 22, #fec367, .35 + .08 * sin(clock_s * 2));
        nh_box(_x - 86, _y - 19, 70, 15, ink, yellow);
        nh_center(_x - 51, _y - 16, "BELLWAKE  >", yellow);
    }
}

// Sort the editor instances alongside the live travelers. Never push one
// into the network roster, which also drives voice and social actions.
function nh_bellwake_lineup(_travelers) {
    var _deck = array_concat(_travelers, []);
    var _cast = nh_room_instances(obj_bellwake_challenger);
    for (var _i = 0; _i < array_length(_cast); _i++) {
        var _who = _cast[_i];
        array_push(_deck, {sx: _who.x, sy: _who.y, challenger: floor(_who.image_index)});
    }
    return _deck;
}

function nh_bellwake_won(_slot) {
    return variable_struct_exists(snap, "sparWins") && (snap.sparWins & (1 << _slot)) != 0;
}

function nh_bellwake_record() {
    var _total = 0;
    for (var _i = 0; _i < 17; _i++) if (nh_bellwake_won(_i)) _total++;
    nh_box(115, 11, 93, 18, ink, yellow);
    nh_stamp(120, 14, HarborStamp.Star);
    nh_text(137, 16, "WINS   " + string(_total) + " / 17", yellow);
    if (panel == "") {
        nh_box(214, 250, 52, 14, ink, muted);
        nh_center(240, 252, "FERRY", cream);
    }
}

function nh_rival_tone(_rival) {
    switch (_rival.group) {
        case "Lantern Admiral": return #55d6eb;
        case "Sea Emperor": return yellow;
    }
    return sea;
}

function nh_deck_challenger(_p, _x, _y) {
    static _cast = nh_bellwake_cast();
    var _slot = _p.challenger, _rival = _cast[_slot];
    var _tone = nh_rival_tone(_rival);
    var _near = snap.hint == "Spar " + _rival.name;
    var _lift = sin(cast_time * 2.6 + _slot * 4) > .55 ? 1 : 0;
    nh_cast_shadow(_x, _y, snap.minutes, 3);
    draw_sprite_part(spr_bellwake_challengers, 0, 32 * _slot, 0, 32, 40, _x - 16, _y - 36 - _lift);
    if (nh_bellwake_won(_slot)) nh_stamp(_x + 11, _y - 32, HarborStamp.Star);
    var _w = nh_len(_rival.name) + 8;
    // A traveler standing just below this row covers the ribbon. The
    // interaction prompt still identifies the nearest challenger by name.
    for (var _i = 0; _i < array_length(roster); _i++) {
        var _pupil = roster[_i];
        if (_pupil.sy > _y && _pupil.sy < _y + 44 && abs(_pupil.sx - _x) < _w * .5 + 9) return;
    }
    nh_inlay(_x - (_w div 2), _y + 2, _w, 12, _near ? _tone : ink, 2);
    nh_center(_x, _y + 3, _rival.name, _near ? ink : _tone);
}
