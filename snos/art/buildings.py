"""Buildings of the village, put together from the pieces they will later break into."""
import math
from mathutils import Matrix, Vector
from mathutils.noise import noise
from kit import Kit, place


def jag(a, b, seed, size=0.35):
    return noise(Vector((a / size, b / size, seed * 7.3)))


def window(k, m, w, h, paint, glass=0.8, casing=None, wall=0.2):
    """Frame, bars and panes in the XZ plane, centre at the origin, outside is -Y."""
    r = k.rng
    t = 0.06
    for sx in (-1, 1):
        k.box(paint, (sx * (w - t) / 2, 0, 0), (t, 0.09, h), m)
    for sz in (-1, 1):
        k.box(paint, (0, 0, sz * (h - t) / 2), (w - 2 * t, 0.09, t), m)
    k.box(paint, (0, 0, 0), (0.05, 0.06, h - 2 * t), m)
    k.box(paint, (0, 0, h * 0.18), (w - 2 * t, 0.055, 0.045), m)
    for sx in (-1, 1):
        for z0, z1 in ((-h / 2, h * 0.18), (h * 0.18, h / 2)):
            x0, x1 = (sx * 0.02, sx * w / 2) if sx > 0 else (-w / 2, -0.02)
            if r.random() < glass:
                k.quad("glass", [m @ Vector(p) for p in ((x0, 0, z0), (x1, 0, z0), (x1, 0, z1), (x0, 0, z1))])
            else:  # shards left in the frame
                for _ in range(4):
                    x = r.uniform(x0, x1); up = r.random() < 0.5
                    z = z1 if up else z0; d = (-1 if up else 1) * r.uniform(0.08, 0.3)
                    k.quad("glass", [m @ Vector(p) for p in ((max(x - 0.12, x0), 0, z), (min(x + 0.10, x1), 0, z), (x + r.uniform(-0.1, 0.1), 0, z + d))], [(0, 0), (1, 0), (0.5, 1)])
    if casing:
        y = -wall / 2 - 0.05
        b = 0.15
        for sx in (-1, 1):
            k.box(casing, (sx * (w + b) / 2, y, -0.02), (b, 0.045, h + 0.30), m)
            k.box("paint_white", (sx * (w + b) / 2, y - 0.03, 0), (0.05, 0.03, h - 0.1), m)
        k.box(casing, (0, y - 0.01, -h / 2 - 0.10), (w + 0.42, 0.10, 0.07), m)
        k.box(casing, (0, y, h / 2 + 0.12), (w + 0.30, 0.05, 0.20), m)
        k.box("paint_white", (0, y - 0.03, h / 2 + 0.12), (w * 0.5, 0.03, 0.06), m)
        k.box(casing, (0, y - 0.05, h / 2 + 0.25), (w + 0.52, 0.17, 0.05), m)
        for s in (-1, 1):
            a = math.radians(20)
            k.box(casing, (s * (w + 0.5) / 4, y - 0.03, h / 2 + 0.36), ((w + 0.5) / 2 / math.cos(a), 0.11, 0.05), m @ Matrix.Translation((s * (w + 0.5) / 4, 0, h / 2 + 0.36)) @ Matrix.Rotation(s * a, 4, "Y") @ Matrix.Translation((-s * (w + 0.5) / 4, 0, -h / 2 - 0.36)))


