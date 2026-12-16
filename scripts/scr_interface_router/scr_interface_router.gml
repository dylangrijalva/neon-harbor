function nh_interface() {
    if (test_mode == "Gallery" && gallery_ui == "boarding") {
        nh_boarding();
        return;
    }
    if (nh_spar_active()) {
        nh_spar_card(snap.spar);
        return;
    }
    if (!is_undefined(hero) && (panel == "" || panel == "chat" || panel == "dialogue")) nh_hud();
    switch (panel) {
        case "title": nh_title(); break;
        case "discord": nh_discord_draw(); break;
        case "phone": nh_phone_draw(); break;
        case "lobby":
            nh_card("CENTRAL LOBBY", username + "     /     " + server, "Choose");
            nh_platform(151, 142, 125);
            nh_actor(151, 142, look, 270, "wave", clock_s);
            nh_center(151, 155, username, sea);
            nh_center(151, 169, nh_discord_active() ? "DISCORD PASS" : "GUEST PASS", muted);
            var _lobby = nh_lobby_options();
            for (var _i = 0; _i < array_length(_lobby); _i++) {
                var _line_y = 78 + _i * 17;
                nh_stamp(228, _line_y, _lobby[_i].icon);
                nh_row(247, _line_y, 148, _lobby[_i].label, _i);
            }
            nh_center(240, 201, "To invite a friend, open the roster in game and press C.", muted);
            break;
        case "invite":
            nh_card("JOIN FRIEND", "This invitation connects to a different server.", "Join room");
            nh_stamp(228, 83, HarborStamp.Letter, 2);
            nh_box(84, 114, 312, 55, #17254c, #5f8697);
            nh_host_label(127, invite_host);
            nh_center(240, 149, "Room   /   " + invite_room, yellow);
            nh_center(240, 181, "Only join a server you trust.", cream);
            break;
        case "chat": nh_chat_draw(); break;
        case "name": case "code": case "server": nh_input_pass(); break;
        case "style":
            nh_card("WARDROBE", "Left / right   Change     SPACE   Crew     R   Randomize", "Save");
            var _label = "Custom";
            for (var _i = 0; _i < 4; _i++) if (array_equals(wardrobe, crew_looks[_i])) _label = crew[_i] + " / " + crew_traits[_i];
            nh_center(158, 80, _label, sea);
            nh_platform(158, 154, 131);
            nh_actor(158, 154, wardrobe, 270, "idle", clock_s);
            nh_inlay(95, 164, 126, 48, #17254c, 4);
            nh_actor(135, 201, wardrobe, 180, "walk", clock_s);
            nh_actor(181, 201, wardrobe, 90, "walk", clock_s);
            for (var _i = 0; _i < 11; _i++) nh_row(233, 74 + _i * 13, 162, styles[_i], _i, "<   " + string(wardrobe[_i] + 1) + "   >");
            break;
        case "map": nh_route(); break;
        case "bag": nh_satchel(); break;
        case "wallet": nh_wallet(); break;
        case "players": nh_roster_pass(); break;
        case "journal": nh_log_page(); break;
        case "emote": nh_wheel(); break;
        case "dialogue": nh_speech(); break;
        case "settings": nh_preferences(); break;
        case "bindings":
            nh_card("CONTROLS", rebinding ? "Press a key   /   Esc to cancel" : "Choose an action to change its key.", rebinding ? "" : "Rebind");
            for (var _i = 0; _i < 14; _i++) {
                var _wait = rebinding && _i == selected;
                nh_row(84 + (_i div 7) * 159, 80 + (_i mod 7) * 19, 153, actions[_i], _i, _wait ? "..." : nh_key(keys[_i]));
            }
            break;
    }
    if (joining) {
        nh_shade();
        nh_box(76, 88, 328, 92, ink, yellow);
        nh_center(240, 96, "CONNECTING", cream);
        nh_host_label(115, server);
        draw_set_color(#5f8697);
        draw_rectangle(111, 151, 368, 152, false);
        draw_sprite_part(spr_station_interface, 0, 184, 424, 104, 22, 111 + floor(154 * frac(clock_s * .45)), 130);
        nh_center(240, 161, "Retrying automatically   /   ESC to cancel", muted);
    }
    if (clock_s < ttl && panel != "phone" && panel != "emote") {
        var _w = min(466, nh_len(notice) + 30), _x = 240 - (_w div 2);
        var _strip = panel != "" && panel != "dialogue" && panel != "chat" && panel != "title";
        var _v = _strip ? 0 : (panel == "title" ? 137 : 45);
        if (panel == "" && !is_undefined(hero) && hero.inside == 6) _v = 67;
        if (panel == "" && !is_undefined(snap) && snap.arcade.active) _v = 102;
        nh_box(_x, _v, _w, _strip ? 14 : 19, ink, yellow);
        nh_stamp(_x + 5, _v + (_strip ? 1 : 3), HarborStamp.Star);
        nh_text(_x + 22, _v + (_strip ? 2 : 5), notice, cream, 1, _w - 28);
    }
    nh_voice_hud();
    if (test_mode == "Gallery" && gallery_ui == "voice") {
        nh_voice_mic_badge(40);
        nh_voice_peer_badge(59, "Pax", 1);
    }
    nh_pointer();
    if (overlay) {
        nh_box(3, 212, 474, 18);
        nh_text(9, 217, "FPS " + string(fps) + "   CPU " + string(floor(fps_real)) + "   INST " + string(instance_count) + "   CHUNKS " + string(loaded) + "   RTT " + string(latency) + "ms   PLAYERS " + string(is_undefined(snap) ? 0 : array_length(snap.online)) + "   ACTORS " + string(array_length(roster)) + "   PENDING " + string(array_length(pending)), sea);
    }
}
