#!/bin/bash
# Encode the two native clients captured by tests/shuffle.sh. Preserve the
# 480x270 pixel grid in the GIF and use a 2x integer scale for H.264.
set -euo pipefail
cd "$(dirname "$0")/.."
frames="${NH_SHUFFLE_FRAMES:-.build/check/shuffle}"
video=documentation/shuffle.mp4
gif=documentation/shuffle.gif
tmp=$(mktemp -d "${TMPDIR:-/tmp}/neon-shuffle.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
encode=(ffmpeg -nostdin -v error -y)
source=(-framerate 16 -start_number 0 -i "$frames/frame-%02d.png")
for ((i=0; i<64; i++)); do
    frame=$(printf '%s/frame-%02d.png' "$frames" "$i")
    if [[ ! -s "$frame" ]]; then
        if [[ ! -s "$video" ]]; then
            echo "No complete capture or $video. Run bash tests/shuffle.sh first." >&2
            exit 1
        fi
        echo "Reusing $video for the GIF because the PNG capture is incomplete."
        source=(-i "$video")
        break
    fi
done
if [[ ${source[0]} == -framerate ]]; then
    "${encode[@]}" "${source[@]}" -i audio/fx_shuffle.wav -t 4 \
        -vf 'scale=960:540:flags=neighbor:out_color_matrix=bt709,format=yuv420p,setsar=1' \
        -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
        -c:v libx264 -crf 14 -preset slow -tune animation -g 64 -c:a aac -b:a 144k \
        -metadata title='Neon Harbor | Citrus Shuffle' -movflags +faststart "$tmp/shuffle.mp4"
fi
"${encode[@]}" "${source[@]}" -filter_complex \
    '[0:v]trim=end_frame=64,scale=480:270:flags=neighbor,split[clip][palette];[palette]palettegen=stats_mode=full[p];[clip][p]paletteuse=dither=none:diff_mode=rectangle' \
    -an -loop 0 -final_delay 6 "$tmp/shuffle.gif"
if [[ -f "$tmp/shuffle.mp4" ]]; then mv "$tmp/shuffle.mp4" "$video"; fi
mv "$tmp/shuffle.gif" "$gif"
printf 'Wrote %s and %s\n' "$gif" "$video"
