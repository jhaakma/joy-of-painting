"""Native-image integration checks in a disposable install; no game required."""
import argparse
import base64
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tempfile
import zlib


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def png(width, height, pixel):
    raw = b"".join(b"\0" + b"".join(pixel(x, y) for x in range(width)) for y in range(height))
    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


def decode(data):
    pos, packed, dimensions = 8, b"", None
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    while pos < len(data):
        size = struct.unpack_from(">I", data, pos)[0]
        kind, body = data[pos + 4:pos + 8], data[pos + 8:pos + 8 + size]
        assert zlib.crc32(kind + body) == struct.unpack_from(">I", data, pos + 8 + size)[0]
        if kind == b"IHDR":
            dimensions = struct.unpack(">IIBBBBB", body)
        if kind == b"IDAT":
            packed += body
        pos += size + 12
    width, height, depth, colour, *_ = dimensions
    assert depth == 8 and colour in (2, 6)
    channels = 4 if colour == 6 else 3
    stride, raw = width * channels, zlib.decompress(packed)
    rows, previous = [], bytes(stride)
    for y in range(height):
        filter_type = raw[y * (stride + 1)]
        row = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for x in range(stride):
            a = row[x - channels] if x >= channels else 0
            b, c = previous[x], previous[x - channels] if x >= channels else 0
            if filter_type == 0:
                value = 0
            elif filter_type == 1:
                value = a
            elif filter_type == 2:
                value = b
            elif filter_type == 3:
                value = (a + b) // 2
            else:
                assert filter_type == 4
                predicted = a + b - c
                pa, pb, pc = abs(predicted - a), abs(predicted - b), abs(predicted - c)
                value = a if pa <= pb and pa <= pc else b if pb <= pc else c
            row[x] = (row[x] + value) % 256
        previous = bytes(row)
        rows.append(previous)
    pixels = b"".join(rows)
    if channels == 3:
        pixels = b"".join(pixels[i:i + 3] + b"\xff" for i in range(0, len(pixels), 3))
    return (width, height), pixels


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lua", default=shutil.which("luajit.exe")
                        or r"C:\Development\MWSE\MWSE\autocomplete\lua\lua.exe")
    args = parser.parse_args()
    dev = Path(__file__).resolve().parent
    data_files = dev.parents[4]
    with tempfile.TemporaryDirectory(prefix="jop-high-res-tests-") as temp:
        root = Path(temp)
        textures = root / "Data Files/Textures/jop"
        (textures / "p").mkdir(parents=True)
        (textures / "saved").mkdir()
        (root / "exports").mkdir()
        master = png(80, 100, lambda x, y: bytes([20, 80, 220, 255]))
        (root / "master.png").write_bytes(master)
        (root / "capture.png").write_bytes(png(100, 100, lambda x, y:
            bytes(4) if x in (0, 99) or y in (0, 99) else bytes([20, 80, 220, 255])))
        mask = lambda x, y: bytes([255, 255, 255, 0 if x < 2 else 255])
        (textures / "mask.png").write_bytes(png(4, 4, mask))
        # Uncompressed DDS mask exercises the native decoder bridge as well.
        header = [0] * 31
        header[0], header[1], header[2], header[3] = 124, 0x1007, 4, 4
        header[18], header[19], header[21] = 32, 0x41, 32
        header[22:26] = [0xff0000, 0xff00, 0xff, 0xff000000]
        header[26] = 0x1000
        (textures / "mask_rgb.dds").write_bytes(
            b"DDS " + struct.pack("<31I", *header)
            + b"".join(bytes([255, 255, 255, 0 if x < 2 else 255]) for y in range(4) for x in range(4)))
        standard = png(20, 20, lambda x, y: bytes([220, 40, 30, 128]))
        for name in ("small", "corrupt"):
            # Signature-based input handling: PNG data under a DDS filename.
            (textures / "p" / (name + ".dds")).write_bytes(standard)
        result = subprocess.run(
            [args.lua, str(dev / "test_high_res_cache.lua"), str(data_files), str(root)],
            capture_output=True, text=True, timeout=60, cwd=root)
        print(result.stdout, end="")
        if result.returncode:
            raise RuntimeError(result.stderr)
        outputs = list((root / "Data Files/MWSE/exports/Joy_of_Painting").glob("*.png"))
        assert len(outputs) == 4
        for output in outputs:
            size, pixels = decode(output.read_bytes())
            if output.name.startswith("Sketch_001"):
                assert size == (80, 100)
                # Resampling creates intermediate alpha at the mask boundary.
                assert pixels[3] < pixels[(79 * 4) + 3]
                assert min(pixels[3::4]) == 0 and max(pixels[3::4]) == 255
                assert pixels[79 * 4:79 * 4 + 3] == bytes([20, 80, 220])
            elif output.name.startswith("Sketch_004"):
                assert size == (80, 100)
                assert pixels[79 * 4 + 3] < pixels[(99 * 80) * 4 + 3]
                assert min(pixels[3::4]) == 0 and max(pixels[3::4]) == 255
            else:
                assert size == (16, 20)
                assert pixels == bytes([220, 40, 30, 128]) * (16 * 20)
        html = next((root / "exports").rglob("Sketchbook.html")).read_text(encoding="cp1252")
        images = re.findall(r'<img[^>]+src="data:image/png;base64,([^"]+)"', html)
        assert [decode(base64.b64decode(image))[0] for image in images] == [(80, 100), (16, 20), (16, 20)]
        assert (root / "master.png").read_bytes() == master
        assert not list(root.rglob("*.tmp.png")) and not list(root.rglob("*.source.*"))
        assert not list(root.rglob("*.mask.png"))
        print("PASS: native PNG pixels/alpha/dimensions, embedded HTML, preserved source, scratch cleanup")


if __name__ == "__main__":
    main()
