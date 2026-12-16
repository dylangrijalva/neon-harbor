"""Neon Harbor • original score, acoustic beds and Foley.

Run with Python 3, numpy and soundfile. Each Ogg is one integral number
of bars. We fold synth releases and room reflections around the loop so
even the first downbeat has a natural tail from the previous measure.
"""

from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path
from math import pi, sin, sqrt
import numpy as np
import soundfile as sf

OUT = Path(__file__).resolve().parents[1] / "audio"
RATE = 44100
TAU = 2 * pi
RNG = np.random.default_rng(805)
uniform = RNG.uniform


@dataclass(frozen=True)
class Tune:
    name: str
    key: int
    bpm: int
    swing: float
    voice: str
    beat: int
    changes: str
    melody: str


# Scale degrees are relative to the tonic. Melody slots are eighths, + a
# sixteenth pickup, - holds, . rests, a..g the upper octave. Changes span
# eight measures. On the second pass the reply shifts to another register.
TUNES = {
    "market": Tune(
        "Candied Plum",
        62,
        104,
        0.18,
        "reed",
        1,
        "41563425",
        "a-bc-e.d ca-..56- 7-a..b-d c-..6-5. .567a-b. a-5.3-5. 42-..345 .2-5..7+",
    ),
    "rust": Tune(
        "Shift Change",
        58,
        96,
        0.03,
        "wire",
        2,
        "66436523",
        "6-.3.56. a-6..35. .4.5a-.5 37-.3-5. 6-3.6-a. 7.5-..32 4-..62-4 3--..57+",
    ),
    "heights": Tune(
        "Midnight Lift",
        61,
        114,
        0.06,
        "pulse",
        3,
        "42653465",
        ".c-e..ca .6a-b-6. e-.ca.6- d-b.5-7. .b-ce-7. c-a..c65 .6-ae-.d b-7..b-d",
    ),
    "port": Tune(
        "Paper Tides",
        60,
        78,
        0.15,
        "reed",
        4,
        "15412541",
        "3--.5-6. 7-5..2-. 4-6-a--5 3---..5. 4-.2.46- 5-.2..3. 6-5.4-2. 1---..12",
    ),
    "underground": Tune(
        "Beneath the Fans",
        57,
        72,
        0,
        "glass",
        5,
        "62643625",
        "a---..76 4-..2--- .3..6-a. .6-5.4-. 3--.7--- 6---..35 4-..a-6. 5---..7.",
    ),
    "green": Tune(
        "Pressed Ferns",
        64,
        87,
        0.09,
        "felt",
        4,
        "14362511",
        ".35-a-b. c---.a6- 5-3.57-b a--.6--- 4-2..46. .5-7d-b. a-..3-2. 1---..23",
    ),
    "station": Tune(
        "The 8:05",
        60,
        92,
        0.16,
        "keys",
        1,
        "14362511",
        "5-3..23- 6--.5-a. 7-5..37. a-6.3-5. .42.4-6- 5-7.d-b. a--5.23. 1---..3+",
    ),
    "sky": Tune(
        "Signal Kites",
        63,
        101,
        0.03,
        "glass",
        3,
        "15643451",
        "ce-.5-a. b---.75. a-.ce-.c a-6-.4-5 7-3..5b- c-6.a--. db-..75. a---..bc",
    ),
    "title": Tune(
        "Copper Constellation",
        60,
        83,
        0.11,
        "felt",
        0,
        "14653421",
        "3-5-a--- .6-.4-5. 3-.6c--a b---.75. .3-.57-b c-..a-6. 4-.2.4-3 1---..12",
    ),
    "creation": Tune(
        "Ticket Photo",
        65,
        106,
        0.21,
        "pulse",
        1,
        "25163425",
        "4-62.46. 5-2..7d- c..a.53- 6--3.5-6 7-5..37. a-..6-5. 4-6-a-6. 7--.5-3.",
    ),
    "inside": Tune(
        "A Kettle Boils",
        62,
        76,
        0.22,
        "keys",
        4,
        "42513625",
        ".65.4-6. a-.64-2. 5-..27-. 3---.1-. .35.7-b. a-6...3. .4-.2-6. 5---..35",
    ),
    "night": Tune(
        "Low Lanterns",
        60,
        76,
        0.09,
        "glass",
        5,
        "63415326",
        "3---.6-a 7---..35 6-a.4--- 3-..5--- 2--.5-7. 3---..57 6-4.2--- 6---..3.",
    ),
    "rain": Tune(
        "Rain Glass",
        60,
        80,
        0.15,
        "felt",
        4,
        "64253645",
        "c-a.6--- .a6.5-4. 6--.4-2. .5..7-b. 7-5..37. 6--.a-3. 4---.65. 2---..57",
    ),
    "festival": Tune(
        "Sunwheel Parade",
        62,
        120,
        0.1,
        "reed",
        3,
        "14516125",
        "5.a3.5a- c.a6.4a- b.7d.5b- c-.a.53. 6.3a.6c- e.c5.3a- 4.6a.c6- b-75.2-5",
    ),
    "social": Tune(
        "Two Straws",
        61,
        112,
        0.17,
        "pulse",
        1,
        "25164125",
        ".4a.6-42 .57.d-b7 .3a.5-a. c-6..53. .46.c-a6 .35.a-c5 6-4.2-6. 7-.d.75+",
    ),
}

