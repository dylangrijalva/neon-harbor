if (!nh_area_ready()) {
    nh_boarding();
    nh_palette_apply();
    exit;
}
nh_scene();
nh_interface();
if (fade > 0) {
    draw_set_alpha(fade);
    draw_set_color(ink);
    draw_rectangle(0, 0, 480, 270, false);
    draw_set_alpha(1);
}
nh_palette_apply();
if (test_mode == "Gallery") {
    nh_gallery_capture();
} else if (test_mode != "") {
    nh_capture();
}
