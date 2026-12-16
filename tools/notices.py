"""Collect package metadata and the license texts shipped with the Rust dependencies."""

from pathlib import Path
import json
import subprocess
from collections import defaultdict

meta = json.loads(
    subprocess.check_output(
        [
            "cargo",
            "metadata",
            "--format-version",
            "1",
            "--locked",
            "--filter-platform",
            "aarch64-apple-darwin",
            "--manifest-path",
            "server-rs/Cargo.toml",
        ]
    )
)
notice = ["Neon Harbor | macOS server dependencies", ""]
texts = defaultdict(list)
for package in sorted(meta["packages"], key=lambda p: p["name"]):
    if not package["source"]:
        continue
    root = Path(package["manifest_path"]).parent
    name = package["name"] + " " + package["version"]
    license = package.get("license") or package.get("license_file", "")
    notice.append(
        name
        + "   "
        + str(license)
        + "   "
        + str(
            package.get("repository") or "https://crates.io/crates/" + package["name"]
        )
    )
    files = []
    for base in (root, root / "licenses"):
        if base.is_dir():
            for p in sorted(base.iterdir()):
                if p.is_file() and p.name.lower().startswith(
                    ("license", "licence", "notice", "copying", "copyright")
                ):
                    files.append(p)
    if package.get("license_file"):
        files.append(root / package["license_file"])
    if not files:
        print("No separate license file:", name)
    for path in set(files):
        text = path.read_text(errors="replace").strip()
        if name not in texts[text]:
            texts[text].append(name)
for body, crates in sorted(texts.items(), key=lambda pair: (pair[1], pair[0])):
    notice += ["", "-" * 60, ", ".join(crates), "", body]
Path("documentation/THIRD-PARTY.txt").write_text("\n".join(notice) + "\n")
print(
    len(meta["packages"]) - 1,
    "dependencies,",
    len(texts),
    "distinct license and notice files",
)
