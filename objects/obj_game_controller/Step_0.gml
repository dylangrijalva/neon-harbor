// Gallery scenes have a deterministic clock. Live and integration modes
// advance the same input, snapshot and audio update once per frame.
if (test_mode == "Gallery") {
    nh_gallery_step();
} else {
    elapsed = clamp(delta_time * 0.000001, 0.001, 0.1);
    clock_s += elapsed;
    switch (test_mode) {
        case "": nh_controls(); break;
        case "Pen":
        case "Pal": nh_phone_probe(); break;
        case "ShuffleA":
        case "ShuffleB": nh_dance_test(); break;
        case "Skywatch": nh_skywatch(); break;
        case "Doors": nh_doors(); break;
        case "Maple":
        case "Juniper": nh_social_probe(); break;
        case "Benchmark": nh_benchmark(); break;
        case "Bellwake": nh_bellwake_probe(); break;
        case "Tour": nh_tour(); break;
        case "Sol":
        case "Bea": nh_relay_probe(); break;
        default: nh_probe(); break;
    }
    nh_update();
}

// Apply the latest destination once, after input and network corrections.
if (room != target_room) room_goto(target_room);
