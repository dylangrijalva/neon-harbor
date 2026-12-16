varying vec2 v_uv;
uniform vec4 u_time; // time, hours, wetness, quality
uniform vec4 u_air; // clouds, reduced flashing, falling rain, backdrop id (0 = composite, 1 = street)
uniform vec4 u_place; // world offset, district (-1 indoors), backdrop flip or composite fog
uniform vec3 u_lamp_x;
uniform vec3 u_lamp_y;
const vec2 px=vec2(1.0/480.0,1.0/270.0);
const vec3 warm=vec3(1.,.57,.23);
vec3 readAt(vec2 uv){ return texture2D(gm_BaseTexture,clamp(uv,px*.5,1.-px*.5)).rgb; }
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.005837))));}
float opening(vec2 p,vec4 box){
    vec2 edge=min(p-box.xy,box.zw-p);
    return smoothstep(-2.,3.,min(edge.x,edge.y));
}
// Windows are specified in native, unmirrored plate coordinates. The soft
// transition stays just inside the frame. Keep lamps and signs on the wall
// independent from the light that comes through the glass.
float glazing(vec2 p,float id,float d){
    if(id==52.)return 1.-smoothstep(28.,48.,p.y);
    if(id==1.){
        // Sky is visible on arrival between the upper edges of the roofs.
        // Restrict weather tinting to that sliver, above the shop signs.
        if(d==4.||d==1.) return 0.;
        return 1.-smoothstep(16.,40.,p.y);
    }
    vec2 side=vec2(abs(p.x-240.),p.y);
    if(id==24.)return max(opening(p,vec4(158.,99.,320.,135.)),opening(side,vec4(180.,54.,217.,132.)));
    if(id==27.)return opening(p,vec4(141.,32.,328.,112.));
    if(id==32.)return opening(side,vec4(152.,45.,220.,124.));
    if(id==33.)return opening(p,vec4(163.,9.,317.,59.));
    if(id==34.)return opening(p,vec4(76.,8.,404.,80.));
    if(id==39.||id==43.)return 1.-smoothstep(87.,111.,p.y);
    if(id==42.)return (1.-smoothstep(45.,85.,p.y))*(1.-opening(p,vec4(190.,40.,290.,95.)));
    if(id>=36.&&id<=43.&&id!=40.)return 1.-smoothstep(45.,85.,p.y);
    if(id==44.)return opening(p,vec4(187.,50.,302.,139.)) * smoothstep(32.,37.,distance(p,vec2(240.,36.)));
    if(id==45.)return opening(p,vec4(68.,14.,417.,114.)) * smoothstep(16.,20.,length(vec2(abs(p.x-240.)-86.,p.y-30.)));
    if(id==46.)return opening(p,vec4(132.,42.,368.,107.));
    if(id==47.)return 1.-smoothstep(55.,59.,distance(p,vec2(246.,81.)));
    if(id==48.){
        float machine=opening(p,vec4(281.,124.,331.,155.));
        return opening(p,vec4(199.,67.,337.,139.))*(1.-machine);
    }
    if(id==49.){
        float glass=opening(p,vec4(118.,-5.,362.,146.));
        // The tiered nursery bench and the central plant sit in front
        // of the glazing. Keep the cool sky off the indoor leaves.
        float bench=smoothstep(108.,129.,p.y);
        float herb=(1.-smoothstep(22.,62.,abs(p.x-240.)))*smoothstep(72.,94.,p.y);
        return glass*(1.-max(bench,herb))*smoothstep(19.,25.,distance(p,vec2(240.,39.)));
    }
    if(id==50.)return opening(p,vec4(179.,25.,308.,100.));
    if(id==51.){
        // The brass telescope, its pivot and the two lanterns are indoors.
        float barrel=opening(vec2(p.x,p.y+.34*(p.x-340.)),vec4(309.,88.,372.,106.));
        float mount=opening(p,vec4(333.,100.,356.,128.));
        float glass=opening(p,vec4(196.,31.,404.,120.)) * smoothstep(11.,18.,length(vec2(abs(p.x-309.)-66.,p.y-34.)));
        return glass*(1.-max(barrel,mount));
    }
    return 0.;
}
vec3 skylight(vec3 col,vec2 p,float id,float d,float day,float gold,float cover){
    float aperture=glazing(p,id,d);
    if(aperture<=0.)return col;
    // Preserve the dark mullions and distant silhouettes. Map pink clouds to
    // lavender at dusk, blue-grey in daylight and deep indigo after dark.
    float value=dot(col,vec3(.32,.55,.13));
    float clouds=smoothstep(.16,.52,value);
    float disc=smoothstep(.774,.826,value)*smoothstep(.86,.96,col.r);
    vec3 midnight=vec3(.035,.045,.14)+vec3(.24,.37,.48)*value*value;
    midnight+=vec3(.59,.59,.48)*disc*(1.-cover);
    if(id>=44.||id==27.){
        midnight+=vec3(.012,.034,.071)*clouds;
        // Leave the train's lit windows visible behind the mullions.
        if(id==44.||id==45.||id==46.||id==48.||id==50.||id==51.){
            float bulbs=smoothstep(.25,.45,col.r-col.b)*smoothstep(.66,.86,col.r);
            float waterline=(id==45.||id==51.)?76.:82.;
            midnight=mix(midnight,col,bulbs*smoothstep(waterline-4.,waterline+4.,p.y)*.86);
        }
    }
    // Cool glints over the water and lit cabin windows on the skyline.
    if(id==39.||id==43.){
        vec2 moon=id==39.?vec2(370.,45.):vec2(408.,66.);
        midnight+=vec3(.07,.12,.15)*(1.-smoothstep(8.,45.,distance(p,moon)))*(1.-cover);
        float tower=1.-smoothstep(13.,30.,abs(p.x-(id==39.?301.:240.)));
        midnight=mix(midnight,col,tower*smoothstep(.46,.72,value));
    }
    vec3 noon=vec3(.015,.12,.22)+vec3(.86,.85,.73)*value;
    vec3 sky=mix(midnight,noon,day);
    sky=mix(sky,col,gold);
    sky=mix(sky,vec3(.28,.37,.48)*(.52+day*.72)+sky*.13,cover*.73);
    return mix(col,sky,clouds*aperture);
}

