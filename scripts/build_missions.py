"""Build the nineteen missions from src/sqf. Needs Python only.

    python -B scripts/build_missions.py                 playable copy in build/
    python -B scripts/build_missions.py --check         compare with release/, write nothing
    python -B scripts/build_missions.py --unpack NAME   mission folder in build/missions/
    python -B scripts/build_missions.py --pack FOLDER   one folder to build/pbo/
    python -B scripts/build_missions.py --release       update release/pbo and its manifest

The scripts come from src/sqf. The map table, dialogs, mission file and pictures
of each mission come from its archive in release/pbo.
"""

import argparse
import json
import re
import shutil
import sys
from hashlib import sha256
from pathlib import Path

sys.dont_write_bytecode = True
import pbo

ROOT = Path(__file__).resolve().parents[1]
RELEASE, BUILD = ROOT / "release", ROOT / "build"
MANIFEST = RELEASE / "MOD_MANIFEST.json"
TABLE = re.compile(r"map0[1-8]\.sqf")
STAMP = re.compile(rb'(?m)^FC_NavHash="[0-9a-f]{64}";\n')
MARK = b"// Load generated theater table here."


def scripts():
    return {p.name: p.read_bytes() for p in sorted((ROOT / "src/sqf").glob("*.sqf"))}


def stamp(files):
    """Write the payload hash into the map table. The game prints it when it starts."""
    (table,) = [name for name in files if TABLE.fullmatch(name)]
    h = sha256()
    for name, data in sorted(files.items()):
        if name == table:
            data = STAMP.sub(b"", data)
        h.update(name.encode() + b"\0" + len(data).to_bytes(8, "little") + data)
    line = f'FC_NavHash="{h.hexdigest()}";\n'.encode()
    files[table], hits = STAMP.subn(line, files[table])
    if hits != 1:
        raise ValueError(f"{table}: expected one FC_NavHash line, found {hits}")
    return files


def assemble(raw, source):
    """One released mission with the scripts replaced by src/sqf."""
    prefix, files = pbo.read(raw)
    frame = {k: v for k, v in files.items() if not k.endswith(".sqf") or TABLE.fullmatch(k)}
    (table,) = [name for name in frame if TABLE.fullmatch(name)]
    if source["init.sqf"].count(MARK) != 1:
        raise ValueError("init.sqf: the line that loads the map table is missing")
    load = f'call compile preprocessFileLineNumbers "{table}";'.encode()
    return prefix, stamp({**frame, **source, "init.sqf": source["init.sqf"].replace(MARK, load)})


def missions():
    """Yield (file name, released bytes, bytes built from src/sqf)."""
    source = scripts()
    for path in sorted((RELEASE / "pbo").glob("*.pbo")):
        raw = path.read_bytes()
        yield path.name, raw, pbo.write(*assemble(raw, source))


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    print("wrote", path.relative_to(ROOT).as_posix())


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--unpack", metavar="NAME")
    mode.add_argument("--pack", metavar="FOLDER", type=Path)
    mode.add_argument("--release", action="store_true")
    options = parser.parse_args()
    if options.check:
        changed = [name for name, old, new in missions() if old != new]
        print("\n".join(f"differs from release: {name}" for name in changed) or "all missions match release/pbo")
        return bool(changed)
    if options.unpack:
        found = [p for p in (RELEASE / "pbo").glob("*.pbo") if options.unpack.lower() in p.name.lower()]
        if len(found) != 1:
            print(f"{len(found)} missions match {options.unpack!r}. Give more of the name.")
            return 1
        prefix, files = assemble(found[0].read_bytes(), scripts())
        for name, data in files.items():
            save(BUILD / "missions" / prefix / name, data)
        return 0
    if options.pack:
        files = stamp({p.name: p.read_bytes() for p in options.pack.iterdir() if p.is_file()})
        name = options.pack.resolve().name
        save(BUILD / "pbo" / f"{name}.pbo", pbo.write(name, files))
        return 0
    built = {name: new for name, _, new in missions()}
    if options.release:
        manifest = json.loads(MANIFEST.read_bytes())
        for name, data in built.items():
            save(RELEASE / "pbo" / name, data)
            manifest["missions"][name] = dict(bytes=len(data), sha256=sha256(data).hexdigest())
        save(MANIFEST, (json.dumps(manifest, indent=2) + "\n").encode())
        return 0
    for name, data in built.items():
        save(BUILD / "pbo" / name, data)
    shutil.copytree(RELEASE / "@IronVector", BUILD / "@IronVector", dirs_exist_ok=True)
    shutil.copyfile(ROOT / "src/launcher/IronVector.cmd", BUILD / "IronVector.cmd")
    print("ready: build/IronVector.cmd")
    return 0


if __name__ == "__main__":
    sys.exit(main())
