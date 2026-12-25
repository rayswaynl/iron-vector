"""Check this repository: release hashes, sources, sounds, pictures, launcher, links, hygiene.

    python -B scripts/verify_release.py

Python 3.11 is enough. With the packages of requirements.txt installed it also
decodes every sound. Exit code 0 means that every check passed.
"""

import json
import re
import struct
import sys
import zlib
from fnmatch import fnmatchcase
from functools import cache
from hashlib import sha256
from pathlib import Path

sys.dont_write_bytecode = True
import build_missions
import pbo

ROOT = Path(__file__).resolve().parents[1]
RELEASE = ROOT / "release"
ADDONS = RELEASE / "@IronVector/addons"
SKIP = {".git", ".venv", "venv", "build", "__pycache__", ".ruff_cache"}
BINARY = {".pbo", ".png", ".ogg"}
CONTENTS = {"maps": {"cpp", "rvmat", "paa", "wrp"}, "audio": {"cpp", "ogg"}, "portraits": {"cpp", "paa"}, "mission": {"sqf", "ext", "sqm", "paa"}}
CUES = {"iv_audio.pbo": 28, "iv_audio_m6.pbo": 5, "iv_audio_m11.pbo": 4, "iv_audio_m13.pbo": 5, "iv_audio_m14.pbo": 3}
LEDGERS = ["audio_m11", "audio_m13", "audio_m14"]
ADDON_COUNT, MISSION_COUNT, TEXTURE_COUNT = 14, 19, 19

# Things that never belong in a public file. Paths in the docs use placeholders.
RULES = {
    "absolute path": r"(?<![A-Za-z])[A-Za-z]:[\\/]{1,2}\w|(?<![\w.])/(?:home|Users)/\w",
    "computer name": r"\b(?:DESKTOP|LAPTOP)-[A-Z0-9]{5,}\b",
    "private key": r"-----BEGIN [A-Z ]*PRIVATE KEY",
    "token": r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b|\bgh[pousr]_\w{20,}|\bgithub_pat_\w{20,}|\bxox[abprs]-[\w-]{10,}|\bAIza[\w-]{30,}|\beyJ[\w-]{8,}\.[\w-]{8,}\.",
    "e-mail address": r"(?<![\w.+-])[\w.+-]{1,64}@[\w-]+\.[A-Za-z]{2,}",
    "IP address": r"(?<![\d.])(?:(?:25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(?:25[0-5]|2[0-4]\d|1?\d?\d)(?![\d.])",
}
RULES = {name: re.compile(rule) for name, rule in RULES.items()}
# Names of other studios, games and their units, as hashes of one to four
# lower-case words. The plain names would trip the check in this very file.
NAMES = set(
    """0c3d12fd939e7a92 1d54321265d382a8 28a8759ab6a913d1 338e355094d26755 3d3c9eef777dd87f 476ecf8bf865a991 47c332703a097192
    579aaa6d60ae31d2 59fcab4e67b50786 696e048322f80480 6a5ebc8254dd22f2 72fa1a15b4f77df2 793da17aec26d53f 8d0eb95e56f6d7c5
    8fc84bd4f04b5ca0 95c741c319d66a08 9b89025ce7a6d932 b9e40e48939d8dca c061075a1ac06ce7 c964d26f405e375d cb990e4b77c03d9c
    cf73704e68b3a67d d6db6776d2c69f78 e0d34519c207dcb2 f38a5076e7938612 f7d7bb24f7725509 fc17bc013d0a7f76""".split()
)


class Problem(Exception):
    pass


def need(ok, message):
    if not ok:
        raise Problem(message)


def rel(path):
    return path.relative_to(ROOT).as_posix()


@cache
def tree():
    return sorted(p for p in ROOT.rglob("*") if p.is_file() and not SKIP & set(p.relative_to(ROOT).parts))


@cache
def archive(path):
    return pbo.read(path.read_bytes())


def digest(raw):
    return sha256(raw).hexdigest()