// Every material is lit on the native pixel grid. A changing light may
// choose another shade, but it never averages neighboring texels.
float valueOf(vec3 rgb) {
    return dot(rgb, vec3(.30, .56, .14));
}
float bands(float x, float count) {
    return floor(clamp(x, 0., 1.) * count + .5) / count;
}
float pigment(vec3 rgb) {
    // Reserve the deep plum inks for outlines, even in direct sunlight.
    return smoothstep(.075, .34, valueOf(rgb));
}

// The sun comes through the roof trusses in pairs of unequal bands. The
// light moves slowly, while the shape of each step stays locked to the map.
vec3 sunshafts(vec3 col, vec2 p, float plate, float d, float sun, float gold, float t) {
    if (u_time.w < .5 || sun < .01 || d == 4.) return col;
    float street = plate == 1. ? 1. : 0.;
    float terrace = (plate >= 36. && plate <= 43.) || plate == 52. ? 1. : 0.;
    float outside = max(street, terrace);
    float depth = smoothstep(20., 104., p.y) * (1. - smoothstep(203., 300., p.y));
    float drift = floor(5. * sin(.21 * t + d));
    float slant = p.x + floor(.46 * p.y) + drift;
    float lane = mod(slant + d * 53., 281.);
    if (outside < .5) {
        // Trace indoor shafts only to glazed areas, never to blank brick.
        float pane = glazing(vec2(slant - 30., 65.), plate, d);
        depth *= pane;
        lane = mod(slant + plate * 19., 114.);
    }
    float wide = 1. - smoothstep(9., 31., abs(lane - 56.));
    float narrow = 1. - smoothstep(2., 6., abs(lane - 19.));
    float beam = bands(max(wide, narrow * .78) * depth, 4.);
    float lit = pigment(col);
    vec3 sunInk = mix(vec3(1., .87, .54), vec3(1., .56, .21), gold);
    col += sunInk * beam * sun * (.092 + .060 * gold) * lit;
    if (beam > 0. && u_time.w > 1.) {
        // A few flecks of dust drifting inside the shafts, behind the cast.
        vec2 grain = vec2(p.x + floor(t * 2.), p.y + floor(t * 5.));
        vec2 grid = vec2(23., 17.);
        vec2 cell = floor(grain / grid);
        vec2 center = floor(vec2(hash(cell), hash(cell + 7.)) * (grid - 2.)) + 1.;
        vec2 delta = abs(mod(grain, grid) - center);
        float fleck = step(delta.x + delta.y, .5);
        col += sunInk * fleck * sun * beam * .48;
    }
    return col;
}

