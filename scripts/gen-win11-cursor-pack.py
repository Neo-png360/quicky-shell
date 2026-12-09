#!/usr/bin/env python3
"""Generates assets/cursors/win11-pack.bin — Windows 11 Fluent-styled cursor mask pack.

Run on a dev machine whenever cursor geometry is updated. Runtime cursor theme generation
(scripts/build-cursor-theme.py) uses only Python 3 stdlib (struct + zlib) to tint this pack
into full multi-size XCursor themes in ~40ms with zero external dependencies.

Binary format (zlib-compressed):
  Magic:    b"QCUR1\\0" (6 bytes)
  Palette:  uint32 count, followed by count * 5 bytes (a_fill, a_stroke, a_accent, a_urgent, a_shadow)
  Cursors:  uint16 cursor_count
    For each cursor:
      uint8  name_len, bytes name (utf-8)
      uint16 frame_count  (includes all sizes & animation frames)
      For each frame:
        uint16 size, uint16 xhot, uint16 yhot, uint16 delay_ms
        size*size * uint16 palette_index (little-endian)
"""

from __future__ import annotations

import math
import os
import struct
import sys
import zlib
from typing import Callable, List, Tuple

SIZES = (24, 32, 48)
INF = 1e9


# ── Analytic 2D Signed Distance Field primitives (virtual 0..24 coordinate space) ──

def clamp(v: float, lo: float, hi: float) -> float:
    return lo if v < lo else hi if v > hi else v


def sd_circle(px: float, py: float, cx: float, cy: float, r: float) -> float:
    return math.hypot(px - cx, py - cy) - r


def sd_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    pax, pay = px - ax, py - ay
    bax, bay = bx - ax, by - ay
    denom = bax * bax + bay * bay
    if denom <= 1e-12:
        return math.hypot(pax, pay)
    h = clamp((pax * bax + pay * bay) / denom, 0.0, 1.0)
    return math.hypot(pax - bax * h, pay - bay * h)


def sd_capsule(px: float, py: float, ax: float, ay: float, bx: float, by: float, r: float) -> float:
    return sd_segment(px, py, ax, ay, bx, by) - r


def sd_round_box(px: float, py: float, cx: float, cy: float, hx: float, hy: float, r: float) -> float:
    qx = abs(px - cx) - hx + r
    qy = abs(py - cy) - hy + r
    return math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0) - r


def sd_polygon(px: float, py: float, pts: List[Tuple[float, float]]) -> float:
    n = len(pts)
    d2 = INF
    s = 1.0
    for i in range(n):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % n]
        ex, ey = x2 - x1, y2 - y1
        wx, wy = px - x1, py - y1
        denom = ex * ex + ey * ey
        t = clamp((wx * ex + wy * ey) / denom, 0.0, 1.0) if denom > 1e-12 else 0.0
        bx, by = wx - ex * t, wy - ey * t
        dist2 = bx * bx + by * by
        if dist2 < d2:
            d2 = dist2
        c1 = py >= y1
        c2 = py < y2
        c3 = ex * wy > ey * wx
        if (c1 and c2 and c3) or ((not c1) and (not c2) and (not c3)):
            s = -s
    return s * math.sqrt(d2)


def sd_arc(px: float, py: float, cx: float, cy: float, r: float, a0: float, span: float, half_t: float) -> float:
    """Signed distance to a circular arc with rounded caps (angles in radians)."""
    dx, dy = px - cx, py - cy
    ang = math.atan2(dy, dx)
    # Normalize angle relative to a0 into [0, 2*pi)
    rel = (ang - a0) % (2.0 * math.pi)
    if rel <= span:
        return abs(math.hypot(dx, dy) - r) - half_t
    # Distance to nearer rounded endpoint
    p0x, p0y = cx + r * math.cos(a0), cy + r * math.sin(a0)
    p1x, p1y = cx + r * math.cos(a0 + span), cy + r * math.sin(a0 + span)
    return min(math.hypot(px - p0x, py - p0y), math.hypot(px - p1x, py - p1y)) - half_t


def smin(a: float, b: float, k: float) -> float:
    if k <= 0.0:
        return min(a, b)
    h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * k * 0.25


def rot_pt(px: float, py: float, cx: float, cy: float, ang_deg: float) -> Tuple[float, float]:
    rad = math.radians(ang_deg)
    c, s = math.cos(rad), math.sin(rad)
    dx, dy = px - cx, py - cy
    return cx + dx * c - dy * s, cy + dx * s + dy * c


