"""Build SWC1 blocks from Godot's exported data and compare the restored bytes."""
from pathlib import Path
import re
import struct
import subprocess

import numpy as np
import zstandard as zstd

# Godot 4.8 PackedByteArray property and mesh buffer tags.
ARRAY = struct.pack("<I", 31)
MESH_BUFFER = re.compile(rb"(vertex_data|attribute_data|skin_data|index_data|blend_shapes)\0" + ARRAY)
HEADER = struct.Struct("<4sIII")
SPAN = struct.Struct("<III")
MAGIC = b"SWC1"
LIGHT, RGBA, BC1, PCM, RECORDS = 1, 2, 3, 4, 16
ZSTD = zstd.ZstdCompressor(level=22, write_checksum=True)


def inflate(data):
    """Read a stock Godot RSCC stream. Its offsets are relative to the decoded payload."""
    magic, mode, block, size = HEADER.unpack_from(data)
    if magic != b"RSCC" or mode != 2 or not block or data[-4:] != magic:
        raise ValueError("Expected a Godot Zstandard resource")
    count = size // block + 1
    lengths = struct.unpack_from(f"<{count}I", data, HEADER.size)
    start = HEADER.size + 4 * count
    raw = bytearray()
    decoder = zstd.ZstdDecompressor()
    for length in lengths:
        raw.extend(decoder.decompress(data[start:start + length], max_output_size=block))
        start += length
    if len(raw) != size or start + 4 != len(data):
        raise ValueError("Unexpected resource block length")
    return bytes(raw)


def zigzag(values):
    return (values << 1) ^ (values.view("<i2") >> 15).view("<u2")


def lightmap(data):
    # Keep the binary16 bit patterns. Use green as a reference, then predict
    # from adjacent pixels with the median edge detector from JPEG-LS.
    pixels = np.frombuffer(data, "<u2").reshape(2048, 2048, 3).copy()
    pixels[:, :, 0] -= pixels[:, :, 1]
    pixels[:, :, 2] -= pixels[:, :, 1]
    left, up, diagonal = pixels[1:, :-1], pixels[:-1, 1:], pixels[:-1, :-1]
    low, high = np.minimum(left, up), np.maximum(left, up)
    predicted = np.where(diagonal >= high, low,
                         np.where(diagonal <= low, high, left + up - diagonal))
    pixels[1:, 1:] -= predicted
    return zigzag(pixels).view("u1").reshape(-1, 6).T.tobytes()