// A pair of highlight strips catches the bright edges of glass and
// enamel. Long gaps between sweeps keep lettering still and readable.
vec3 glassShine(vec3 col, vec2 p, float plate, float d, float t) {
    if (u_time.w < 1.5) return col;
    float surface = plate == 1. ? step(67., p.y) * step(p.y, 151.) : glazing(p, plate, d);
    if (surface < .1) return col;
    float reflection = smoothstep(.37, .69, valueOf(col));
    float plane = p.x + floor(p.y * .58);
    float sweep = mod(plane + 53. * d - floor(t * 36.), 349.);
    float edge = step(sweep, 3.) + .36 * step(7., sweep) * step(sweep, 16.);
    float blue = smoothstep(-.12, .085, col.b - col.r);
    float shimmer = mix(.18, .11, u_air.y);
    return col + mix(vec3(1., .82, .39), vec3(.44, .86, 1.), blue)
        * surface * edge * reflection * shimmer;
}

// A broken column of light on the water. Horizontal runs of pixels belong
// to a wave crest, so neighboring glints travel together.
float waterGlints(vec2 p, float sourceX, float horizon, float t) {
    float row = p.y - horizon;
    if (row < 0.) return 0.;
    float ripple = sin(row * .79 + t * 1.6) + sin(row * .29 - t * .9);
    float dx = abs(p.x - sourceX + floor(ripple * 6.));
    float reach = 12. + row * .41;
    float shine = step(dx, reach) * step(.32, ripple) * (1. - smoothstep(16., 96., row));
    float chop = hash(vec2(floor((p.x + floor(t * 4.)) / 7.), p.y));
    return shine * step(.37, chop) * (.44 + .56 * step(dx, reach * .42));
}

vec3 roomLight(vec3 col, vec2 p, float plate, float day, float gold, float cover, float t) {
    // Match the material below each window to the changing sky. Leave
    // emissive pixels like cabin windows and warm lamps in their own range.
    if (plate == 39. || plate == 43. || plate == 49. || plate == 41.) {
        float floorY = plate == 39. ? 81. : 139.;
        float sheen = smoothstep(floorY - 15., floorY + 34., p.y);
        float lamp = smoothstep(.59, .86, valueOf(col));
        if (plate == 41.) sheen = smoothstep(55., 160., p.y);
        if (plate == 39.) lamp *= smoothstep(15., 31., abs(p.x - 370.));
        col = mix(col, col * vec3(.47, .64, .94) + vec3(0., .019, .04),
                  sheen * (1. - lamp * .87) * (1. - day) * (1. - gold));
        if (u_time.w > .5 && plate == 39. && p.y < 143.) {
            float glint = waterGlints(p, 370., 82., t);
            col += mix(vec3(.39, .74, 1.), vec3(1., .74, .28), gold) *
                   glint * (.32 - .21 * cover) * pigment(col);
        }
    }
    return col;
}