# ── Windows 11 Fluent cursor SDF definitions ──────────────────────────────────
# Each evaluator returns (d_fill, d_accent, d_urgent, d_detail) in 0..24 units.
#   d_fill:   main cursor body (outlined with stroke automatically)
#   d_accent: accent overlay (spinner active arc, badge symbols, etc.)
#   d_urgent: urgent overlay (not-allowed red ring + slash)
#   d_detail: optional crisp inner detail lines rendered in stroke color

# Authentic Windows 11 rounded pointer polygon (sleek swept silhouette, pinpoint tip)
WIN11_ARROW_PTS = [
    (4.6, 2.6),    # tip
    (4.6, 17.6),   # bottom-left wing
    (8.4, 14.3),   # inner left notch
    (11.1, 20.5),  # tail left
    (13.0, 19.6),  # tail right
    (10.3, 13.5),  # inner right notch
    (15.6, 13.3),  # right wing
]

WIN11_SMALL_ARROW_PTS = [
    (3.9, 2.4),
    (3.9, 13.4),
    (6.7, 11.0),
    (8.3, 14.4),
    (9.6, 13.8),
    (8.1, 10.4),
    (12.0, 10.2),
]


def sd_win11_arrow(px: float, py: float, small: bool = False) -> float:
    pts = WIN11_SMALL_ARROW_PTS if small else WIN11_ARROW_PTS
    r = 0.52 if small else 0.68
    return sd_polygon(px, py, pts) - r


def eval_left_ptr(px: float, py: float):
    return (sd_win11_arrow(px, py, False), INF, INF, INF)


def eval_right_ptr(px: float, py: float):
    return (sd_win11_arrow(24.0 - px, py, False), INF, INF, INF)


def eval_hand2(px: float, py: float):
    # Windows 11 rounded pointing hand: index finger at x=9.5, palm + curled fingers + thumb
    index = sd_capsule(px, py, 9.6, 3.4, 9.6, 12.5, 1.55)
    f2 = sd_capsule(px, py, 12.5, 8.6, 12.5, 13.2, 1.45)
    f3 = sd_capsule(px, py, 15.2, 9.5, 15.2, 13.8, 1.40)
    f4 = sd_capsule(px, py, 17.7, 10.9, 17.7, 14.6, 1.30)
    thumb = sd_capsule(px, py, 5.4, 11.7, 8.8, 15.2, 1.50)
    palm = sd_round_box(px, py, 12.9, 15.2, 5.2, 4.4, 3.0)
    wrist = sd_round_box(px, py, 13.1, 18.6, 4.1, 2.2, 1.8)
    body = min(index, f2, f3, f4, thumb, palm, wrist)
    # Subtle inner finger separation grooves
    c1 = sd_capsule(px, py, 11.1, 9.2, 11.1, 12.6, 0.28)
    c2 = sd_capsule(px, py, 13.9, 9.9, 13.9, 13.1, 0.28)
    c3 = sd_capsule(px, py, 16.5, 11.1, 16.5, 13.7, 0.28)
    return (body, INF, INF, min(c1, c2, c3))


def eval_grab(px: float, py: float):
    # Open rounded panning hand
    f1 = sd_capsule(px, py, 7.7, 6.2, 8.2, 12.2, 1.30)
    f2 = sd_capsule(px, py, 10.6, 4.8, 10.8, 12.0, 1.32)
    f3 = sd_capsule(px, py, 13.6, 5.4, 13.4, 12.2, 1.32)
    f4 = sd_capsule(px, py, 16.4, 7.6, 15.8, 13.2, 1.25)
    thumb = sd_capsule(px, py, 5.2, 12.2, 8.3, 15.2, 1.42)
    palm = sd_round_box(px, py, 12.0, 15.2, 4.8, 4.3, 2.9)
    body = min(f1, f2, f3, f4, thumb, palm)
    c1 = sd_capsule(px, py, 9.4, 8.6, 9.5, 12.0, 0.26)
    c2 = sd_capsule(px, py, 12.1, 8.3, 12.1, 12.0, 0.26)
    c3 = sd_capsule(px, py, 14.9, 9.2, 14.6, 12.3, 0.26)
    return (body, INF, INF, min(c1, c2, c3))