# Kick, rim, hat in sixteenths.
BEATS = [
    ["x.......x.......", "............x...", "......x.......x."],
    ["x......x..x.....", "....x.......x...", "..x...x...x...x."],
    ["x..x....x..x..x.", "....x..x....x...", "x.x.xx..x.x.xx.."],
    ["x...x...x...x...", "....x.......x..x", "..x...x...x..xx."],
    ["x........x......", "....x.......x...", "x..x..x...x..x.."],
    ["x.........x.....", "......x.........", "....x.......x.x."],
]


def timeline(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def frequency(key, degree):
    octave, step = divmod(degree - 1, 7)
    return 440 * 2 ** ((key + [0, 2, 4, 5, 7, 9, 11][step] - 69) / 12 + octave)


def env(t, attack, decay, release=0.02):
    return (
        np.minimum(1, t / attack)
        * np.exp(-t / decay)
        * np.minimum(1, (t[-1] - t) / release)
    )


def noise(t, hz, width):
    # Circular, band-limited noise. The final sample flows into sample zero.
    freqs = np.fft.rfftfreq(len(t), 1 / RATE)
    spectrum = np.exp(-0.5 * ((freqs - hz) / width) ** 2)
    spectrum[freqs < 32] = 0
    data = np.fft.irfft(
        spectrum * np.exp(1j * uniform(-pi, pi, len(spectrum))), n=len(t)
    )
    return data / data.std()


def hit(length, hz, width, attack=0.002, decay=None, release=0.01):
    t = timeline(length)
    return noise(t, hz, width) * env(t, attack, decay or length * 0.27, release)


def glide(length, start, end, attack=0.003, decay=None, release=0.02, bend=0):
    t = timeline(length)
    phase = t * start + t**2 * (end - start) / (2 * length)
    phase += bend * t * (length - t) / length
    return np.sin(TAU * phase) * env(t, attack, decay or length * 0.36, release)


@lru_cache(maxsize=256)
def synth(voice, hz, gate):
    # Attack and release belong to the instrument, independent of articulation.
    attack, release, decay = {
        "felt": (0.006, 0.37, 0.48),
        "keys": (0.005, 0.29, 0.46),
        "pulse": (0.011, 0.1, 0.44),
        "reed": (0.045, 0.11, 1.2),
        "wire": (0.004, 0.21, 0.22),
        "glass": (0.003, 0.75, 0.39),
        "pad": (0.23, 0.52, 3.2),
        "bass": (0.012, 0.12, 0.78),
    }[voice]
    t = timeline(gate + release)
    phase = TAU * hz * t
    if voice == "bass":
        phase += 0.3 * (1 - np.exp(-t * 90))
        y = np.sin(phase) + 0.54 * np.sin(2 * phase) + 0.18 * np.sin(3 * phase)
    elif voice == "pad":
        phase += 0.12 * np.sin(TAU * 0.38 * t)
        y = np.sin(phase * 0.996) * 0.54 + np.sin(phase * 1.004) * 0.5
        y += 0.31 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase)
    elif voice == "keys":
        y = np.sin(phase + 0.83 * np.sin(phase * 2.003) * np.exp(-9 * t))
        y += 0.26 * np.sin(2.002 * phase) + 0.08 * np.sin(4.004 * phase)
    elif voice == "felt":
        y = 0.61 * np.sin(phase) + 0.39 * np.sin(phase * 1.0018)
        for partial, level in [(2, 0.42), (3, 0.26), (4, 0.19), (5, 0.04), (7, 0.05)]:
            y += (
                level
                * np.sin(partial * (1 + partial**2 * 0.0001) * phase)
                * np.exp(-partial * t)
            )
        y += 0.044 * np.exp(-80 * t) * RNG.standard_normal(len(t))
    elif voice == "glass":
        y = np.sin(phase) + 0.21 * np.sin(phase * 2.76) * np.exp(-5 * t)
        y += 0.095 * np.sin(phase * 5.407) * np.exp(-14 * t)
    elif voice == "wire":
        y = np.sin(phase + 1.72 * np.sin(phase * 3.011) * np.exp(-16 * t))
        y += 0.4 * np.sin(phase * 1.99) * np.exp(-4 * t)
    elif voice == "reed":
        phase += 0.04 * np.sin(TAU * 5 * t) * np.minimum(1, t * 4) + 0.49 * np.exp(
            -48 * t
        )
        y = np.sin(phase) + 0.31 * np.sin(3 * phase) + 0.12 * np.sin(5 * phase)
        y += 0.095 * np.sin(phase * 0.997)
    else:
        # Bandlimited pulse softened by a short, plucky filter envelope.
        y = np.sin(phase)
        for n in range(2, 10):
            y += sin(n * pi / 3) * np.sin(n * phase) / n * np.exp(-n * t)
    curve = env(t, attack, decay, release)
    return (y * curve).astype(np.float32)


