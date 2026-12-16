# Weather on the Tideline

The clock in the upper left shows the current weather. When the snowflake appears, look for drifts on shop eaves, along the curb and around the edges of open terraces. A quieter wind replaces the rain. Underground City, the covered Central Station terrace and both floors of every building stay sheltered. Snow leaves walking speed, train travel and interaction distances unchanged.

The [Rust world clock](../server-rs/src/world.rs) cycles through rain, heavy rain, storm, fog, overcast, drizzle, clear skies, wind and snow. Each state lasts 90 calendar seconds. The final 20 seconds blend into the next state, including the thaw from snow to rain. A new host reaches full snow 12 minutes after startup at the default rate.

## Change the effect

- Edit `WEATHER`, `WEATHER_DURATION_SECONDS` and `WEATHER_BLEND_SECONDS` to change the calendar. Each game snapshot carries the current weather, the next weather and the blend fraction. Joining a running game uses the same clock as everyone else.
- `nh_weather_update` sets snow, rain, cloud, fog and wetness targets for live play and gallery captures. `nh_sky_exposed` decides which surfaces receive precipitation. `nh_snow_banks` uses [frontage measurements](../data/frontages.json) in world pixels so snow stays fixed as the camera moves.
- `nh_snowfall` uses the interpolated server clock. Small flakes fall behind the cast and larger crystals turn in front. The graphics setting changes how many flakes are drawn. It preserves the trajectory of every shared flake.
- The [weather atlas generator](../tools/streetside.mjs) draws the flakes and drifts in zero-based rows 7 and 8. The [interface generator](../tools/interface.mjs) draws the snowflake on the clock. Rerun both generators with Node and use `npm run resources` after editing either one.

## Verify the sequence

Run `npm test` to check the multiplayer transition, shelter rules, camera anchoring and palette. After [building the Mac client](../DEVELOPING.md#build-the-game-on-apple-silicon), run `bash tests/weather.sh` to observe all nine states with the calendar accelerated to 40×. The network and animations continue at their normal rates.

For visual review, run `bash tests/gallery.sh` and open `.build/gallery/index.html`. Compare `snow-deck` with `snow-covered`, check `snow-shop` and `snow-upstairs` for stray flakes, and inspect `snow-close` at 2×. The `snow-thaw` capture mixes equal parts snow and rain. The full gallery covers every district, all three graphics levels and four times of day.