def eval_grabbing(px: float, py: float):
    # Closed rounded grabbing hand
    f1 = sd_capsule(px, py, 8.2, 9.2, 8.4, 13.2, 1.42)
    f2 = sd_capsule(px, py, 11.0, 8.4, 11.0, 13.0, 1.45)
    f3 = sd_capsule(px, py, 13.8, 8.8, 13.8, 13.2, 1.42)
    f4 = sd_capsule(px, py, 16.4, 10.0, 16.2, 13.8, 1.35)
    thumb = sd_capsule(px, py, 6.2, 12.5, 9.2, 14.8, 1.42)
    palm = sd_round_box(px, py, 12.2, 15.0, 4.9, 4.2, 2.9)
    body = min(f1, f2, f3, f4, thumb, palm)
    c1 = sd_capsule(px, py, 9.6, 9.6, 9.6, 12.8, 0.28)
    c2 = sd_capsule(px, py, 12.4, 9.2, 12.4, 12.8, 0.28)
    c3 = sd_capsule(px, py, 15.1, 10.0, 15.1, 13.2, 0.28)
    return (body, INF, INF, min(c1, c2, c3))


def eval_xterm(px: float, py: float):
    # Sleek Windows 11 rounded I-beam
    stem = sd_capsule(px, py, 12.0, 4.8, 12.0, 19.2, 0.95)
    top_l = sd_capsule(px, py, 8.5, 4.0, 11.7, 4.7, 0.85)
    top_r = sd_capsule(px, py, 15.5, 4.0, 12.3, 4.7, 0.85)
    bot_l = sd_capsule(px, py, 8.5, 20.0, 11.7, 19.3, 0.85)
    bot_r = sd_capsule(px, py, 15.5, 20.0, 12.3, 19.3, 0.85)
    return (min(stem, top_l, top_r, bot_l, bot_r), INF, INF, INF)


def eval_vertical_text(px: float, py: float):
    rx, ry = rot_pt(px, py, 12.0, 12.0, 90.0)
    return eval_xterm(rx, ry)


def eval_crosshair(px: float, py: float):
    gap = 2.6
    arm_end = 20.4
    arm_start = 3.6
    r = 0.88
    d = min(
        sd_capsule(px, py, 12.0, arm_start, 12.0, 12.0 - gap, r),
        sd_capsule(px, py, 12.0, 12.0 + gap, 12.0, arm_end, r),
        sd_capsule(px, py, arm_start, 12.0, 12.0 - gap, 12.0, r),
        sd_capsule(px, py, 12.0 + gap, 12.0, arm_end, 12.0, r),
    )
    dot = sd_circle(px, py, 12.0, 12.0, 0.75)
    return (d, dot, INF, INF)


def sd_double_arrow_h(px: float, py: float) -> float:
    stem = sd_capsule(px, py, 5.2, 12.0, 18.8, 12.0, 1.05)
    left_head = sd_polygon(px, py, [(3.4, 12.0), (8.2, 8.2), (8.2, 15.8)]) - 0.65
    right_head = sd_polygon(px, py, [(20.6, 12.0), (15.8, 8.2), (15.8, 15.8)]) - 0.65
    return min(stem, left_head, right_head)


def eval_sb_h(px: float, py: float):
    return (sd_double_arrow_h(px, py), INF, INF, INF)


def eval_sb_v(px: float, py: float):
    rx, ry = rot_pt(px, py, 12.0, 12.0, 90.0)
    return (sd_double_arrow_h(rx, ry), INF, INF, INF)


def eval_bd(px: float, py: float):
    rx, ry = rot_pt(px, py, 12.0, 12.0, 45.0)
    return (sd_double_arrow_h(rx, ry), INF, INF, INF)


def eval_fd(px: float, py: float):
    rx, ry = rot_pt(px, py, 12.0, 12.0, -45.0)
    return (sd_double_arrow_h(rx, ry), INF, INF, INF)


def eval_fleur(px: float, py: float):
    h = sd_capsule(px, py, 5.2, 12.0, 18.8, 12.0, 0.92)
    v = sd_capsule(px, py, 12.0, 5.2, 12.0, 18.8, 0.92)
    l_hd = sd_polygon(px, py, [(2.8, 12.0), (6.5, 9.2), (6.5, 14.8)]) - 0.48
    r_hd = sd_polygon(px, py, [(21.2, 12.0), (17.5, 9.2), (17.5, 14.8)]) - 0.48
    t_hd = sd_polygon(px, py, [(12.0, 2.8), (9.2, 6.5), (14.8, 6.5)]) - 0.48
    b_hd = sd_polygon(px, py, [(12.0, 21.2), (9.2, 17.5), (14.8, 17.5)]) - 0.48
    return (min(h, v, l_hd, r_hd, t_hd, b_hd), INF, INF, INF)