# --- release ------------------------------------------------------------------
def manifest():
    """release/ holds exactly the files of the manifest, with the same hashes."""
    data = json.loads((RELEASE / "MOD_MANIFEST.json").read_bytes())
    rows = {f"@IronVector/addons/{k}": v for k, v in data["addons"].items()} | {f"pbo/{k}": v for k, v in data["missions"].items()} | data["files"]
    need((len(data["addons"]), len(data["missions"])) == (ADDON_COUNT, MISSION_COUNT), f"the manifest must list {ADDON_COUNT} addons and {MISSION_COUNT} missions")
    found = {p.relative_to(RELEASE).as_posix() for p in RELEASE.rglob("*") if p.is_file()} - {"MOD_MANIFEST.json"}
    need(found == set(rows), f"files and manifest differ: {sorted(found ^ set(rows))}")
    for name, row in rows.items():
        raw = (RELEASE / name).read_bytes()
        need((len(raw), digest(raw)) == (row["bytes"], row["sha256"]), f"hash mismatch: {name}")
    return f"{len(rows)} files, version {data['version']}"


def archives():
    """Every archive is intact and holds only file types this project makes."""
    count, paths = 0, [*ADDONS.glob("*.pbo"), *(RELEASE / "pbo").glob("*.pbo")]
    for path in paths:
        prefix, files = archive(path)
        need(prefix == path.stem, f"{path.name}: prefix is {prefix}")
        kind = "mission" if path.parent.name == "pbo" else path.name.split("_")[1].split(".")[0]
        other = sorted(n for n in files if n.rsplit(".", 1)[-1] not in CONTENTS[kind])
        need(not other, f"{path.name}: unexpected content {other[:3]}")
        worlds = [d for n, d in files.items() if n.endswith(".wrp")]
        need(len(worlds) == (kind == "maps") and all(w[:4] == b"8WVR" for w in worlds), f"{path.name}: terrain")
        count += len(files)
    return f"{len(paths)} archives, {count} files inside, no models or signed game content"


def sources():
    """The shipped missions are built from src/sqf, byte for byte."""
    built = [(name, old == new) for name, old, new in build_missions.missions()]
    changed = [name for name, same in built if not same]
    need(len(built) == MISSION_COUNT, f"{len(built)} missions built")
    need(not changed, f"not built from src/sqf: {', '.join(changed)}. Run scripts/build_missions.py --release")
    return f"{len(build_missions.scripts())} scripts rebuild all {len(built)} missions"


def launcher():
    """The launcher installs the nineteen missions, the sieges for two players too."""
    raw = (RELEASE / "IronVector.cmd").read_bytes()
    need(raw == (ROOT / "src/launcher/IronVector.cmd").read_bytes(), "release and src/launcher differ")
    need(raw.count(b"\n") == raw.count(b"\r\n"), "the launcher needs CRLF line endings")
    text = raw.decode("ascii")
    need(" -noPause " in text and "_IronVector_Backup" in text, "game arguments or backup step missing")
    names, goes = sorted(p.name for p in (RELEASE / "pbo").glob("*.pbo")), {"": [], "MPMissions": []}
    for patterns, folder in re.findall(r'(?m)^for %%f in \((.+)\) do call :install "%%~ff" ?(\w*)\r$', text):
        for pattern in re.findall(r'"%~dp0pbo\\([^"]+\.pbo)"', patterns):
            goes[folder] += [n for n in names if fnmatchcase(n, pattern)]
    need(sorted(goes[""]) == names, "launcher patterns do not match release/pbo")
    need(sorted(goes["MPMissions"]) == [n for n in names if "_Siege." in n], "launcher patterns do not match the sieges")
    return f"{len(names)} missions installed, {len(goes['MPMissions'])} of them for two players too"


# --- sound --------------------------------------------------------------------
def vorbis(raw):
    """(channels, sample rate, frames) of an Ogg Vorbis file."""
    need(raw[:4] == b"OggS" and raw[28:35] == b"\x01vorbis", "not Ogg Vorbis")
    channels, rate = struct.unpack_from("<BI", raw, 39)
    (frames,) = struct.unpack_from("<q", raw, raw.rindex(b"OggS") + 6)
    return channels, rate, frames


def cues():
    return {n: d for addon in CUES for n, d in archive(ADDONS / addon)[1].items() if n.endswith(".ogg")}


