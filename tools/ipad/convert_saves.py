"""Unpack GTA V Xbox 360 save packages (STFS "CON ") into the recomp's content layout.

Output: OUT/<XUID>/545408A7/00000001/<name>/<file>  plus
        OUT/<XUID>/545408A7/Headers/00000001/<name>.header
Reads the source packages only. Every data block is checked against the package's SHA-1 table.

Usage: convert_saves.py <folder with SGTA5* packages> <output folder>
"""
import glob
import hashlib
import os
import struct
import sys

SRC, OUT = sys.argv[1], sys.argv[2]
XUID = 0xB13EBABEBABEBABE  # the recomp's built-in profile (user_profile.cpp)
TITLE = 0x545408A7
BLOCK, PER_HASH = 0x1000, 0xAA


def extract(path):
    b = open(path, "rb").read()
    assert b[:4] == b"CON " and struct.unpack(">I", b[0x360:0x364])[0] == TITLE, "not a GTA V save"
    base = (struct.unpack(">I", b[0x340:0x344])[0] + 0xFFF) & ~0xFFF
    vd = b[0x379:0x379 + 0x24]
    tables = 1 if vd[2] & 1 else 2
    ft_start = int.from_bytes(vd[5:8], "little")

    def backing(i):
        block, span = i, PER_HASH
        for _ in range(3):
            block += ((i + span) // span) * tables
            if i < span:
                break
            span *= PER_HASH
        return block

    def block(i):
        off = base + backing(i) * BLOCK
        data = b[off:off + BLOCK]
        assert i < PER_HASH, "save larger than one hash group"
        table = backing(0) - tables
        ok = any(
            b[base + (table + t) * BLOCK + i * 0x18:][:20] == hashlib.sha1(data).digest()
            for t in range(tables)
        )
        assert ok, f"hash mismatch in block {i}"
        return data

    files = []
    listing = block(ft_start)
    for at in range(0, BLOCK, 0x40):
        e = listing[at:at + 0x40]
        length = e[0x28] & 0x3F
        if not length:
            break
        assert not e[0x28] & 0x80 and e[0x28] & 0x40, "unexpected folder or fragmented file"
        name = e[:length].decode("ascii")
        assert name == os.path.basename(name) and name not in (".", ".."), "unsafe name"
        count = int.from_bytes(e[0x29:0x2C], "little")
        start = int.from_bytes(e[0x2F:0x32], "little")
        size = struct.unpack(">I", e[0x34:0x38])[0]
        files.append((name, b"".join(block(start + k) for k in range(count))[:size]))
        assert len(files[-1][1]) == size
    title = b[0x411:0x511].decode("utf-16-be").split("\0")[0]
    return title, files


for path in sorted(glob.glob(os.path.join(SRC, "SGTA5*"))):
    package = os.path.basename(path)
    title, files = extract(path)
    root = os.path.join(OUT, f"{XUID:016X}", f"{TITLE:08X}")
    folder = os.path.join(root, "00000001", package)
    os.makedirs(folder, exist_ok=True)
    for name, data in files:
        with open(os.path.join(folder, name), "wb") as f:
            f.write(data)
    # XCONTENT_AGGREGATE_DATA (0x148 bytes, big endian): device (HDD=1), type (saved game=1),
    # display name, file name, xuid at 0x138, title id at 0x140
    header = bytearray(0x148)
    struct.pack_into(">II", header, 0, 1, 1)
    shown = title.encode("utf-16-be")[:254]
    header[8:8 + len(shown)] = shown
    header[0x108:0x108 + len(package)] = package.encode("ascii")
    struct.pack_into(">Q", header, 0x138, XUID)
    struct.pack_into(">I", header, 0x140, TITLE)
    os.makedirs(os.path.join(root, "Headers", "00000001"), exist_ok=True)
    with open(os.path.join(root, "Headers", "00000001", package + ".header"), "wb") as f:
        f.write(header)
    print(package, [(n, len(d)) for n, d in files], "|", title)