// Lamp reflections are painted below their actual room anchors. Broken
// horizontal light strokes describe the wet stone without softening grout.
vec3 streetLight(vec3 col, vec2 p, float d, float day, float cover, float wetness, float t) {
    float night = 1. - day;
    float bay = abs(mod(p.x, 240.) - 120.);
    float street = smoothstep(171., 180., p.y);
    float recess = 1. - smoothstep(1., 9., abs(p.y - 174.));
    float bounce = pigment(col);
    float lampPool = 0.;
    float glint = 0.;
    for (int i = 0; i < 3; ++i) {
        vec2 lamp = p - vec2(u_lamp_x[i], u_lamp_y[i]);
        float falloff = 1. - smoothstep(7., 80., length(lamp * vec2(1., 1.54)));
        lampPool += bands(falloff, 5.);
        if (wetness > .02 && u_time.w > .5 && abs(lamp.x) < 36.) {
            glint += waterGlints(p, u_lamp_x[i], u_lamp_y[i] - 43., t);
        }
    }
    // Offset contact shadow and hard cast bands on the threshold.
    col *= 1. - .34 * recess * smoothstep(15., 38., bay);
    col *= 1. - .24 * smoothstep(77., 116., bay) * recess - .19 * night * street;
    float rafter = mod(p.x - floor(.82 * p.y) + 14., 237.);
    float shadow = 1. - smoothstep(5., 17., abs(rafter - 76.));
    col *= 1. - .15 * bands(shadow, 3.) * street * day * (1. - cover);
    float lane = (1. - smoothstep(18., 65., abs(p.y - 235.))) * street;
    col += vec3(.049, .044, .022) * lane * day * (1. - cover) * bounce;
    if (d == 6.) col *= 1. - .063 * lane * day;
    vec2 lantern = vec2(bay - 25., (p.y - 125.) * 1.13);
    float hook = bands(1. - smoothstep(3., 33., length(lantern)), 4.);
    // Project a splayed doorway onto the paving. A dark rail down the
    // middle and a clipped end keep the threshold legible on wet nights.
    float depth = max(p.y - 174., 0.);
    float reach = 44. + 12. * sin(floor(p.x / 240.) + d);
    float frame = 1. - smoothstep(15., 18., bay - floor(depth * .40));
    float spill = frame * (1. - smoothstep(3., reach, depth));
    float door = spill * (.52 + .48 * step(1.5, bay));
    vec3 sodium = vec3(1., .61, .21);
    vec3 electric = vec3(.31, .75, 1.);
    vec3 lampInk = (d == 2. || d == 4. || d == 7.) ? electric : sodium;
    col += vec3(.175, .089, .023) * hook * (.38 + .62 * night) * bounce;
    vec3 entrance = d == 2. ? vec3(1., .39, .78) : d == 4. ? electric : vec3(1., .71, .29);
    col += entrance * bands(door, 4.) * street * (.069 + .31 * night) * bounce;
    col += lampInk * lampPool * (.038 + .33 * night) * bounce;
    col += mix(lampInk, vec3(1.), .29) * glint * wetness * (.28 + .24 * night) * bounce;
    if (wetness > .02 && u_time.w > .5 && p.y > 184.) {
        // Shop light stretches toward the camera in a second, narrower
        // reflection. Stagger the ripples between neighboring shopfronts.
        float shop = floor(p.x / 240.);
        float center = shop * 240. + 120.;
        float streak = waterGlints(p, center, 185., t + shop * 2.);
        col += entrance * streak * (.12 + .31 * night) * wetness * bounce;
    }
    return col;
}

// Reflections are sampled once at a whole texel. Hold each crest across a
// short run and leave the original paving visible between the runs.
vec3 wetStreet(vec3 col, vec2 p, float d, float rain, float day, float gold, float cover, float t) {
    if (u_time.w < .5 || p.y < 192.) return col;
    float edge = smoothstep(192., 210., p.y);
    float tide = sin(p.y * 1.65 + t * 2.3 + sin(p.x * .065 + t)) + .6 * sin(t * 4. + p.y * .6);
    float water = (d == 3. || d == 4. || d == 5.) ? step(299., p.y + floor(tide)) : 0.;
    if (rain < .01 && water == 0.) return col;
    float pool = bands((cos(p.x * .028 + p.y * .087) + sin(p.y * .31 + p.x * .014) + rain - .67) * 1.9, 3.);
    float stone = hash(floor(p / vec2(13., 9.)));
    float ripple = hash(vec2(floor(p.x / 14.), p.y + floor(t * 3.)));
    float strength = edge * pool * (.12 + .18 * stone) * rain + water * .39;
    if (strength > .01) {
        float run = floor(p.x / 3.) * 3. + 1.;
        vec2 source = vec2(run + floor(tide * 2. + (ripple - .5) * 5.),
                           174. - floor((p.y - 174.) * .76) + floor(tide + ripple * 3.));
        vec3 reflected = readAt((source - u_place.xy + .5) * px);
        vec3 mirror = skylight(reflected, source, 1., d, day, gold, cover) * vec3(.78, .77, 1.);
        float enamel = smoothstep(.52, .80, valueOf(mirror));
        col = mix(col, mirror, strength * (.28 + .72 * pigment(col)) * (.77 + .54 * enamel));
        col += vec3(.07, .19, .23) * strength * step(.84, ripple);
        col += vec3(.14, .24, .27) * step(.82, ripple) * water * step(.35, tide);
    }
    if (u_air.z > .03 && u_time.w > 1. && pool > .1) {
        vec2 tile = vec2(38., 18.);
        vec2 cell = floor(p / tile);
        vec2 dr = (fract(p / tile) - .5) * vec2(38., 31.);
        float seed = hash(cell);
        float age = fract(t * 1.7 + seed);
        float ring = abs(length(dr) - floor(age * 9.));
        float strike = step(hash(cell + floor(t * 1.7 + seed)), u_air.z) * step(ring, .78);
        col += vec3(.19, .29, .34) * strike * (1. - age) * pool * edge;
    }
    return col;
}