def sound():
    """Ledgers, source files and addons agree. All cues are mono Vorbis."""
    listed = 0
    for tag in LEDGERS:
        folder = ROOT / "src" / tag
        ledger = json.loads((folder / "AUDIO_LEDGER.json").read_bytes())
        need(ledger["addon"] == f"iv_{tag}.pbo" and digest((ADDONS / ledger["addon"]).read_bytes()) == ledger["sha256"], f"{tag}: addon hash")
        ours = {p.name: p.read_bytes() for p in folder.iterdir() if p.name != "AUDIO_LEDGER.json"}
        need(archive(ADDONS / ledger["addon"])[1] == ours, f"src/{tag} differs from the addon")
        need({f"{k}.ogg" for k in ledger["cues"]} == {k for k in ours if k.endswith(".ogg")}, f"{tag}: cue list")
        for name, row in ledger["cues"].items():
            raw = ours[f"{name}.ogg"]
            need((digest(raw), len(raw)) == (row["sha256"], row["bytes"]), f"ledger: {name}")
            need(vorbis(raw) == (row["channels"], row["rate"], row["frames"]), f"ledger: format of {name}")
        listed += len(ledger["cues"])
    for addon, count in CUES.items():
        need(sum(n.endswith(".ogg") for n in archive(ADDONS / addon)[1]) == count, f"{addon}: expected {count} cues")
    need(all(vorbis(raw)[0] == 1 for raw in cues().values()), "a cue is not mono")
    return f"{len(cues())} mono cues, {listed} in {len(LEDGERS)} ledgers"


def config():
    """Sound classes point at real files. OA 1.64 drops a sounds[] array."""
    known = set()
    for addon in CUES:
        _, files = archive(ADDONS / addon)
        text = files["config.cpp"].decode("ascii")
        need(not re.search(r"\bsounds\s*\[\s*\]", text), f"{addon}: sounds[] array in CfgSounds")
        rows = re.findall(r'class (iv_\w+) \{name="(iv_\w+)"; sound\[\]=\{"\\(\w+)\\(\w+\.ogg)"', text)
        need(rows and all(a == b and addon == f"{c}.pbo" and d in files for a, b, c, d in rows), f"{addon}: bad sound class")
        need(len(rows) == CUES[addon], f"{addon}: a cue has no class")
        known |= {row[0] for row in rows}
    used = {x for t in build_missions.scripts().values() for x in re.findall(r'"(iv_[a-z0-9_]+)"', t.decode()) if not x.startswith("iv_audio")}
    need(used <= known, f"scripts play unknown sounds: {sorted(used - known)}")
    return f"{len(known)} sound classes"


# --- pictures in the game -----------------------------------------------------
def textures():
    """The picture addon, its ledger and the scripts agree."""
    folder, name = ROOT / "src/portraits", "iv_portraits.pbo"
    ledger = json.loads((folder / "PICTURE_LEDGER.json").read_bytes())
    raw, (_, files) = (ADDONS / name).read_bytes(), archive(ADDONS / name)
    need((ledger["addon"], ledger["bytes"], ledger["sha256"]) == (name, len(raw), digest(raw)), "addon hash")
    need(files["config.cpp"] == (folder / "config.cpp").read_bytes(), "src/portraits/config.cpp differs from the addon")
    need(set(files) - {"config.cpp"} == set(ledger["textures"]) and len(ledger["textures"]) == TEXTURE_COUNT, "texture list")
    for key, row in ledger["textures"].items():
        data = files[key]
        need((digest(data), len(data)) == (row["sha256"], row["bytes"]), f"ledger: {key}")
        # A texture starts with its type. The first picture follows an empty palette.
        need(struct.unpack_from("<H", data)[0] == {"DXT1": 0xFF01, "DXT5": 0xFF05}[row["format"]], f"ledger: format of {key}")
        need(row["origin"], f"ledger: origin of {key}")
    return f"{len(ledger['textures'])} textures, {sum('AI' in row['origin'] for row in ledger['textures'].values())} of them AI-generated portraits"


# --- documents and hygiene ----------------------------------------------------
def anchors(text):
    """The heading anchors a Git host makes."""
    out = set()
    for title in re.findall(r"(?m)^#{1,6}\s+(.+?)\s*$", re.sub(r"(?ms)^```.*?^```", "", text)):
        slug = re.sub(r"[^\w\- ]", "", title.lower()).replace(" ", "-")
        n = 0
        while (name := f"{slug}-{n}" if n else slug) in out:
            n += 1
        out.add(name)
    return out


def links():
    """Every local link and picture in the documents exists."""
    count = 0
    for page in (p for p in tree() if p.suffix == ".md"):
        text = page.read_text(encoding="utf-8")
        for target in re.findall(r"\]\(([^)\s]+)\)", text) + re.findall(r'(?:src|href)="([^"]+)"', text):
            if re.match(r"[a-z]+:", target):
                continue
            path, _, anchor = target.partition("#")
            goal = (page.parent / path).resolve() if path else page
            need(goal.is_relative_to(ROOT) and goal.exists(), f"{rel(page)}: broken link {target}")
            need(not anchor or anchor in anchors(goal.read_text(encoding="utf-8")), f"{rel(page)}: no heading for {target}")
            count += 1
    need(count, "no local links found")
    return f"{count} local links"


