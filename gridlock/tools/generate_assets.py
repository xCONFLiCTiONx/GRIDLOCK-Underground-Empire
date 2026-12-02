"""
GRIDLOCK — UNDERGROUND EMPIRE
Procedural PBR Texture, Vector Icon, and High-Detail glTF 2.0 (.glb) Asset Generator.
Zero external dependencies (Python stdlib only: math, struct, zlib, json, os, random).
"""

import json
import math
import os
import random
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(ROOT, "assets", "textures")
MOD_DIR = os.path.join(ROOT, "assets", "models")
ICO_DIR = os.path.join(ROOT, "assets", "icons")

for d in (TEX_DIR, MOD_DIR, ICO_DIR):
    os.makedirs(d, exist_ok=True)


# =============================================================================
# 1. LOSSLESS PNG WRITER (Pure Python)
# =============================================================================
def write_png(path, width, height, rgba_bytes):
    def chunk(tag, data):
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)  # Filter type None
        start = y * stride
        raw.extend(rgba_bytes[start : start + stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 6))
        + chunk(b"IEND", b"")
    )
    with open(path, "wb") as f:
        f.write(png)


def clamp8(v):
    if v < 0:
        return 0
    if v > 255:
        return 255
    return int(v)


def hash2(x, y, seed=1337):
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF) / 16777216.0


def value_noise(x, y, scale, seed=1):
    fx = x / scale
    fy = y / scale
    ix = int(math.floor(fx))
    iy = int(math.floor(fy))
    tx = fx - ix
    ty = fy - iy
    tx = tx * tx * (3.0 - 2.0 * tx)
    ty = ty * ty * (3.0 - 2.0 * ty)
    v00 = hash2(ix, iy, seed)
    v10 = hash2(ix + 1, iy, seed)
    v01 = hash2(ix, iy + 1, seed)
    v11 = hash2(ix + 1, iy + 1, seed)
    a = v00 + (v10 - v00) * tx
    b = v01 + (v11 - v01) * tx
    return a + (b - a) * ty


def height_to_normal(height_map, w, h, strength=2.5):
    out = bytearray(w * h * 4)
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            dx = (height_map[y * w + xp] - height_map[y * w + xm]) * strength
            dy = (height_map[yp * w + x] - height_map[ym * w + x]) * strength
            nx, ny, nz = -dx, -dy, 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            i = (y * w + x) * 4
            out[i] = clamp8((nx * inv * 0.5 + 0.5) * 255)
            out[i + 1] = clamp8((ny * inv * 0.5 + 0.5) * 255)
            out[i + 2] = clamp8((nz * inv * 0.5 + 0.5) * 255)
            out[i + 3] = 255
    return out