def encode(kind, data):
    if kind == LIGHT:
        return lightmap(data)
    if kind == RGBA:
        pixels = np.frombuffer(data, "u1").reshape(-1, 4).copy()
        pixels[1:] -= pixels[:-1]
        return pixels.T.tobytes()
    if kind == BC1:
        blocks = np.frombuffer(data, "<u2").reshape(-1, 4).copy()
        blocks[:, 1] -= blocks[:, 0]
        return blocks[:, :2].T.tobytes() + blocks[:, 2:].tobytes()
    stride = 2 if kind == PCM else kind - RECORDS
    values = np.frombuffer(data, "<u2").reshape(-1, stride // 2).copy()
    values[1:] -= values[:-1]
    if kind == PCM:
        values[1:] -= values[:-1]
    return zigzag(values).view("u1").T.tobytes()


def mesh_spans(raw):
    # Only transform recognized layouts. The native reader sees explicit byte
    # ranges, never a guessed Godot property name or vertex format.
    count = 0
    for match in MESH_BUFFER.finditer(raw):
        length, = struct.unpack_from("<I", raw, match.end())
        pos = match.end() + 4
        key = match[1]
        if key == b"vertex_data":
            count = length // 20 if length % 20 == 0 else 0
        if not count or not length:
            continue
        if key in (b"vertex_data", b"blend_shapes"):
            if length % (20 * count) == 0:
                for start in range(pos, pos + length, count * 20):
                    yield RECORDS + 12, start, count * 12
                    yield RECORDS + 8, start + count * 12, count * 8
        else:
            stride = 2 if key == b"index_data" else length // count
            if stride in (2, 4, 8, 12, 16, 20) and length % stride == 0:
                yield RECORDS + stride, pos, length


def spans_for(name, raw):
    if name == "assets/materials/district.res" or name.startswith("assets/audio/"):
        kind = RGBA if name.endswith("district.res") else PCM
        field = raw.index(ARRAY, 0, 512)
        length, = struct.unpack_from("<I", raw, field + 4)
        if length < len(raw) - 1024 or length % (4 if kind == RGBA else 2):
            raise ValueError(f"Unrecognized pixel or audio layout in {name}")
        return [(kind, field + 8, length)]
    if name.startswith(("game/maps/baked/", "assets/kit/")):
        return list(mesh_spans(raw))
    return []


def block(raw, spans):
    filtered = bytearray(raw)
    cursor = 0
    for kind, offset, length in spans:
        end = offset + length
        if offset < cursor or end > len(raw) or length <= 0:
            raise ValueError("Overlapping or invalid filter descriptors")
        filtered[offset:end] = encode(kind, raw[offset:end])
        cursor = end
    table = struct.pack("<I", len(spans)) + b"".join(SPAN.pack(*span) for span in spans)
    frame = table + filtered
    compressed = ZSTD.compress(frame)
    return HEADER.pack(MAGIC, len(raw), len(frame), len(compressed)) + compressed


def compact(name, data):
    if data.startswith(b"RSCC"):
        raw = inflate(data)
        spans = spans_for(name, raw)
        if spans:
            # Skinned meshes often have repeated vertices that compress better
            # verbatim. Compare against filtering just the 16-bit indices.
            options = [spans]
            indices = [span for span in spans if span[0] == RECORDS + 2]
            if indices and indices != spans:
                options.append(indices)
            # Flat walls repeat normals and UVs. Try predicting only positions
            # and indices so Zstandard can reuse the other vertex attributes.
            geometry = [span for span in spans if span[0] in (RECORDS + 2, RECORDS + 12)]
            if geometry != indices and geometry != spans:
                options.append(geometry)
            if spans[0][0] == PCM:
                options.append([(RECORDS + 2, spans[0][1], spans[0][2])])
            candidate = b"RSCC" + min((block(raw, option) for option in options), key=len) + b"RSCC"
        else:
            # Use ordinary Godot compression wherever it suffices.
            compressed = ZSTD.compress(raw)
            header = struct.pack("<4I", 2, len(raw) + 1, len(raw), len(compressed))
            candidate = b"RSCC" + header + compressed + b"RSCC"
        return min((candidate, data), key=len)
    if name.endswith((".s3tc.ctex", ".ctexarray")) and data[:4] in (b"GST2", b"GSTL"):
        encoding, width, height, mips, fmt = struct.unpack_from("<IHHII", data, 36)
        if encoding != 0:
            return data
        if data.startswith(b"GSTL"):
            if (width, height, mips, fmt, len(data) - 52) != (2048, 2048, 0, 14, 2048 * 2048 * 6):
                raise ValueError("Review the layout of the new lightmap")
            kind = LIGHT
        else:
            kind = BC1 if fmt == 17 else None
        pixels = data[52:]
        payload = block(pixels, [(kind, 0, len(pixels))] if kind else [])
        if kind == BC1:
            payload = min((payload, block(pixels, [])), key=len)
        return data[:36] + MAGIC + data[40:52] + payload[4:]
    return data


def validate(original, packed, checker):
    """Compare every resource to the stock export with the same subset font."""
    if original.keys() != packed.keys():
        raise ValueError("The packaged file list changed")
    batch = bytearray()
    expected = {}
    count = 0
    for name, data in packed.items():
        source = original[name]
        if source == data:
            continue
        count += 1
        if source.startswith(b"RSCC"):
            raw = inflate(source)
            if not data.startswith(b"RSCC") or not data.endswith(b"RSCC"):
                raise ValueError(f"Resource container changed in {name}")
            if data[4:8] != MAGIC:
                if inflate(data) != raw:
                    raise ValueError(f"Resource changed in {name}")
                continue
            chunk = data[4:-4]
        elif name.endswith((".s3tc.ctex", ".ctexarray")) and data[36:40] == MAGIC:
            if source[:36] != data[:36] or source[40:52] != data[40:52]:
                raise ValueError(f"Texture metadata changed in {name}")
            raw = source[52:]
            chunk = MAGIC + data[52:]
        else:
            raise ValueError(f"Unexpected change to {name}")
        magic, size, length, compressed = HEADER.unpack_from(chunk)
        if magic != MAGIC or size != len(raw) or compressed != len(chunk) - HEADER.size:
            raise ValueError(f"Invalid block in {name}")
        frame = zstd.ZstdDecompressor().decompress(chunk[HEADER.size:], max_output_size=length)
        if len(frame) != length:
            raise ValueError(f"Invalid frame in {name}")
        batch += struct.pack("<II", size, length) + frame
        expected[name] = raw
    restored = subprocess.run([checker], input=batch, stdout=subprocess.PIPE, check=True).stdout
    offset = 0
    for name, raw in expected.items():
        if restored[offset:offset + len(raw)] != raw:
            raise ValueError(f"Resource mismatch after native decoding: {name}")
        offset += len(raw)
    if offset != len(restored) or not expected:
        raise ValueError("Incomplete resource verification")
    print(f"Checked {len(packed)} files, {count} recompressed, {len(expected)} filtered blocks, "
          f"{offset} bytes restored exactly by the native decoder")


def compile_checker(build):
    root = Path(__file__).resolve().parent
    checker = build / "check-resources"
    subprocess.run(["c++", "-std=c++17", "-O2", "-Wall", "-Wextra", "-Werror",
                    root / "check.cpp", "-o", checker], check=True)
    return checker
