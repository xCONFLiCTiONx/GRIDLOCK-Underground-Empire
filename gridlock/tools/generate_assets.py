"""
GRIDLOCK — UNDERGROUND EMPIRE (2.0 FULL OVERHAUL)
Clean-Slate Procedural 512x512 PBR Textures, Gothic-Cyberpunk glTF 2.0 (.glb) Models,
Vector HUD Icons, and Custom Godot 4 Shaders.
Zero external dependencies (Python stdlib only).
"""

import json
import math
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(ROOT, "assets", "textures")
MOD_DIR = os.path.join(ROOT, "assets", "models")
ICO_DIR = os.path.join(ROOT, "assets", "icons")
SHD_DIR = os.path.join(ROOT, "assets", "shaders")

for d in (TEX_DIR, MOD_DIR, ICO_DIR, SHD_DIR):
    os.makedirs(d, exist_ok=True)


# =============================================================================
# 1. PNG & NOISE HELPERS
# =============================================================================
def write_png(path, width, height, rgba_bytes):
    def chunk(tag, data):
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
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
    return 0 if v < 0 else (255 if v > 255 else int(v))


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


def height_to_normal(height_map, w, h, strength=2.8):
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
# 2. CLEAN-SLATE PBR TEXTURES (OBSIDIAN / CRIMSON / MOLTEN GOLD PALETTE)
# =============================================================================
def generate_textures():
    print("Generating new 256x256/512x512 Gothic-Cyberpunk PBR textures...")
    W = 256

    # --- A. Obsidian Ribbed Armor Plating (Dark charcoal + warm bronze sheen) ---
    alb = bytearray(W * W * 4)
    rgh = bytearray(W * W * 4)
    hmap = [0.0] * (W * W)
    for y in range(W):
        for x in range(W):
            px, py = x % 64, y % 32
            rib = (py < 4) or (py == 16)
            seam = (px < 2) or (py == 0)
            bevel = (px == 2 or px == 63 or py == 4)
            bolt = (px in (7, 57)) and (py in (8, 24))
            grain = value_noise(x * 0.5, y * 3.0, 5.0, 41) * 12.0
            wear = value_noise(x, y, 20.0, 83) * 16.0
            pvar = (hash2(x // 64, y // 32, 19) - 0.5) * 14.0

            base = 34.0 + grain + pvar - wear * 0.45
            hval = 0.52 + grain * 0.004
            rv = 115.0 + wear * 1.6

            if seam:
                base *= 0.28
                hval = 0.08
                rv = 220.0
            elif rib:
                base += 11.0
                hval = 0.78
                rv = 85.0
            elif bevel:
                base += 16.0
                hval = 0.70
                rv = 72.0
            elif bolt:
                base += 26.0
                hval = 0.94
                rv = 64.0

            i = (y * W + x) * 4
            # Warm dark obsidian-gunmetal tint (NOT blue!)
            alb[i] = clamp8(base * 1.05)
            alb[i + 1] = clamp8(base * 0.97)
            alb[i + 2] = clamp8(base * 0.94)
            alb[i + 3] = 255
            rv8 = clamp8(rv)
            rgh[i] = rgh[i + 1] = rgh[i + 2] = rv8
            rgh[i + 3] = 255
            hmap[y * W + x] = hval

    write_png(os.path.join(TEX_DIR, "obsidian_albedo.png"), W, W, alb)
    write_png(os.path.join(TEX_DIR, "obsidian_roughness.png"), W, W, rgh)
    write_png(os.path.join(TEX_DIR, "obsidian_normal.png"), W, W, height_to_normal(hmap, W, W, 3.2))

    # --- B. Megacity Cyberpunk Window Facade (Warm gold, crimson neon, cyan tech) ---
    walb = bytearray(W * W * 4)
    wemi = bytearray(W * W * 4)
    whmap = [0.0] * (W * W)
    cw, ch = 12, 16
    for y in range(W):
        cy, ly = y // ch, y % ch
        for x in range(W):
            cx, lx = x // cw, x % cw
            is_win = (2 <= lx <= 9) and (3 <= ly <= 12)
            # Horizontal structural floor ledge every 4 floors
            is_ledge = (cy % 4 == 0) and (ly < 4)
            rnd = hash2(cx, cy, 733)
            rnd2 = hash2(cx, cy, 211)
            i = (y * W + x) * 4

            if is_ledge or not is_win:
                st = 28 if is_ledge else 20
                walb[i] = clamp8(st * 1.08)
                walb[i + 1] = clamp8(st * 0.98)
                walb[i + 2] = clamp8(st * 0.95)
                walb[i + 3] = 255
                wemi[i] = wemi[i + 1] = wemi[i + 2] = 0
                wemi[i + 3] = 255
                whmap[y * W + x] = 0.92 if is_ledge else 0.78
            else:
                whmap[y * W + x] = 0.18
                walb[i] = 14
                walb[i + 1] = 12
                walb[i + 2] = 16
                walb[i + 3] = 255
                bright = 0.62 + 0.38 * rnd2
                grad = 1.0 - abs(ly - 7.5) * 0.055
                if rnd < 0.42:
                    # Molten amber/gold habitat window
                    walb[i] = clamp8(245 * bright)
                    walb[i + 1] = clamp8(150 * bright)
                    walb[i + 2] = clamp8(48 * bright)
                    wemi[i] = clamp8(255 * bright * grad)
                    wemi[i + 1] = clamp8(148 * bright * grad)
                    wemi[i + 2] = clamp8(38 * bright * grad)
                    wemi[i + 3] = 255
                elif rnd < 0.54:
                    # Crimson/red commercial neon window
                    walb[i] = clamp8(240 * bright)
                    walb[i + 1] = clamp8(48 * bright)
                    walb[i + 2] = clamp8(56 * bright)
                    wemi[i] = clamp8(255 * bright * grad)
                    wemi[i + 1] = clamp8(42 * bright * grad)
                    wemi[i + 2] = clamp8(52 * bright * grad)
                    wemi[i + 3] = 255
                elif rnd < 0.65:
                    # Electric cyan tech office
                    walb[i] = clamp8(60 * bright)
                    walb[i + 1] = clamp8(215 * bright)
                    walb[i + 2] = clamp8(255 * bright)
                    wemi[i] = clamp8(45 * bright * grad)
                    wemi[i + 1] = clamp8(210 * bright * grad)
                    wemi[i + 2] = clamp8(255 * bright * grad)
                    wemi[i + 3] = 255
                else:
                    wemi[i] = wemi[i + 1] = wemi[i + 2] = 0
                    wemi[i + 3] = 255

    write_png(os.path.join(TEX_DIR, "megacity_windows_albedo.png"), W, W, walb)
    write_png(os.path.join(TEX_DIR, "megacity_windows_emissive.png"), W, W, wemi)
    write_png(os.path.join(TEX_DIR, "megacity_windows_normal.png"), W, W, height_to_normal(whmap, W, W, 2.8))

    # --- C. Industrial Viaduct Deck (Dark asphalt/steel + hazard stripes + amber runway LEDs) ---
    dalb = bytearray(W * W * 4)
    demi = bytearray(W * W * 4)
    dhmap = [0.0] * (W * W)
    for y in range(W):
        for x in range(W):
            px, py = x % 64, y % 64
            major = (x % 128 < 3) or (y % 128 < 3)
            minor = (px == 0) or (py == 0)
            grate = (16 <= px <= 48) and (16 <= py <= 48) and ((px % 6 < 2) or (py % 6 < 2))
            hazard = (py in (4, 5, 6, 7)) and (((x + y) // 8) % 2 == 0)
            n = value_noise(x, y, 16.0, 99) * 12.0

            base = 24.0 + n
            hval = 0.50
            er, eg, eb = 0, 0, 0

            if major:
                base = 11.0
                hval = 0.08
            elif minor:
                base = 17.0
                hval = 0.25
            elif grate:
                base -= 6.0
                hval = 0.30

            i = (y * W + x) * 4
            if hazard:
                dalb[i] = 165
                dalb[i + 1] = 105
                dalb[i + 2] = 22
                hval = 0.62
            else:
                dalb[i] = clamp8(base * 1.05)
                dalb[i + 1] = clamp8(base * 0.98)
                dalb[i + 2] = clamp8(base * 0.95)
            dalb[i + 3] = 255

            # Glowing amber/crimson runway guide studs at major intersections
            if (x % 128 in (8, 9, 10)) and (y % 128 in (8, 9, 10)):
                er, eg, eb = 255, 118, 28
                dalb[i], dalb[i + 1], dalb[i + 2] = 255, 130, 40

            demi[i] = er
            demi[i + 1] = eg
            demi[i + 2] = eb
            demi[i + 3] = 255
            dhmap[y * W + x] = hval

    write_png(os.path.join(TEX_DIR, "viaduct_deck_albedo.png"), W, W, dalb)
    write_png(os.path.join(TEX_DIR, "viaduct_deck_emissive.png"), W, W, demi)
    write_png(os.path.join(TEX_DIR, "viaduct_deck_normal.png"), W, W, height_to_normal(dhmap, W, W, 2.6))

    # --- D. Jagged Volcanic Basalt Cavern Rock ---
    ralb = bytearray(W * W * 4)
    rhmap = [0.0] * (W * W)
    for y in range(W):
        for x in range(W):
            n1 = value_noise(x, y, 28.0, 301)
            n2 = value_noise(x, y, 11.0, 302) * 0.5
            n3 = value_noise(x, y, 4.5, 303) * 0.25
            ridge = 1.0 - abs(n1 * 2.0 - 1.0)
            h = ridge * 0.55 + n2 * 0.3 + n3 * 0.15
            v = 18.0 + h * 36.0
            i = (y * W + x) * 4
            ralb[i] = clamp8(v * 1.08)
            ralb[i + 1] = clamp8(v * 0.96)
            ralb[i + 2] = clamp8(v * 0.92)
            ralb[i + 3] = 255
            rhmap[y * W + x] = h

    write_png(os.path.join(TEX_DIR, "cavern_basalt_albedo.png"), W, W, ralb)
    write_png(os.path.join(TEX_DIR, "cavern_basalt_normal.png"), W, W, height_to_normal(rhmap, W, W, 4.2))


# =============================================================================
# 3. GLTF 2.0 (.GLB) PROCEDURAL MESH BUILDER
# =============================================================================
class MeshBuilder:
    def __init__(self):
        self.materials = []
        self.mat_index = {}
        self.primitives = {}  # mat_idx -> {"pos":[], "nrm":[], "uv":[], "idx":[]}

    def add_material(self, name, rgba, metallic=0.5, roughness=0.45, emissive=None):
        if name in self.mat_index:
            return self.mat_index[name]
        idx = len(self.materials)
        m = {
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorFactor": list(rgba),
                "metallicFactor": metallic,
                "roughnessFactor": roughness,
            },
        }
        if emissive is not None:
            m["emissiveFactor"] = list(emissive)
        self.materials.append(m)
        self.mat_index[name] = idx
        self.primitives[idx] = {"pos": [], "nrm": [], "uv": [], "idx": []}
        return idx

    def _add_tri(self, m_idx, p0, p1, p2, n, uv0=(0, 0), uv1=(1, 0), uv2=(1, 1)):
        pr = self.primitives[m_idx]
        base = len(pr["pos"]) // 3
        for p in (p0, p1, p2):
            pr["pos"].extend(p)
            pr["nrm"].extend(n)
        pr["uv"].extend(uv0)
        pr["uv"].extend(uv1)
        pr["uv"].extend(uv2)
        pr["idx"].extend([base, base + 1, base + 2])

    def _add_quad(self, m_idx, p0, p1, p2, p3, n):
        self._add_tri(m_idx, p0, p1, p2, n, (0, 0), (1, 0), (1, 1))
        self._add_tri(m_idx, p0, p2, p3, n, (0, 0), (1, 1), (0, 1))

    def add_box(self, m_idx, cx, cy, cz, sx, sy, sz, rot_y=0.0):
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        ca, sa = math.cos(rot_y), math.sin(rot_y)

        def xf(x, y, z):
            return (cx + x * ca - z * sa, cy + y, cz + x * sa + z * ca)

        def xn(x, y, z):
            return (x * ca - z * sa, y, x * sa + z * ca)

        # 6 faces
        faces = [
            ((hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz), (-hx, -hy, hz), (0, 0, 1)),
            ((-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz), (hx, -hy, -hz), (0, 0, -1)),
            ((hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz), (hx, -hy, hz), (1, 0, 0)),
            ((-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz), (-hx, -hy, -hz), (-1, 0, 0)),
            ((-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz), (0, 1, 0)),
            ((-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz), (0, -1, 0)),
        ]
        for a, b, c, d, n in faces:
            self._add_quad(m_idx, xf(*a), xf(*b), xf(*c), xf(*d), xn(*n))

    def add_frustum(self, m_idx, cx, cy, cz, r_bot, r_top, h, segs=8, rot_y=0.0):
        y0, y1 = cy - h * 0.5, cy + h * 0.5
        ring_b = []
        ring_t = []
        for i in range(segs):
            a = rot_y + (2.0 * math.pi * i) / segs
            ca, sa = math.cos(a), math.sin(a)
            ring_b.append((cx + ca * r_bot, y0, cz + sa * r_bot))
            ring_t.append((cx + ca * r_top, y1, cz + sa * r_top))
        for i in range(segs):
            j = (i + 1) % segs
            am = rot_y + (2.0 * math.pi * (i + 0.5)) / segs
            slope = (r_bot - r_top) / max(0.001, h)
            nx, ny, nz = math.cos(am), slope, math.sin(am)
            ln = math.sqrt(nx * nx + ny * ny + nz * nz)
            n = (nx / ln, ny / ln, nz / ln)
            self._add_quad(m_idx, ring_b[i], ring_t[i], ring_t[j], ring_b[j], n)
        # Caps
        if r_top > 0.001:
            tc = (cx, y1, cz)
            for i in range(segs):
                j = (i + 1) % segs
                self._add_tri(m_idx, tc, ring_t[j], ring_t[i], (0, 1, 0))
        if r_bot > 0.001:
            bc = (cx, y0, cz)
            for i in range(segs):
                j = (i + 1) % segs
                self._add_tri(m_idx, bc, ring_b[i], ring_b[j], (0, -1, 0))

    def add_torus(self, m_idx, cx, cy, cz, R, r, seg_R=20, seg_r=8):
        for i in range(seg_R):
            a0 = 2.0 * math.pi * i / seg_R
            a1 = 2.0 * math.pi * ((i + 1) % seg_R) / seg_R
            for j in range(seg_r):
                b0 = 2.0 * math.pi * j / seg_r
                b1 = 2.0 * math.pi * ((j + 1) % seg_r) / seg_r

                def pt(a, b):
                    rr = R + r * math.cos(b)
                    return (cx + rr * math.cos(a), cy + r * math.sin(b), cz + rr * math.sin(a))

                p00 = pt(a0, b0)
                p10 = pt(a1, b0)
                p11 = pt(a1, b1)
                p01 = pt(a0, b1)
                am, bm = (a0 + a1) * 0.5, (b0 + b1) * 0.5
                n = (math.cos(bm) * math.cos(am), math.sin(bm), math.cos(bm) * math.sin(am))
                self._add_quad(m_idx, p00, p10, p11, p01, n)

    def add_dome(self, m_idx, cx, cy, cz, radius, rings=6, segs=12):
        for r_i in range(rings):
            t0 = (math.pi * 0.5) * (r_i / rings)
            t1 = (math.pi * 0.5) * ((r_i + 1) / rings)
            y0, rr0 = cy + radius * math.sin(t0), radius * math.cos(t0)
            y1, rr1 = cy + radius * math.sin(t1), radius * math.cos(t1)
            for s_i in range(segs):
                a0 = 2.0 * math.pi * s_i / segs
                a1 = 2.0 * math.pi * ((s_i + 1) % segs) / segs
                p00 = (cx + rr0 * math.cos(a0), y0, cz + rr0 * math.sin(a0))
                p10 = (cx + rr0 * math.cos(a1), y0, cz + rr0 * math.sin(a1))
                p11 = (cx + rr1 * math.cos(a1), y1, cz + rr1 * math.sin(a1))
                p01 = (cx + rr1 * math.cos(a0), y1, cz + rr1 * math.sin(a0))
                am, tm = (a0 + a1) * 0.5, (t0 + t1) * 0.5
                n = (math.cos(tm) * math.cos(am), math.sin(tm), math.cos(tm) * math.sin(am))
                self._add_quad(m_idx, p00, p01, p11, p10, n)

    def save_glb(self, path):
        bin_blob = bytearray()
        buffer_views = []
        accessors = []
        gltf_prims = []

        def push_buf(data_bytes, target):
            while len(bin_blob) % 4 != 0:
                bin_blob.append(0)
            off = len(bin_blob)
            bin_blob.extend(data_bytes)
            bv_idx = len(buffer_views)
            buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(data_bytes), "target": target})
            return bv_idx

        for m_idx, pr in self.primitives.items():
            if not pr["idx"]:
                continue
            pos = pr["pos"]
            nrm = pr["nrm"]
            uv = pr["uv"]
            idx = pr["idx"]

            xs, ys, zs = pos[0::3], pos[1::3], pos[2::3]
            pmin = [min(xs), min(ys), min(zs)]
            pmax = [max(xs), max(ys), max(zs)]

            bv_p = push_buf(struct.pack("<%df" % len(pos), *pos), 34962)
            bv_n = push_buf(struct.pack("<%df" % len(nrm), *nrm), 34962)
            bv_u = push_buf(struct.pack("<%df" % len(uv), *uv), 34962)
            bv_i = push_buf(struct.pack("<%dI" % len(idx), *idx), 34963)

            acc_p = len(accessors)
            accessors.append({"bufferView": bv_p, "componentType": 5126, "count": len(pos) // 3, "type": "VEC3", "min": pmin, "max": pmax})
            acc_n = len(accessors)
            accessors.append({"bufferView": bv_n, "componentType": 5126, "count": len(nrm) // 3, "type": "VEC3"})
            acc_u = len(accessors)
            accessors.append({"bufferView": bv_u, "componentType": 5126, "count": len(uv) // 2, "type": "VEC2"})
            acc_i = len(accessors)
            accessors.append({"bufferView": bv_i, "componentType": 5125, "count": len(idx), "type": "SCALAR"})

            gltf_prims.append({
                "attributes": {"POSITION": acc_p, "NORMAL": acc_n, "TEXCOORD_0": acc_u},
                "indices": acc_i,
                "material": m_idx,
            })

        while len(bin_blob) % 4 != 0:
            bin_blob.append(0)

        gltf = {
            "asset": {"version": "2.0", "generator": "GRIDLOCK 2.0 Gothic-Cyberpunk Generator"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"mesh": 0, "name": os.path.splitext(os.path.basename(path))[0]}],
            "meshes": [{"primitives": gltf_prims}],
            "materials": self.materials,
            "buffers": [{"byteLength": len(bin_blob)}],
            "bufferViews": buffer_views,
            "accessors": accessors,
        }

        jbytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(jbytes) % 4 != 0:
            jbytes += b" "

        total_len = 12 + 8 + len(jbytes) + 8 + len(bin_blob)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, total_len))
            f.write(struct.pack("<I4s", len(jbytes), b"JSON"))
            f.write(jbytes)
            f.write(struct.pack("<I4s", len(bin_blob), b"BIN\x00"))
            f.write(bin_blob)


def common_mats(mb):
    return {
        "obsidian": mb.add_material("obsidian_armor", (0.16, 0.15, 0.17, 1.0), 0.72, 0.40),
        "bronze": mb.add_material("obsidian_bronze", (0.36, 0.25, 0.18, 1.0), 0.82, 0.34),
        "dark": mb.add_material("obsidian_dark", (0.09, 0.09, 0.11, 1.0), 0.65, 0.48),
        "windows": mb.add_material("megacity_windows", (0.85, 0.85, 0.85, 1.0), 0.30, 0.22, (0.65, 0.42, 0.22)),
        "crimson": mb.add_material("emissive_crimson", (0.98, 0.14, 0.18, 1.0), 0.1, 0.2, (1.0, 0.12, 0.16)),
        "amber": mb.add_material("emissive_amber", (1.0, 0.56, 0.10, 1.0), 0.1, 0.2, (1.0, 0.55, 0.08)),
        "cyan": mb.add_material("emissive_cyan", (0.08, 0.88, 1.0, 1.0), 0.1, 0.2, (0.05, 0.86, 1.0)),
        "emerald": mb.add_material("emissive_emerald", (0.10, 0.92, 0.48, 1.0), 0.1, 0.25, (0.08, 0.90, 0.45)),
        "violet": mb.add_material("emissive_violet", (0.66, 0.26, 1.0, 1.0), 0.1, 0.2, (0.68, 0.24, 1.0)),
        "gold": mb.add_material("emissive_gold", (1.0, 0.78, 0.22, 1.0), 0.4, 0.2, (1.0, 0.74, 0.18)),
        "glass": mb.add_material("bio_glass", (0.16, 0.42, 0.36, 0.75), 0.15, 0.12, (0.06, 0.35, 0.22)),
    }


# =============================================================================
# 4. 14 BRAND-NEW GOTHIC-CYBERPUNK 3D MODELS
# =============================================================================
def build_citadel_core():
    mb = MeshBuilder()
    m = common_mats(mb)
    # Massive stepped octagonal obsidian fortress base
    mb.add_frustum(m["dark"], 0, 0.45, 0, 3.6, 3.2, 0.9, 8, math.pi / 8)
    mb.add_frustum(m["obsidian"], 0, 1.5, 0, 2.8, 2.35, 1.3, 8, math.pi / 8)
    # Illuminated mid-citadel command windows
    mb.add_frustum(m["windows"], 0, 3.1, 0, 2.1, 1.75, 2.1, 8, math.pi / 8)
    # Upper gothic cathedral spire
    mb.add_frustum(m["obsidian"], 0, 5.1, 0, 1.6, 0.85, 2.2, 8, math.pi / 8)
    mb.add_frustum(m["bronze"], 0, 6.9, 0, 0.82, 0.24, 1.7, 8, math.pi / 8)
    # Central glowing crimson-core reactor chamber & crown
    mb.add_frustum(m["crimson"], 0, 4.2, 0, 1.82, 1.82, 0.32, 16)
    mb.add_torus(m["crimson"], 0, 6.2, 0, 1.25, 0.11, 20, 8)
    mb.add_frustum(m["cyan"], 0, 8.2, 0, 0.18, 0.04, 1.5, 8)
    # 4 massive flying gothic buttresses & wing spires
    for i in range(4):
        a = i * math.pi * 0.5 + math.pi * 0.25
        ca, sa = math.cos(a), math.sin(a)
        mb.add_box(m["obsidian"], ca * 2.45, 1.9, sa * 2.45, 0.85, 3.5, 1.25, -a)
        mb.add_frustum(m["bronze"], ca * 2.65, 4.2, sa * 2.65, 0.42, 0.10, 1.6, 6)
        mb.add_box(m["crimson"], ca * 2.9, 2.1, sa * 2.9, 0.16, 2.4, 0.16, -a)
        # Cardinal crimson banners
        a2 = i * math.pi * 0.5
        mb.add_box(m["crimson"], math.cos(a2) * 2.35, 2.6, math.sin(a2) * 2.35, 0.55, 1.45, 0.08, -a2 + math.pi * 0.5)
    mb.save_glb(os.path.join(MOD_DIR, "citadel_core.glb"))


def build_geothermal_reactor():
    mb = MeshBuilder()
    m = common_mats(mb)
    mb.add_box(m["dark"], 0, 0.3, 0, 3.6, 0.6, 3.6)
    # Central glowing molten plasma core column
    mb.add_frustum(m["amber"], 0, 2.0, 0, 0.85, 0.72, 3.0, 12)
    # 3 heavy bronze induction rings around the core
    for y in (1.1, 2.0, 2.9):
        mb.add_torus(m["bronze"], 0, y, 0, 1.15, 0.16, 16, 8)
    # 4 corner armor containment pylons
    for sx in (-1.25, 1.25):
        for sz in (-1.25, 1.25):
            mb.add_box(m["obsidian"], sx, 1.75, sz, 0.68, 2.9, 0.68)
            mb.add_box(m["amber"], sx * 0.88, 2.4, sz * 0.88, 0.15, 1.6, 0.15)
    # Twin heat exhaust stacks on rear
    for sx in (-0.85, 0.85):
        mb.add_frustum(m["obsidian"], sx, 3.5, -1.15, 0.36, 0.24, 2.4, 8)
        mb.add_torus(m["amber"], sx, 4.65, -1.15, 0.26, 0.06, 12, 6)
    mb.save_glb(os.path.join(MOD_DIR, "geothermal_reactor.glb"))


def build_aquifer_pump():
    mb = MeshBuilder()
    m = common_mats(mb)
    mb.add_box(m["dark"], 0, 0.28, 0, 3.5, 0.56, 3.5)
    # Twin glowing cyan/teal pressurized water cisterns
    for sx in (-1.0, 1.0):
        mb.add_frustum(m["obsidian"], sx, 1.45, 0.75, 0.68, 0.68, 1.9, 12)
        mb.add_frustum(m["cyan"], sx, 1.45, 0.75, 0.72, 0.72, 0.45, 12)
        mb.add_dome(m["bronze"], sx, 2.4, 0.75, 0.66, 4, 10)
    # Deep-bore central derrick tower
    mb.add_frustum(m["obsidian"], 0, 2.4, -0.75, 0.95, 0.35, 3.8, 4, math.pi / 4)
    mb.add_frustum(m["cyan"], 0, 2.2, -0.75, 0.22, 0.22, 3.2, 8)
    mb.add_box(m["bronze"], 0, 4.35, -0.75, 0.9, 0.22, 0.9)
    # Horizontal pipe manifold
    mb.add_box(m["bronze"], 0, 1.1, 0.0, 2.4, 0.26, 0.36)
    mb.save_glb(os.path.join(MOD_DIR, "aquifer_pump.glb"))


def build_hydroponic_sanctuary():
    mb = MeshBuilder()
    m = common_mats(mb)
    mb.add_frustum(m["dark"], 0, 0.32, 0, 2.15, 2.05, 0.64, 10)
    # Glowing emerald interior bio-rings
    mb.add_frustum(m["emerald"], 0, 1.15, 0, 1.35, 1.05, 1.2, 12)
    mb.add_torus(m["emerald"], 0, 1.65, 0, 1.25, 0.14, 16, 8)
    # Geodesic glass dome + obsidian structural ribs
    mb.add_dome(m["glass"], 0, 0.64, 0, 1.85, 6, 12)
    for i in range(6):
        a = i * math.pi / 3.0
        mb.add_box(m["obsidian"], math.cos(a) * 1.82, 1.25, math.sin(a) * 1.82, 0.20, 1.35, 0.20, -a)
    # Top growth-lamp finial
    mb.add_frustum(m["bronze"], 0, 2.65, 0, 0.45, 0.18, 0.55, 8)
    mb.add_torus(m["emerald"], 0, 2.48, 0, 0.52, 0.07, 14, 6)
    mb.save_glb(os.path.join(MOD_DIR, "hydroponic_sanctuary.glb"))


def build_hab_megablock():
    mb = MeshBuilder()
    m = common_mats(mb)
    # Stepped urban podium
    mb.add_box(m["dark"], 0, 0.35, 0, 3.8, 0.7, 3.8)
    # Primary towering cyberpunk arcology
    mb.add_box(m["windows"], -0.65, 2.8, -0.45, 1.65, 4.4, 1.85)
    mb.add_box(m["obsidian"], -0.65, 5.15, -0.45, 1.75, 0.35, 1.95)
    mb.add_box(m["windows"], -0.65, 5.85, -0.45, 1.1, 1.1, 1.2)
    mb.add_frustum(m["bronze"], -0.65, 7.0, -0.45, 0.16, 0.04, 1.4, 6)
    # Secondary staggered tower
    mb.add_box(m["windows"], 0.95, 2.15, 0.65, 1.45, 3.1, 1.55)
    mb.add_box(m["obsidian"], 0.95, 3.85, 0.65, 1.55, 0.3, 1.65)
    # Skybridge connecting both towers
    mb.add_box(m["bronze"], 0.15, 2.7, 0.10, 1.6, 0.42, 0.65)
    # Vertical neon accent strips (amber + crimson cyberpunk signage)
    mb.add_box(m["amber"], -1.52, 3.0, -0.45, 0.10, 3.6, 0.22)
    mb.add_box(m["crimson"], 1.72, 2.2, 0.65, 0.10, 2.2, 0.30)
    mb.add_box(m["cyan"], -0.65, 5.15, 0.56, 1.5, 0.12, 0.10)
    mb.save_glb(os.path.join(MOD_DIR, "hab_megablock.glb"))


def build_deep_foundry():
    mb = MeshBuilder()
    m = common_mats(mb)
    mb.add_box(m["dark"], 0, 0.32, 0, 3.8, 0.64, 3.8)
    # Main smelter hall
    mb.add_box(m["obsidian"], -0.35, 1.55, 0.0, 2.2, 2.0, 2.8)
    # Glowing molten slag furnace vat
    mb.add_box(m["amber"], 1.15, 0.85, 0.2, 1.15, 0.55, 1.9)
    mb.add_box(m["crimson"], -0.35, 1.45, 1.44, 1.4, 0.75, 0.12)
    # Overhead steel gantry crane
    mb.add_box(m["bronze"], 1.15, 2.25, -1.25, 0.28, 3.2, 0.28)
    mb.add_box(m["bronze"], 1.15, 2.25, 1.25, 0.28, 3.2, 0.28)
    mb.add_box(m["bronze"], 1.15, 3.75, 0.0, 0.42, 0.32, 2.9)
    # Twin tall industrial smokestacks with glowing ember collars
    for sz in (-0.85, 0.85):
        mb.add_frustum(m["obsidian"], -1.15, 3.4, sz, 0.42, 0.26, 3.2, 8)
        mb.add_torus(m["amber"], -1.15, 4.85, sz, 0.29, 0.07, 12, 6)
    mb.save_glb(os.path.join(MOD_DIR, "deep_foundry.glb"))


def build_research_nexus():
    mb = MeshBuilder()
    m = common_mats(mb)
    mb.add_frustum(m["dark"], 0, 0.35, 0, 2.2, 1.95, 0.7, 6)
    # Stepped obsidian server monoliths
    for i in range(3):
        a = i * 2.0 * math.pi / 3.0
        ca, sa = math.cos(a), math.sin(a)
        mb.add_box(m["obsidian"], ca * 1.25, 1.85, sa * 1.25, 0.72, 2.6, 0.72, -a)
        mb.add_box(m["violet"], ca * 1.05, 1.9, sa * 1.05, 0.14, 2.2, 0.14, -a)
    # Central quantum reactor core + twin gyroscopic energy rings
    mb.add_frustum(m["violet"], 0, 2.65, 0, 0.65, 0.65, 1.1, 12)
    mb.add_torus(m["cyan"], 0, 2.65, 0, 1.35, 0.10, 20, 8)
    mb.add_torus(m["violet"], 0, 3.55, 0, 0.92, 0.09, 18, 8)
    mb.add_frustum(m["cyan"], 0, 4.45, 0, 0.14, 0.03, 1.3, 8)
    mb.save_glb(os.path.join(MOD_DIR, "research_nexus.glb"))


def build_aegis_turret():
    mb = MeshBuilder()
    m = common_mats(mb)
    # Heavy fortified octagonal bastion
    mb.add_frustum(m["dark"], 0, 0.48, 0, 2.25, 1.85, 0.96, 8, math.pi / 8)
    mb.add_frustum(m["obsidian"], 0, 1.35, 0, 1.65, 1.35, 0.9, 8, math.pi / 8)
    mb.add_torus(m["crimson"], 0, 1.02, 0, 1.72, 0.08, 16, 6)
    # Armored turret head + twin plasma barrels
    mb.add_box(m["obsidian"], 0, 2.25, -0.1, 1.45, 0.95, 1.65)
    mb.add_box(m["bronze"], 0, 2.75, -0.2, 0.95, 0.25, 1.1)
    mb.add_box(m["crimson"], 0, 2.35, 0.75, 0.9, 0.24, 0.14)
    # Twin long barrels extending forward (+Z)
    for sx in (-0.38, 0.38):
        mb.add_box(m["bronze"], sx, 2.22, 1.45, 0.22, 0.22, 1.9)
        mb.add_box(m["crimson"], sx, 2.22, 2.42, 0.26, 0.26, 0.22)
    mb.save_glb(os.path.join(MOD_DIR, "aegis_turret.glb"))


def build_shadow_ops_hq():
    mb = MeshBuilder()
    m = common_mats(mb)
    # Stealth angular obsidian command hull
    mb.add_frustum(m["dark"], 0, 0.4, 0, 2.3, 1.9, 0.8, 6)
    mb.add_frustum(m["obsidian"], 0, 1.8, 0, 1.85, 1.15, 2.2, 6)
    mb.add_box(m["windows"], 0, 1.5, 0, 2.1, 1.1, 1.2)
    # Crimson tactical visor & faction banners
    mb.add_box(m["crimson"], 0, 2.45, 0.82, 1.35, 0.26, 0.14)
    mb.add_box(m["crimson"], -1.35, 1.6, 0.65, 0.45, 1.3, 0.08)
    mb.add_box(m["crimson"], 1.35, 1.6, 0.65, 0.45, 1.3, 0.08)
    # Elevated radar & comms array
    mb.add_frustum(m["bronze"], 0, 3.6, 0, 0.35, 0.18, 1.6, 8)
    mb.add_box(m["obsidian"], 0, 4.4, 0.2, 1.6, 0.75, 0.16)
    mb.add_torus(m["crimson"], 0, 4.4, 0.32, 0.42, 0.06, 14, 6)
    mb.save_glb(os.path.join(MOD_DIR, "shadow_ops_hq.glb"))


def build_trade_exchange():
    mb = MeshBuilder()
    m = common_mats(mb)
    mb.add_frustum(m["dark"], 0, 0.35, 0, 2.2, 2.0, 0.7, 8)
    mb.add_frustum(m["windows"], 0, 1.65, 0, 1.85, 1.65, 1.9, 8)
    mb.add_dome(m["bronze"], 0, 2.6, 0, 1.45, 5, 12)
    # Golden holographic ticker rings
    mb.add_torus(m["gold"], 0, 1.25, 0, 2.05, 0.10, 20, 8)
    mb.add_torus(m["gold"], 0, 2.55, 0, 1.72, 0.10, 20, 8)
    mb.add_torus(m["amber"], 0, 3.65, 0, 0.95, 0.08, 16, 6)
    mb.add_frustum(m["gold"], 0, 4.35, 0, 0.22, 0.04, 1.2, 8)
    mb.save_glb(os.path.join(MOD_DIR, "trade_exchange.glb"))


def build_shield_spire():
    mb = MeshBuilder()
    m = common_mats(mb)
    mb.add_frustum(m["dark"], 0, 0.4, 0, 2.2, 1.8, 0.8, 6)
    # Tri-prong obelisk cradling a floating cyan-gold shield core
    for i in range(3):
        a = i * 2.0 * math.pi / 3.0
        ca, sa = math.cos(a), math.sin(a)
        mb.add_box(m["obsidian"], ca * 1.15, 2.8, sa * 1.15, 0.55, 4.8, 0.75, -a)
        mb.add_box(m["cyan"], ca * 0.92, 3.0, sa * 0.92, 0.14, 3.8, 0.14, -a)
    mb.add_frustum(m["cyan"], 0, 3.8, 0, 0.65, 0.65, 1.4, 12)
    mb.add_torus(m["gold"], 0, 3.8, 0, 1.45, 0.11, 20, 8)
    mb.add_torus(m["cyan"], 0, 5.2, 0, 1.05, 0.09, 18, 6)
    mb.save_glb(os.path.join(MOD_DIR, "shield_spire.glb"))


def build_skyline_spire():
    mb = MeshBuilder()
    m = common_mats(mb)
    # Background megacity gothic tower cluster
    mb.add_box(m["windows"], 0, 7.0, 0, 4.2, 14.0, 4.2)
    mb.add_box(m["obsidian"], 0, 14.6, 0, 3.2, 1.8, 3.2)
    mb.add_frustum(m["obsidian"], 0, 17.5, 0, 1.8, 0.35, 4.5, 6)
    mb.add_box(m["windows"], 2.8, 4.5, 1.5, 2.8, 9.0, 2.8)
    mb.add_box(m["windows"], -2.6, 5.2, -1.2, 2.6, 10.4, 2.6)
    mb.add_box(m["crimson"], 0, 15.6, 1.7, 2.2, 0.35, 0.25)
    mb.add_box(m["amber"], 2.8, 9.1, 1.5, 2.9, 0.22, 2.9)
    mb.save_glb(os.path.join(MOD_DIR, "skyline_spire.glb"))


def build_raider_drone():
    mb = MeshBuilder()
    m = common_mats(mb)
    # Angular hostile crimson gunship
    mb.add_box(m["dark"], 0, 0, 0, 1.1, 0.42, 2.0)
    mb.add_box(m["obsidian"], -1.1, -0.05, 0.2, 1.3, 0.14, 0.9, 0.25)
    mb.add_box(m["obsidian"], 1.1, -0.05, 0.2, 1.3, 0.14, 0.9, -0.25)
    mb.add_box(m["crimson"], 0, 0.05, -1.02, 0.65, 0.22, 0.22)
    mb.add_box(m["amber"], 0, 0.0, 1.05, 0.55, 0.24, 0.20)
    mb.save_glb(os.path.join(MOD_DIR, "raider_drone.glb"))


def build_transport_shuttle():
    mb = MeshBuilder()
    m = common_mats(mb)
    mb.add_box(m["obsidian"], 0, 0, 0, 0.65, 0.36, 1.65)
    mb.add_box(m["bronze"], 0, 0.16, 0.1, 0.48, 0.16, 1.0)
    mb.add_box(m["amber"], 0, 0.0, -0.84, 0.46, 0.14, 0.08)
    mb.add_box(m["cyan"], 0, 0.0, 0.85, 0.42, 0.16, 0.10)
    mb.save_glb(os.path.join(MOD_DIR, "transport_shuttle.glb"))


# =============================================================================
# 5. BRAND-NEW VECTOR HUD ICONS (CRIMSON / GOLD / CYAN)
# =============================================================================
def generate_icons():
    print("Generating new tactical SVG HUD icons...")
    svgs = {
        "icon_credits.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><polygon points="12,2 21,7 21,17 12,22 3,17 3,7" fill="none" stroke="#f5b342" stroke-width="2"/><text x="12" y="16" text-anchor="middle" fill="#f5b342" font-size="11" font-family="sans-serif" font-weight="bold">C</text></svg>',
        "icon_power.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><polygon points="13,2 4,14 11,14 10,22 20,10 13,10" fill="#ff8c24"/></svg>',
        "icon_water.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 2.5C12 2.5 5.5 10.5 5.5 15a6.5 6.5 0 0 0 13 0C18.5 10.5 12 2.5 12 2.5z" fill="#22d3ee"/></svg>',
        "icon_food.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M19 4C12 4 6 8 5 16c3 0 6-1 8-3-1 3-3 5-6 6 8 0 13-6 12-15z" fill="#22c55e"/></svg>',
        "icon_minerals.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><polygon points="12,2 20,8 17,21 7,21 4,8" fill="none" stroke="#d4d4d8" stroke-width="2"/><polygon points="12,5 17,9 15,18 9,18 7,9" fill="#a1a1aa"/></svg>',
        "icon_research.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M9 3h6v2h-1v4.5l4.5 7.5A2 2 0 0 1 16.8 20H7.2a2 2 0 0 1-1.7-3L10 9.5V5H9V3z" fill="none" stroke="#c084fc" stroke-width="2"/><path d="M8.5 15h7l1.5 2.5H7z" fill="#c084fc"/></svg>',
        "icon_population.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><circle cx="9" cy="8" r="3.2" fill="#f4f4f5"/><path d="M3 19c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5" fill="#f4f4f5"/><circle cx="16.5" cy="9.5" r="2.4" fill="#a1a1aa"/><path d="M14.5 19c0-2.2 1.6-3.8 4-3.8 1.4 0 2.5.6 3 1.5" fill="#a1a1aa"/></svg>',
        "icon_defense.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 2L4 5.5v6c0 5 3.4 9.3 8 10.5 4.6-1.2 8-5.5 8-10.5v-6L12 2z" fill="none" stroke="#ef4444" stroke-width="2"/><polygon points="12,6 16,12 12,17 8,12" fill="#ef4444"/></svg>',
        "icon_build.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 20h18v-2H3v2zm2-4h4v-7H5v7zm5 0h4V5h-4v11zm5 0h4v-9h-4v9z" fill="#f59e0b"/></svg>',
        "icon_ops.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><circle cx="12" cy="12" r="8" fill="none" stroke="#ef4444" stroke-width="2"/><line x1="12" y1="2" x2="12" y2="7" stroke="#ef4444" stroke-width="2"/><line x1="12" y1="17" x2="12" y2="22" stroke="#ef4444" stroke-width="2"/><line x1="2" y1="12" x2="7" y2="12" stroke="#ef4444" stroke-width="2"/><line x1="17" y1="12" x2="22" y2="12" stroke="#ef4444" stroke-width="2"/><circle cx="12" cy="12" r="2.2" fill="#ef4444"/></svg>',
        "icon_sectors.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><polygon points="12,2 20,6.5 20,17.5 12,22 4,17.5 4,6.5" fill="none" stroke="#22d3ee" stroke-width="2"/><circle cx="12" cy="12" r="3" fill="#22d3ee"/></svg>',
        "icon_empire.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><polygon points="12,3 15,9 21,9.5 16.5,14 18,20 12,16.8 6,20 7.5,14 3,9.5 9,9" fill="#f5b342"/></svg>',
        "icon_settings.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><circle cx="12" cy="12" r="3.5" fill="none" stroke="#a1a1aa" stroke-width="2"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M19.1 4.9L17 7M7 17l-2.1 2.1" stroke="#a1a1aa" stroke-width="2"/></svg>',
        "icon_recenter.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><circle cx="12" cy="12" r="6" fill="none" stroke="#f59e0b" stroke-width="2"/><circle cx="12" cy="12" r="2" fill="#f59e0b"/></svg>',
    }
    for name, content in svgs.items():
        with open(os.path.join(ICO_DIR, name), "w", encoding="utf-8") as f:
            f.write(content)


# =============================================================================
# 6. BRAND-NEW GODOT 4 SHADERS
# =============================================================================
def generate_shaders():
    print("Generating new Godot 4 shaders...")
    shaders = {
        "arterial_conduit.gdshader": """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 primary_color : source_color = vec3(1.0, 0.45, 0.08);
uniform vec3 pulse_color : source_color = vec3(1.0, 0.18, 0.20);
uniform float speed = 1.6;
void fragment() {
    float wave = sin(UV.y * 24.0 - TIME * speed * 4.0) * 0.5 + 0.5;
    float edge = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
    vec3 col = mix(primary_color, pulse_color, smoothstep(0.65, 0.98, wave));
    ALBEDO = col * (0.85 + wave * 1.65) * edge;
    ALPHA = 0.88 * edge;
}
""",
        "reactor_beam.gdshader": """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 beam_color : source_color = vec3(0.95, 0.16, 0.20);
void fragment() {
    float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
    float scan = sin(UV.y * 32.0 - TIME * 5.0) * 0.25 + 0.75;
    float fade = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.15, UV.y);
    ALBEDO = beam_color * (1.2 + fres * 2.2) * scan;
    ALPHA = clamp(fade * (0.28 + fres * 0.52), 0.0, 0.85);
}
""",
        "cavern_shaft.gdshader": """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 shaft_color : source_color = vec3(0.75, 0.82, 0.98);
void fragment() {
    float fres = pow(abs(dot(NORMAL, VIEW)), 1.8);
    float vfade = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.18, UV.y);
    float shimmer = sin(TIME * 0.6 + UV.x * 10.0) * 0.12 + 0.88;
    ALBEDO = shaft_color * 0.55 * shimmer;
    ALPHA = clamp(fres * vfade * 0.16, 0.0, 0.24);
}
""",
        "holo_ghost.gdshader": """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 hologram_color : source_color = vec3(1.0, 0.62, 0.12);
void fragment() {
    float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.8);
    float scan = step(0.45, fract(FRAGCOORD.y * 0.14 - TIME * 2.5));
    ALBEDO = hologram_color * (1.1 + fres * 1.8);
    ALPHA = clamp(0.22 + fres * 0.55 + scan * 0.12, 0.0, 0.85);
}
""",
        "shield_dome.gdshader": """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 shield_color : source_color = vec3(0.12, 0.82, 1.0);
void fragment() {
    float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
    float grid = abs(sin(UV.x * 48.0)) * abs(sin(UV.y * 24.0 + TIME * 0.8));
    ALBEDO = shield_color * (0.7 + fres * 2.4);
    ALPHA = clamp(fres * 0.42 + grid * 0.08, 0.0, 0.55);
}
""",
    }
    for name, src in shaders.items():
        with open(os.path.join(SHD_DIR, name), "w", encoding="utf-8") as f:
            f.write(src)


if __name__ == "__main__":
    generate_textures()
    print("Generating 14 new Gothic-Cyberpunk .glb 3D models...")
    build_citadel_core()
    build_geothermal_reactor()
    build_aquifer_pump()
    build_hydroponic_sanctuary()
    build_hab_megablock()
    build_deep_foundry()
    build_research_nexus()
    build_aegis_turret()
    build_shadow_ops_hq()
    build_trade_exchange()
    build_shield_spire()
    build_skyline_spire()
    build_raider_drone()
    build_transport_shuttle()
    generate_icons()
    generate_shaders()
    print("ALL CLEAN-SLATE 2.0 ASSETS GENERATED SUCCESSFULLY!")
