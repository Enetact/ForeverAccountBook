"""Rebuild the original, clockwise 32-heading compass rose in two palettes."""
import argparse
from math import cos, sin, tau
from pathlib import Path
from struct import pack

TARGET = Path(__file__).resolve().parents[1] / "ForeverAccountBook" / "Direction.tga"
SIDE, CELL = 256, 32
PALETTES = (
    ("0A1121", "FFD67A", "F68E2F", "9C4019", "FFFADE", "53F4EC", "1F627D"),
    ("000008", "FFFFFF", "FFEF11", "FFCC00", "FFFFFF", "00FFFF", "FFFFFF"),
)


def arrow(x, y):
    """Sample a faceted spearhead in local compass coordinates at pixel centers."""
    u = abs(x)
    if -12.5 <= y <= 7.5 and u <= (y + 13) * .51 and y < 1 + u * .72:
        if y < -6 or u < .9:
            return 4
        if u > (y + 13) * .51 - 1.2:
            return 1
        return 2 if x < 0 else 3
    if u + abs(y - 3.2) < 3.4:
        return 4 if x < -.5 else 5
    if 6 <= y <= 10 and u < 1.7:
        return 1 if x <= 0 else 3


def build():
    """Uncompressed BGRA, bottom origin. Leave a transparent border around each cell."""
    output = bytearray(SIDE * SIDE * 4)
    for index in range(64):
        row, col = divmod(index, 8)
        palette = [bytes.fromhex(v)[::-1] + b"\xff" for v in PALETTES[index // 32]]
        angle = index % 32 * tau / 32
        a, b = cos(angle), sin(angle)
        face, rim = {}, {}
        for y in range(1, CELL - 1):
            for x in range(1, CELL - 1):
                dx, dy = x - 15.5, y - 15.5
                r2 = dx * dx + dy * dy
                if 192 <= r2 <= 217 or (r2 >= 152 and r2 < 192 and min(abs(dx), abs(dy)) < 1):
                    rim[x, y] = 6 if min(abs(dx), abs(dy)) > 1 else 1
                value = arrow(dx * a + dy * b, dy * a - dx * b)
                if value:
                    face[x, y] = value
        outline = {(x + i, y + j): 0 for x, y in face
                   for i in (-1, 0, 1) for j in (-1, 0, 1)}
        for (x, y), color in {**rim, **outline, **face}.items():
            pos = ((SIDE - 1 - (row * CELL + y)) * SIDE + col * CELL + x) * 4
            output[pos:pos + 4] = palette[color]
    return pack("<BBB9xHHBB", 0, 0, 2, SIDE, SIDE, 32, 8) + output


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    data = build()
    if parser.parse_args().check:
        if not TARGET.is_file() or TARGET.read_bytes() != data:
            raise SystemExit("Regenerate Direction.tga with tools/direction_art.py")
    else:
        TARGET.write_bytes(data)
