varying vec2 v_uv;
uniform sampler2D s_ink;
uniform vec4 u_ink_rect;

// GameMaker packs the 512 x 512 lookup table on a shared texture page.
// Always sample pixel centers inside the sprite's own atlas coordinates.
void main() {
    vec3 rgb = texture2D(gm_BaseTexture, v_uv).rgb;
    vec3 cell = floor(clamp(rgb, 0.0, 1.0) * 63.0 + 0.5);
    vec2 tile = vec2(mod(cell.b, 8.0), floor(cell.b / 8.0));
    vec2 lookup = (64.0 * tile + cell.rg + 0.5) / 512.0;
    vec2 uv = mix(u_ink_rect.xy, u_ink_rect.zw, lookup);
    gl_FragColor = vec4(texture2D(s_ink, uv).rgb, 1.0);
}