def track(seconds):
    return np.zeros((round(RATE * seconds), 2), dtype=np.float32)


def play(mix, start, samples, gain=1, pan=0):
    # Fold release tails across the loop boundary. Equal-power stereo panning.
    first = round(start * RATE) % len(mix)
    split = min(len(mix) - first, len(samples))
    for channel, scale in enumerate([sqrt(0.5 - pan / 2), sqrt(0.5 + pan / 2)]):
        strength = scale * gain
        mix[first : first + split, channel] += strength * samples[:split]
        if split < len(samples):
            mix[: len(samples) - split, channel] += strength * samples[split:]


def encode(name, mix, rms=0.116):
    mix -= mix.mean(axis=0)
    value = rms / np.sqrt(np.mean(mix**2))
    samples = 0.92 * np.tanh(mix * value / 0.92)
    sf.write(
        OUT / (name + ".ogg"), samples, RATE, subtype="VORBIS", compression_level=0.55
    )


def score(name, song):
    beat = 60 / song.bpm
    mix = track(64 * beat)
    melody = np.zeros_like(mix)
    kit = np.zeros_like(mix)
    t = timeline(0.265)
    kick = env(t, 0.003, 0.066) * np.sin(TAU * (48 * t + 1.59 * (1 - np.exp(-t * 58))))
    kick += hit(0.265, 1420, 670, 0.0006, 0.005) * 0.12
    snare = hit(0.168, 2080, 1550, 0.002, 0.035) * 0.62 + glide(
        0.168, 229, 155, 0.002, 0.031
    )
    hat = hit(0.131, 8250, 1780, 0.001, 0.013)
    brush = hit(0.204, 5650, 2400, 0.014, 0.053)
    rhythm = [0.5, 0.91, 1.03, 1, 0.64, 0.71][song.beat]

    def note(dest, sec, voice, degree, length, gain, pan):
        clip = synth(voice, frequency(song.key, degree), round(length * beat, 4))
        play(dest, sec, clip, gain, pan)

    for bar in range(16):
        idx = bar % 8
        line = song.melody.split()[idx]
        chord = int(song.changes[idx])
        start = bar * 4 * beat
        # Extended chords with a ninth in place of a doubled root.
        voicing = [chord + (8 if idx in (1, 4) else 0), chord + 2, chord + 4, chord + 6]
        for i, degree in enumerate(voicing):
            n = (degree - 1) % 7 + 1
            pan = (-0.49, 0.22, -0.24, 0.57)[i]
            note(mix, start + 0.012 * i, "pad", n - 7, 3.74, 0.181, pan)
            if song.beat in (1, 3):
                note(
                    mix,
                    start + beat * (2.5 + song.swing / 2) + 0.01 * i,
                    "keys",
                    n,
                    0.32,
                    0.146,
                    pan,
                )
            if (bar >= 8 or song.beat == 0) and idx != 7:
                arp = [0, 2, 3, 1][i]
                note(melody, start + beat * (arp + 0.5), "felt", n, 0.54, 0.125, -0.44)

        bass = chord - (21 if chord > 4 else 14)
        note(mix, start, "bass", bass, 1.74, 0.6, 0)
        note(mix, start + 2 * beat, "bass", bass + (4 if idx % 2 else 7), 1.2, 0.39, 0)
        if song.beat != 5:
            next_root = int(song.changes[(idx + 1) % 8])
            note(
                mix,
                start + beat * (3.5 + song.swing / 2),
                "bass",
                next_root - 15,
                0.33,
                0.28,
                0,
            )

        # The answer trades over to an electric piano, with a high celesta doubling
        # selected attacks. The last cadence goes back to the original voice.
        for step in range(16):
            sec = start + (step / 4 + (song.swing / 2 if step % 4 >= 2 else 0)) * beat
            if step % 4:
                sec += uniform(-0.009, 0.008)
            for j, drum in enumerate((kick, snare, hat)):
                if BEATS[song.beat][j][step] == "x":
                    play(
                        kit,
                        sec,
                        drum,
                        (0.86, 0.31, 0.119)[j] * rhythm * uniform(0.93, 1.03),
                        (0, -0.14, 0.36)[j],
                    )
            if step == 14 and idx in (3, 7):
                play(kit, sec, brush, 0.123, -0.41)
            if step % 2:
                continue
            pos = step // 2
            symbol = line[pos]
            if symbol in ".-":
                continue
            degree = "1234567abcdefg".index(symbol) + 1 if symbol != "+" else 5
            sec += 0.205 * beat if symbol == "+" else 0
            held = 1
            while pos + held < len(line) and line[pos + held] == "-":
                held += 1
            voice = (
                song.voice
                if bar < 8 or idx == 7
                else ("keys" if song.voice != "keys" else "felt")
            )
            length = held * 0.5 - (0.27 if symbol == "+" else 0.087)
            note(
                melody,
                sec,
                voice,
                degree,
                length,
                (0.47 if pos % 2 else 0.57) * uniform(0.94, 1.05),
                0.04,
            )
            if bar >= 8 and (held > 1 or pos == 0):
                note(melody, sec + 0.028, "glass", degree + 7, 0.5, 0.151, 0.41)

    # Ping-pong echoes and a diffuse, short room. Rolling preserves the seam.
    mix += melody
    for n, amount in enumerate((0.216, 0.108, 0.062), 1):
        mix += (
            np.roll(
                melody[:, ::-1] if n % 2 else melody,
                round(n * beat * 0.75 * RATE),
                axis=0,
            )
            * amount
        )
    mix += kit
    diffuse = mix.copy()
    for seconds, amount in (
        (0.037, 0.098),
        (0.071, 0.077),
        (0.091, 0.06),
        (0.137, 0.05),
        (0.181, 0.041),
        (0.251, 0.023),
    ):
        mix += np.roll(diffuse[:, ::-1], round(seconds * RATE), axis=0) * amount
    encode("mu_" + name, mix)
    print("Score", song.name, flush=True)