def gable_roof(k, w, l, base, rise, over=0.45, keep=lambda x, y, side: True, sheet=(1.05, 1.5)):
    """Rafters, battens and slate sheets. Ridge runs along Y, width along X."""
    half = w / 2 + over
    slope = math.hypot(half, rise * half / (w / 2))
    ang = math.atan2(rise, w / 2)
    ridge = base + rise
    for side in (-1, 1):
        m = Matrix.Translation((0, 0, ridge)) @ (Matrix.Rotation(math.pi / 2 if side > 0 else -math.pi / 2, 4, "Z")) @ Matrix.Rotation(ang, 4, "X")
        # local: x along the ridge, -y down the slope, z out of the roof
        n = int(l / 0.9)
        for i in range(n + 1):
            y = -l / 2 + l * i / n
            k.box("wood_old", (y, -slope / 2, -0.12), (0.07, slope, 0.14), m, ends="wood_end")
        d = 0.15
        while d < slope:
            k.box("wood_old", (0, -d, -0.035), (l + 2 * over, 0.09, 0.035), m, jitter=0.004)
            d += 0.42
        cols = round((l + 2 * over) / (sheet[0] * 0.94))
        step = (l + 2 * over - sheet[0]) / (cols - 1)
        rows = math.ceil((slope + 0.1) / (sheet[1] - 0.18))
        for r in range(rows):
            for c in range(cols):
                x = -l / 2 - over + sheet[0] / 2 + c * step
                top = -r * (sheet[1] - 0.18)
                size = min(sheet[1], slope + 0.12 + top)
                along = x * side
                if size < 0.3 or not keep(side * -(top - size / 2) * math.cos(ang), along, side):
                    continue
                z = 0.035 + 0.012 * (rows - r)
                tilt = Matrix.Rotation(k.rng.uniform(-0.012, 0.012), 4, "Z")
                k.sheet("slate", m @ Matrix.Translation((x, top - size, z)) @ tilt, sheet[0], size, chip=0.09 if k.rng.random() < 0.35 else 0.012)
    k.box("rust", (0, 0, ridge + 0.09), (0.34, l + 2 * over, 0.03), None)


