#!/usr/bin/env python3
"""Generates the SkyWarp app icon (1024x1024, opaque RGB PNG).

The icon echoes the in-app connect orb: a cobalt gradient backdrop, soft ripple
rings and an eight-lobed "warp bloom" with a white bolt. Everything is computed
analytically with numpy so the asset is reproducible without design tools.

Usage:
    python scripts/generate_app_icon.py
Writes Sources/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
"""

from __future__ import annotations

import pathlib
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

FINAL = 1024
SS = 2  # supersampling factor
S = FINAL * SS

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "Sources" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-1024.png"
PREVIEW = pathlib.Path(tempfile.gettempdir()) / "opencode" / "app_icon_preview.png"


def smoothstep(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def blur_mask(mask: np.ndarray, radius: float) -> np.ndarray:
    image = Image.fromarray(np.clip(mask * 255.0, 0, 255).astype(np.uint8), mode="L")
    image = image.filter(ImageFilter.GaussianBlur(radius))
    return np.asarray(image, dtype=np.float32) / 255.0


def shift_mask(mask: np.ndarray, dx: int, dy: int) -> np.ndarray:
    out = np.zeros_like(mask)
    h, w = mask.shape
    src = mask[max(0, -dy): min(h, h - dy), max(0, -dx): min(w, w - dx)]
    out[max(0, dy): min(h, h + dy), max(0, dx): min(w, w + dx)] = src
    return out


def gradient_map(s: np.ndarray, stops: list[tuple[float, tuple[int, int, int]]]) -> np.ndarray:
    s = np.clip(s, 0.0, 1.0)[..., None]
    out = np.zeros(s.shape[:-1] + (3,), dtype=np.float32)
    for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
        w = np.clip((s - p0) / (p1 - p0), 0.0, 1.0)
        seg = (s >= p0) & (s <= p1)
        col0 = np.array(c0, dtype=np.float32) / 255.0
        col1 = np.array(c1, dtype=np.float32) / 255.0
        blended = col0 + (col1 - col0) * w
        out = np.where(seg, blended, out)
    return out


def build_icon() -> Image.Image:
    coords = (np.arange(S, dtype=np.float32) + 0.5) / S * 2.0 - 1.0
    xx, yy = np.meshgrid(coords, coords)
    r = np.hypot(xx, yy)
    theta = np.arctan2(yy, xx)

    # --- Background: radial cobalt glow from the top-left corner ---------------
    d = np.clip(np.hypot((xx + 0.62) * 0.85, (yy + 0.78)) / 2.25, 0.0, 1.0) ** 1.12
    inner = np.array([0x18, 0x55, 0xEE], dtype=np.float32) / 255.0
    outer = np.array([0x04, 0x18, 0x66], dtype=np.float32) / 255.0
    canvas = inner[None, None, :] * (1.0 - d[..., None]) + outer[None, None, :] * d[..., None]

    # Cool cyan wash in the bottom-right corner.
    d2 = np.clip(np.hypot(xx - 0.85, yy - 0.95) / 1.6, 0.0, 1.0)
    wash = (1.0 - d2) ** 2 * 0.30
    cyan = np.array([0x14, 0x8A, 0xE8], dtype=np.float32) / 255.0
    canvas = canvas * (1.0 - wash[..., None]) + cyan[None, None, :] * wash[..., None]

    # --- Ripple rings ----------------------------------------------------------
    R = 0.555
    lobes = 8
    amplitude = 0.078
    phase = 0.22
    ripples = [
        (1.233, 0.0105, 0.24),
        (1.47, 0.0085, 0.14),
        (1.72, 0.0075, 0.075),
    ]
    ripple_color = np.array([0.78, 0.90, 1.0], dtype=np.float32)
    for factor, half_width, strength in ripples:
        band = np.clip(1.0 - np.abs(r - R * factor) / half_width, 0.0, 1.0)
        band = band * band * (3.0 - 2.0 * band)
        a = (band * strength)[..., None]
        canvas = canvas * (1.0 - a) + ripple_color[None, None, :] * a

    # --- Warp bloom ------------------------------------------------------------
    edge = R * (1.0 + amplitude * np.cos(lobes * (theta - phase)))
    edge_px = 0.012
    bloom_alpha = 1.0 - smoothstep(edge - edge_px, edge + edge_px, r)

    # Soft drop shadow below the bloom.
    shadow = blur_mask(bloom_alpha, 0.035 * S)
    shadow = shift_mask(shadow, 0, int(0.024 * S))
    shadow_alpha = (shadow * 0.42)[..., None]
    shadow_color = np.array([0.0, 0.035, 0.20], dtype=np.float32)
    canvas = canvas * (1.0 - shadow_alpha) + shadow_color[None, None, :] * shadow_alpha

    # Bloom fill: diagonal cobalt -> azure -> sky gradient with a soft highlight.
    diag = (xx + yy) * 0.70710678
    s = (diag + R * 1.08) / (2.16 * R)
    fill = gradient_map(
        s,
        [
            (0.0, (0x08, 0x35, 0xBE)),
            (0.34, (0x1A, 0x64, 0xFB)),
            (0.70, (0x2C, 0xA5, 0xFF)),
            (1.0, (0x86, 0xE2, 0xFF)),
        ],
    )
    highlight = np.exp(-(((xx + R * 0.30) ** 2 + (yy + R * 0.34) ** 2) / (R * 0.46) ** 2))
    fill = fill + (1.0 - fill) * (highlight[..., None] * 0.24)

    # Subtle inner rim glow just inside the scalloped edge.
    inner_band = np.exp(-(((r - (edge - 0.028)) / 0.018) ** 2))
    fill = fill + (1.0 - fill) * (inner_band[..., None] * 0.16)

    a = bloom_alpha[..., None]
    canvas = canvas * (1.0 - a) + fill * a

    # Crisp white rim, stronger toward the top-left light source.
    rim = np.abs(r - edge)
    rim_alpha = np.clip(1.0 - rim / 0.0075, 0.0, 1.0)
    rim_alpha = rim_alpha * rim_alpha * (3.0 - 2.0 * rim_alpha)
    light = np.clip(0.52 + 0.48 * (-(xx + yy) * 0.70710678) / R, 0.0, 1.0)
    rim_alpha = (rim_alpha * (0.22 + 0.58 * light))[..., None]
    canvas = canvas * (1.0 - rim_alpha) + np.array([1.0, 1.0, 1.0], dtype=np.float32)[None, None, :] * rim_alpha

    # --- Bolt ------------------------------------------------------------------
    scale = 0.58
    bolt_points = [
        (0.20, -0.52),
        (-0.36, 0.06),
        (-0.07, 0.06),
        (-0.20, 0.52),
        (0.36, -0.09),
        (0.07, -0.09),
    ]
    bolt_mask_img = Image.new("L", (S, S), 0)
    draw = ImageDraw.Draw(bolt_mask_img)
    poly = [((px * scale + 1.0) * 0.5 * S, (py * scale + 1.0) * 0.5 * S) for px, py in bolt_points]
    draw.polygon(poly, fill=255)
    bolt_mask = np.asarray(bolt_mask_img, dtype=np.float32) / 255.0

    bolt_shadow = blur_mask(bolt_mask, 0.014 * S)
    bolt_shadow = shift_mask(bolt_shadow, 0, int(0.014 * S))
    bs = (bolt_shadow * 0.34)[..., None]
    canvas = canvas * (1.0 - bs) + np.array([0.0, 0.05, 0.28], dtype=np.float32)[None, None, :] * bs

    # Slight vertical tint on the bolt (pure white on top, icy at the bottom).
    bolt_s = np.clip((yy / (scale * 0.52) + 1.0) * 0.5, 0.0, 1.0)[..., None]
    top = np.array([1.0, 1.0, 1.0], dtype=np.float32)
    bottom = np.array([0.90, 0.96, 1.0], dtype=np.float32)
    bolt_color = top[None, None, :] * (1.0 - bolt_s) + bottom[None, None, :] * bolt_s
    bm = bolt_mask[..., None]
    canvas = canvas * (1.0 - bm) + bolt_color * bm

    image = Image.fromarray(np.clip(canvas * 255.0 + 0.5, 0, 255).astype(np.uint8), mode="RGB")
    return image.resize((FINAL, FINAL), Image.LANCZOS)


def main() -> None:
    icon = build_icon()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    icon.save(OUT, format="PNG", optimize=True)
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    icon.resize((512, 512), Image.LANCZOS).save(PREVIEW, format="PNG")
    print(f"Wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
