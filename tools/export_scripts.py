"""Writes every script inside farm to survive.rbxl to src/ as .luau files, so changes are readable in git.

Usage: python tools/export_scripts.py      (Windows 11, no extra packages needed)
"""
import ctypes, re, struct
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
lib = ctypes.WinDLL("archiveint.dll")  # the libarchive that ships with Windows
lib.archive_read_new.restype = ctypes.c_void_p
lib.archive_read_data.restype = ctypes.c_ssize_t


def zstd(data, size):
    a = ctypes.c_void_p(lib.archive_read_new())
    lib.archive_read_support_filter_zstd(a)
    lib.archive_read_support_format_raw(a)
    entry, out, got = ctypes.c_void_p(), ctypes.create_string_buffer(size), 0
    if lib.archive_read_open_memory(a, data, ctypes.c_size_t(len(data))) or lib.archive_read_next_header(a, ctypes.byref(entry)):
        raise RuntimeError("could not unpack a chunk")
    while got < size:
        n = lib.archive_read_data(a, ctypes.byref(out, got), ctypes.c_size_t(size - got))
        if n <= 0:
            raise RuntimeError("chunk ended early")
        got += n
    lib.archive_read_free(a)
    return out.raw


def lz4(src, size):
    out, i = bytearray(), 0
    while i < len(src):
        token = src[i]; i += 1
        n = token >> 4
        if n == 15:
            while True:
                b = src[i]; i += 1; n += b
                if b != 255: break
        out += src[i:i + n]; i += n
        if i >= len(src): break
        back = src[i] | src[i + 1] << 8; i += 2
        n = token & 15
        if n == 15:
            while True:
                b = src[i]; i += 1; n += b
                if b != 255: break
        for _ in range(n + 4): out.append(out[-back])
    return bytes(out)


def ids(d, at, n):
    """Ids are stored byte-interleaved, zigzagged, as running differences."""
    out, last = [], 0
    for i in range(n):
        v = d[at + i] << 24 | d[at + n + i] << 16 | d[at + 2 * n + i] << 8 | d[at + 3 * n + i]
        last += (v >> 1) ^ -(v & 1)
        out.append(last)
    return out


def u32(d, at): return struct.unpack_from("<I", d, at)[0]


buf = (ROOT / "farm to survive.rbxl").read_bytes()
classes, kind, parent, text = {}, {}, {}, {"Name": {}, "Source": {}}
at = 32
while at < len(buf):
    tag, packed, size = buf[at:at + 4].rstrip(b"\0"), u32(buf, at + 4), u32(buf, at + 8)
    at += 16
    body = buf[at:at + (packed or size)]
    at += packed or size
    if tag == b"END": break
    if tag not in (b"INST", b"PROP", b"PRNT"): continue
    d = body if not packed else zstd(body, size) if body[:4] == b"\x28\xb5\x2f\xfd" else lz4(body, size)
    if tag == b"PRNT":
        n = u32(d, 1)
        parent.update(zip(ids(d, 5, n), ids(d, 5 + 4 * n, n)))
        continue
    cls, n = u32(d, 0), u32(d, 4)
    name, p = d[8:8 + n].decode(), 8 + n
    if tag == b"INST":
        classes[cls] = ids(d, p + 5, u32(d, p + 1))
        for i in classes[cls]: kind[i] = name
    elif name in text and d[p] == 1:
        p += 1
        for i in classes[cls]:
            n = u32(d, p)
            text[name][i] = d[p + 4:p + 4 + n].decode("utf-8", "replace")
            p += 4 + n

EXT = {"Script": ".server.luau", "LocalScript": ".client.luau", "ModuleScript": ".luau"}
src, count = ROOT / "src", 0
for old in src.rglob("*.luau"): old.unlink()  # keep the folders: Windows locks one that a terminal is open in
for i, source in text["Source"].items():
    if kind[i] not in EXT: continue
    parts, up = [], i
    while up in kind:
        parts.insert(0, re.sub(r"[^\w.-]", "_", text["Name"][up]))
        up = parent.get(up, -1)
    file = src.joinpath(*parts[:-1], parts[-1] + EXT[kind[i]])
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(source, encoding="utf-8", newline="\n")
    count += 1
print(len(kind), "objects read,", count, "scripts written to src/")