def foley():
    sounds = {}

    def cue(name, *parts, level=0.42):
        length = max(round(start * RATE) + len(wave) for start, wave, gain in parts)
        mix = np.zeros(length)
        for start, wave, gain in parts:
            i = round(start * RATE)
            mix[i : i + len(wave)] += gain * wave
        mix *= level / abs(mix).max()
        sounds[name] = mix
        sf.write(OUT / ("fx_" + name + ".wav"), mix, RATE, subtype="PCM_16")

    def plink(name, hz, level=0.29, gap=0.068, length=0.23):
        cue(
            name,
            *((i * gap, synth("glass", h, length), 0.88**i) for i, h in enumerate(hz)),
            level=level
        )

    # Heel and toe are independent. The two transients stay distinct at sprint speed.
    floors = {
        "street": [
            (0, hit(0.09, 650, 370), 0.39),
            (0.054, hit(0.134, 2800, 1730), 0.13),
        ],
        "wood": [
            (0, glide(0.131, 191, 171), 0.61),
            (0.013, glide(0.104, 353, 339), 0.27),
        ],
        "metal": [
            (0, hit(0.047, 2800, 1900), 0.21),
            (0.016, glide(0.255, 681, 667), 0.31),
            (0.017, glide(0.17, 892, 884), 0.21),
        ],
        "wet": [
            (0, hit(0.118, 1850, 1070, 0.011), 0.28),
            (0.036, hit(0.18, 4360, 2230), 0.21),
        ]
        + [
            (uniform(0.071, 0.124), glide(0.039, uniform(610, 870), 1830), 0.12)
            for i in range(8)
        ],
        "tile": [
            (0, hit(0.052, 1400, 880), 0.44),
            (0.043, hit(0.097, 2500, 710), 0.19),
            (0.044, glide(0.087, 409, 368), 0.19),
        ],
    }
    for name, texture in floors.items():
        cue(
            "step_" + name,
            (0, hit(0.105, 152, 63), 0.58),
            (0.041, hit(0.09, 276, 97), 0.27),
            *texture,
            level=0.36
        )
    cue(
        "run",
        (0, hit(0.117, 121, 48), 0.72),
        (0.032, hit(0.158, 1290, 850), 0.16),
        level=0.31,
    )
    cue(
        "door",
        (0, hit(0.094, 701, 230), 0.71),
        (0.053, glide(0.21, 611, 368), 0.14),
        (0.078, glide(0.25, 317, 175), 0.15),
        (0.28, hit(0.17, 141, 78), 0.77),
        (0.31, hit(0.104, 1350, 642), 0.18),
    )
    cue(
        "lift",
        (0, glide(0.83, 71, 148, 0.093, 0.79, 0.27), 0.28),
        (0.017, hit(0.9, 256, 121, 0.071, 0.43), 0.22),
        (0.63, synth("glass", 831, 0.36), 0.52),
        (0.711, synth("glass", 622, 0.34), 0.46),
    )
    cue(
        "vend",
        (0, synth("pulse", 988, 0.056), 0.36),
        (0.12, hit(0.27, 611, 380), 0.29),
        (0.34, hit(0.162, 231, 97), 0.49),
        (0.36, glide(0.19, 731, 713), 0.32),
        (0.436, hit(0.067, 461, 99), 0.41),
    )
    cue(
        "train",
        (0, hit(3.1, 152, 89, 0.56, 1.48, 0.52), 0.72),
        (0.12, hit(2.9, 1381, 442, 0.63, 1.51, 0.72), 0.12),
        (0.35, glide(1.3, 312, 295, 0.17, 1, 0.45), 0.32),
        (0.35, glide(1.3, 416, 391, 0.12, 0.99, 0.44), 0.19),
        (1.13, glide(1.76, 2480, 2221, 0.62, 1.21, 0.58), 0.046),
        *(
            (i * 0.36 + offset, hit(0.142, 610, 374), 0.073 + 0.21 * sin(i * pi / 8))
            for i in range(8)
            for offset in (0.022, 0.127)
        ),
        level=0.59
    )
    cue(
        "car",
        (0, hit(2.25, 302, 163, 0.84, 2.02, 1.03), 0.34),
        (0.08, hit(2, 1290, 758, 0.71, 1.9, 0.88), 0.16),
        (0, glide(2.2, 162, 99, 0.76, 2, 0.97), 0.42),
        (0, glide(2.2, 324, 198, 0.81, 2, 0.95), 0.14),
    )
    crowd = []
    for i in range(27):
        at, pitch = uniform(0, 1.75), uniform(113, 275)
        for syllable in range(int(RNG.integers(2, 6))):
            start = at + syllable * 0.125
            vel = uniform(0.3, 1) * min(1, start * 3, 2.7 - start)
            f = pitch * uniform(0.92, 1.09)
            for partial, weight in (
                (1, 0.83),
                (2, 1),
                (3, 0.41),
                (5, 0.23),
                (7, 0.069),
            ):
                crowd.append(
                    (
                        start,
                        glide(
                            0.196, f * partial, f * partial * 0.91, 0.052, 0.16, 0.087
                        ),
                        weight * vel,
                    )
                )
    cue("crowd", *crowd, level=0.36)
    cue(
        "buzz",
        (0, glide(1.7, 120, 120, 0.07, 2.23, 0.2), 0.4),
        (0, glide(1.7, 240, 240, 0.07, 2.61, 0.2), 0.29),
        (0, hit(1.7, 4300, 68, 0.07, 1.65, 0.19), 0.11),
        *((uniform(0.1, 1.42), hit(0.081, 3210, 1090), 0.08) for _ in range(9)),
        level=0.19
    )
    cue(
        "thunder",
        (0, hit(0.45, 384, 296, 0.004), 0.47),
        (0.043, hit(1.2, 196, 116, 0.044, 0.48), 0.65),
        (0.072, hit(3.35, 73, 46, 0.138, 1.17, 0.46), 1),
        *(
            (uniform(0.44, 2.18), hit(0.97, uniform(63, 121), 38, 0.11, 0.37), 0.42)
            for _ in range(12)
        ),
        level=0.74
    )
    cue(
        "water",
        (0, hit(1.44, 640, 428, 0.072, 0.87, 0.37), 0.19),
        *(
            (
                uniform(0.01, 1.28),
                glide(0.059, uniform(207, 614), uniform(927, 1800)),
                uniform(0.09, 0.45),
            )
            for _ in range(76)
        )
    )
    cue(
        "cook",
        (0, hit(1.67, 5330, 2270, 0.06, 1.07, 0.21), 0.196),
        *(
            (
                uniform(0.025, 1.37),
                hit(0.037, uniform(1260, 4400), 730),
                uniform(0.13, 0.43),
            )
            for _ in range(90)
        )
    )
    cue(
        "machine",
        (0, hit(1.7, 121, 75, 0.14, 1.63, 0.45), 0.35),
        (0, glide(1.6, 258, 261, 0.15, 1.29, 0.26), 0.24),
        *((0.216 * i, hit(0.155, 390, 170), 0.36) for i in range(7)),
        *((0.216 * i + 0.027, glide(0.194, 645, 631), 0.19) for i in range(7))
    )
    cue(
        "bird",
        (0, glide(0.114, 2100, 3050, 0.021, 0.095), 0.61),
        (0.121, glide(0.079, 3200, 2570), 0.69),
        (0.301, glide(0.123, 2380, 3040, 0.013, 0.095), 0.49),
        (0.434, glide(0.09, 3300, 2260), 0.52),
        level=0.24,
    )
    t = timeline(0.63)
    cat = (
        TAU
        * np.cumsum(
            np.interp(
                t, [0, 0.073, 0.153, 0.28, 0.41, 0.63], [354, 626, 714, 664, 483, 302]
            )
        )
        / RATE
    )
    cue(
        "cat",
        (
            0,
            (
                np.sin(cat)
                + 0.72 * np.sin(2 * cat)
                + 0.36 * np.sin(3 * cat)
                + 0.12 * np.sin(4 * cat)
            )
            * env(t, 0.083, 0.52, 0.16),
            1,
        ),
        level=0.29,
    )
    cue(
        "talk",
        (0, synth("reed", 297, 0.048), 1),
        (0.098, synth("reed", 378, 0.058), 0.89),
        (0.197, synth("reed", 333, 0.063), 0.87),
        level=0.216,
    )
    cue(
        "eat",
        *((i * 0.137, hit(0.113, 1340, 1100, 0.005, 0.037), 0.71**i) for i in range(3)),
        level=0.33
    )
    cue(
        "drink",
        *((i * 0.145, glide(0.113, 239, 564, 0.014, 0.071), 0.73**i) for i in range(3)),
        (0, hit(0.426, 1814, 1230, 0.053), 0.18),
        level=0.32
    )
    plink("ui", [784, 1046.5], 0.158, 0.021, 0.036)
    plink("chat", [740, 622], 0.25, 0.087, 0.096)
    plink("join", [392, 493.88, 659.26], 0.27)
    plink("emote", [440, 554.37, 830.61, 1108.73], 0.265)
    plink("coin", [1234.71, 1648.14], 0.24, 0.065, 0.13)
    return sounds