# =============================================================================
# 2. BAKED PBR TEXTURE GENERATION
# =============================================================================
def generate_textures():
    print("Generating PBR textures...")
    W = 256

    # --- A. Brushed Gunmetal Steel Armor Paneling ---
    albedo = bytearray(W * W * 4)
    rough = bytearray(W * W * 4)
    hmap = [0.0] * (W * W)
    for y in range(W):
        for x in range(W):
            px, py = x % 64, y % 64
            seam = (px < 2 or py < 2)
            bevel = (px == 2 or py == 2 or px == 63 or py == 63)
            rivet = ((px in (6, 58)) and (py in (6, 58)))
            brush = value_noise(x * 0.25, y * 4.0, 6.0, 11) * 14.0
            grime = value_noise(x, y, 22.0, 29) * 18.0
            panel_var = (hash2(x // 64, y // 64, 7) - 0.5) * 16.0

            base = 42.0 + brush + panel_var - grime * 0.5
            hval = 0.55 + brush * 0.004
            rval = 108.0 + grime * 1.8

            if seam:
                base *= 0.35
                hval = 0.1
                rval = 210.0
            elif bevel:
                base += 14.0
                hval = 0.72
                rval = 80.0
            elif rivet:
                base += 20.0
                hval = 0.88
                rval = 70.0

            i = (y * W + x) * 4
            albedo[i] = clamp8(base * 0.88)
            albedo[i + 1] = clamp8(base * 0.96)
            albedo[i + 2] = clamp8(base * 1.12)
            albedo[i + 3] = 255

            rv = clamp8(rval)
            rough[i] = rv
            rough[i + 1] = rv
            rough[i + 2] = rv
            rough[i + 3] = 255
            hmap[y * W + x] = hval

    write_png(os.path.join(TEX_DIR, "steel_albedo.png"), W, W, albedo)
    write_png(os.path.join(TEX_DIR, "steel_roughness.png"), W, W, rough)
    write_png(os.path.join(TEX_DIR, "steel_normal.png"), W, W, height_to_normal(hmap, W, W, 3.0))

    # --- B. Illuminated Habitat / Command Window Facade ---
    walb = bytearray(W * W * 4)
    wemi = bytearray(W * W * 4)
    whmap = [0.0] * (W * W)
    cell_w, cell_h = 16, 16
    for y in range(W):
        cy = y // cell_h
        ly = y % cell_h
        for x in range(W):
            cx = x // cell_w
            lx = x % cell_w
            is_win = (3 <= lx <= 12) and (3 <= ly <= 11)
            rnd = hash2(cx, cy, 901)
            rnd2 = hash2(cx, cy, 405)

            i = (y * W + x) * 4
            if not is_win:
                # Structural exoskeleton steel mullions
                steel = 26 + (8 if (lx == 2 or lx == 13 or ly == 2) else 0)
                walb[i] = clamp8(steel * 0.85)
                walb[i + 1] = clamp8(steel * 0.95)
                walb[i + 2] = clamp8(steel * 1.15)
                walb[i + 3] = 255
                wemi[i] = wemi[i + 1] = wemi[i + 2] = 0
                wemi[i + 3] = 255
                whmap[y * W + x] = 0.85
            else:
                whmap[y * W + x] = 0.2
                # Dark glass reflection base
                walb[i] = 14
                walb[i + 1] = 20
                walb[i + 2] = 30
                walb[i + 3] = 255
                # ~58% lit windows: warm amber majority, occasional cyan/cool white
                if rnd < 0.44:
                    # Warm industrial amber apartment
                    bright = 0.55 + 0.45 * rnd2
                    grad = 1.0 - abs(ly - 7) * 0.06
                    walb[i] = clamp8(230 * bright)
                    walb[i + 1] = clamp8(155 * bright)
                    walb[i + 2] = clamp8(65 * bright)
                    wemi[i] = clamp8(255 * bright * grad)
                    wemi[i + 1] = clamp8(165 * bright * grad)
                    wemi[i + 2] = clamp8(55 * bright * grad)
                    wemi[i + 3] = 255
                elif rnd < 0.56:
                    # Cool cyan tech/office window
                    bright = 0.55 + 0.45 * rnd2
                    walb[i] = clamp8(80 * bright)
                    walb[i + 1] = clamp8(205 * bright)
                    walb[i + 2] = clamp8(245 * bright)
                    wemi[i] = clamp8(50 * bright)
                    wemi[i + 1] = clamp8(215 * bright)
                    wemi[i + 2] = clamp8(255 * bright)
                    wemi[i + 3] = 255
                else:
                    wemi[i] = wemi[i + 1] = wemi[i + 2] = 0
                    wemi[i + 3] = 255

    write_png(os.path.join(TEX_DIR, "windows_albedo.png"), W, W, walb)
    write_png(os.path.join(TEX_DIR, "windows_emissive.png"), W, W, wemi)
    write_png(os.path.join(TEX_DIR, "windows_normal.png"), W, W, height_to_normal(whmap, W, W, 2.5))

    # --- C. Industrial Deck / Foundry Floor Plating ---
    dalb = bytearray(W * W * 4)
    demi = bytearray(W * W * 4)
    dhmap = [0.0] * (W * W)
    for y in range(W):
        for x in range(W):
            px, py = x % 32, y % 32
            major = (x % 128 < 3) or (y % 128 < 3)
            minor = (px == 0) or (py == 0)
            grate = ((x % 8 < 2) and (y % 8 < 2))
            n = value_noise(x, y, 18.0, 77) * 14.0
            base = 28.0 + n
            hval = 0.5
            er, eg, eb = 0, 0, 0

            if major:
                base = 14.0
                hval = 0.1
            elif minor:
                base = 20.0
                hval = 0.25
            elif grate:
                base -= 5.0
                hval = 0.35

            # Subtle embedded amber deck guide dots at tile intersections
            if (x % 128 in (6, 7)) and (y % 128 in (6, 7)):
                er, eg, eb = 240, 145, 35
                base = 180.0

            i = (y * W + x) * 4
            dalb[i] = clamp8(base * 0.88)
            dalb[i + 1] = clamp8(base * 0.96)
            dalb[i + 2] = clamp8(base * 1.12)
            dalb[i + 3] = 255
            demi[i] = er
            demi[i + 1] = eg
            demi[i + 2] = eb
            demi[i + 3] = 255
            dhmap[y * W + x] = hval

    write_png(os.path.join(TEX_DIR, "deck_albedo.png"), W, W, dalb)
    write_png(os.path.join(TEX_DIR, "deck_emissive.png"), W, W, demi)
    write_png(os.path.join(TEX_DIR, "deck_normal.png"), W, W, height_to_normal(dhmap, W, W, 3.0))

    # --- D. Stratified Cavern Basalt Rock ---
    ralb = bytearray(W * W * 4)
    rhmap = [0.0] * (W * W)
    for y in range(W):
        for x in range(W):
            n1 = value_noise(x, y * 2.2, 24.0, 303)
            n2 = value_noise(x, y, 8.0, 509)
            strata = math.sin((y / 14.0) + n1 * 4.0) * 0.5 + 0.5
            hval = n1 * 0.55 + n2 * 0.25 + strata * 0.20
            base = 16.0 + hval * 28.0
            i = (y * W + x) * 4
            ralb[i] = clamp8(base * 0.82)
            ralb[i + 1] = clamp8(base * 0.94)
            ralb[i + 2] = clamp8(base * 1.18)
            ralb[i + 3] = 255
            rhmap[y * W + x] = hval

    write_png(os.path.join(TEX_DIR, "rock_albedo.png"), W, W, ralb)
    write_png(os.path.join(TEX_DIR, "rock_normal.png"), W, W, height_to_normal(rhmap, W, W, 4.5))

    # --- E. App Launcher Icon (192x192 PNG + Background) ---
    IW = 192
    icon_fg = bytearray(IW * IW * 4)
    icon_bg = bytearray(IW * IW * 4)
    cx_i, cy_i = IW / 2.0, IW / 2.0
    for y in range(IW):
        for x in range(IW):
            dx = (x - cx_i) / (IW * 0.5)
            dy = (y - cy_i) / (IW * 0.5)
            dist = math.sqrt(dx * dx + dy * dy)
            i = (y * IW + x) * 4
            # Deep obsidian radial gradient background
            bg_v = max(0.0, 1.0 - dist * 0.65)
            icon_bg[i] = clamp8(12 + bg_v * 14)
            icon_bg[i + 1] = clamp8(16 + bg_v * 20)
            icon_bg[i + 2] = clamp8(26 + bg_v * 28)
            icon_bg[i + 3] = 255

            # Geometric crimson GRIDLOCK citadel pyramid emblem
            r, g, b, a = icon_bg[i], icon_bg[i + 1], icon_bg[i + 2], 255
            # Outer red triangle frame
            ny = (y - 38.0) / 116.0
            if 0.0 <= ny <= 1.0:
                half_w = ny * 68.0
                adx = abs(x - cx_i)
                if adx <= half_w:
                    edge = (half_w - adx < 12.0) or (ny > 0.88)
                    center_spire = (adx < 7.0 and ny > 0.16)
                    side_spires = (abs(adx - 20.0) < 5.0 and ny > 0.45)
                    if edge:
                        r, g, b = 232, 42, 48
                    elif center_spire:
                        # Cyan core beam inside crimson citadel
                        r, g, b = 0, 216, 255
                    elif side_spires:
                        r, g, b = 245, 158, 11
            # Hex border ring
            if 0.84 <= dist <= 0.90:
                r, g, b = 55, 74, 98
            icon_fg[i] = r
            icon_fg[i + 1] = g
            icon_fg[i + 2] = b
            icon_fg[i + 3] = a

    write_png(os.path.join(ICO_DIR, "app_icon.png"), IW, IW, icon_fg)
    write_png(os.path.join(ICO_DIR, "app_icon_bg.png"), IW, IW, icon_bg)
    print("  -> PBR textures and app icons written.")


# =============================================================================
# 3. CUSTOM SVG VECTOR ICONS (Zero Emoji!)
# =============================================================================
def generate_svg_icons():
    print("Generating custom vector SVG tactical icons...")
    icons = {
        "app_icon.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
  <rect width="128" height="128" rx="22" fill="#0B1018"/>
  <rect x="6" y="6" width="116" height="116" rx="18" fill="none" stroke="#2A3648" stroke-width="3"/>
  <polygon points="64,18 110,102 18,102" fill="none" stroke="#EF4444" stroke-width="9" stroke-linejoin="miter"/>
  <rect x="60" y="38" width="8" height="58" fill="#00D8FF"/>
  <rect x="44" y="62" width="6" height="34" fill="#F59E0B"/>
  <rect x="78" y="62" width="6" height="34" fill="#F59E0B"/>
</svg>""",
        "icon_credits.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#F59E0B" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <polygon points="12,2 21,7 21,17 12,22 3,17 3,7"/>
  <path d="M12 6v12M15 9.5c0-1.1-1.3-2-3-2s-3 .9-3 2 1.3 2 3 2 3 .9 3 2-1.3 2-3 2-3-.9-3-2"/>
</svg>""",
        "icon_power.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="#00D8FF">
  <polygon points="13,2 4,14 11,14 10,22 20,10 13,10"/>
</svg>""",
        "icon_water.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="#2E8CFF">
  <path d="M12 2.5C12 2.5 5 10.2 5 14.8C5 18.8 8.1 21.5 12 21.5C15.9 21.5 19 18.8 19 14.8C19 10.2 12 2.5 12 2.5Z"/>
</svg>""",
        "icon_food.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#10B981" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M12 21V9"/>
  <path d="M12 13C12 8 16.5 4.5 21 4.5C21 9.5 17.5 13 12 13Z" fill="#10B981" fill-opacity="0.3"/>
  <path d="M12 16C12 11.5 7.5 8 3 8C3 12.5 6.5 16 12 16Z" fill="#10B981" fill-opacity="0.3"/>
</svg>""",
        "icon_minerals.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#94A3B8" stroke-width="2" stroke-linejoin="round">
  <polygon points="12,2 20,8 17,20 7,20 4,8" fill="#94A3B8" fill-opacity="0.22"/>
  <polyline points="12,2 12,20"/>
  <polyline points="4,8 20,8"/>
</svg>""",
        "icon_population.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#E2E8F0" stroke-width="2" stroke-linecap="round">
  <circle cx="9" cy="8" r="3.2"/>
  <path d="M3 20c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5"/>
  <circle cx="16.5" cy="9.5" r="2.3"/>
  <path d="M16.5 14.5c2.5 0 4.5 1.8 4.5 4.5"/>
</svg>""",
        "icon_build.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#E2E8F0" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M3 21h18M5 21V9l7-5 7 5v12M9 21v-6h6v6"/>
</svg>""",
        "icon_research.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#E2E8F0" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M9 3h6M10 3v6l-5 9a2 2 0 0 0 1.7 3h10.6a2 2 0 0 0 1.7-3l-5-9V3"/>
  <line x1="7.5" y1="15" x2="16.5" y2="15"/>
</svg>""",
        "icon_manage.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#E2E8F0" stroke-width="2" stroke-linecap="round">
  <rect x="3" y="4" width="18" height="4" rx="1"/>
  <rect x="3" y="10" width="12" height="4" rx="1"/>
  <rect x="3" y="16" width="15" height="4" rx="1"/>
</svg>""",
        "icon_sectors.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#E2E8F0" stroke-width="2" stroke-linejoin="round">
  <polygon points="12,2 21,7 21,17 12,22 3,17 3,7"/>
  <circle cx="12" cy="12" r="3" fill="#00D8FF" stroke="none"/>
</svg>""",
        "icon_settings.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#E2E8F0" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <circle cx="12" cy="12" r="3.5"/>
  <path d="M12 2v3M12 19v3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M2 12h3M19 12h3M4.9 19.1L7 17M17 7l2.1-2.1"/>
</svg>""",
        "icon_recenter.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#00D8FF" stroke-width="2" stroke-linecap="round">
  <circle cx="12" cy="12" r="6"/>
  <circle cx="12" cy="12" r="1.8" fill="#00D8FF"/>
  <path d="M12 2v3M12 19v3M2 12h3M19 12h3"/>
</svg>""",
        "icon_pause.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="#E2E8F0">
  <rect x="6" y="4" width="4" height="16" rx="1"/>
  <rect x="14" y="4" width="4" height="16" rx="1"/>
</svg>""",
        "icon_play.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="#E2E8F0">
  <polygon points="6,4 20,12 6,20"/>
</svg>""",
        "icon_fast.svg": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="#E2E8F0">
  <polygon points="3,5 12,12 3,19"/>
  <polygon points="12,5 21,12 12,19"/>
</svg>""",
    }
    for name, svg in icons.items():
        with open(os.path.join(ICO_DIR, name), "w", encoding="utf-8") as f:
            f.write(svg)
    print(f"  -> Wrote {len(icons)} custom SVG icons.")


# =============================================================================
# 4. MULTI-MATERIAL glTF 2.0 (.glb) MESH BUILDER
# =============================================================================
class MeshBuilder:
    def __init__(self):
        # material_name -> {pos:[], norm:[], uv:[], idx:[]}
        self.parts = {}
        self.materials = {}

    def add_material(self, name, base_color, metallic=0.7, roughness=0.4, emissive=(0.0, 0.0, 0.0)):
        self.materials[name] = {
            "baseColorFactor": list(base_color),
            "metallicFactor": float(metallic),
            "roughnessFactor": float(roughness),
            "emissiveFactor": list(emissive),
        }

    def _part(self, mat):
        if mat not in self.parts:
            self.parts[mat] = {"pos": [], "norm": [], "uv": [], "idx": []}
        return self.parts[mat]

    def add_quad(self, mat, p0, p1, p2, p3, uv_scale=(1.0, 1.0)):
        # Compute flat face normal
        ux, uy, uz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        vx, vy, vz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
        nx = uy * vz - uz * vy
        ny = uz * vx - ux * vz
        nz = ux * vy - uy * vx
        ln = math.sqrt(nx * nx + ny * ny + nz * nz)
        if ln < 1e-8:
            return
        nx, ny, nz = nx / ln, ny / ln, nz / ln

        part = self._part(mat)
        base = len(part["pos"]) // 3
        for p, (u, v) in zip((p0, p1, p2, p3), ((0, 0), (uv_scale[0], 0), (uv_scale[0], uv_scale[1]), (0, uv_scale[1]))):
            part["pos"].extend(p)
            part["norm"].extend((nx, ny, nz))
            part["uv"].extend((u, v))
        part["idx"].extend((base, base + 1, base + 2, base, base + 2, base + 3))

    def add_tri(self, mat, p0, p1, p2):
        ux, uy, uz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        vx, vy, vz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
        nx = uy * vz - uz * vy
        ny = uz * vx - ux * vz
        nz = ux * vy - uy * vx
        ln = math.sqrt(nx * nx + ny * ny + nz * nz)
        if ln < 1e-8:
            return
        nx, ny, nz = nx / ln, ny / ln, nz / ln

        part = self._part(mat)
        base = len(part["pos"]) // 3
        for p, uv in zip((p0, p1, p2), ((0, 0), (1, 0), (0.5, 1))):
            part["pos"].extend(p)
            part["norm"].extend((nx, ny, nz))
            part["uv"].extend(uv)
        part["idx"].extend((base, base + 1, base + 2))

    def add_box(self, mat, cx, cy, cz, sx, sy, sz, rot_y=0.0, top_mat=None, uv_tile=1.0):
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        ca, sa = math.cos(rot_y), math.sin(rot_y)

        def xf(x, y, z):
            rx = x * ca + z * sa + cx
            rz = -x * sa + z * ca + cz
            return (rx, y + cy, rz)

        # 8 corners
        v000 = xf(-hx, -hy, -hz)
        v100 = xf(hx, -hy, -hz)
        v110 = xf(hx, hy, -hz)
        v010 = xf(-hx, hy, -hz)
        v001 = xf(-hx, -hy, hz)
        v101 = xf(hx, -hy, hz)
        v111 = xf(hx, hy, hz)
        v011 = xf(-hx, hy, hz)

        tm = top_mat if top_mat else mat
        self.add_quad(mat, v001, v101, v111, v011, (sx * uv_tile, sy * uv_tile))  # +Z
        self.add_quad(mat, v100, v000, v010, v110, (sx * uv_tile, sy * uv_tile))  # -Z
        self.add_quad(mat, v101, v100, v110, v111, (sz * uv_tile, sy * uv_tile))  # +X
        self.add_quad(mat, v000, v001, v011, v010, (sz * uv_tile, sy * uv_tile))  # -X
        self.add_quad(tm, v011, v111, v110, v010, (sx * uv_tile, sz * uv_tile))   # +Y
        self.add_quad(tm, v000, v100, v101, v001, (sx * uv_tile, sz * uv_tile))   # -Y

    def add_prism(self, mat, cx, y0, y1, cz, r_bot, r_top, sides=8, rot_y=0.0, top_mat=None):
        tm = top_mat if top_mat else mat
        bot = []
        top = []
        for i in range(sides):
            a = rot_y + (2.0 * math.pi * i) / sides
            ca, sa = math.cos(a), math.sin(a)
            bot.append((cx + r_bot * ca, y0, cz + r_bot * sa))
            top.append((cx + r_top * ca, y1, cz + r_top * sa))
        for i in range(sides):
            j = (i + 1) % sides
            self.add_quad(mat, bot[j], bot[i], top[i], top[j], (1.0, max(0.5, (y1 - y0) * 0.5)))
        # Top cap
        tc = (cx, y1, cz)
        bc = (cx, y0, cz)
        for i in range(sides):
            j = (i + 1) % sides
            if r_top > 1e-4:
                self.add_tri(tm, tc, top[j], top[i])
            if r_bot > 1e-4:
                self.add_tri(tm, bc, bot[i], bot[j])

    def add_dome(self, mat, cx, y0, cz, radius, height, segs=12, rings=5):
        ring_pts = []
        for r in range(rings + 1):
            phi = (math.pi * 0.5) * (r / rings)
            ry = y0 + math.sin(phi) * height
            rr = math.cos(phi) * radius
            pts = []
            for s in range(segs):
                th = (2.0 * math.pi * s) / segs
                pts.append((cx + math.cos(th) * rr, ry, cz + math.sin(th) * rr))
            ring_pts.append(pts)
        for r in range(rings):
            for s in range(segs):
                sn = (s + 1) % segs
                p0 = ring_pts[r][s]
                p1 = ring_pts[r][sn]
                p2 = ring_pts[r + 1][sn]
                p3 = ring_pts[r + 1][s]
                if r == rings - 1:
                    self.add_tri(mat, p1, p0, p2)
                else:
                    self.add_quad(mat, p1, p0, p3, p2)

    def add_sloped_buttress(self, mat, angle, r_inner, r_outer, y0, y1, width):
        # Tapered radial flying buttress
        ca, sa = math.cos(angle), math.sin(angle)
        tx, tz = -sa * (width * 0.5), ca * (width * 0.5)

        b_in_l = (ca * r_inner - tx, y0, sa * r_inner - tz)
        b_in_r = (ca * r_inner + tx, y0, sa * r_inner + tz)
        b_out_l = (ca * r_outer - tx, y0, sa * r_outer - tz)
        b_out_r = (ca * r_outer + tx, y0, sa * r_outer + tz)

        t_in_l = (ca * r_inner - tx * 0.7, y1, sa * r_inner - tz * 0.7)
        t_in_r = (ca * r_inner + tx * 0.7, y1, sa * r_inner + tz * 0.7)
        t_out_l = (ca * (r_inner + (r_outer - r_inner) * 0.35) - tx * 0.7, y1, sa * (r_inner + (r_outer - r_inner) * 0.35) - tz * 0.7)
        t_out_r = (ca * (r_inner + (r_outer - r_inner) * 0.35) + tx * 0.7, y1, sa * (r_inner + (r_outer - r_inner) * 0.35) + tz * 0.7)

        self.add_quad(mat, b_out_l, b_out_r, t_out_r, t_out_l)  # sloped front
        self.add_quad(mat, b_in_r, b_in_l, t_in_l, t_in_r)      # back
        self.add_quad(mat, b_in_l, b_out_l, t_out_l, t_in_l)    # left
        self.add_quad(mat, b_out_r, b_in_r, t_in_r, t_out_r)    # right
        self.add_quad(mat, t_out_l, t_out_r, t_in_r, t_in_l)    # top

    def export_glb(self, path, name="Asset"):
        mat_names = list(self.parts.keys())
        gltf_materials = []
        for mname in mat_names:
            m = self.materials[mname]
            md = {
                "name": mname,
                "pbrMetallicRoughness": {
                    "baseColorFactor": m["baseColorFactor"],
                    "metallicFactor": m["metallicFactor"],
                    "roughnessFactor": m["roughnessFactor"],
                },
                "doubleSided": False,
            }
            if any(c > 0.0 for c in m["emissiveFactor"]):
                md["emissiveFactor"] = m["emissiveFactor"]
            gltf_materials.append(md)

        bin_data = bytearray()
        buffer_views = []
        accessors = []
        primitives = []

        def add_view(raw_bytes, target):
            while len(bin_data) % 4 != 0:
                bin_data.append(0)
            offset = len(bin_data)
            bin_data.extend(raw_bytes)
            idx = len(buffer_views)
            buffer_views.append({
                "buffer": 0,
                "byteOffset": offset,
                "byteLength": len(raw_bytes),
                "target": target,
            })
            return idx

        for mat_i, mname in enumerate(mat_names):
            part = self.parts[mname]
            if not part["idx"]:
                continue
            pos = part["pos"]
            norm = part["norm"]
            uv = part["uv"]
            indices = part["idx"]

            # Pack floats
            pos_bytes = struct.pack(f"<{len(pos)}f", *pos)
            norm_bytes = struct.pack(f"<{len(norm)}f", *norm)
            uv_bytes = struct.pack(f"<{len(uv)}f", *uv)
            idx_bytes = struct.pack(f"<{len(indices)}I", *indices)

            bv_pos = add_view(pos_bytes, 34962)
            bv_norm = add_view(norm_bytes, 34962)
            bv_uv = add_view(uv_bytes, 34962)
            bv_idx = add_view(idx_bytes, 34963)

            xs = pos[0::3]
            ys = pos[1::3]
            zs = pos[2::3]
            acc_pos = len(accessors)
            accessors.append({
                "bufferView": bv_pos,
                "componentType": 5126,
                "count": len(pos) // 3,
                "type": "VEC3",
                "min": [min(xs), min(ys), min(zs)],
                "max": [max(xs), max(ys), max(zs)],
            })
            acc_norm = len(accessors)
            accessors.append({
                "bufferView": bv_norm,
                "componentType": 5126,
                "count": len(norm) // 3,
                "type": "VEC3",
            })
            acc_uv = len(accessors)
            accessors.append({
                "bufferView": bv_uv,
                "componentType": 5126,
                "count": len(uv) // 2,
                "type": "VEC2",
            })
            acc_idx = len(accessors)
            accessors.append({
                "bufferView": bv_idx,
                "componentType": 5125,
                "count": len(indices),
                "type": "SCALAR",
            })

            primitives.append({
                "attributes": {
                    "POSITION": acc_pos,
                    "NORMAL": acc_norm,
                    "TEXCOORD_0": acc_uv,
                },
                "indices": acc_idx,
                "material": mat_i,
            })

        while len(bin_data) % 4 != 0:
            bin_data.append(0)

        gltf = {
            "asset": {"version": "2.0", "generator": "GRIDLOCK Procedural Builder"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"name": name, "mesh": 0}],
            "meshes": [{"name": name, "primitives": primitives}],
            "materials": gltf_materials,
            "bufferViews": buffer_views,
            "accessors": accessors,
            "buffers": [{"byteLength": len(bin_data)}],
        }

        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(json_bytes) % 4 != 0:
            json_bytes += b" "

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
        header = struct.pack("<III", 0x46546C67, 2, total_len)
        chunk_json = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
        chunk_bin = struct.pack("<II", len(bin_data), 0x004E4942) + bytes(bin_data)

        with open(path, "wb") as f:
            f.write(header + chunk_json + chunk_bin)


def register_common_materials(mb):
    mb.add_material("steel_dark", (0.10, 0.13, 0.18, 1.0), metallic=0.82, roughness=0.38)
    mb.add_material("steel_mid", (0.17, 0.22, 0.29, 1.0), metallic=0.78, roughness=0.34)
    mb.add_material("steel_trim", (0.28, 0.35, 0.44, 1.0), metallic=0.88, roughness=0.28)
    mb.add_material("concrete", (0.13, 0.15, 0.18, 1.0), metallic=0.08, roughness=0.85)
    mb.add_material("glass_dark", (0.05, 0.09, 0.14, 1.0), metallic=0.25, roughness=0.10)
    mb.add_material("windows_lit", (0.15, 0.18, 0.24, 1.0), metallic=0.2, roughness=0.18, emissive=(0.95, 0.62, 0.22))
    mb.add_material("emissive_cyan", (0.05, 0.85, 1.0, 1.0), metallic=0.1, roughness=0.15, emissive=(0.0, 0.88, 1.0))
    mb.add_material("emissive_blue", (0.18, 0.55, 1.0, 1.0), metallic=0.1, roughness=0.15, emissive=(0.15, 0.55, 1.0))
    mb.add_material("emissive_amber", (1.0, 0.64, 0.12, 1.0), metallic=0.1, roughness=0.20, emissive=(1.0, 0.62, 0.10))
    mb.add_material("emissive_emerald", (0.12, 0.90, 0.55, 1.0), metallic=0.1, roughness=0.20, emissive=(0.10, 0.85, 0.48))
    mb.add_material("emissive_red", (1.0, 0.22, 0.22, 1.0), metallic=0.1, roughness=0.20, emissive=(1.0, 0.18, 0.18))
    mb.add_material("rock_dark", (0.08, 0.10, 0.14, 1.0), metallic=0.05, roughness=0.92)


# =============================================================================
# 5. SIX SIGNATURE ARCHITECTURAL BUILDINGS + TRANSPORT POD + CAVERN PROPS
# =============================================================================
def build_central_command():
    mb = MeshBuilder()
    register_common_materials(mb)

    # Stepped octagonal armored plinth
    mb.add_prism("concrete", 0, 0.0, 0.65, 0, 3.8, 3.55, sides=8, rot_y=math.pi / 8)
    mb.add_prism("steel_dark", 0, 0.65, 1.35, 0, 3.3, 3.05, sides=8, rot_y=math.pi / 8)
    # Glowing cyan base conduit ring
    mb.add_prism("emissive_cyan", 0, 1.35, 1.50, 0, 3.10, 3.10, sides=8, rot_y=math.pi / 8)

    # Lower command citadel drum (lit windows band)
    mb.add_prism("windows_lit", 0, 1.50, 2.85, 0, 2.65, 2.55, sides=8, rot_y=math.pi / 8, top_mat="steel_dark")
    mb.add_prism("steel_mid", 0, 2.85, 3.35, 0, 2.80, 2.45, sides=8, rot_y=math.pi / 8)

    # 8 dramatic sloped flying buttresses around the citadel
    for i in range(8):
        ang = (2.0 * math.pi * i) / 8.0
        mb.add_sloped_buttress("steel_trim", ang, 1.65, 3.45, 0.65, 4.6, 0.34)
        # Amber accent marker near buttress foot
        ca, sa = math.cos(ang), math.sin(ang)
        mb.add_box("emissive_amber", ca * 3.35, 0.95, sa * 3.35, 0.18, 0.22, 0.18, rot_y=ang)

    # Central glowing cyan reactor energy core column
    mb.add_prism("emissive_cyan", 0, 3.2, 7.6, 0, 0.85, 0.72, sides=12)

    # 6 armored containment ribs encasing the energy column
    for i in range(6):
        ang = (2.0 * math.pi * i) / 6.0
        ca, sa = math.cos(ang), math.sin(ang)
        mb.add_box("steel_mid", ca * 1.15, 5.4, sa * 1.15, 0.24, 4.4, 0.42, rot_y=-ang)

    # Upper command crown deck + observation windows
    mb.add_prism("steel_dark", 0, 6.2, 6.65, 0, 2.05, 2.20, sides=8, rot_y=math.pi / 8)
    mb.add_prism("windows_lit", 0, 6.65, 7.35, 0, 2.05, 1.95, sides=8, rot_y=math.pi / 8, top_mat="steel_dark")
    mb.add_prism("steel_trim", 0, 7.35, 7.75, 0, 2.10, 1.45, sides=8, rot_y=math.pi / 8)

    # Crown emitter spire & red tactical beacon
    mb.add_prism("steel_mid", 0, 7.75, 9.2, 0, 0.42, 0.12, sides=6)
    mb.add_prism("emissive_cyan", 0, 7.75, 8.25, 0, 0.95, 0.65, sides=8)
    mb.add_box("emissive_red", 0, 9.35, 0, 0.22, 0.32, 0.22)

    # Four flanking rooftop comms needles
    for i in range(4):
        ang = math.pi * 0.25 + i * math.pi * 0.5
        mb.add_prism("steel_trim", math.cos(ang) * 1.55, 7.65, 8.95, math.sin(ang) * 1.55, 0.08, 0.03, sides=4)

    mb.export_glb(os.path.join(MOD_DIR, "central_command.glb"), "CentralCommand")


def build_power_generator():
    mb = MeshBuilder()
    register_common_materials(mb)

    # Heavy armored foundation deck
    mb.add_box("concrete", 0, 0.28, 0, 4.4, 0.56, 4.0)
    mb.add_box("steel_dark", 0, 0.72, 0, 4.0, 0.32, 3.6)

    # Main turbine hall body
    mb.add_box("steel_mid", -0.35, 1.75, 0, 2.7, 1.75, 2.8)
    # Lit control room strip on front
    mb.add_box("windows_lit", -0.35, 1.65, 1.42, 1.9, 0.65, 0.08)

    # Three glowing cyan plasma containment coils on the roof/side
    for ix in (-1.1, -0.35, 0.4):
        mb.add_prism("emissive_cyan", ix, 2.62, 3.85, 0.0, 0.32, 0.32, sides=10)
        # Containment rings around each coil
        for ry in (2.85, 3.25, 3.65):
            mb.add_prism("steel_trim", ix, ry, ry + 0.12, 0.0, 0.42, 0.42, sides=10)
        # Top cap
        mb.add_prism("steel_dark", ix, 3.85, 4.05, 0.0, 0.38, 0.22, sides=10)

    # Twin heavy industrial exhaust stacks on +X side
    for iz in (-0.85, 0.85):
        mb.add_prism("steel_dark", 1.45, 0.85, 4.75, iz, 0.46, 0.34, sides=8)
        mb.add_prism("emissive_amber", 1.45, 4.25, 4.45, iz, 0.40, 0.40, sides=8)
        mb.add_prism("steel_trim", 1.45, 4.65, 4.95, iz, 0.40, 0.44, sides=8)

    # Side radiator cooling fins
    for iz in (-1.1, -0.55, 0.0, 0.55, 1.1):
        mb.add_box("steel_trim", -1.85, 1.65, iz, 0.35, 1.45, 0.18)

    # Glowing amber hazard strips on foundation
    mb.add_box("emissive_amber", 0, 0.58, 1.96, 3.2, 0.08, 0.08)
    mb.add_box("emissive_amber", 0, 0.58, -1.96, 3.2, 0.08, 0.08)

    mb.export_glb(os.path.join(MOD_DIR, "power_generator.glb"), "PowerGenerator")


def build_water_extractor():
    mb = MeshBuilder()
    register_common_materials(mb)

    # Armored drill pad
    mb.add_prism("concrete", 0, 0.0, 0.50, 0, 2.55, 2.40, sides=8, rot_y=math.pi / 8)
    mb.add_prism("steel_dark", 0, 0.50, 0.82, 0, 2.25, 2.10, sides=8, rot_y=math.pi / 8)

    # Central deep-bore drill head & glowing electric-blue extraction shaft
    mb.add_prism("emissive_blue", 0, 0.80, 4.35, 0, 0.28, 0.24, sides=10)
    mb.add_prism("steel_trim", 0, 0.80, 1.45, 0, 0.82, 0.65, sides=8)

    # 4 inclined derrick truss legs meeting at crown
    for i in range(4):
        ang = math.pi * 0.25 + i * math.pi * 0.5
        mb.add_sloped_buttress("steel_mid", ang, 0.48, 1.55, 0.80, 4.85, 0.22)

    # Top crown derrick housing + blue beacon
    mb.add_box("steel_dark", 0, 4.95, 0, 1.15, 0.48, 1.15)
    mb.add_prism("emissive_blue", 0, 5.20, 5.55, 0, 0.34, 0.18, sides=8)

    # Twin pressurized water cistern silos
    for sx in (-1.35, 1.35):
        mb.add_prism("steel_mid", sx, 0.82, 3.15, 0.75, 0.58, 0.58, sides=10)
        mb.add_dome("steel_trim", sx, 3.15, 0.75, 0.58, 0.35, segs=10, rings=4)
        # Vertical glowing blue fluid gauge strip
        mb.add_box("emissive_blue", sx, 2.0, 1.34, 0.14, 1.65, 0.08)
        # Connecting pipe to drill core
        mb.add_box("steel_trim", sx * 0.5, 2.6, 0.35, abs(sx), 0.18, 0.18)

    # Pump control house
    mb.add_box("steel_dark", 0, 1.45, -1.25, 1.65, 1.25, 0.95)
    mb.add_box("windows_lit", 0, 1.55, -1.74, 1.2, 0.45, 0.06)

    mb.export_glb(os.path.join(MOD_DIR, "water_extractor.glb"), "WaterExtractor")


def build_filtration_plant():
    mb = MeshBuilder()
    register_common_materials(mb)

    # Stepped rectangular industrial platform
    mb.add_box("concrete", 0, 0.25, 0, 4.4, 0.50, 3.8)
    mb.add_box("steel_dark", 0, 0.62, 0, 4.0, 0.24, 3.4)

    # Twin geodesic purification domes with glowing cyan/blue treatment basins
    for sx in (-1.05, 1.05):
        mb.add_prism("steel_mid", sx, 0.74, 1.55, 0.15, 0.96, 0.92, sides=12)
        mb.add_prism("emissive_cyan", sx, 1.55, 1.72, 0.15, 0.94, 0.94, sides=12)
        mb.add_dome("emissive_blue", sx, 1.72, 0.15, 0.84, 0.95, segs=12, rings=5)
        # Armored structural arch ribs over each dome
        for k in range(3):
            a = k * math.pi / 3.0
            mb.add_box("steel_trim", sx, 2.15, 0.15, 1.78, 0.12, 0.12, rot_y=a)
        mb.add_prism("steel_trim", sx, 2.62, 2.92, 0.15, 0.22, 0.14, sides=8)

    # Overhead catwalk & transfer pipe connecting the two domes
    mb.add_box("steel_trim", 0, 2.25, 0.15, 2.1, 0.22, 0.42)
    mb.add_box("emissive_cyan", 0, 2.25, 0.37, 1.6, 0.08, 0.06)

    # Rear chemical/filtration control building
    mb.add_box("steel_mid", 0, 1.65, -1.15, 3.1, 1.80, 0.95)
    mb.add_box("windows_lit", 0, 1.85, -0.66, 2.3, 0.55, 0.06)
    mb.add_box("windows_lit", 0, 1.85, -1.64, 2.3, 0.55, 0.06)

    mb.export_glb(os.path.join(MOD_DIR, "filtration_plant.glb"), "FiltrationPlant")


def build_food_hydroponics():
    mb = MeshBuilder()
    register_common_materials(mb)

    # Industrial concrete + steel terrace base
    mb.add_box("concrete", 0, 0.25, 0, 4.5, 0.50, 4.1)
    mb.add_box("steel_dark", 0, 0.62, 0, 4.1, 0.24, 3.7)

    # Three vaulted hydroponic bio-bays with glowing emerald + warm amber grow interiors
    for idx, iz in enumerate((-1.05, 0.0, 1.05)):
        bay_h = 1.45 if idx != 1 else 1.85
        # Glowing interior vertical farm core
        mb.add_box("emissive_emerald", 0, 0.74 + bay_h * 0.45, iz, 3.1, bay_h * 0.85, 0.68)
        # Warm grow-lamp roof ridge
        mb.add_box("emissive_amber", 0, 0.74 + bay_h * 0.92, iz, 2.9, 0.12, 0.28)
        # Heavy arched gunmetal frame ribs over each bay
        for ix in (-1.55, -0.8, 0.0, 0.8, 1.55):
            mb.add_box("steel_trim", ix, 0.74 + bay_h * 0.5, iz, 0.16, bay_h + 0.18, 0.86)
            mb.add_box("steel_mid", ix, 0.74 + bay_h + 0.06, iz, 0.20, 0.14, 0.92)

    # End climate-control & nutrient tower
    mb.add_box("steel_mid", -1.78, 1.85, 0, 0.75, 2.25, 3.2)
    mb.add_box("windows_lit", -2.17, 2.05, 0, 0.06, 0.65, 2.1)
    # Nutrient water tank
    mb.add_prism("steel_trim", 1.75, 0.74, 2.55, 0, 0.48, 0.48, sides=8)
    mb.add_box("emissive_emerald", 2.24, 1.65, 0, 0.06, 1.2, 0.14)

    mb.export_glb(os.path.join(MOD_DIR, "food_hydroponics.glb"), "FoodHydroponics")


def build_residential_block():
    mb = MeshBuilder()
    register_common_materials(mb)

    # Stepped brutalist plaza foundation
    mb.add_box("concrete", 0, 0.28, 0, 4.2, 0.56, 4.2)
    mb.add_box("steel_dark", 0, 0.72, 0, 3.8, 0.32, 3.8)
    mb.add_box("emissive_amber", 0, 0.90, 1.88, 2.2, 0.08, 0.08)

    # Main tall habitat tower (offset for strong asymmetric silhouette)
    mb.add_box("windows_lit", -0.55, 3.15, -0.35, 2.0, 4.6, 2.1, top_mat="steel_dark")
    # Vertical structural exoskeleton columns on main tower
    for ox in (-1.58, -0.55, 0.48):
        for oz in (-1.42, 0.72):
            mb.add_box("steel_mid", ox, 3.15, oz, 0.22, 4.85, 0.22)
    # Mid-level mechanical band
    mb.add_box("steel_trim", -0.55, 3.35, -0.35, 2.28, 0.34, 2.38)
    # Rooftop penthouse & comms
    mb.add_box("steel_dark", -0.55, 5.75, -0.35, 1.55, 0.65, 1.65)
    mb.add_prism("steel_trim", -0.95, 6.05, 7.25, -0.65, 0.08, 0.03, sides=4)
    mb.add_box("emissive_red", -0.95, 7.30, -0.65, 0.14, 0.14, 0.14)

    # Secondary stepped habitat wing
    mb.add_box("windows_lit", 0.95, 2.35, 0.55, 1.55, 3.0, 1.65, top_mat="steel_dark")
    mb.add_box("steel_trim", 0.95, 3.95, 0.55, 1.72, 0.26, 1.82)
    # Skybridge linking the two towers
    mb.add_box("steel_mid", 0.25, 2.85, 0.15, 1.15, 0.48, 0.72)
    mb.add_box("emissive_amber", 0.25, 2.85, 0.53, 0.85, 0.16, 0.05)

    mb.export_glb(os.path.join(MOD_DIR, "residential_block.glb"), "ResidentialBlock")


def build_transport_pod():
    mb = MeshBuilder()
    register_common_materials(mb)
    # Sleek angular mag-lev shuttle pod
    mb.add_box("steel_mid", 0, 0.18, 0, 0.55, 0.28, 1.25)
    mb.add_box("steel_trim", 0, 0.34, -0.05, 0.42, 0.14, 0.82)
    mb.add_box("emissive_amber", 0, 0.18, 0.64, 0.42, 0.10, 0.06)   # headlights
    mb.add_box("emissive_cyan", 0, 0.18, -0.64, 0.38, 0.12, 0.08)   # cyan thruster
    mb.export_glb(os.path.join(MOD_DIR, "transport_pod.glb"), "TransportPod")


def build_cavern_pillar():
    mb = MeshBuilder()
    register_common_materials(mb)
    # Monumental subterranean structural support column with industrial ribbing
    mb.add_prism("rock_dark", 0, 0.0, 26.0, 0, 3.6, 2.9, sides=7)
    for ry in (3.0, 8.5, 14.0, 19.5):
        mb.add_prism("steel_dark", 0, ry, ry + 1.1, 0, 3.55, 3.55, sides=7)
        mb.add_prism("emissive_amber", 0, ry + 0.45, ry + 0.65, 0, 3.62, 3.62, sides=7)
    mb.export_glb(os.path.join(MOD_DIR, "cavern_pillar.glb"), "CavernPillar")


def build_all():
    generate_textures()
    generate_svg_icons()
    print("Generating high-detail multi-part .glb 3D models...")
    build_central_command()
    build_power_generator()
    build_water_extractor()
    build_filtration_plant()
    build_food_hydroponics()
    build_residential_block()
    build_transport_pod()
    build_cavern_pillar()
    print("ALL GRIDLOCK ASSETS GENERATED SUCCESSFULLY.")


if __name__ == "__main__":
    build_all()
