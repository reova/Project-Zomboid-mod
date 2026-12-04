#!/usr/bin/env python3
"""Relocate ByteBuddy's embedded ASM (net/bytebuddy/jar/asm) to zbcn/asm.

Extracts the ASM classes bundled inside the original ZombieBuddy.jar (MIT,
(c) Zed) and rewrites their constant pools so the resulting classes live
under the private namespace zbcn/asm. This gives our transformer its own
isolated copy of ASM without downloading anything and without touching the
original JAR.

Implementation: a constant-pool rebuild. Only CONSTANT_Utf8 entries are
rewritten; every other entry is copied byte-for-byte, so all constant-pool
indices stay valid and the class-file remainder is untouched.
"""

from __future__ import annotations

import struct
import sys
import zipfile
from pathlib import Path

SRC_PREFIX = "net/bytebuddy/jar/asm"
DST_PREFIX = "zbcn/asm"


def _rewrite_utf8(data: bytes) -> bytes:
    data = data.replace(SRC_PREFIX.encode(), DST_PREFIX.encode())
    data = data.replace(SRC_PREFIX.replace("/", ".").encode(), DST_PREFIX.replace("/", ".").encode())
    return data


def relocate_class(orig: bytes) -> bytes:
    if len(orig) < 10 or orig[0:4] != b"\xca\xfe\xba\xbe":
        raise ValueError("not a class file")
    (_, minor, major, count) = struct.unpack(">IHHH", orig[0:10])
    if count < 1:
        raise ValueError("empty constant pool")
    pos = 10
    entries = []
    slots = 0
    while slots < count - 1:
        tag = orig[pos]
        pos += 1
        if tag == 1:  # Utf8
            (ulen,) = struct.unpack(">H", orig[pos : pos + 2])
            pos += 2
            raw = orig[pos : pos + ulen]
            pos += ulen
            entries.append((tag, _rewrite_utf8(raw)))
            slots += 1
        elif tag in (3, 4):  # Integer, Float
            entries.append((tag, orig[pos : pos + 4]))
            pos += 4
            slots += 1
        elif tag in (5, 6):  # Long, Double (two slots)
            entries.append((tag, orig[pos : pos + 8]))
            pos += 8
            slots += 2
        elif tag in (7, 8, 16, 19, 20):  # Class, String, MethodType, Module, Package
            entries.append((tag, orig[pos : pos + 2]))
            pos += 2
            slots += 1
        elif tag in (15,):  # MethodHandle
            entries.append((tag, orig[pos : pos + 3]))
            pos += 3
            slots += 1
        elif tag in (9, 10, 11, 12, 17, 18):  # refs, NameAndType, Dynamic, InvokeDynamic
            entries.append((tag, orig[pos : pos + 4]))
            pos += 4
            slots += 1
        else:
            raise ValueError("unknown constant pool tag %d at %d" % (tag, pos - 1))
    rest = orig[pos:]
    out = bytearray()
    out += b"\xca\xfe\xba\xbe"
    out += struct.pack(">HHH", minor, major, count)
    for tag, payload in entries:
        out.append(tag)
        if tag == 1:
            out += struct.pack(">H", len(payload))
            out += payload
        else:
            out += payload
    out += rest
    return bytes(out)


def main(zombie_buddy_jar: str, out_dir: str) -> None:
    src = Path(zombie_buddy_jar)
    dst = Path(out_dir) / DST_PREFIX
    if not src.is_file():
        raise SystemExit("ZombieBuddy.jar not found: %s" % src)
    count = 0
    with zipfile.ZipFile(src) as zf:
        for name in zf.namelist():
            if not name.startswith(SRC_PREFIX + "/") or not name.endswith(".class"):
                continue
            new_name = DST_PREFIX + name[len(SRC_PREFIX) :]
            target = Path(out_dir) / new_name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(relocate_class(zf.read(name)))
            count += 1
    if count == 0:
        raise SystemExit("no ASM classes found under %s in %s" % (SRC_PREFIX, src))
    print("relocated %d ASM classes -> %s" % (count, dst))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