def eval_not_allowed(px: float, py: float):
    ring = abs(sd_circle(px, py, 12.0, 12.0, 7.2)) - 1.45
    slash = sd_capsule(px, py, 7.1, 7.1, 16.9, 16.9, 1.25)
    return (INF, INF, min(ring, slash), INF)


def make_watch_eval(frame_idx: int, total_frames: int) -> Callable:
    base_angle = (2.0 * math.pi * frame_idx) / total_frames - math.pi / 2.0
    # Smooth breathing arc length (Windows 11 Fluent ring style: 120..210 deg)
    phase = math.sin(2.0 * math.pi * frame_idx / total_frames)
    span = math.radians(160.0 + 35.0 * phase)

    def _eval(px: float, py: float):
        track = abs(sd_circle(px, py, 12.0, 12.0, 7.1)) - 1.35
        arc = sd_arc(px, py, 12.0, 12.0, 7.1, base_angle, span, 1.45)
        return (track, arc, INF, INF)

    return _eval


def make_progress_eval(frame_idx: int, total_frames: int) -> Callable:
    base_angle = (2.0 * math.pi * frame_idx) / total_frames - math.pi / 2.0
    span = math.radians(175.0)

    def _eval(px: float, py: float):
        arrow = sd_win11_arrow(px, py, small=True)
        cx, cy, r = 16.4, 16.4, 4.3
        track = abs(sd_circle(px, py, cx, cy, r)) - 0.95
        arc = sd_arc(px, py, cx, cy, r, base_angle, span, 1.05)
        return (min(arrow, track), arc, INF, INF)

    return _eval


def eval_help(px: float, py: float):
    arrow = sd_win11_arrow(px, py, small=True)
    badge = sd_circle(px, py, 16.6, 16.6, 4.4)
    # Crisp '?' glyph inside badge (in detail/stroke color)
    q_arc = sd_arc(px, py, 16.6, 15.1, 1.35, math.radians(-160), math.radians(235), 0.55)
    q_stem = sd_capsule(px, py, 16.6, 16.3, 16.6, 17.2, 0.55)
    q_dot = sd_circle(px, py, 16.6, 18.8, 0.62)
    return (arrow, badge, INF, min(q_arc, q_stem, q_dot))


def eval_copy(px: float, py: float):
    arrow = sd_win11_arrow(px, py, small=True)
    badge = sd_circle(px, py, 16.6, 16.6, 4.4)
    plus = min(
        sd_capsule(px, py, 14.4, 16.6, 18.8, 16.6, 0.62),
        sd_capsule(px, py, 16.6, 14.4, 16.6, 18.8, 0.62),
    )
    return (arrow, badge, INF, plus)


def eval_alias(px: float, py: float):
    arrow = sd_win11_arrow(px, py, small=True)
    badge = sd_circle(px, py, 16.6, 16.6, 4.4)
    # Shortcut curved/diagonal arrow inside badge
    shaft = sd_capsule(px, py, 14.8, 18.2, 18.2, 14.8, 0.58)
    head = min(
        sd_capsule(px, py, 15.8, 14.8, 18.2, 14.8, 0.55),
        sd_capsule(px, py, 18.2, 14.8, 18.2, 17.2, 0.55),
    )
    return (arrow, badge, INF, min(shaft, head))


def eval_context_menu(px: float, py: float):
    arrow = sd_win11_arrow(px, py, small=True)
    card = sd_round_box(px, py, 16.8, 16.8, 4.0, 4.2, 1.2)
    lines = min(
        sd_capsule(px, py, 14.6, 14.8, 19.0, 14.8, 0.45),
        sd_capsule(px, py, 14.6, 16.8, 19.0, 16.8, 0.45),
        sd_capsule(px, py, 14.6, 18.8, 17.8, 18.8, 0.45),
    )
    return (arrow, card, INF, lines)