def pictures():
    """PNG files unpack completely and carry no text, camera or time data."""
    count = 0
    for path in (p for p in tree() if p.suffix == ".png"):
        raw, pos, name, chunks = path.read_bytes(), 8, rel(path), []
        need(raw[:8] == b"\x89PNG\r\n\x1a\n", f"{name}: not a PNG file")
        while pos < len(raw):
            size, tag = struct.unpack_from(">I4s", raw, pos)
            body = raw[pos + 8 : pos + 8 + size]
            need(struct.unpack_from(">I", raw, pos + 8 + size)[0] == zlib.crc32(tag + body), f"{name}: damaged")
            need(tag not in (b"tEXt", b"zTXt", b"iTXt", b"eXIf", b"tIME"), f"{name}: {tag.decode()} metadata")
            chunks.append((tag, body))
            pos += size + 12
        need(chunks[0][0] == b"IHDR" and chunks[-1][0] == b"IEND", f"{name}: incomplete")
        width, height, *kind = struct.unpack(">IIBBBBB", chunks[0][1])
        need(kind == [8, 2, 0, 0, 0], f"{name}: use 8-bit RGB without interlacing")
        rows, line = zlib.decompress(b"".join(body for tag, body in chunks if tag == b"IDAT")), 1 + 3 * width
        need(len(rows) == height * line and max(rows[::line]) <= 4, f"{name}: picture data")
        count += 1
    return f"{count} pictures"


def named(text):
    """Words of the hashed list, with their position."""
    words = list(re.finditer(r"[a-z][a-z0-9]*", text.lower()))
    for i, first in enumerate(words):
        for size in range(1, 5):
            group = words[i : i + size]
            if len(group) == size and lookup(" ".join(w.group() for w in group)):
                yield first.start(), " ".join(w.group() for w in group)


@cache
def lookup(words):
    return sha256(words.encode()).hexdigest()[:16] in NAMES


def hygiene():
    """No private data and no foreign names, in the files and inside the archives."""
    texts, bad = {}, []
    for path in tree():
        if path.suffix not in BINARY:
            texts[rel(path)] = path.read_bytes().decode("utf-8")
        elif path.suffix == ".pbo":
            for name, raw in archive(path)[1].items():
                # The same script is in every mission. Read each text once.
                if name.rsplit(".", 1)[-1] in ("sqf", "cpp", "ext", "sqm", "rvmat"):
                    texts.setdefault(digest(raw), (f"{path.name}/{name}", raw.decode("ascii")))
    for key, value in texts.items():
        name, text = value if isinstance(value, tuple) else (key, value)
        found = [(m.start(), rule) for rule, rx in RULES.items() for m in rx.finditer(text)]
        found += [(at, f"third-party name '{word}'") for at, word in named(text)]
        bad += [f"{name}:{text.count(chr(10), 0, at) + 1}: {what}" for at, what in found]
    need(not bad, "; ".join(bad[:8]))
    return f"{len(texts)} texts"


def decoded():
    """Optional: decode all sounds. None when a package is missing."""
    try:
        import io

        import numpy as np
        import soundfile as sf
    except ImportError:
        return None
    for name, raw in cues().items():
        data, rate = sf.read(io.BytesIO(raw))
        peak = 20 * np.log10(np.abs(data).max())
        need((data.ndim, rate, len(data)) == vorbis(raw), f"{name}: decoded {len(data)} frames at {rate} Hz")
        need(abs(peak + 3) <= 0.1, f"{name}: peak {peak:.2f} dBFS")
    return f"{len(cues())} sounds at -3 dBFS"


CHECKS = [manifest, archives, sources, launcher, sound, config, textures, links, pictures, hygiene, decoded]


def main():
    failed = 0
    for check in CHECKS:
        try:
            result = check()
            state = "PASS" if result else "SKIP"
            result = result or "install requirements.txt to decode the sounds"
        except (Problem, ValueError, KeyError, OSError, struct.error, zlib.error) as reason:
            state, result, failed = "FAIL", reason, failed + 1
        print(f"{state}  {check.__name__:<10} {result}")
    print("RESULT:", f"FAIL ({failed} of {len(CHECKS)} checks)" if failed else "PASS")
    return bool(failed)


if __name__ == "__main__":
    sys.exit(main())
