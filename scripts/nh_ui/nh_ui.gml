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
function nh_box(_x, _y, _w, _h, _fill = ink, _edge = #4f5a70) {
    _x = round(_x);
    _y = round(_y);
    var _cut = _h >= 26 ? 3 : (_h >= 14 ? 2 : 1);
    nh_inlay(_x, _y, _w, _h, _edge, _cut);
    nh_inlay(_x + 1, _y + 1, _w - 2, _h - 2, _fill, _cut - 1);
    if (_h < 16 || _w < 30 || _edge == _fill) return;
    var _rim = _fill == ink ? slate : #4f4770;
    var _base = #000112;
    if (_fill == cream || _fill == sea) {
        _rim = #f9fffd;
        _base = _fill == sea ? #44a091 : #e0b566;
    }
    draw_set_color(_rim);
    draw_rectangle(_x + 3, _y + 1, _x + _w - 4, _y + 1, false);
    draw_set_color(_base);
    draw_rectangle(_x + 3, _y + _h - 2, _x + _w - 4, _y + _h - 2, false);
}

// Twelve columns of enamel per stamp. Dots are cut away. The same stamp can
// be struck at twice the size on a paper ticket or the hanging station sign.
enum HarborStamp {
    Cab, Map, Satchel, Notes, People, Coat, Gear, Ticket, Chat, Coin,
    Sun, Moon, Cloud, Rain, Bolt, Fog, Wind, Ramen, Tea,
    Cap, Apple, Bell, Flower, Core, Knot, Cog, Prism, Glass, Quartz, Seed, Pin, Shell
}
function nh_stamp(_x, _y, _id, _size = 1) {
    static _colors = [ink, #2d4463, #5f8697, #86c6b6, #bae9df, #a3453b, #ff864b, #fec367, cream, #000112,
        #6352a2, #968efd, #ccceff, #a1e773, #46934b, #df6164, #f89ba5];
    static _stamps = [
        ["...277772...", "....2..2....", "..55555555..", ".5666776665.", ".5188118815.", ".5133113315.", ".5111111115.", ".6677777766.", ".5988558895.", "..55555555..", "..22....22..", ".33......33."],
        ["..44......88", ".43344..8877", "433322447777", "433322447588", "433522457766", "434552577766", "455352557766", "433322457766", "433322447788", "4344224477..", "44..2244....", "......44...."],
        ["....7777....", "...7....6...", "..77777776..", ".7666666655.", ".6777777765.", ".5666886655.", "655558855555", "765777777656", "765665555656", "565666666655", ".5555555555.", "..11....11.."],
        ["..77777777..", ".7555555556.", ".5877777775.", "44666666665.", ".58...88865.", "44666666665.", ".58..888865.", "44666666665.", ".5888888885.", ".5777777775.", "..55555555..", "........6..."],
        ["...444......", "..43334..77.", "..43834.7667", "..43334.7867", "...333...66.", "........555.", "..44444.6665", ".43333346665", ".43333346665", ".2333332555.", "..22222.....", "............"],
        ["..444..444..", ".4333443334.", "433331133334", "433333133334", "233333133332", "23.333173.32", "23.333133.32", "44.333173.44", "...333133...", "...333173...", "...222122...", "............"],
        [".....33.....", "..3.3443.3..", ".3444444443.", "..44322344..", ".3432..2343.", "3442....2443", "2332....2332", ".2332..2332.", "..33322333..", ".2333333332.", "..2.2332.2..", ".....22....."],
        ["............", "............", "..77777777..", ".7877778777.", ".8755558557.", "..77777877..", "..77777877..", ".8755558557.", ".7777778776.", "..66666666..", "............", "............"],
        ["............", "..44444444..", ".4888888884.", "488888888884", "488188118184", "488888888884", "488888888884", ".4888888884.", "..44844444..", "...44.......", "...4........", "............"],
        ["............", "....7777....", "..78777776..", "..87755776..", ".7875777776.", ".7875777776.", ".7775777776.", "..77755765..", "..67777665..", "....6655....", "............", "............"],
        [".....7......", ".7...7...7..", "..7.....7...", "....777.....", "...78776....", "77.77776.77.", "...77766....", "....666.....", "..7.....7...", ".7...7...7..", ".....7......", "............"],
        [".....8......", "...887....8.", "..887.......", ".887....8...", ".887...888..", ".887....8...", ".8877.......", "..88777778..", "...887778...", "....7777....", "............", "............"],
        ["............", ".....444....", "....48884...", "...4488884..", "..488888844.", ".48888888884", "488888888884", "344444444443", ".3333333333.", "............", "............", "............"],
        ["....4444....", "...488884...", "..44888844..", ".4888888884.", "344444444443", ".3333333333.", "...3..3..3..", "..4..4..4...", "............", "..3..3..3...", ".4..4..4....", "............"],
        ["....4444....", "...488884...", "..44888844..", ".4888888884.", "344444444443", ".3333777333.", "....777.....", "...777777...", ".....776....", "....776.....", "....76......", "...6........"],
        ["............", "......44....", "...444444...", ".4444444444.", "............", "333333333...", "............", "...444444444", "............", ".33333333...", "............", "............"],
        ["............", "......444...", ".....4...4..", ".........4..", ".44444444...", "............", "...33333333.", "............", "4444444.....", ".......4....", ".....44.....", "............"],
        ["...4..4.....", "..4..4...7..", "...4..4.7...", ".......7..7.", "..777777777.", ".8666666668.", "..85555558..", "..68777886..", "...655556...", "....7777....", "...555555...", "............"],
        [".....4..4...", "....4..4....", ".....4..4...", "............", "..8888888...", "..455555488.", "..4333334.8.", "..433333488.", "...43334....", "....222.....", ".4888888884.", "............"],
        // Clothing, provisions, keepsakes and the eight district finds.
        ["............", ".....77.....", "...777766...", "..78676665..", ".7766766655.", ".7666768855.", ".6555557755.", ".7777766555.", "77666655....", "555555......", "............", "............"],
        [".......DDD..", "....7.DEE...", ".....5......", "..GGF5FFF...", ".G8GFFFFF5..", ".GGFFF7FF5..", ".FFFF777F5..", ".FFFFF7FF5..", "..FFFFF55...", "..5FFF555...", "...55.55....", "............"],
        [".....77.....", "....7..6....", "....7776....", "...787776...", "..78777766..", "..78777766..", "..77777766..", ".7666666665.", ".8777777776.", ".....66.....", ".....55.....", "............"],
        [".....BB.....", "....BCCB....", ".BBBACBAABB.", "BCCBBABBBBCB", ".BBB777ABBA.", "...A787AA...", "..BBA7ABBA..", ".BCBBEABBAA.", ".BBA.ED.AA..", "....DEE.....", "...DE.......", "...E........"],
        [".....8......", "..7.888..7..", "...88448....", "..84CBB48...", ".84B833B48..", "88438833488.", ".84B383B48..", "..84CBB48...", "...78887....", "..7..7...7..", ".....7......", "............"],
        ["....G..G....", "...GFGGFG...", "...GF55FG...", "..FF5..5FF..", ".GF5.GG.5FG.", ".GF5.77.5FG.", "..FF5..5FF..", "...5FGGF5...", "....F55F....", "...GF..FG...", "..G5....5G..", "...5....5..."],
        [".....77.....", "..7.7887.7..", ".7887777776.", "..87666676..", ".7765..5676.", "8765....5676", "7765....5676", ".6765..5676.", "..67666676..", ".6777777776.", "..6.6776.6..", ".....66....."],
        [".....4......", "....484.....", "...48843....", "..4884443...", ".444844443..", ".433443333..", "..43333B2...", "...433B2....", "....4B2.....", ".....2......", "............", "............"],
        ["............", ".......33...", ".....34332..", "...3444332..", "..34843332..", ".344433332..", ".34333332...", "..333332....", "...3332.....", "....22......", "............", "............"],
        ["....C.......", "...C8C......", "..C88CB.....", "..8CCCB..C..", "..8CCCB.C8C.", "..CCBCBC8CB.", "C..CBCBCBB..", "8C.CBBBCCA..", ".CBBBABBA...", "..BBAAAA....", "...AAA......", "............"],
        ["........DDD.", "....D..DDE..", "..DDDEEDE...", "...DEEE.....", "....DE.DDD..", ".....EDEE...", "..DD.E......", "...DEE......", "....7E7.....", "...78766....", "....665.....", "............"],
        ["............", ".7777777777.", ".8788888876.", "..66577566..", "....5775....", "....5775....", "....5775....", "....5775....", "....5775....", "..66777766..", ".8777777776.", "............"],
        ["....GGGG....", "..G8G88G8G..", ".88G8GG8G88.", ".8GG8GG8GG8.", ".G8G8GG8G8G.", ".G8GG88GG8G.", "..G8G88G8G..", "...FG88GF...", "....FGGF....", "...GFFFFG...", "....FFFF....", "............"]
    ];
    var _tile = _stamps[_id];
    for (var _j = 0; _j < 12; _j++) {
        var _row = _tile[_j];
        for (var _i = 1; _i <= 12; _i++) {
            var _dot = string_ord_at(_row, _i);
            if (_dot == 46) continue;
            var _start = _i - 1;
            while (_i < 12 && string_ord_at(_row, _i + 1) == _dot) _i++;
            var _swatch = _dot >= 65 ? _dot - 55 : _dot - 48;
            draw_set_color(_colors[_swatch]);
            draw_rectangle(_x + _start * _size, _y + _j * _size, _x + _i * _size - 1, _y + (_j + 1) * _size - 1, false);
        }
    }
}
function nh_item_stamp(_item) {
    switch (_item) {
        case "Miso bowl": return HarborStamp.Ramen;
        case "Mint tea": return HarborStamp.Tea;
        case "Copper cap": return HarborStamp.Cap;
        case "Star apple": return HarborStamp.Apple;
        case "Brass bell": return HarborStamp.Bell;
        case "Indigo flower": return HarborStamp.Flower;
        case "Sky atlas": return HarborStamp.Map;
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
function nh_keycap(_x, _y, _key) {
    var _w = nh_len(_key) + 8;
    nh_inlay(_x, _y + 1, _w, 11, #91725d);
    nh_inlay(_x, _y, _w, 10, #d2d2b8);
    nh_text(_x + 4, _y, _key, ink);
    return _w;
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
        if (_n != 0)draw_sprite_part_ext(spr_type, 0, (_n mod 16) * 12, (_n div 16) * 12, 12, 12, _a - _scale, round(_y), _scale, _scale, _c, 1);
        _a += widths[_n] * _scale;
    }
}
function nh_center(_x, _y, _s, _c = cream, _scale = 1) {
    nh_text(_x - nh_len(_s) * _scale * .5, _y, _s, _c, _scale);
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
function nh_plates(_cx, _cy, _z, _l, _top) {
    var _last_x = -200, _last_y = 0;
    for (var _i = 0;_i < array_length(roster);_i++) {
        var _p = roster[_i], _x = (round(_p.sx) - _cx) * _z - _l, _y = (round(_p.sy) - _cy - 41) * _z - _top;
        if (hero.inside >= 0 && hero.inside != 6 && (_p.id >= 0 || _p.job == "resident" || _p.job == "musician")) {
            _x = nh_floor_x(round(_p.sx));
            if (_p.id < 0 && _p.job == "resident") _x = nh_resident_x(_x);
            _y = (_p.id < 0 && _p.job == "resident")?nh_floor_y(138) - 43:nh_floor_y(round(_p.sy)) - 41;
        }
        if (_x < 0 || _x >= 480 || _y < 0)continue;
        if (_p.id < 0 && point_distance(_p.x, _p.y, px, py) > 53)continue;
        if (_p.chat != "") {
            var _w = min(168, nh_len(_p.chat) + 12);
            var _bx = clamp(_x - _w / 2, 4, 476 - _w);
            var _h = 8 + 11 * ceil(nh_len(_p.chat) / max(1, _w - 10));
            if (_bx < _last_x + 2 && abs(_y - _last_y) < _h + 2)_y -= _h + 5;
            _last_x = _bx + _w;
            _last_y = _y;
            _h = clamp(_h, 18, 57);
            nh_box(_bx, _y - _h - 9, _w, _h, cream, ink);
            nh_wrap(_bx + 6, _y - _h - 5, _p.chat, _w - 8, ink);
            draw_set_color(cream);
            draw_triangle(_x - 3, _y - 10, _x + 3, _y - 10, _x, _y - 6, false);
        }
        var _w = nh_len(_p.name) + 10;
        _x = clamp(_x, 5 + _w / 2, 475 - _w / 2);
        draw_set_alpha(.87);
        nh_box(_x - _w / 2, _y - 4, _w, 12, ink, ink);
        draw_set_alpha(1);
        nh_center(_x, _y - 3, _p.name, _p.id == my_id?sea:(_p.id < 0?yellow:cream));
    }
}
function nh_row(_x, _y, _w, _s, _index, _right = "") {
    var _on = selected == _index;
    if (_on) {
        nh_inlay(_x, _y + 1, _w, 13, #308089, 2);
        nh_inlay(_x, _y, _w, 12, sea, 2);
        draw_set_color(#bae9df);
        draw_rectangle(_x + 2, _y, _x + _w - 3, _y, false);
        draw_set_color(ink);
        for (var _i = 0; _i < 4; _i++) draw_rectangle(_x + 5 + _i, _y + 3 + _i, _x + 5 + _i, _y + 9 - _i, false);
    }
    var _end = _x + _w - 7 - nh_len(_right);
    nh_text(_x + 14, _y + 2, _s, _on ? ink : cream, 1, _end - _x - 16);
    nh_text(_end, _y + 2, _right, _on ? ink : yellow);
}
function nh_card_stamp() {
    switch (panel) {
        case "map": return HarborStamp.Map;
        case "style": return HarborStamp.Coat;
        case "journal": return HarborStamp.Notes;
        case "settings": case "bindings": return HarborStamp.Gear;
        case "players": case "name": return HarborStamp.People;
        case "bag": return HarborStamp.Satchel;
        case "lobby": return HarborStamp.Cab;
    }
    return HarborStamp.Ticket;
}
function nh_platform(_x, _feet, _w) {
    var _l = _x - _w div 2;
    nh_box(_l, _feet - 48, _w, 56, slate, #4f4770);
    // A little platform window behind the character preview.
    for (var _i = 0; _i < (_w - 7) div 7; _i++) {
        var _u = _l + 4 + 7 * _i, _y = _feet - 10 - (19 * _i + 4) mod 13;
        draw_set_color(#17254c);
        draw_rectangle(_u, _y, _u + 6, _feet - 3, false);
        draw_set_color(_i mod 3 == 0 ? yellow : #335e6e);
        draw_rectangle(_u + 2, _y + 2, _u + 3, _y + 3, false);
    }
    draw_set_color(#5f8697);
    draw_rectangle(_l + 2, _feet - 3, _l + _w - 3, _feet - 3, false);
    draw_set_color(#2d4463);
    draw_rectangle(_l + 2, _feet - 2, _l + _w - 3, _feet + 4, false);
    draw_set_color(#c4a672);
    for (var _u = _l + 4; _u < _l + _w - 6; _u += 8) draw_rectangle(_u, _feet + 2, _u + 3, _feet + 2, false);
}
function nh_card(_title, _sub) {
    draw_set_alpha(.47);
    draw_set_color(ink);
    draw_rectangle(0, 0, 480, 270, false);
    draw_set_alpha(1);
    nh_inlay(88, 22, 304, 231, #000112, 6);
    nh_box(90, 21, 300, 227, #5e4b4d, #c4a672);
    nh_box(94, 25, 292, 219, ink, #91725d);
    nh_inlay(97, 28, 286, 25, #2d4463, 2);
    draw_set_color(#335e6e);
    draw_rectangle(99, 28, 380, 29, false);
    draw_set_color(#308089);
    draw_rectangle(98, 51, 381, 52, false);
    nh_stamp(105, 28, nh_card_stamp(), 2);
    nh_text(138, 33, _title, ink, 2);
    nh_text(138, 32, _title, cream, 2);
    nh_text(108, 56, _sub, muted, 1, 264);
    draw_set_color(#4f5a70);
    for (var _k = 105; _k < 374; _k += 6) {
        draw_rectangle(_k, 69, _k + 2, 69, false);
        draw_rectangle(_k, 221, _k + 2, 221, false);
    }
    for (var _i = 0; _i < 2; _i++) {
        var _u = 96 + _i * 287;
        nh_rivet(_u, 27);
        nh_rivet(_u, 241);
        nh_inlay(_u - 4, 67, 7, 5, ink, 1);
        nh_inlay(_u - 4, 219, 7, 5, ink, 1);
    }
    nh_keycap(108, 226, "ARROWS");
    nh_text(151, 226, "Select", muted);
    nh_keycap(206, 226, "ENTER");
    nh_text(245, 226, "Confirm", muted);
    nh_keycap(312, 226, "ESC");
    nh_text(341, 226, "Back", muted);
}
function nh_two(_v) {
    return (_v < 10?"0":"") + string(_v);
}
function nh_weather_stamp(_weather, _minutes) {
    switch (_weather) {
        case "storm": return HarborStamp.Bolt;
        case "heavy": case "drizzle": case "rain": return HarborStamp.Rain;
        case "overcast": return HarborStamp.Cloud;
        case "fog": return HarborStamp.Fog;
        case "wind": return HarborStamp.Wind;
    }
    return _minutes >= 1080 || _minutes < 360 ? HarborStamp.Moon : HarborStamp.Sun;
}
function nh_hud() {
    var _name = districts[hero.d].name;
    if (hero.inside == 6)_name += "  /  TERRACE";
    else if (hero.inside >= 0)_name = (hero.inside >= 7?"2F   ":"1F   ") + snap.place;
    var _hour = nh_two(floor(snap.minutes / 60)) + ":" + nh_two(floor(snap.minutes) mod 60);
    var _time = _hour + "   " + string_upper(snap.weather);
    var _w = 39 + max(nh_len(_time), nh_len(_name));
    nh_box(7, 7, _w, 31, ink, #739891);
    nh_inlay(10, 10, 24, 24, #2d4463, 2);
    nh_stamp(10, 10, nh_weather_stamp(snap.weather, snap.minutes), 2);
    nh_text(38, 11, _name, cream);
    nh_text(38, 23, _time, sea);
    nh_box(368, 7, 105, 31, ink, #739891);
    nh_stamp(373, 10, HarborStamp.Coin);
    nh_text(388, 12, string(snap.coins), yellow);
    var _online = string(array_length(snap.online)) + " ONLINE";
    var _at = 466 - nh_len(_online);
    nh_text(_at, 12, _online, sea);
    draw_set_color(sea);
    for (var _bar = 0; _bar < 3; _bar++) draw_rectangle(_at - 11 + _bar * 3, 17 - _bar * 2, _at - 10 + _bar * 3, 19, false);
    draw_set_color(#5c6880);
    draw_rectangle(378, 28, 462, 29, false);
    for (var _i = 0;_i < 6;_i++) {
        var _u = 385 + _i * 14;
        var _station = districts[hero.d].doors[_i] == "station";
        nh_inlay(_u - 2, 26, 5, 6, _station ? yellow : muted);
        draw_set_color(_station ? #a3453b : ink);
        draw_rectangle(_u, 28, _u, 29, false);
    }
    var _mx = hero.inside == 6 ? 420 : 378 + round((hero.inside >= 0 ? 120 + 240 * (hero.inside mod 7) : px) * 84 / 1440);
    draw_set_color(sea);
    for (var _i = 0; _i < 3; _i++) draw_rectangle(_mx - 2 + _i, 22 + _i, _mx + 2 - _i, 22 + _i, false);
    if (snap.train > 0 || snap.event != "") {
        var _event = snap.train > 0?"DEPARTING   " + string(snap.train) + "s":string_upper(snap.event) + "    /    Q";
        var _l = 240 - round(nh_len(_event) / 2) - 15;
        nh_box(_l, 8, nh_len(_event) + 30, 17, ink, #c4a672);
        nh_stamp(_l + 4, 10, snap.train > 0 ? HarborStamp.Cab : HarborStamp.Ticket);
        nh_text(_l + 20, 12, _event, yellow);
    }
    if (panel == "") {
        nh_phone_badge();
        if (unread[0] + unread[1] > 0) {
            var _new = "Enter    " + string(unread[0]) + " nearby   " + string(unread[1]) + " session";
            nh_box(8, 223, nh_len(_new) + 16, 16, ink, sea);
            nh_text(16, 227, _new, sea);
        }
        var _prompt = (snap.hint != "" && snap.hint != snap.action?nh_key(keys[5]) + "  " + snap.hint + "     ":"") + (snap.action != ""?nh_key(keys[6]) + "  " + snap.action:"");
        if (_prompt != "") {
            nh_box(8, 245, nh_len(_prompt) + 24, 17, ink, #739891);
            nh_stamp(12, 247, HarborStamp.Chat);
            nh_text(27, 249, _prompt, sea);
        }
        var _help = nh_key(keys[9]) + " Map   " + nh_key(keys[8]) + " Bag   " + nh_key(keys[13]) + " Journal   " + nh_key(keys[11]) + " Emotes";
        if (nh_len(_prompt) + nh_len(_help) < 408) {
            var _left = 447 - nh_len(_help);
            nh_box(_left, 245, nh_len(_help) + 25, 17);
            nh_stamp(_left + 5, 247, HarborStamp.Map);
            nh_text(_left + 20, 249, _help);
        }
        if (snap.arcade.active) {
            var _g = snap.arcade;
            nh_box(126, 52, 228, 44);
            nh_center(240, 58, "HIT F IN THE GOLD   /   " + string(_g.seconds) + "s    BEST " + string(_g.best), cream);
            draw_set_color(slate);
            draw_rectangle(140, 74, 340, 85, false);
            draw_set_color(yellow);
            draw_rectangle(140 + 200 * _g.target - 26, 74, 140 + 200 * _g.target + 26, 85, false);
            draw_set_color(sea);
            draw_rectangle(139 + 200 * _g.marker, 71, 141 + 200 * _g.marker, 88, false);
        }
    }
}
// Seven-bit rows of the station's raised lettering. The lower edges of the
// letters catch the orange platform lights and cast shadows down the enamel.
function nh_sign_letters(_y) {
    static _type = [
        [99, 115, 115, 123, 123, 111, 103, 103, 99],  // N
        [63, 127, 96, 96, 124, 96, 96, 127, 63],     // E
        [62, 127, 99, 99, 99, 99, 99, 127, 62],      // O
        [99, 99, 99, 99, 127, 127, 99, 99, 99],      // H
        [28, 62, 119, 99, 99, 127, 127, 99, 99],     // A
        [126, 127, 99, 99, 126, 124, 110, 103, 99],  // R
        [126, 127, 99, 99, 126, 99, 99, 127, 126]    // B
    ];
    static _letters = [0, 1, 2, 0, 3, 4, 5, 6, 2, 5];
    static _tones = [(#f9fffd), cream, cream, cream, #ffe98d, #ffe98d, #fec367, #fec367, #ff864b];
    for (var _i = 0; _i < 10; _i++) {
        var _glyph = _type[_letters[_i]];
        var _x = 116 + 24 * _i + (_i >= 4 ? 12 : 0);
        for (var _j = 8; _j >= 0; _j--) {
            var _v = _y + 3 * _j;
            for (var _k = 0; _k < 7; _k++) {
                if ((_glyph[_j] & (64 >> _k)) == 0) continue;
                var _u = _x + 3 * _k;
                if (_j == 8 || (_glyph[_j + 1] & (64 >> _k)) == 0) {
                    draw_set_color(#822c45);
                    draw_rectangle(_u, _v + 3, _u + 2, _v + 5, false);
                }
                draw_set_color(_tones[_j]);
                draw_rectangle(_u, _v, _u + 2, _v + 2, false);
            }
        }
    }
}
function nh_title() {
    var _y = 33 + round(2 * sin(clock_s * 1.6));
    for (var _i = 0; _i < 2; _i++) {
        var _u = 132 + 215 * _i;
        draw_set_color(ink);
        draw_rectangle(_u - 2, 0, _u + 3, _y + 3, false);
        draw_set_color(#c28952);
        draw_rectangle(_u, 0, _u, _y, false);
        for (var _v = _y - 8; _v > -4; _v -= 9) nh_box(_u - 2, _v, 6, 5, #866240, ink);
    }
    nh_inlay(94, _y - 2, 292, 74, #000112, 8);
    nh_inlay(96, _y, 288, 67, #a3453b, 7);
    nh_inlay(96, _y, 288, 64, #fec367, 7);
    nh_inlay(98, _y + 2, 284, 60, #2d4463, 6);
    nh_inlay(102, _y + 6, 276, 52, ink, 4);
    nh_sign_letters(_y + 12);
    nh_center(240, _y + 45, "THE   TIDELINE   RAILWAY", sea);
    for (var _i = 0; _i < 2; _i++) {
        var _u = 104 + 271 * _i;
        nh_rivet(_u, _y + 7);
        nh_rivet(_u, _y + 56);
        var _s = 1 - 2 * _i;
        for (var _j = 0; _j < 3; _j++) {
            draw_set_color(_j == 0 ? #86c6b6 : #308089);
            draw_rectangle(239 + _s * (59 + 6 * _j), _y + 46 + 3 * _j, 239 + _s * (110 - 8 * _j), _y + 46 + 3 * _j, false);
        }
        for (var _j = 0; _j < 5; _j++) {
            var _lamp = _u + _s * (13 + 18 * _j);
            nh_inlay(_lamp - 2, _y + 2, 5, 4, ink);
            draw_set_color((_j + floor(clock_s * 2)) mod 5 == 0 ? cream : #db795e);
            draw_rectangle(_lamp - 1, _y + 3, _lamp, _y + 4, false);
        }
    }
    nh_inlay(220, _y - 24, 40, 34, ink, 9);
    nh_inlay(222, _y - 22, 36, 31, yellow, 8);
    nh_inlay(224, _y - 20, 32, 28, #2d4463, 7);
    nh_stamp(228, _y - 18, HarborStamp.Cab, 2);
    nh_box(161, 213, 158, 27, ink, ink);
    nh_box(161, 211, 158, 27, ink, sea);
    nh_keycap(174, 218, "ENTER");
    nh_text(217, 219, "Start your journey", cream);
    nh_stamp(297, 218, HarborStamp.Ticket);
    nh_actor(240, 203, look, 270, "idle", clock_s);
}
function nh_interface() {
    if (!is_undefined(hero))nh_hud();
    switch (panel) {
        case "title":nh_title(); break;
        case "phone":nh_phone_draw(); break;
        case "lobby":
            nh_card("CENTRAL   /   LOBBY", username + "     *     " + server);
            nh_platform(151, 142, 84);
            nh_actor(151, 142, look, 270, "wave", clock_s);
            nh_center(151, 153, username, sea);
            var _lobby = ["Join world", "Create room", "Join with code", "Change appearance", "Change name", "Server address"]; for (var _i = 0;_i < 6;_i++)nh_row(202, 80 + 19 * _i, 164, _lobby[_i], _i);
            nh_text(111, 202, "Private rooms   /   TAB to copy your invitation in game", muted);
            break;
        case "invite":
            nh_card("JOIN FRIEND", "This invitation connects to a different server.");
            nh_box(112, 98, 256, 52, slate, #5f8697);
            nh_stamp(228, 76, HarborStamp.Ticket, 2);
            nh_center(240, 109, invite_host, sea);
            nh_center(240, 127, "Room   /   " + invite_room, yellow);
            nh_center(240, 156, "Only join a server you trust.", cream);
            break;
        case "name":case "code":case "chat":case "server":
            if (panel == "chat") {
                nh_chat_draw();
            } else {
                if (panel == "server") nh_card("SERVER", "Host and port    /    F2   Paste    /    443 for WSS");
                else nh_card(panel == "name"?"YOUR NAME":"ROOM CODE", panel == "name"?"Type a name to appear above your traveler":"Enter the six characters or use F2 to paste an invite");
                nh_box(114, 105, 252, 38, slate, sea);
                nh_rivet(120, 123);
                nh_rivet(358, 123);
                var _entry = string_copy(keyboard_string, max(1, string_length(keyboard_string) - 36), 37);
                while (nh_len(_entry) > 216) _entry = string_delete(_entry, 1, 1);
                var _scale = nh_len(_entry) > 106 ? 1 : 2;
                nh_center(240, 124 - 5 * _scale, _entry + (frac(clock_s * 1.9) < .5 ? "_" : " "), cream, _scale);
                if (panel == "name")nh_center(240, 169, "Leave blank to keep   " + username, muted);
            }
            break;
        case "style":
            nh_card("WARDROBE", "Left / right   Change      R   Randomize      Enter   Save");
            nh_center(158, 79, "SPACE   Crew", yellow);
            var _label = "Custom";
            for (var _i = 0;_i < 4;_i++)if (array_equals(wardrobe, crew_looks[_i]))_label = crew[_i] + " / " + crew_traits[_i];
            nh_center(158, 91, _label, sea);
            nh_platform(158, 154, 94);
            nh_actor(158, 154, wardrobe, 270, "idle", clock_s);
            nh_actor(135, 201, wardrobe, 180, "walk", clock_s);
            nh_actor(181, 201, wardrobe, 90, "walk", clock_s);
            for (var _i = 0;_i < 11;_i++)nh_row(215, 74 + _i * 13, 151, styles[_i], _i, "<   " + string(wardrobe[_i] + 1) + "   >");
            break;
        case "map":
            nh_card("TIDELINE   /   MAP", "All stops     *     Choose your next train");
            draw_set_color(#308089);
            draw_rectangle(119, 85, 121, 204, false);
            for (var _i = 0;_i < 8;_i++) {
                var _v = 85 + 17 * _i;
                nh_inlay(116, _v - 4, 9, 9, _i == hero.d ? yellow : sea, 2);
                nh_inlay(118, _v - 2, 5, 5, ink);
                if (_i == hero.d) nh_stamp(102, _v - 6, HarborStamp.Cab);
                if (_i == selected) nh_inlay(119, _v - 1, 3, 3, cream);
                nh_row(133, 78 + _i * 17, 237, nh_two(_i + 1) + "   " + districts[_i].name, _i, _i == hero.d?"HERE":"");
            }
            break;
        case "bag":
            nh_card("SATCHEL", string(snap.coins) + " credits    /    Choose an item to use it");
            if (!array_length(snap.items))nh_center(240, 135, "Find golden glints between the buildings.", muted);
            var _base = max(0, selected - 8);
            for (var _i = _base; _i < min(_base + 9, array_length(snap.items)); _i++) {
                var _v = 78 + (_i - _base) * 15;
                var _item = snap.items[_i];
                nh_stamp(110, _v, nh_item_stamp(_item));
                nh_row(128, _v, 240, _item, _i);
            }
            break;
        case "players":
            nh_card("TRAVELERS", string_upper(room_code) + "    /    " + string(latency) + " ms    /    C  Copy invite   /   R  Restyle");
            var _who = snap.online[selected mod array_length(snap.online)];
            nh_platform(160, 134, 84);
            nh_actor(160, 134, _who.look, 270, "idle", clock_s);
            nh_center(160, 144, _who.name, sea);nh_center(160, 157, districts[_who.d].name, muted);
            if (_who.id != my_id) {
                var _mode = nh_social_mode(_who);
                nh_center(160, 171, _mode == "mute"?"M  Unmute":"M  Mute chat + voice", _mode == "mute"?yellow:cream);
                nh_center(160, 184, _mode == "block"?"B  Unblock":"B  Block", _mode == "block"?rose:cream);
                nh_center(160, 210, "P   Harbor Chat", yellow);
                nh_center(160, 197, "<  Voice  " + string(round(100 * nh_voice_gain(_who.id))) + "%  >", sea);
            }
            var _base = max(0, selected - 8);
            for (var _i = _base;_i < min(_base + 9, array_length(snap.online));_i++)nh_row(212, 78 + (_i - _base) * 15, 156, snap.online[_i].name, _i);
            break;
        case "journal":
            nh_card("FIELD NOTES", "Relays   " + string(snap.restored) + " / 8    *    Secrets   " + string(array_length(snap.secrets)) + "    *    Cosmetics   " + string(array_length(snap.unlocked)));
            nh_stamp(110, 81, HarborStamp.Satchel);
            nh_text(128, 83, "CURRENT DELIVERY", sea);
            nh_wrap(110, 99, snap.quest == "Ask a resident for a delivery."?"Meet a resident with E. Ask about work, then find the recipient. Deliver as a pair for a bonus.":snap.quest, 253);
            nh_stamp(110, 134, HarborStamp.Bolt);
            nh_text(128, 136, "SWITCH ON THE HARBOR", sea);
            nh_wrap(110, 149, "Follow a glint south into a terrace. Pulse the relay with F. A friend can answer immediately, or repeat after three seconds.", 254);
            nh_stamp(110, 179, HarborStamp.Moon);
            nh_text(128, 181, "AFTER HOURS", yellow);
            nh_wrap(110, 194, "At 19:10 choose Dance with Q. Invite a friend with TAB. Share ramen or chase a high score at Star Arcade.", 253);
            break;
        case "emote":nh_wheel();break;
        case "dialogue":
            nh_inlay(48, 120, 384, 146, #000112, 6);
            nh_box(50, 119, 380, 143, ink, #e0b566);
            nh_inlay(54, 123, 372, 52, cream, 3);
            nh_inlay(54, 123, 372, 22, #d2d2b8, 3);
            nh_stamp(61, 128, HarborStamp.Chat);
            nh_text(80, 124, talk.name, #3f2f53, 2, 333);
            nh_wrap(64, 147, talk.text, 349, ink);
            nh_rivet(418, 130);
            nh_rivet(56, 255);
            nh_rivet(422, 255);
            for (var _i = 0;_i < array_length(talk.choices);_i++)nh_row(62, 180 + _i * 15, 355, talk.choices[_i], _i);
            break;
        case "settings":
            nh_card("SETTINGS", "Left / right   Change     *     F11   Full screen");
            var _list = ["Music", "Ambience", "Effects", "Interface", "Graphics", "Zoom", "Configure controls", "Reduce flashes", "Nearby voice    /    Hold V", "Return to lobby", "Quit game"];
            for (var _i = 0;_i < 11;_i++) {
                var _s = "";
                if (_i < 4)_s = string(round(mix_levels[_i] * 100)) + " %";
                if (_i == 4) {
                    var _qualities = ["Low", "Medium", "High"];
                    _s = _qualities[quality];
                }
                if (_i == 5)_s = string(zoom) + "x";
                if (_i == 7)_s = reduce_flash?"On":"Off";
                if (_i == 8)_s = voice_enabled?(voice_permission == 3?"On":"Listen"):"Off";
                nh_row(111, 74 + _i * 13, 258, _list[_i], _i, _s);
                if (_i < 4) {
                    var _v = 79 + 13 * _i;
                    for (var _bar = 0; _bar < 20; _bar++) {
                        var _tone = selected == _i ? #6dafa3 : slate;
                        if (_bar < round(mix_levels[_i] * 20)) _tone = selected == _i ? #235755 : yellow;
                        draw_set_color(_tone);
                        draw_rectangle(241 + 4 * _bar, _v, 243 + 4 * _bar, _v + 3, false);
                    }
                }
            }
            break;
        case "bindings":
            nh_card("CONTROLS", rebinding?"Press a key   /   Esc to cancel":"Enter   Rebind selected action");
            for (var _i = 0;_i < 14;_i++) nh_row(109 + (_i div 7) * 133, 80 + (_i mod 7) * 18, 128, actions[_i], _i, nh_key(keys[_i]));
            break;
    }
    if (joining) {
        nh_box(112, 114, 256, 45);
        nh_center(240, 121, "Connecting to " + server, sea);
        nh_center(240, 138, "Retrying automatically   /   ESC to cancel", muted);
    }
    if (clock_s < ttl && panel != "phone") {
        var _w = min(466, nh_len(notice) + 20);
        nh_box(240 - _w / 2, 42, _w, 18, ink, yellow);
        nh_text(250 - _w / 2, 47, notice, cream, 1, _w - 10);
    }
    nh_voice_hud();
    if (overlay) {
        nh_box(3, 212, 474, 18);
        nh_text(9, 217, "FPS " + string(fps) + "   CPU " + string(floor(fps_real)) + "   INST " + string(instance_count) + "   CHUNKS " + string(loaded) + "   RTT " + string(latency) + "ms   PLAYERS " + string(is_undefined(snap)?0:array_length(snap.online)) + "   ACTORS " + string(array_length(roster)) + "   PENDING " + string(array_length(pending)), sea);
    }
}