def eval_zoom_in(px: float, py: float):
    lens = abs(sd_circle(px, py, 10.2, 10.2, 5.6)) - 1.25
    handle = sd_capsule(px, py, 14.4, 14.4, 19.4, 19.4, 1.35)
    plus = min(
        sd_capsule(px, py, 7.8, 10.2, 12.6, 10.2, 0.72),
        sd_capsule(px, py, 10.2, 7.8, 10.2, 12.6, 0.72),
    )
    return (min(lens, handle), plus, INF, INF)


def eval_zoom_out(px: float, py: float):
    lens = abs(sd_circle(px, py, 10.2, 10.2, 5.6)) - 1.25
    handle = sd_capsule(px, py, 14.4, 14.4, 19.4, 19.4, 1.35)
    minus = sd_capsule(px, py, 7.8, 10.2, 12.6, 10.2, 0.72)
    return (min(lens, handle), minus, INF, INF)


def eval_pencil(px: float, py: float):
    # Sleek angled stylus/pencil with fine tip at (4.5, 19.5)
    shaft = sd_capsule(px, py, 8.2, 15.8, 18.2, 5.8, 2.0)
    tip = sd_polygon(px, py, [(4.2, 19.8), (6.5, 14.2), (9.8, 17.5)]) - 0.35
    eraser = sd_capsule(px, py, 17.0, 7.0, 18.8, 5.2, 2.05)
    seam = sd_capsule(px, py, 15.0, 6.2, 17.8, 9.0, 0.35)
    return (min(shaft, tip), eraser, INF, seam)


# ── Rasterizer (2x2 supersampled analytic SDF -> quantized 5-channel masks) ──

