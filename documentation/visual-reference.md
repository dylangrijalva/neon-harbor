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