def izba(k, w=5.6, l=6.6, courses=11, r=0.125):
    """Log house. Front gable looks to -Y. Every log between openings is its own piece."""
    pitch = r * 1.82
    base = 0.45
    for x in (-w / 2, 0, w / 2):
        for y in (-l / 2, 0, l / 2):
            k.box("brick", (x, y, base / 2 - 0.1), (0.5, 0.5, base + 0.2), masonry=True)
    k.box("wood_old", (0, 0, base + 0.05), (w - 0.1, l - 0.1, 0.08))
    top = base + courses * pitch
    wins_front = [(-1.45, 0.95), (1.45, 0.95)]
    wins_side = [(-1.7, 0.95), (1.3, 0.95)]
    sill, head = base + 0.85, base + 2.10
    gone = lambda x, z: False
    for wall in range(4):
        along_x = wall < 2
        span = w if along_x else l
        fixed = (-1 if wall % 2 == 0 else 1) * (l if along_x else w) / 2
        wins = wins_front if wall == 0 else (wins_side if wall in (2, 3) else [])
        for c in range(courses):
            z = base + r + c * pitch + (0 if along_x else pitch / 2)
            spans = [(-span / 2 - 0.28, span / 2 + 0.28)]
            if sill < z < head:
                for x, ww in wins:
                    spans = [p for a, b in spans for p in ((a, min(b, x - ww / 2)), (max(a, x + ww / 2), b)) if p[1] - p[0] > 0.05]
            for a, b in spans:
                a -= k.rng.uniform(0, 0.05) if a < -span / 2 else 0
                b += k.rng.uniform(0, 0.05) if b > span / 2 else 0
                p = (lambda t: (t, fixed, z)) if along_x else (lambda t: (fixed, t, z))
                k.log("log", p(a), p(b), r, wobble=0.05)
        for x, ww in wins:
            yaw = {0: 0, 2: -90, 3: 90}[wall]
            pos = (x, fixed) if along_x else (fixed, x)
            window(k, place(pos[0], pos[1], (sill + head) / 2, yaw), ww, head - sill, "paint_white", 0.72, "paint_blue", 2 * r)
    rise = 2.35
    gx = w / 2 + 0.02
    n = int(w / 0.15)
    for i in range(n):  # gable boards
        x = -w / 2 + (i + 0.5) * w / n
        h = rise * (1 - abs(x) / (w / 2)) + 0.05
        for y in (-l / 2 - 0.03, l / 2 + 0.03):
            if y < 0 and i in (n // 2 + 6,):
                continue
            k.box("wood_old", (x, y, top + h / 2), (w / n - 0.008, 0.028, h), jitter=0.004)
    window(k, place(0, -l / 2 - 0.05, top + 0.95), 0.55, 0.6, "paint_white", 0.4, "paint_blue", 0.05)
    k.box("paint_white", (0, -l / 2 - 0.08, top + 0.02), (w + 0.5, 0.05, 0.18))
    for s in (-1, 1):  # barge boards
        a = math.atan2(rise, w / 2)
        ln = math.hypot(w / 2 + 0.45, rise * (w / 2 + 0.45) / (w / 2))
        m = Matrix.Translation((0, -l / 2 - 0.47, top + rise + 0.02)) @ Matrix.Rotation(s * a, 4, "Y")
        k.box("paint_blue", (s * ln / 2, 0, -0.04), (ln, 0.03, 0.2), m)
    gable_roof(k, w, l, top - 0.02, rise, keep=lambda x, y, side: not (side > 0 and 0.4 < x < 2.2 and -2.4 < y < -0.9))
    for z in range(16):  # chimney
        k.box("brick", (-0.8, 0.8, top + 1.2 + z * 0.15), (0.52, 0.52, 0.149), masonry=True)
    k.box("brick", (-0.8, 0.8, top + 1.2 + 16 * 0.15), (0.64, 0.64, 0.15), masonry=True)
    # porch on the right side towards the back
    for i in range(3):
        k.box("wood_old", (w / 2 + 0.75, l / 2 - 1.4, 0.12 + i * 0.16), (1.3 - i * 0.3, 1.3, 0.05))


def masonry_wall(k, m, length, z0, z1, thick, holes, present, inside="plaster"):
    """Courses of brick with openings; `present(t, z)` cuts the broken edge. Local X along, -Y outside."""
    course, half = 0.075, 0.13
    rows = round((z1 - z0) / course)
    cols = round(length / half)
    runs_prev, start = None, 0

    def flush(runs, a, b):
        for i, j, li, lj in runs or []:
            x0, x1 = i * half - length / 2, j * half - length / 2
            above = b < rows
            k.box("brick", ((x0 + x1) / 2, 0, z0 + (a + b) * course / 2), (x1 - x0, thick, (b - a) * course), m, masonry=True,
                  cuts={"+y": inside, "-x": "brick_core" if li else "brick", "+x": "brick_core" if lj else "brick", "+z": "brick_core"})

    for row in range(rows + 1):
        runs = []
        if row < rows:
            z = z0 + (row + 0.5) * course
            i = 0
            solid = []
            for c in range(cols):
                t = (c + 0.5) * half - length / 2
                hole = any(x - w / 2 < t < x + w / 2 and s < z < h for x, s, w, h in holes)
                # break along whole bricks: joints shift by half a brick each course
                tb = ((c + row % 2) // 2 * 2 - row % 2 + 1) * half - length / 2
                solid.append(0 if hole else (1 if present(tb, z) else -1))
            while i < cols:
                if solid[i] == 1:
                    j = i
                    while j < cols and solid[j] == 1: j += 1
                    runs.append((i, j, i > 0 and solid[i - 1] == -1, j < cols and solid[j] == -1))
                    i = j
                else:
                    i += 1
        if runs != runs_prev:
            if runs_prev is not None: flush(runs_prev, start, row)
            runs_prev, start = runs, row


def brick_house(k, w=8.0, l=9.0):
    """Two storeys, the front left corner is already down and shows what is inside."""
    t = 0.38
    h1, slab, top = 3.0, 0.22, 6.3
    bite = lambda d, z, s: d > (0 if z < 0.9 else min((z - 0.9) * 0.95, 2.9)) + jag(d, z, s) * 0.75 + jag(d, z, s + 9, 0.12) * 0.25
    win = lambda xs: [(x, z + 0.9, 1.1, z + 2.35) for x in xs for z in (0.15, h1 + slab)]
    k.box("concrete", (0, 0, 0.0), (w + 0.12, l + 0.12, 0.5))
    masonry_wall(k, place(0, -l / 2 + t / 2), w, 0.25, top, t, win([-2.4, 0.2, 2.6]), lambda a, z: bite(a + w / 2, z, 1))
    masonry_wall(k, place(-w / 2 + t / 2, 0, 0, -90), l, 0.25, top, t, win([-2.6, 0.2, 2.8]), lambda a, z: bite(l / 2 - a, z, 1.6))
    masonry_wall(k, place(0, l / 2 - t / 2, 0, 180), w, 0.25, top, t, win([0]), lambda a, z: True)
    masonry_wall(k, place(w / 2 - t / 2, 0, 0, 90), l, 0.25, top, t, win([-2, 1.5]), lambda a, z: True)
    for x in (-2.4, 0.2, 2.6):
        for z in (0.15, h1 + slab):
            if x > -1 or z < 1:
                if x < -1: continue
                window(k, place(x, -l / 2 + 0.16, z + 1.625), 1.1, 1.45, "paint_white", 0.55)
            if x > -1:
                k.box("concrete", (x, -l / 2 + 0.17, z + 2.42), (1.5, 0.40, 0.14))
                k.box("concrete", (x, -l / 2 - 0.02, z + 0.87), (1.3, 0.16, 0.06))
    for y in (-0.2, -2.8):
        for z in (0.15, h1 + slab):
            window(k, place(-w / 2 + 0.16, y + 0.0, z + 1.625, -90), 1.1, 1.45, "paint_white", 0.55)
    # floor plates with a torn corner and bare rebar
    for z, cut in ((h1, 1.7), (top - 0.02, 3.3)):
        x0, y0, x1, y1 = -w / 2 + 0.06, -l / 2 + 0.06, w / 2 - 0.06, l / 2 - 0.06
        tear = []
        n = 11
        for i in range(n + 1):
            a = math.pi / 2 * i / n
            q = cut * (1 + jag(i * 0.9, z, 3) * 0.45)
            tear.append((x0 + q * math.cos(a) ** 0.8, y0 + q * math.sin(a) ** 0.8))
        k.slab("concrete", [(x1, y0), (x1, y1), (x0, y1)] + tear[::-1], z, z + slab)
        for i in range(1, n, 1):
            px, py = tear[i]
            a = math.pi / 2 * i / n + k.rng.uniform(-0.3, 0.3)
            ln = k.rng.uniform(0.25, 0.7)
            p = [Vector((px + 0.1 * math.cos(a), py + 0.1 * math.sin(a), z + 0.09))]
            for s in range(4):
                p.append(p[-1] - Vector((math.cos(a), math.sin(a), 0.25 + s * 0.35)) * ln / 4)
            k.tube("rebar", p, 0.011, 5)
    # rooms: partitions, wallpaper, a door and what was left behind
    for z in (0.25, h1 + slab):
        k.box("wallpaper", (0.9, 0.4, z + 1.36), (0.14, l - 0.9 - 0.8, 2.72), masonry=True)
        k.box("wallpaper", (-1.55, 1.7, z + 1.36), (4.8, 0.14, 2.72), masonry=True)
        k.box("paint_white", (-1.4, 1.60, z + 1.02), (0.92, 0.06, 2.04))
        k.box("wood_old", (-1.4, 1.565, z + 1.0), (0.78, 0.05, 1.92))
    f = h1 + slab
    k.box("wood_old", (0.45, -0.3, f + 0.95), (0.6, 1.2, 1.9)); k.box("wood_raw", (0.13, -0.3, f + 0.95), (0.03, 0.03, 1.8))
    k.box("wood_old", (-2.9, 0.75, f + 0.45), (0.95, 1.7, 0.07))
    k.box("cloth", (-2.9, 0.75, f + 0.56), (0.9, 1.65, 0.16), jitter=0.02)
    for dx in (-0.42, 0.42):
        for dy in (-0.8, 0.8):
            k.box("rust", (-2.9 + dx, 0.75 + dy, f + 0.42), (0.04, 0.04, 0.84))
    k.box("wood_old", (-1.2, 0.8, f + 0.42), (0.42, 0.42, 0.04))
    k.box("wood_old", (-1.2, 1.0, f + 0.70), (0.42, 0.03, 0.5))
    for dx in (-0.18, 0.18):
        for dy in (-0.18, 0.18):
            k.box("wood_old", (-1.2 + dx, 0.8 + dy, f + 0.2), (0.04, 0.04, 0.4))
    gable = 2.3
    for y in (-l / 2 + 0.2, l / 2 - 0.2):
        n = int(w / 0.16)
        for i in range(n):
            x = -w / 2 + (i + 0.5) * w / n
            if y < 0 and x < -0.9 + k.rng.uniform(-0.4, 0.4):
                continue
            h = gable * (1 - abs(x) / (w / 2)) + 0.03
            k.box("wood_old", (x, y, top + 0.2 + h / 2), (w / n - 0.008, 0.028, h), jitter=0.004)
    gable_roof(k, w, l, top + 0.18, gable, keep=lambda x, y, side: not (side < 0 and x < -0.2 and y < -1.9 + jag(x, y, 5, 1.3) * 1.6))


def rubble(k, spots, count, seed=3):
    """Bricks, lumps of wall and splinters lying in heaps; spots are (x, y, radius, height)."""
    r = k.rng
    for x, y, rad, h in spots:
        for _ in range(count):
            q = abs(r.gauss(0, 0.5)); a = r.uniform(0, math.tau)
            px, py = x + math.cos(a) * q * rad, y + math.sin(a) * q * rad
            lift = max(h * (1 - q) * 0.95, 0) * r.uniform(0.75, 1.0)
            m = place(px, py, lift + 0.04, r.uniform(0, 360), r.uniform(-35, 35), r.uniform(-35, 35))
            kind = r.random()
            if kind < 0.72:
                s = 1 if r.random() < 0.6 else r.uniform(0.4, 0.8)
                k.box("brick_core", (0, 0, 0), (0.25 * s, 0.12, 0.065), m, jitter=0.012)
            elif kind < 0.90:
                n = r.randint(2, 4)
                for c in range(n):
                    k.box("brick", (r.uniform(-0.06, 0.06), 0, c * 0.075), (r.uniform(0.35, 0.8), 0.25, 0.075), m, jitter=0.01, cuts={"-x": "brick_core", "+x": "brick_core", "+z": "brick_core"})
            elif kind < 0.96:
                k.box("concrete", (0, 0, 0), (r.uniform(0.3, 0.7), r.uniform(0.25, 0.5), 0.2), m, jitter=0.06)
            else:
                k.box("wood_raw", (0, 0, 0.1), (0.09, r.uniform(0.6, 1.6), 0.035), m, jitter=0.01)


def water_tower(k):
    """Steel village water tower: a thin trunk and a wide tank."""
    k.lathe("concrete", [(1.5, 0), (1.5, 0.35), (0, 0.35)], 16)
    k.lathe("rust", [(0.72, 0.3), (0.72, 9.2), (1.62, 10.5), (1.62, 14.8), (0.35, 15.9), (0.35, 16.3), (0, 16.35)], 28)
    for z in (2.6, 5.2, 7.8):
        k.lathe("rust", [(0.72, z), (0.77, z + 0.02), (0.77, z + 0.14), (0.72, z + 0.16)], 28)
    for z in (10.5, 12.6, 14.75):
        k.lathe("rust", [(1.62, z), (1.68, z + 0.02), (1.68, z + 0.13), (1.62, z + 0.15)], 28)
    for x in (-0.22, 0.22):
        k.tube("rebar", [(x, -0.95, 0.4), (x, -0.95, 9.3), (x, -1.86, 10.5), (x, -1.86, 14.9)], 0.022, 5)
    z = 0.8
    while z < 14.8:
        y = -0.95 if z < 9.3 else (-1.86 if z > 10.5 else -0.95 - (z - 9.3) * 0.76)
        k.tube("rebar", [(-0.22, y, z), (0.22, y, z)], 0.014, 5)
        z += 0.33
    for a in (30, 150, 270):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        k.tube("rebar", [(c * 0.75, s * 0.75, 8.8), (c * 6.5, s * 6.5, 0)], 0.016, 4)
