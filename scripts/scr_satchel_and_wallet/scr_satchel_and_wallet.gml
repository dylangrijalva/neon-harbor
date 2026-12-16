function nh_use_label(_item) {
    switch (_item) {
        case "Miso bowl": case "Star apple": return "Eat";
        case "Mint tea": return "Drink";
        case "Copper cap": case "Indigo flower": return "Equip";
        case "Brass bell": return "Ring the bell";
        case "Sky atlas": return "Read the atlas";
        case "Core prism": return "Recall eight lights";
    }
    if (variable_struct_exists(snap, "findPrice")) return "Sell for " + string(snap.findPrice) + " coins";
    return "Sell at a counter";
}
function nh_satchel() {
    var _count = array_length(snap.items);
    nh_card("SATCHEL", string(snap.coins) + " coins    /    " + string(_count) + " items", _count ? "Use item" : "");
    if (variable_struct_exists(snap, "findPrice")) nh_text(310, 60, "<  Wallet  >", yellow);
    var _base = max(0, selected - 8);
    if (!_count) {
        nh_stamp(216, 91, HarborStamp.Satchel, 4);
        nh_center(240, 155, "Your satchel is empty", cream);
        nh_center(240, 172, "Look for golden glints between buildings.", sea);
        return;
    }
    for (var _i = _base; _i < min(_base + 9, _count); _i++) {
        var _v = 76 + (_i - _base) * 16, _item = snap.items[_i];
        nh_stamp(85, _v, nh_item_stamp(_item));
        nh_row(103, _v, 142, _item, _i);
    }
    var _focus = snap.items[clamp(selected, 0, _count - 1)];
    draw_sprite_part(spr_station_interface, 0, 352, 0, 140, 138, 256, 76);
    nh_stamp(308, 97, nh_item_stamp(_focus), 3);
    nh_center(326, 157, _focus, ink);
    nh_center(326, 170, nh_use_label(_focus), #822c45);
    nh_center(326, 184, nh_two(selected + 1) + "  /  " + nh_two(_count), #5e4b4d);
}
function nh_wallet() {
    nh_card("WALLET", string(snap.coins) + " coins    /    Latest activity", "Close");
    nh_stamp(302, 58, HarborStamp.Coin);
    nh_text(321, 60, "<  Satchel  >", yellow);
    if (!variable_struct_exists(snap, "receipts")) {
        nh_center(240, 135, "Checking receipts...", muted);
        return;
    }
    var _count = array_length(snap.receipts);
    if (!_count) {
        nh_stamp(222, 88, HarborStamp.Coin, 3);
        nh_center(240, 143, "No purchases or rewards yet", yellow);
        nh_center(240, 163, "Look for street glints, then sell your finds", cream);
        nh_center(240, 177, "at a counter for " + string(snap.findPrice) + " coins each.", cream);
        return;
    }
    nh_text(88, 78, "TRANSACTION", muted);
    nh_text(241, 78, "CHANGE", muted);
    nh_text(390 - nh_len("BALANCE"), 78, "BALANCE", muted);
    for (var _i = 0; _i < min(6, _count); ++_i) {
        var _entry = snap.receipts[_i];
        var _v = 93 + _i * 20;
        var _paid = _entry.delta < 0;
        var _amount = nh_coin_change(_entry.delta);
        var _balance = string(_entry.balance);
        nh_inlay(82, _v, 316, 17, _i mod 2 ? slate : #17254c, 2);
        nh_stamp(88, _v + 2, _paid ? nh_item_stamp(_entry.label) : HarborStamp.Coin);
        nh_text(107, _v + 4, _entry.label, cream, 1, 115);
        nh_text(274 - nh_len(_amount), _v + 4, _amount, _paid ? rose : sea);
        nh_text(390 - nh_len(_balance), _v + 4, _balance, yellow);
    }
}
