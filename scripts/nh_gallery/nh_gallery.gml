// Offline renderer probe. tests/gallery.sh supplies one deterministic view
// per line in a private temporary directory in the native runner's sandbox.
// The regular Draw event handles scenery, actors, interface and final palette.
function nh_gallery_step() {
    if (test_clock < 0) {
        gallery_dir = "";
        for (var _i = 1; _i <= parameter_count(); ++_i) {
            var _arg = parameter_string(_i);
            if (string_pos("--gallery-id=", _arg) == 1) {
                gallery_dir = "nhgallery" + string_lettersdigits(string_delete(_arg, 1, 13)) + "/";
            }
        }
        if (gallery_dir == "" || !file_exists(gallery_dir + "views.jsonl")) {
            show_debug_message("ERROR Gallery needs the route from tests/gallery.sh in " + game_save_id);
            game_end();
            return;
        }
        gallery_input = file_text_open_read(gallery_dir + "views.jsonl");
        test_clock = 0;
        gallery_pending = false;
        my_id = 1;
        username = crew[0];
        look = crew_looks[0];
        wardrobe = look;
        invite_host = server;
        invite_room = "HARBOR";
        talk = {name: "Aki", text: "The lamps are on. See you at the station?",
            choices: ["Meet by the clock", "Ask about deliveries", "Goodbye"]};
        logbook[1] = [{peer: 2, label: "[19:10] Pax   ", body: "The lanterns are up!"}];
    }
    // Do not advance when Draw showed the loading train. A slow disk must
    // never change the scene time, weather or pose at capture.
    if (gallery_pending) return;
    if (file_text_eof(gallery_input)) {
        file_text_close(gallery_input);
        show_debug_message("GALLERY DONE " + string(test_phase));
        game_end();
        return;
    }
    var _row = json_parse(file_text_read_string(gallery_input));
    file_text_readln(gallery_input);
    random_set_seed(42);
    panel = _row.panel;
    selected = 0;
    gesture_page = _row.page;
    keyboard_string = _row.input;
    phone_tab = 1;
    phone_peer = 2;
    quality = _row.quality;
    zoom = _row.zoom;
    reduce_flash = !_row.flash;
    snap = _row.state;
    clock_s = snap.tick / 30;
    cast_time = clock_s;
    elapsed = 0;
    rain_level = nh_rain_strength(snap.weather);
    wet_level = rain_level > 0;
    cloud_level = snap.weather == "overcast";
    fog_level = snap.weather == "fog";
    hero = snap.players[0];
    px = hero.x;
    py = hero.y;
    nh_camera_enter(hero, false);
    snap.online = snap.players;
    roster = array_concat(snap.players, snap.npcs);
    for (var _i = 0; _i < array_length(roster); ++_i) {
        var _p = roster[_i];
        _p.sx = _p.x;
        _p.sy = _p.y;
        _p.turn_end = 0;
        _p.shuffle_at = 0;
        if (_p.id > 0) _p.look = crew_looks[_p.id - 1];
    }
    nh_load_area(hero.d, hero.inside);
    if (_row.menu) {
        cx = 480;
        cy = 10;
        hero = undefined;
        snap = undefined;
        roster = [];
    }
    gallery_pending = true;
}

function nh_gallery_capture() {
    if (test_clock < 0 || !gallery_pending) return;
    surface_save(application_surface, gallery_dir + string(test_phase) + ".png");
    ++test_phase;
    gallery_pending = false;
}