def quant(v: float) -> int:
    iv = int(round(clamp(v, 0.0, 1.0) * 255.0))
    if iv <= 2:
        return 0
    if iv >= 252:
        return 255
    return (iv // 4) * 4


def render_frame(
    eval_fn: Callable,
    size: int,
    palette: dict,
    pal_list: list,
    stroke_w: float = 1.15,
) -> bytes:
    """Renders one cursor frame at `size x size` into packed uint16 palette indices."""
    scale = 24.0 / size
    aa = 0.85 * scale  # smooth analytic edge band (~0.85 pixel)
    sh_dx, sh_dy = 0.75, 1.05
    sh_blur = 1.85
    sub_offsets = (-0.25, 0.25)

    out = bytearray(size * size * 2)
    pos = 0

    for y in range(size):
        for x in range(size):
            af = ast = aac = au = ash = 0.0
            for sy in sub_offsets:
                py = (y + 0.5 + sy) * scale
                for sx in sub_offsets:
                    px = (x + 0.5 + sx) * scale
                    d_fill, d_acc, d_urg, d_det = eval_fn(px, py)
                    d_shape = min(d_fill, d_acc, d_urg)

                    # Outer contrast border around silhouette + inner detail grooves
                    outer_cov = clamp(0.5 - (d_shape - stroke_w) / aa, 0.0, 1.0)
                    fill_cov = clamp(0.5 - d_fill / aa, 0.0, 1.0)
                    acc_cov = clamp(0.5 - d_acc / aa, 0.0, 1.0)
                    urg_cov = clamp(0.5 - d_urg / aa, 0.0, 1.0)
                    det_cov = clamp(0.5 - d_det / aa, 0.0, 1.0)

                    # Detail lines cut cleanly onto stroke layer over fill/accent
                    c_urg = urg_cov
                    c_acc = acc_cov * (1.0 - c_urg)
                    c_fill = fill_cov * (1.0 - c_urg) * (1.0 - c_acc)
                    if det_cov > 0.0:
                        keep = 1.0 - det_cov
                        c_fill *= keep
                        c_acc *= keep
                    c_stroke = clamp(outer_cov * (1.0 - c_fill - c_acc - c_urg) + det_cov * outer_cov, 0.0, 1.0)

                    # Soft subtle drop shadow offset down-right
                    sd_f, sd_a, sd_u, _ = eval_fn(px - sh_dx, py - sh_dy)
                    d_sh = min(sd_f, sd_a, sd_u) - stroke_w * 0.7
                    c_sh = clamp(0.5 - d_sh / sh_blur, 0.0, 1.0) * 0.34
                    # Shadow sits strictly behind opaque silhouette
                    c_sh *= (1.0 - outer_cov)

                    af += c_fill
                    ast += c_stroke
                    aac += c_acc
                    au += c_urg
                    ash += c_sh

            key = (quant(af * 0.25), quant(ast * 0.25), quant(aac * 0.25), quant(au * 0.25), quant(ash * 0.25))
            idx = palette.get(key)
            if idx is None:
                idx = len(pal_list)
                palette[key] = idx
                pal_list.append(key)
            struct.pack_into("<H", out, pos, idx)
            pos += 2

    return bytes(out)


def scale_hot(v24: float, size: int) -> int:
    return max(0, min(size - 1, int(round(v24 * size / 24.0))))


def build_pack(out_path: str) -> None:
    palette = {(0, 0, 0, 0, 0): 0}
    pal_list = [(0, 0, 0, 0, 0)]

    static_specs = [
        ("left_ptr",          (4.2, 2.2),   eval_left_ptr,     1.08),
        ("right_ptr",         (19.8, 2.2),  eval_right_ptr,    1.08),
        ("hand2",             (9.6, 2.5),   eval_hand2,        1.05),
        ("grab",              (12.0, 12.0), eval_grab,         1.05),
        ("grabbing",          (12.0, 12.0), eval_grabbing,     1.05),
        ("xterm",             (12.0, 12.0), eval_xterm,        0.95),
        ("vertical-text",     (12.0, 12.0), eval_vertical_text, 0.95),
        ("crosshair",         (12.0, 12.0), eval_crosshair,    0.92),
        ("sb_h_double_arrow", (12.0, 12.0), eval_sb_h,         1.00),
        ("sb_v_double_arrow", (12.0, 12.0), eval_sb_v,         1.00),
        ("bd_double_arrow",   (12.0, 12.0), eval_bd,           1.00),
        ("fd_double_arrow",   (12.0, 12.0), eval_fd,           1.00),
        ("fleur",             (12.0, 12.0), eval_fleur,        0.95),
        ("not-allowed",       (12.0, 12.0), eval_not_allowed,  1.00),
        ("help",              (3.6, 2.0),   eval_help,         0.96),
        ("copy",              (3.6, 2.0),   eval_copy,         0.96),
        ("alias",             (3.6, 2.0),   eval_alias,        0.96),
        ("context-menu",      (3.6, 2.0),   eval_context_menu, 0.96),
        ("zoom-in",           (10.2, 10.2), eval_zoom_in,      0.98),
        ("zoom-out",          (10.2, 10.2), eval_zoom_out,     0.98),
        ("pencil",            (4.2, 19.8),  eval_pencil,       1.00),
    ]

    cursors_data = []

    for name, (hx, hy), fn, sw in static_specs:
        frames = []
        for sz in SIZES:
            pixels = render_frame(fn, sz, palette, pal_list, stroke_w=sw)
            frames.append((sz, scale_hot(hx, sz), scale_hot(hy, sz), 50, pixels))
        cursors_data.append((name, frames))

    # 12-frame smooth animated Windows 11 Fluent spinners
    anim_frames = 12
    for anim_name, (hx, hy), factory, sw in (
        ("watch",          (12.0, 12.0), make_watch_eval,    0.95),
        ("left_ptr_watch", (3.6, 2.0),   make_progress_eval, 0.95),
    ):
        frames = []
        for sz in SIZES:
            for fi in range(anim_frames):
                fn = factory(fi, anim_frames)
                pixels = render_frame(fn, sz, palette, pal_list, stroke_w=sw)
                frames.append((sz, scale_hot(hx, sz), scale_hot(hy, sz), 65, pixels))
        cursors_data.append((anim_name, frames))

    assert len(pal_list) < 65536, f"Palette too large: {len(pal_list)}"

    buf = bytearray()
    buf += b"QCUR1\x00"
    buf += struct.pack("<I", len(pal_list))
    for entry in pal_list:
        buf += struct.pack("<5B", *entry)

    buf += struct.pack("<H", len(cursors_data))
    for name, frames in cursors_data:
        nb = name.encode("utf-8")
        buf += struct.pack("<B", len(nb)) + nb
        buf += struct.pack("<H", len(frames))
        for sz, xh, yh, delay, pixels in frames:
            buf += struct.pack("<4H", sz, xh, yh, delay)
            buf += pixels

    compressed = zlib.compress(bytes(buf), level=9)
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(compressed)

    print(
        f"Wrote {out_path}: {len(cursors_data)} cursors, {len(pal_list)} palette entries, "
        f"{len(buf):,} raw -> {len(compressed):,} bytes compressed"
    )


if __name__ == "__main__":
    dst = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "assets", "cursors", "win11-pack.bin",
    )
    build_pack(dst)
