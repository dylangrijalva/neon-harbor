// The persistent controller survives travel. All placeable instances belong
// to the current GMRoom, so cached IDs must never cross a room boundary.
function nh_init_tilemaps() {
    world_layouts = nh_tile_layouts();
    world_rooms = nh_room_directory();
    target_room = room;
    scenery_map = -1;
    room_placements = {};
}

function nh_room_layout(_inside) {
    if (_inside < 0) return world_layouts.street;
    if (_inside == 13) return world_layouts.bellwake;
    if (_inside == 6) return world_layouts.terrace;
    return world_layouts.indoor;
}

function nh_enter_room() {
    room_placements = {};
    scenery_map = -1;
    if (room == rm_neon_harbor) return;

    // The custom renderer draws the native tilemap, animated props and
    // network actors in depth order on a single lit 480 x 270 surface.
    scenery_map = layer_tilemap_get_id("Scenery");
    layer_set_visible("Scenery", false);
    with (obj_room_placement) {
        visible = false;
        image_speed = 0;
    }
    if (test_mode != "") show_debug_message("ROOM " + room_get_name(room));
}

// Keep street variants in world order even if the IDE's creation order
// changes when an artist copies or moves an instance.
function nh_room_instances(_object) {
    var _key = object_get_name(_object);
    if (!variable_struct_exists(room_placements, _key)) {
        var _items = [];
        var _count = instance_number(_object);
        for (var _i = 0; _i < _count; _i++) {
            array_push(_items, instance_find(_object, _i));
        }
        array_sort(_items, function(_a, _b) {
            return sign(_a.x - _b.x);
        });
        variable_struct_set(room_placements, _key, _items);
    }
    return variable_struct_get(room_placements, _key);
}