def ambience(sounds):
    # The timbre, periodic swells and spatial motifs are distinct in each area.
    # Independent loops for weather let the native mixer blend storms and wind.
    plans = {
        "market": (
            (335, 201),
            (1930, 1120),
            ["crowd", "cook", "crowd", "vend", "water", "crowd", "cat"],
        ),
        "rust": (
            (87, 39),
            (498, 259),
            ["machine", "buzz", "machine", "machine", "car", "lift", "machine"],
        ),
        "heights": (
            (144, 112),
            (2160, 1710),
            ["car", "buzz", "crowd", "car", "vend", "car"],
        ),
        "port": (
            (241, 147),
            (1180, 669),
            ["water", "water", "bird", "machine", "water", "water", "bird"],
        ),
        "underground": (
            (75, 43),
            (368, 31),
            ["buzz", "water", "train", "buzz", "water", "machine"],
        ),
        "green": (
            (371, 272),
            (2700, 1860),
            ["bird", "water", "bird", "bird", "water", "cat"],
        ),
        "station": (
            (148, 105),
            (781, 597),
            ["crowd", "crowd", "train", "crowd", "buzz", "car", "crowd"],
        ),
        "sky": ((189, 132), (1087, 182), ["bird", "machine", "bird", "buzz"]),
        "inside": ((127, 81), (803, 431), ["buzz", "door", "water"]),
        "rain": ((725, 408), (4610, 2980), []),
        "wind": ((130, 73), (549, 47), []),
        "fog": ((106, 48), (275, 122), []),
    }
    for name, (low, high, spots) in plans.items():
        duration = 17 if spots else 11
        t = timeline(duration)
        mix = track(duration)
        for c in range(2):
            phase = TAU * t / duration + c * 0.37
            swell = 0.65 + 0.17 * np.sin(phase * 3) + 0.14 * np.sin(phase * 7.0)
            weight = 0.56 if name == "rain" else 0.29
            mix[:, c] = (noise(t, *low) + noise(t, *high) * weight) * swell
            if name == "fog":
                mix[:, c] += 0.61 * np.sin(TAU * 88 * t) * np.sin(phase) ** 12
        for i, kind in enumerate(spots):
            play(
                mix,
                i * duration / len(spots) + uniform(0.1, 0.63),
                sounds[kind],
                uniform(6, 10),
                uniform(-0.85, 0.85),
            )
        if name == "rain":
            for _ in range(310):
                play(
                    mix,
                    uniform(0, duration),
                    hit(0.067, uniform(1900, 7400), 600),
                    uniform(0.18, 0.88),
                    uniform(-1, 1),
                )
        encode("am_" + name, mix, 0.071)


