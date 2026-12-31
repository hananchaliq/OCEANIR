#!/usr/bin/env python3
"""
Generates a crisp, opaque 1024x1024 RGB PNG AppIcon for OCEANIR
(Deep Ocean Obsidian + Bioluminescent Cyan/Teal Wave & Liquid Glass Ring)
using pure Python (zlib + struct) — zero external dependencies.
"""

import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "Oceanir/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"


def write_rgb_png(path: Path, width: int, height: int, rgb_rows: list[bytes]) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = b"".join(b"\x00" + row for row in rgb_rows)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)  # 8-bit RGB opaque
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def clamp(v: float) -> int:
    return 0 if v < 0 else (255 if v > 255 else int(v))


def main() -> None:
    w = h = 1024
    rows: list[bytes] = []
    cx, cy = 512.0, 512.0

    for y in range(h):
        row = bytearray(w * 3)
        dy = (y - cy) / 512.0
        for x in range(w):
            dx = (x - cx) / 512.0
            r2 = dx * dx + dy * dy
            dist = math.sqrt(r2)

            # Deep Ocean Obsidian vertical gradient
            t = y / 1023.0
            red = 7.0 + 10.0 * (1.0 - t)
            grn = 12.0 + 22.0 * (1.0 - t)
            blu = 24.0 + 38.0 * (1.0 - t)

            # Soft bioluminescent radial core
            glow = math.exp(-r2 * 3.2)
            red += glow * 26.0
            grn += glow * 135.0
            blu += glow * 175.0

            # Liquid Glass specular ring (Oceanir 'O' emblem)
            ring_d = abs(dist - 0.56)
            if ring_d < 0.085:
                ring_alpha = math.cos((ring_d / 0.085) * (math.pi * 0.5)) ** 2
                spec = max(0.0, (-dx * 0.65 - dy * 0.76))
                red = red * (1 - ring_alpha) + (56.0 + 175.0 * spec) * ring_alpha
                grn = grn * (1 - ring_alpha) + (217.0 + 35.0 * spec) * ring_alpha
                blu = blu * (1 - ring_alpha) + (245.0 + 10.0 * spec) * ring_alpha

            # Inner acoustic ocean wave bars inside the ring
            if dist < 0.42:
                wave_y = 0.10 * math.sin(dx * 9.5) * math.cos(dx * 2.5)
                wave_d = abs(dy - wave_y)
                if wave_d < 0.055:
                    wa = (1.0 - wave_d / 0.055) ** 1.6
                    red = red * (1 - wa) + 46.0 * wa
                    grn = grn * (1 - wa) + 235.0 * wa
                    blu = blu * (1 - wa) + 195.0 * wa
                wave2_y = -0.11 * math.cos(dx * 7.5 + 0.8)
                wave2_d = abs(dy - wave2_y)
                if wave2_d < 0.038:
                    wa2 = (1.0 - wave2_d / 0.038) ** 1.8 * 0.85
                    red = red * (1 - wa2) + 110.0 * wa2
                    grn = grn * (1 - wa2) + 123.0 * wa2
                    blu = blu * (1 - wa2) + 242.0 * wa2

            idx = x * 3
            row[idx] = clamp(red)
            row[idx + 1] = clamp(grn)
            row[idx + 2] = clamp(blu)
        rows.append(bytes(row))

    write_rgb_png(OUT, w, h, rows)
    print(f"Generated opaque 1024x1024 OCEANIR AppIcon at {OUT}")


if __name__ == "__main__":
    main()
