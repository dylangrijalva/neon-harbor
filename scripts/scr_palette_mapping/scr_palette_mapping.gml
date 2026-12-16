// Final compositing includes the interface, lettering, weather and glows.
// Keep the application surface itself indexed for captures and window scaling.
function nh_palette_init() {
    ink_surface = -1;
    ink_enabled = shaders_are_supported() && shader_is_compiled(sh_palette_mapping);
    if (!ink_enabled) {
        show_debug_message("Palette shader unavailable. Using base artwork.");
        return;
    }
    ink_sampler = shader_get_sampler_index(sh_palette_mapping, "s_ink");
    ink_rect = shader_get_uniform(sh_palette_mapping, "u_ink_rect");
}

function nh_palette_apply() {
    if (!ink_enabled || !surface_exists(application_surface)) return;
    if (!surface_exists(ink_surface)) ink_surface = surface_create(480, 270);
    if (!surface_exists(ink_surface)) return;

    var _uv = sprite_get_uvs(spr_palette_lookup, 0);
    surface_set_target(ink_surface);
    gpu_set_texfilter(false);
    gpu_set_blendenable(false);
    shader_set(sh_palette_mapping);
    texture_set_stage(ink_sampler, sprite_get_texture(spr_palette_lookup, 0));
    shader_set_uniform_f(ink_rect, _uv[0], _uv[1], _uv[2], _uv[3]);
    draw_surface(application_surface, 0, 0);
    shader_reset();
    surface_reset_target();
    draw_surface(ink_surface, 0, 0);
    gpu_set_blendenable(true);
}
