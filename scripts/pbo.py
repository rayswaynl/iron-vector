"""Read and write the plain, uncompressed PBO archives of Iron Vector."""

import struct
from hashlib import sha1

ENTRY = struct.Struct("<5I")
VERSION = 0x56657273


def read(raw):
    """Return (prefix, {name: bytes}). Raises ValueError on a damaged archive."""
    if raw[-21:] != b"\0" + sha1(raw[:-21]).digest():
        raise ValueError("SHA-1 trailer does not match")
    if raw[:21] != b"\0" + ENTRY.pack(VERSION, 0, 0, 0, 0):
        raise ValueError("no version header")
    pos = 21

    def text():
        nonlocal pos
        end = raw.index(b"\0", pos)
        value, pos = raw[pos:end].decode("ascii"), end + 1
        return value

    if text() != "prefix":
        raise ValueError("no prefix")
    prefix, rows = text(), []
    if text():
        raise ValueError("unexpected property")
    while name := text():
        method, *_, size = ENTRY.unpack_from(raw, pos)
        pos += ENTRY.size
        if method:
            raise ValueError(f"{name} is compressed")
        rows.append((name, size))
    pos += ENTRY.size
    files = {}
    for name, size in rows:
        files[name] = raw[pos : pos + size]
        pos += size
    if pos != len(raw) - 21 or len(files) != len(rows):
        raise ValueError("entry table does not match the contents")
    return prefix, files


def write(prefix, files):
    """Pack files. The same input always gives the same bytes."""
    head = b"\0" + ENTRY.pack(VERSION, 0, 0, 0, 0) + b"prefix\0" + prefix.encode("ascii") + b"\0\0"
    names = sorted(files, key=str.lower)
    for name in names:
        head += name.encode("ascii") + b"\0" + ENTRY.pack(0, 0, 0, 0, len(files[name]))
    body = head + b"\0" + bytes(ENTRY.size) + b"".join(files[name] for name in names)
    return body + b"\0" + sha1(body).digest()
