#!/usr/bin/env python3
"""Builds a themed Windows 11-styled XCursor theme from assets/cursors/win11-pack.bin.

Uses Python 3 stdlib ONLY (struct, zlib, os, argparse) so no xcursorgen, ImageMagick,
or Pillow is required on the user's machine. Runs in ~40-80ms.
"""

from __future__ import annotations

import argparse
import os
import struct
import sys
import zlib
from typing import Dict, List, Tuple

XCURSOR_MAGIC = b"Xcur"
XCURSOR_HEADER_SIZE = 16
XCURSOR_VERSION = 0x00010000
XCURSOR_IMAGE_TYPE = 0xFFFD0002
XCURSOR_IMAGE_HEADER = 36

# Standard Wayland (wp_cursor_shape_v1) + X11 + GTK/Qt/Firefox/Chrome cursor aliases.
ALIASES: Dict[str, List[str]] = {
    "left_ptr": [
        "default", "arrow", "top_left_arrow", "left-arrow", "pointer-default",
    ],
    "hand2": [
        "pointer", "hand", "hand1", "pointing_hand", "e29285e634086352946a0e7090d73106",
        "9d800788f1b08800ae810202380a0822",
    ],
    "grab": [
        "openhand", "all-scroll-grab", "5aca4d189052212118709018842178c0",
    ],
    "grabbing": [
        "closedhand", "dnd-move", "dnd-none", "move-grab",
        "208530c400c041818281048008011002", "4498f0e0c1937ffe01fd06f973665830",
    ],
    "xterm": [
        "text", "ibeam", "sb_up_arrow_text",
    ],
    "crosshair": [
        "cross", "tcross", "cell", "cross_reverse", "diamond_cross",
    ],
    "fleur": [
        "move", "all-scroll", "size_all", "four_way",
    ],
    "sb_h_double_arrow": [
        "ew-resize", "h_double_arrow", "size_hor", "col-resize", "split_h",
        "left_side", "right_side", "w-resize", "e-resize",
        "028006030e0e7ebffc7f7070c0600140", "14fef782d02440884392942c11205230",
    ],
    "sb_v_double_arrow": [
        "ns-resize", "v_double_arrow", "size_ver", "row-resize", "split_v",
        "top_side", "bottom_side", "n-resize", "s-resize",
        "00008160000006810000408080010102", "2870a09082c103050810ffdffffe0204",
    ],
    "bd_double_arrow": [
        "nwse-resize", "size_fdiag", "top_left_corner", "bottom_right_corner",
        "nw-resize", "se-resize", "c7088f0f3e6c8088236ef8e1e3e70000",
    ],
    "fd_double_arrow": [
        "nesw-resize", "size_bdiag", "top_right_corner", "bottom_left_corner",
        "ne-resize", "sw-resize", "fcf1c3c7cd4491d801f1e1c78f100000",
    ],
    "watch": [
        "wait", "clock",
    ],
    "left_ptr_watch": [
        "progress", "half-busy", "08e8e1c95fe2fc01f976f1e063a24ccd",
        "3ecb610c1bf2410f44200f48c40d3599", "00000000000000020006000e7e9ffc3f",
    ],
    "not-allowed": [
        "no-drop", "crossed_circle", "circle", "forbidden", "dnd-no-drop",
        "03b6e0fcb3499374a867c041f52298f0",
    ],
    "help": [
        "question_arrow", "whats_this", "left_ptr_help",
        "d9ce0ab605698f320427677b458ad60b", "5c6cd98b3f3ebcb1f9c7f1c204630408",
    ],
    "copy": [
        "dnd-copy", "plus", "1081e37283d90000800003c07f3ef6bf",
        "6407b0e94181790501fd1e167b474872",
    ],
    "alias": [
        "link", "dnd-link", "3085a0e285430894940527032f8b26df",
        "640fb0e74195791501fd1ed57b41487f",
    ],
    "zoom-in": ["zoom_in"],
    "zoom-out": ["zoom_out"],
    "pencil": ["color-picker", "draft"],
}


def parse_hex(h: str, fallback: Tuple[int, int, int]) -> Tuple[int, int, int]:
    s = (h or "").strip().lstrip("#")
    if len(s) == 8:
        s = s[2:]
    if len(s) != 6:
        return fallback
    try:
        return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))
    except ValueError:
        return fallback


def rel_luminance(rgb: Tuple[int, int, int]) -> float:
    return (0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]) / 255.0


def build_palette_lut(
    pal_entries: List[Tuple[int, int, int, int, int]],
    c_fill: Tuple[int, int, int],
    c_stroke: Tuple[int, int, int],
    c_accent: Tuple[int, int, int],
    c_urgent: Tuple[int, int, int],
) -> List[bytes]:
    """Computes premultiplied BGRA (little-endian ARGB32) bytes for every palette entry."""
    fr, fg, fb = c_fill
    sr, sg, sb = c_stroke
    ar, ag, ab = c_accent
    ur, ug, ub = c_urgent

    lut: List[bytes] = []
    pack = struct.pack
    for af, ast, aac, au, ash in pal_entries:
        if (af | ast | aac | au | ash) == 0:
            lut.append(b"\x00\x00\x00\x00")
            continue

        # Painter's order (bottom -> top): shadow -> stroke -> fill -> accent -> urgent
        # Using premultiplied alpha [0..1]
        a = ash / 255.0
        r = g = b = 0.0  # shadow is pure black

        if ast:
            sa = ast / 255.0
            inv = 1.0 - sa
            r = sr * sa + r * inv
            g = sg * sa + g * inv
            b = sb * sa + b * inv
            a = sa + a * inv

        if af:
            sa = af / 255.0
            inv = 1.0 - sa
            r = fr * sa + r * inv
            g = fg * sa + g * inv
            b = fb * sa + b * inv
            a = sa + a * inv

        if aac:
            sa = aac / 255.0
            inv = 1.0 - sa
            r = ar * sa + r * inv
            g = ag * sa + g * inv
            b = ab * sa + b * inv
            a = sa + a * inv

        if au:
            sa = au / 255.0
            inv = 1.0 - sa
            r = ur * sa + r * inv
            g = ug * sa + g * inv
            b = ub * sa + b * inv
            a = sa + a * inv

        oa = min(255, max(0, int(a * 255.0 + 0.5)))
        # Ensure premultiplied channels never exceed alpha
        or_ = min(oa, max(0, int(r + 0.5)))
        og_ = min(oa, max(0, int(g + 0.5)))
        ob_ = min(oa, max(0, int(b + 0.5)))
        # XCursor stores uint32 LE ARGB = bytes [B, G, R, A]
        lut.append(pack("<4B", ob_, og_, or_, oa))
    return lut


