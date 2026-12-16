# Neon Harbor visual reference

## What to measure

Use the twelve numbered `eastward-features-N.jpg` stills in the base game section of the [official Eastward gallery](https://eastwardgame.com/media/). The numbers below follow the filenames. The source frames are 1920 × 1080 except [frame 5](https://eastwardgame.com/wp-content/uploads/2023/10/eastward-features-5.jpg), which is 1280 × 720. Measurements use a **480 × 270** comparison grid, with the origin at the upper left. This grid describes apparent size on screen. It makes no assumption about the reference engine's internal resolution.

The [master palette](../art/palette.hex) has 256 distinct RGB triples. I checked each triple against every fifth decoded RGB pixel in each source image, starting at the upper left and continuing in row order. All 256 occurred in the combined samples. The palette is a selection from published JPEGs, which include lighting and compression. It describes the visible finish. The reference images remain outside the project assets.

## Projection and scale

The [lower plaza in frame 1](https://eastwardgame.com/wp-content/uploads/2023/10/eastward-features-1.jpg) has an axis-aligned checker pattern. In the source crop starting at (860, 830), 312 × 108 pixels, the average horizontal and vertical edge profiles repeat at **51 × 36** pixels. To reproduce the estimate, take the absolute adjacent luma differences along each axis, average across the perpendicular axis and find the strongest correlation at offsets of 30–76 pixels. That gives a practical **13 × 9** pixel paving unit. If the depicted paving is square, the vertical compression of 0.71 corresponds to roughly **45°** elevation. This is a drawing guide, since the tile's physical dimensions are unknown.

Keep the horizon outside ordinary street views. Draw vertical walls upright and keep the spacing between parallel edges constant. In the [platform view in frame 8](https://eastwardgame.com/wp-content/uploads/2023/10/eastward-features-8.jpg), the roof reaches the top edge, the front eave crosses rows 59–69, and the wall meets the platform around row 111. The platform ends near row 172. Tracks, fence and trees occupy much of the remaining foreground. In frame 5, the trailer on the right shows about 28 pixels of rooftop and 37 pixels of wall above its wheels. A strip of roof helps sell the elevated angle even on small structures.

| Reference | Taller figure height | Shorter figure height | Taller figure's feet |
| --- | ---: | ---: | ---: |
| 1 · stairs | 36 | 27 | (241, 154) |
| [4 · market](https://eastwardgame.com/wp-content/uploads/2023/10/eastward-features-4.jpg) | 39 | 27 | (250, 144) |
| 5 · trailers | 38 | 26 | (246, 133) |
| 8 · platform | 40 | 26 | (247, 142) |
| [10 · courtyard](https://eastwardgame.com/wp-content/uploads/2023/10/eastward-features-10.jpg) | 46 | 35 | (234, 200) |

These are visual estimates within about two pixels, measured from hair to soles, excluding the ground shadow. Use the first four views to judge normal street scale. Frame 10 has a closer composition. Frames 7 and 11 are wide reveals. Frames 3, 4 and 7 include cinematic bars. For a traversal comparison, check framing during movement and near boundaries separately. Stills cannot establish camera acceleration or timing.

At street scale, allow roughly one pixel of dark contour on the lit side of a face or coat. Merge that contour with larger shadow clusters on the unlit side. In frame 8 the taller figure's contact shadow spans about 14 × 9 pixels. Keep paving cracks and distant roof tiles closer in value to their surroundings than directly adjacent clothing and skin.

## Light and surface detail

For a repeatable comparison, area-average RGB into the comparison grid and use the central crop **x = 16–463, y = 36–233** inclusive. This excludes most of the permanent HUD and the cinematic bars. The crop still includes some text, actors and effects. Report luma as `0.299R + 0.587G + 0.114B` on 8-bit encoded values. Spread is the median of each pixel's largest channel minus its smallest channel. The final column counts the fraction of all horizontal and vertical neighboring pairs with an absolute luma change above 24. This measures local contrast, including signage and figures.

| Frame | Luma 10th / 50th / 90th percentiles | Spread | Strong edges |
| --- | ---: | ---: | ---: |
| 1 · plaza | 73 / 114 / 162 | 30 | 11.8% |
| 2 · forest | 81 / 121 / 152 | 31 | 7.6% |
| 3 · stage | 26 / 58 / 120 | 45 | 7.1% |
| 4 · market | 97 / 149 / 185 | 43 | 12.1% |
| 5 · trailers | 34 / 81 / 160 | 38 | 5.5% |
| 6 · dungeon | 20 / 53 / 110 | 35 | 9.1% |
| 7 · rail outpost | 86 / 120 / 173 | 40 | 11.1% |
| 8 · platform | 71 / 120 / 184 | 33 | 11.1% |
| 9 · dark corridor | 50 / 67 / 97 | 42 | 3.1% |
| 10 · courtyard | 43 / 85 / 124 | 131 | 8.0% |
| 11 · island | 81 / 146 / 162 | 211 | 9.7% |
| 12 · facade | 42 / 82 / 166 | 89 | 7.1% |

In frame 5 the darkest tenth averages RGB (26, 23, 60) and the lightest tenth averages (229, 175, 98). Nearby palette choices are `#1a113e` and `#e0b566`. In frame 8 those means are (60, 56, 76) and (206, 206, 140), close to `#3f2f53` and `#c8c38b`. Use the brighter shadows in open daylight. Reserve the palest cream for lamp cores, glints and legible type. The orange cast of frame 10 and expanses of blue sky in frame 11 explain their high spread. Compare streets with streets under similar lighting.

## Earlier Neon Harbor captures

These measurements predate the palette pass. The SHA-256 prefixes identify the original PNGs if the native tests overwrite their filenames.

| Capture | SHA-256 prefix | Luma 10 / 50 / 90 | Spread | Strong edges |
| --- | --- | ---: | ---: | ---: |
| nh-Skywatch-clear2 | `1878bf01ac82` | 53 / 94 / 169 | 54 | 32.2% |
| nh-Iris-street | `55982363030a` | 28 / 63 / 196 | 47 | 30.5% |
| nh-Iris-port | `1df6802c0e98` | 24 / 55 / 143 | 52 | 24.2% |
| nh-Juniper-market | `832c7630489d` | 24 / 56 / 169 | 48 | 25.9% |
| nh-Doors-station | `b351726702e2` | 34 / 80 / 212 | 36 | 30.3% |

The earlier street captures place the local player's soles around row 193, with a silhouette roughly 32 pixels tall. Reflections and brickwork compete with faces. In a revised view, check that people read clearly at normal speed, the floor retains large quiet patches, and the brightest pools correspond to visible lamps or windows. The gallery measurements guide comparison. They cannot prove that a scene has the right perspective, lighting or animation.

## Native comparison after the redraw

[Inventory and capture hashes](visual-inventory.md) · [Station interior](visual/d6-door2.png) · [Conservatory](visual/d5-upper0.png) · [Relay deck](visual/d5-terrace1.png) · [Route map](visual/ui-map.png) · [Harbor Chat](visual/ui-phone-thread.png)

| Central Station at noon | Central Station at 23:00 |
| --- | --- |
| ![The station clock and shopfronts in daylight](visual/light-d6-v1-clear-noon-q2.png) | ![Light from doorways falling across the station pavement](visual/light-d6-v1-clear-night-q2.png) |
| **Old Harbor at noon** | **Old Harbor at 23:00** |
| ![Fishing boats across the harbor](visual/light-d3-v3-clear-noon-q2.png) | ![Ropes, stair lights and the moon over the pier](visual/light-d3-v3-clear-night-q2.png) |

The street drawings use a 13 × 9 paving unit, parallel edges, upright walls and a foreshortened floor. The eight continuous panoramas are 1,440 × 320 pixels. Door sills sit at y = 174. The nearest walking row is y = 176, or screen row 146 at rest. At the starting position the soles land near row 173. The camera stops independently on each axis at the world boundary. On arrival the view rises above the normal street framing to show the clock and roof machinery.

Compare the [entrance at 1×](visual/d7-canopy-1.png) with the [same shot at 2×](visual/d7-canopy-2.png). The second view crops the scene at integer coordinates. Nameplates stay at reading size. Existing profiles with fractional zoom move to 2×. The 480 × 270 rooms remain framed as a whole. The camera follows a moving character with a small directional lead and a shorter vertical range.

In the [crowd view](visual/crowd-1.png) and [close view](visual/crowd-2.png), 16 players share the platform. A name and its bubble move as one unit. Idle labels yield to the local player and speakers. At 2× they also yield to nearby players’ faces and upper bodies. The close view keeps both speech bubbles and the local name readable while the world remains sorted by foot position.

The same crop and calculations as the reference table give these values on High graphics. The street medians include the 21 street blocks open to daylight. Underground City has its own artificial lighting.

| Capture | Luma 10 / 50 / 90 | Spread | Strong edges |
| --- | ---: | ---: | ---: |
| Clear streets at noon, median | 50 / 114 / 152 | 36 | 21.1% |
| Clear streets at night, median | 37 / 78 / 127 | 41 | 17.6% |
| [Central Station at noon](visual/light-d6-v1-clear-noon-q2.png) | 43 / 114 / 152 | 36 | 21.1% |
| [Lantern Market at noon](visual/light-d0-v1-clear-noon-q2.png) | 47 / 129 / 169 | 36 | 22.1% |
| [Sky District terrace at noon](visual/light-d7-v3-clear-noon-q2.png) | 50 / 103 / 186 | 45 | 22.7% |
| [Sky District terrace at night](visual/light-d7-v3-clear-night-q2.png) | 37 / 45 / 114 | 54 | 13.1% |
| [Foundry Nine at noon](visual/d1-door0.png) | 16 / 65 / 138 | 47 | 19.2% |
| [Foundry Nine at night](visual/floor-d1-r0-night-q2.png) | 16 / 43 / 115 | 45 | 17.3% |

The station median is six luma units below the reference platform at 120. Lantern Market measures 129 against 149 in the reference market. Strong edges account for 21.1% of the typical street at noon, up from 16.3% before the latest lighting pass. The platform reference measures 11.1%. The darker contours help the shopfronts and paving read at the same scale as the characters. The original and reference captures have different compositions and source resolutions.

The new scenery groups neighboring pixels into patches of light and shadow. Across the eight ground-floor sheets, the average share of pixels with no matching neighbor above, below or on either side fell from 9.31% to 1.46%. In the [lighting preview](lighting-in-motion.png), look for the short reflections below the lamps and the changing glints on the pier. The shader keeps the ink around the characters intact as the light changes. The gallery test checks exact 2× pixel blocks in 24 close-ups, excluding the nameplates and interface drawn at 1×.

## Repeat the review

From the project root, build the VM, run the full native gallery, then check the captures.

```sh
npm run build
bash tests/gallery.sh --full --output .build/visual-redraw
node tools/review.mjs .build/visual-redraw
.venv/bin/python tests/lighting.py .build/visual-redraw
open .build/visual-redraw/review.html
```

To repeat the original color sampling and enable side-by-side reference presets, pass `--references .build/palette` to the last Python command. That local directory holds the twelve gallery JPEGs named `1.jpg` through `12.jpg`. The tool reads them locally. They are excluded from the game and source kit.

The gallery checks 5,250 native captures, including all 96 floors at four times and three graphics settings, 3,456 exterior combinations, 384 pose frames, 52 UI states and both zoom levels at entrances and courtyards. The comparison script checks RGB hashes, 756 exterior and 288 interior noon/night pairs, and gate visibility at all three quality levels. The [inventory](visual-inventory.md) gives each location and interface state a capture identifier. The fixed scenes do not exhaust network timing, player outfits or crowd arrangements.

Open `dist/NeonHarbor-Visual-Review.html` for an offline tour of 394 captures. Choose Bellwake Bay to meet all 17 challengers and check the sparring cues. Choose a district and location to compare day and night, compare snowfall and storms on the street, or choose Interface to see the menus, chat and multiplayer examples. Use the arrow keys to change scenes. The file embeds only the game’s native captures.