def citrus_shuffle():
    """Two bars in A major. Each sixteenth matches one pixel dance pose."""
    mix = np.zeros(4 * RATE)
    rng = np.random.default_rng(1802)

    def add(step, source, gain):
        start = round(step * RATE / 8)
        count = min(len(source), len(mix) - start)
        mix[start : start + count] += gain * source[:count]

    def tone(step, midi, hold, voice, gain):
        clip = synth(voice, 440 * 2 ** ((midi - 69) / 12), hold / 8)
        add(step, clip, gain)
        if voice == "pulse":
            add(step + 1.5, clip, gain * 0.18)

    # Call and answer over a skipping octave bass, ending on a short A6 stab.
    for step, midi, hold in [
        (0, 76, 1.4),
        (2, 73, 0.65),
        (3, 76, 0.65),
        (4, 81, 1.1),
        (7, 78, 0.6),
        (8, 76, 1.3),
        (10, 71, 0.7),
        (12, 73, 1.5),
        (15, 69, 0.5),
        (16, 74, 1.3),
        (18, 78, 0.7),
        (19, 81, 0.6),
        (20, 83, 1.2),
        (22, 80, 0.65),
        (24, 76, 0.8),
        (25, 73, 0.65),
        (26, 71, 0.6),
        (28, 81, 2.5),
    ]:
        tone(step, midi, hold, "pulse", 0.68)
    for step, midi, length in [
        (0, 45, 2),
        (3, 57, 0.65),
        (6, 52, 1.3),
        (8, 42, 2),
        (11, 54, 0.65),
        (14, 47, 1),
        (16, 38, 2),
        (19, 50, 0.65),
        (20, 40, 2),
        (23, 52, 0.7),
        (26, 40, 1),
        (28, 45, 2.6),
    ]:
        tone(step, midi, length, "bass", 0.92)
    for step, chord in [
        (4, (64, 73)),
        (12, (66, 69)),
        (20, (68, 74)),
        (28, (66, 73, 76)),
    ]:
        for midi in chord:
            tone(step, midi, 1.4, "keys", 0.34)

    t = timeline(0.25)
    kick = env(t, 0.001, 0.071) * np.sin(TAU * (53 * t + 2.1 * (1 - np.exp(-57 * t))))
    for step in [0, 3, 8, 10, 16, 19, 24, 26, 28]:
        add(step, kick, 1.2 if step % 4 == 0 else 0.82)
    for step in [4, 12, 20, 28]:
        add(step, glide(0.13, 240, 132), 0.61)
        for offset in (0, 0.09, 0.22):
            t = timeline(0.12)
            add(step + offset, rng.normal(size=len(t)) * env(t, 0.001, 0.02), 0.26)
    for step in [2, 6, 7, 10, 14, 15, 18, 22, 23, 25, 27, 28]:
        t = timeline(0.093)
        hat = np.diff(rng.normal(size=len(t) + 1))
        add(step, hat * env(t, 0.001, 0.017), 0.085 if step % 2 == 0 else 0.051)
    mix *= 0.135 / np.sqrt(np.mean(mix**2))
    mix[-2048:] *= np.linspace(1, 0, 2048)
    sf.write(OUT / "fx_shuffle.wav", 0.90 * np.tanh(mix / 0.90), RATE, subtype="PCM_16")


def textures():
    # Unmetered parts. The native player transposes these to the active key.
    # Incommensurate lengths keep the replies from repeating on the same bar.
    for name, voice, length, degrees in [
        ("signals", "glass", 13, (12, 15, 16, 19, 16, 15, 12, 13, 15, 19)),
        ("windows", "pad", 19, (1, 5, 9, 5, 3, 8, 5, 6, 9, 5)),
    ]:
        mix = track(length)
        for i, degree in enumerate(degrees):
            at = i * length / len(degrees) + uniform(-0.36, 0.36)
            chime = synth(
                voice, frequency(60, degree), 0.38 if voice == "glass" else 3.9
            )
            play(mix, at, chime, uniform(0.6, 1), uniform(-0.69, 0.69))
            play(mix, at + 0.67, chime, 0.24, uniform(-0.83, 0.83))
        encode("mu_" + name, mix, 0.042)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    citrus_shuffle()
    textures()
    ambience(foley())
    for label, tune in TUNES.items():
        score(label, tune)