// Grade characters and scenery together. The brightest accents remain
// local to their own pixels. The HUD is composed after this pass.
vec3 finishScene(vec3 col, vec2 p, float day, float gold, float clouds, float rain, float t) {
    float light = smoothstep(.54, .98, max(col.r, max(col.g, col.b)));
    float ink = pigment(col);
    if (u_place.z < 0.) {
        float ambient = (1. - day) * (1. - light);
        col *= mix(vec3(.97, .94, 1.), vec3(.73, .75, .94), ambient);
        col += warm * light * (.048 + .086 * ambient);
    } else {
        vec3 tint = mix(vec3(.79, .82, .99), vec3(1.025, 1.05, 1.), day);
        col *= tint + gold * vec3(.14, .045, -.04);
        vec3 sky = mix(vec3(.030, .026, .065), vec3(.053, .074, .080), day);
        col += sky * (1. - light) * (.18 + .82 * ink);
        col *= 1. - .047 * light * day;
        float pavement = smoothstep(192., 210., p.y);
        col = mix(col, col * vec3(.79, .85, .98), .34 * pavement * (1. - rain));
        vec3 overcast = col * vec3(.78, .84, .98) + vec3(.021, .036, .056) * ink;
        col = mix(col, overcast, clouds * (1. - .61 * light));
        float pulse = .94 + .06 * sin(3. * t + floor(p.x / 65.));
        col += light * col * (1. - day + .27 * clouds) * mix(pulse, 1., u_air.y) * .21;

        // Mist stays behind the curb and keeps the nearest contours intact.
        float height = 1. - smoothstep(32., 262., p.y);
        float bank = .5 + .5 * sin(p.x * .014 + t * .23 + sin(p.y * .021 - t * .09) * 1.9);
        float fog = u_place.w * (.26 + .105 * bank) + (u_place.z == 4. ? .067 : 0.);
        col = mix(col, vec3(.48, .62, .74), fog * height * (.46 + .54 * ink));
    }
    vec2 q = (floor(v_uv / px) + .5) * px - .5;
    return col * (1. - .27 * dot(q, q));
}

void main() {
    vec2 pixel = floor(v_uv / px);
    vec2 p = pixel + u_place.xy;
    vec3 col = readAt((pixel + .5) * px);
    float t = u_time.x;
    float hour = u_time.y;
    float d = u_place.z;
    float day = d == 4. ? .04 : smoothstep(-.36, .42, -cos(hour * .261799));
    float dusk = pow(max(0., 1. - abs(hour - 17.9) * .34), 2.);
    float dawn = pow(max(0., 1. - abs(hour - 6.5) * .38), 2.);
    float gold = dawn + dusk;
    float clouds = clamp(u_air.x, 0., 1.);
    float plate = u_air.w;
    if (plate < .5) {
        gl_FragColor = vec4(finishScene(col, p, day, gold, clouds, u_time.z, t), 1.);
        return;
    }
    float cover = clamp(clouds + u_air.z * .83, 0., 1.);
    vec2 local = vec2(mix(p.x, 479. - p.x, u_place.w), p.y);
    // Weather and specular effects hold each pose for an eighth of a
    // second. Keep the camera and the cast on the game's full clock.
    float beat = floor(t * 8.) / 8.;
    col = skylight(col, local, plate, d, day, gold, cover);
    if (plate == 1.) {
        if (d == 1. && p.y < 65. && u_time.w > 1.) {
            float shift = floor(sin(p.y * .37 + beat * 4.) * .8 + .5);
            col = readAt((pixel + vec2(shift, 0.) + .5) * px);
        }
        col = wetStreet(col, p, d, u_time.z, day, gold, cover, beat);
        col = streetLight(col, p, d, day, cover, u_time.z, beat);
    } else {
        col = roomLight(col, local, plate, day, gold, cover, beat);
    }
    col = glassShine(col, local, plate, d, beat);
    col = sunshafts(col, local, plate, d, day * (1. - cover), gold, beat);
    gl_FragColor = vec4(col, 1.);
}