def write_xcursor(path: str, frames: List[Tuple[int, int, int, int, bytes]]) -> None:
    ntoc = len(frames)
    toc_offset = XCURSOR_HEADER_SIZE
    data_offset = toc_offset + ntoc * 12

    toc = bytearray()
    chunks = bytearray()
    pos = data_offset

    for sz, xh, yh, delay, pix_bytes in frames:
        toc += struct.pack("<3I", XCURSOR_IMAGE_TYPE, sz, pos)
        chunk_hdr = struct.pack(
            "<9I",
            XCURSOR_IMAGE_HEADER,
            XCURSOR_IMAGE_TYPE,
            sz,
            1,       # image chunk version
            sz,      # width
            sz,      # height
            xh,      # xhot
            yh,      # yhot
            delay,   # delay ms
        )
        chunks += chunk_hdr
        chunks += pix_bytes
        pos += XCURSOR_IMAGE_HEADER + len(pix_bytes)

    header = XCURSOR_MAGIC + struct.pack("<3I", XCURSOR_HEADER_SIZE, XCURSOR_VERSION, ntoc)
    with open(path, "wb") as f:
        f.write(header)
        f.write(toc)
        f.write(chunks)


def build_theme(
    pack_path: str,
    out_dir: str,
    theme_name: str,
    fill_hex: str,
    stroke_hex: str,
    accent_hex: str,
    urgent_hex: str,
    text_hex: str = "#ECEFF4",
) -> None:
    c_fill = parse_hex(fill_hex, (136, 192, 208))
    c_stroke = parse_hex(stroke_hex, (46, 52, 64))
    c_accent = parse_hex(accent_hex, (236, 239, 244))
    c_urgent = parse_hex(urgent_hex, (191, 97, 106))
    c_text = parse_hex(text_hex, (236, 239, 244))

    # Guarantee high contrast between fill and stroke even on unusual custom themes.
    fill_lum = rel_luminance(c_fill)
    stroke_lum = rel_luminance(c_stroke)
    if abs(fill_lum - stroke_lum) < 0.22:
        c_stroke = c_text if fill_lum < 0.35 else (20, 24, 30)

    with open(pack_path, "rb") as f:
        raw = zlib.decompress(f.read())

    if raw[:6] != b"QCUR1\x00":
        raise ValueError("Invalid cursor pack header")

    off = 6
    (pal_count,) = struct.unpack_from("<I", raw, off)
    off += 4
    pal_entries = [
        struct.unpack_from("<5B", raw, off + i * 5) for i in range(pal_count)
    ]
    off += pal_count * 5

    lut = build_palette_lut(pal_entries, c_fill, c_stroke, c_accent, c_urgent)

    (cursor_count,) = struct.unpack_from("<H", raw, off)
    off += 2

    cursors_dir = os.path.join(out_dir, "cursors")
    os.makedirs(cursors_dir, exist_ok=True)

    unpack_from = struct.unpack_from
    for _ in range(cursor_count):
        (name_len,) = unpack_from("<B", raw, off)
        off += 1
        name = raw[off:off + name_len].decode("utf-8")
        off += name_len

        (frame_count,) = unpack_from("<H", raw, off)
        off += 2

        xframes = []
        for _ in range(frame_count):
            sz, xh, yh, delay = unpack_from("<4H", raw, off)
            off += 8
            n_px = sz * sz
            indices = unpack_from(f"<{n_px}H", raw, off)
            off += n_px * 2
            pix_bytes = b"".join(lut[idx] for idx in indices)
            xframes.append((sz, xh, yh, delay, pix_bytes))

        dst = os.path.join(cursors_dir, name)
        write_xcursor(dst, xframes)

        for alias in ALIASES.get(name, ()):
            alias_path = os.path.join(cursors_dir, alias)
            if os.path.lexists(alias_path):
                os.unlink(alias_path)
            os.symlink(name, alias_path)

    index_path = os.path.join(out_dir, "index.theme")
    with open(index_path, "w", encoding="utf-8") as f:
        f.write(
            "[Icon Theme]\n"
            f"Name={theme_name}\n"
            "Comment=Windows 11 styled cursor theme matching Quicky Shell\n"
            "Inherits=default\n"
        )


def main() -> None:
    ap = argparse.ArgumentParser(description="Build a themed Windows 11 XCursor theme.")
    ap.add_argument("--pack", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--name", required=True)
    ap.add_argument("--fill", required=True)
    ap.add_argument("--stroke", required=True)
    ap.add_argument("--accent", required=True)
    ap.add_argument("--urgent", required=True)
    ap.add_argument("--text", default="#ECEFF4")
    args = ap.parse_args()

    build_theme(
        args.pack, args.out, args.name,
        args.fill, args.stroke, args.accent, args.urgent, args.text,
    )


if __name__ == "__main__":
    main()
