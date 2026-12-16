"""Decode original audio assets and check native-mixer references and loop seams."""

import hashlib
import json
from pathlib import Path
import re
import sys

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from tools.music import TUNES, RATE


def verify():
    audio = ROOT / "audio"
    script = (ROOT / "scripts/scr_audio_mixer/scr_audio_mixer.gml").read_text()
    names = json.loads((ROOT / "data/resource-names.json").read_text())["sounds"]
    assert set(re.findall(r"\bsnd_\w+\b", script)) == set(names.values())
    expected = set(names)
    files = {
        path.stem: path for path in audio.iterdir() if path.suffix in {".ogg", ".wav"}
    }
    assert set(files) == expected, set(files) ^ expected
    hashes = set()
    frames = 0
    for name, path in files.items():
        signal, rate = sf.read(path, dtype="float32", always_2d=True)
        assert rate == RATE, name
        assert 0.022 < np.sqrt(np.mean(signal**2)) < 0.16, name
        assert np.abs(signal).max() < 0.97, name
        fingerprint = hashlib.sha256(signal).digest()
        assert fingerprint not in hashes, name
        hashes.add(fingerprint)
        if name.startswith("fx_"):
            assert path.suffix == ".wav" and signal.shape[1] == 1, name
            assert np.abs(signal[[0, -1]]).max() < 0.001, name
            if name == "fx_shuffle":
                # Two four-beat bars at 120 BPM, with a distinct final hit.
                assert len(signal) == 4 * RATE
                beats = signal.reshape(8, -1)
                assert np.all(np.sqrt(np.mean(beats**2, axis=1)) > 0.055)
        else:
            assert path.suffix == ".ogg" and signal.shape[1] == 2, name
            # The jump after wraparound must stay within the loop's ordinary
            # sample-to-sample variation on both channels.
            seam = np.abs(signal[0] - signal[-1])
            threshold = np.quantile(np.abs(np.diff(signal, axis=0)), 0.999, axis=0)
            assert np.all(seam <= threshold), (name, seam, threshold)
            if name.startswith("mu_") and name[3:] in TUNES:
                expected_frames = round(RATE * (64 * (60 / TUNES[name[3:]].bpm)))
                assert len(signal) == expected_frames, (
                    name,
                    expected_frames,
                    len(signal),
                )
                frames += len(signal)
    assert len(TUNES) == 15
    assert all("mu_" + k in files for k in TUNES)
    print(
        f"{len(files)} distinct cues, {len(TUNES)} scores, {frames / RATE:.2f}s of music"
    )
    print("Mixer references, channels, levels, durations and loop boundaries passed.")


if __name__ == "__main__":
    verify()
