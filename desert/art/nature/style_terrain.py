"""Terrain and layout for the four style frames. Run: bpy-python art/nature/style_terrain.py OUT [variant…]
Godot axes: x right, y up, the camera looks along -z. The car stands at the origin."""
import json
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import numpy as np  # noqa: E402
from noise import fbm, smooth, value  # noqa: E402

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "world"))
import world  # noqa: E402

OUT = sys.argv[1]

V = {
    "gold": dict(seed=5, dunes=[(125, 21.0, 0), (34, 3.2, 1)], wind=128, clay=0.0, sun=(48, 15), swell=6,
                 rocks=[("butte_a", -330, -980, 1.5, 20), ("butte_b", 240, -1250, 1.6, 80), ("butte_c", -120, -1150, 1.4, 0)],
                 scatter=(26, 12, 0, 0.0), car_yaw=-14, turn=0.020),
    "red": dict(seed=21, dunes=[(60, 2.6, 0)], wind=40, clay=1.0, sun=(-58, 21), swell=5,
                rocks=[("arch", -34, -118, 1.0, 12), ("butte_a", 95, -330, 1.3, 40), ("butte_c", 26, -420, 1.4, 10), ("butte_b", -240, -520, 1.7, 150), ("butte_a", -90, -800, 2.0, 200),
                       ("spire", 58, -190, 1.0, 0), ("ledge", 27, -62, 0.8, 30), ("ledge", -60, -95, 1.3, 130), ("butte_b", 330, -900, 2.2, 10), ("butte_c", -330, -760, 2.0, 0)],
                scatter=(70, 60, 26, 1.0), car_yaw=10, turn=-0.018),
    "haze": dict(seed=33, dunes=[(80, 9.0, 0), (24, 1.8, 1)], wind=20, clay=0.35, sun=(9, 11), swell=4,
                 rocks=[("spire", -30, -95, 1.2, 0), ("butte_c", 46, -170, 0.8, 50), ("butte_a", -110, -260, 1.0, 100), ("spire", 12, -210, 1.8, 90), ("butte_c", -44, -330, 1.3, 10)],
                 scatter=(34, 26, 8, 0.5), car_yaw=22, turn=-0.03),
    "dusk": dict(seed=48, dunes=[(150, 17.0, 0), (42, 2.6, 1)], wind=115, clay=0.15, sun=(-30, 9), swell=8,
                 rocks=[("butte_c", 70, -430, 1.7, 0), ("butte_a", 190, -640, 1.5, 60), ("spire", 105, -400, 1.6, 10), ("butte_b", -420, -1000, 1.8, 0), ("ledge", -26, -58, 0.8, 100)],
                 scatter=(30, 30, 6, 0.2), car_yaw=-20, turn=0.028),
}


# Places on the real map: x, z, heading in degrees from north.
PLACES = {
    "all": dict(at=(60, 520, 0), seed=8, scatter=(30, 26, 8, 0), car_yaw=0, turn=0.0, clay=0),
    "to_red": dict(at=(-850, 60, 0), seed=5, scatter=(34, 26, 14, 0), car_yaw=-12, turn=0.02, clay=0),
    "to_dusk": dict(at=(700, -60, 0), seed=6, scatter=(36, 28, 10, 0), car_yaw=12, turn=-0.02, clay=0),
    "to_haze": dict(at=(-40, 930, 90), seed=7, scatter=(34, 26, 8, 0), car_yaw=14, turn=-0.02, clay=0),
}


def to_world(x, z, off, heading):
    a = math.radians(heading)
    return off[0] + x * math.cos(a) - z * math.sin(a), off[1] + x * math.sin(a) + z * math.cos(a)


def make_height(c, off):
    a = math.radians(c.get("wind", 122))
    ca, sa = math.cos(a), math.sin(a)

    def raw(x, z):
        if "at" in c:
            return world.terrain(*to_world(np.asarray(x, float), np.asarray(z, float), off, c["at"][2]))
        x = np.asarray(x, float) + off[0]
        z = np.asarray(z, float) + off[1]
        h = c["swell"] * fbm(x / 260, z / 260, 0, 3, c["seed"] + 90)
        clay = smooth(0.52, 0.30, value(x / 95, z / 95, 0, c["seed"] + 70) * 0.5 + 0.5 + (0.5 - c["clay"]) * 1.1) if c["clay"] else np.zeros_like(h)
        for lam, H, k in c["dunes"]:
            u, v = x * ca + z * sa, -x * sa + z * ca
            if k:
                u, v = u * 0.94 + v * 0.34, v * 0.94 - u * 0.34
            w = u / lam + 0.62 * fbm(u / lam * 0.45, v / lam * 0.33, 0, 3, c["seed"] + k * 7) + 0.10 * value(v / lam * 1.1, u / lam * 0.6, 0, c["seed"] + 3)
            t = w - np.floor(w)
            amp = 0.30 + 0.85 * (value(np.floor(w) * 7.7, v / lam * 0.55, 0, c["seed"] + 13 + k) * 0.5 + 0.5)
            crest = 0.70
            stoss = np.sin(np.clip(t / crest, 0, 1) * np.pi / 2) ** 1.7
            lee = np.clip((1 - t) / (1 - crest), 0, 1)
            lee = lee * lee * (2.05 - 1.05 * lee)          # soft foot, straight slip face, sharp crest
            h = h + H * amp * np.where(t < crest, stoss, lee) * (1 - 0.88 * clay)
        return h, clay

    # A flat pad under the car, blended into the slope around it.
    g = np.linspace(-3, 3, 13)
    gx, gz = np.meshgrid(g, g)
    hh, _ = raw(gx.ravel(), gz.ravel())
    A = np.stack([gx.ravel(), gz.ravel(), np.ones(gx.size)], 1)
    px, pz, p0 = np.linalg.lstsq(A, hh, rcond=None)[0]

    def height(x, z):
        h, clay = raw(x, z)
        r = np.hypot(x, z)
        w = smooth(16, 4.5, r)
        return h * (1 - w) + (px * np.asarray(x) + pz * np.asarray(z) + p0) * w - p0, clay

    return height, (px, pz)


def bake(c, name, off):
    height, plane = make_height(c, off)
    place = "at" in c
    n, R, lin = (700, 1700.0, 0.06) if place else (900, 1700.0, 0.05)
    s = np.linspace(-1, 1, n)
    w = R * (lin * s + (1 - lin) * s**3)
    X, Z = np.meshgrid(w, w)
    Z = Z - 14                                               # densest in front of the camera
    H, clay = height(X, Z)
    # Raster for sun shadow and occlusion
    m, E = (700, 700.0) if place else (1500, 700.0)
    g = np.linspace(-E, E, m)
    gx, gz = np.meshgrid(g, g)
    G, _ = height(gx, gz - 200)

    def sample(x, z):
        u = np.clip((x + E) / (2 * E) * (m - 1), 0, m - 1.001)
        v = np.clip((z + 200 + E) / (2 * E) * (m - 1), 0, m - 1.001)
        i, j = u.astype(int), v.astype(int)
        fu, fv = u - i, v - j
        return (G[j, i] * (1 - fu) + G[j, i + 1] * fu) * (1 - fv) + (G[j + 1, i] * (1 - fu) + G[j + 1, i + 1] * fu) * fv

    az, el = np.radians(c["sun"][0]), np.radians(c["sun"][1])
    sun = np.array([np.sin(az) * np.cos(el), np.sin(el), -np.cos(az) * np.cos(el)])
    sh = np.ones_like(H)
    occ = np.zeros_like(H)
    for d in np.geomspace(1.2, 420, 46):
        q = sample(X + sun[0] * d, Z + sun[2] * d)
        sh = np.minimum(sh, ((H + sun[1] * d + 0.12) - q) / (d * 0.045 + 0.05))
    for d in (3, 8, 20, 45):
        for a in np.arange(8) * np.pi / 4:
            occ += np.clip((sample(X + np.cos(a) * d, Z + np.sin(a) * d) - H) / d, 0, 1)
    sh = smooth(0, 1, sh)
    ao = np.clip(1 - occ / 32 * 1.5, 0.35, 1)
    e = np.maximum(0.12, np.gradient(w)[None, :] * 0.7 + 0 * X)
    e = np.maximum(e, e.T)
    if place:
        nx, nz = -np.gradient(H, w, axis=1), -np.gradient(H, w, axis=0)
    else:
        nx = (height(X - e, Z)[0] - height(X + e, Z)[0]) / (2 * e)
        nz = (height(X, Z - e)[0] - height(X, Z + e)[0]) / (2 * e)
    L = np.sqrt(nx**2 + nz**2 + 1)
    slope = np.degrees(np.arccos(1 / L))
    ripple = smooth(27, 17, slope) * (0.45 + 0.55 * smooth(-0.4, 0.5, fbm(X / 23, Z / 23, 0, 2, 5)))
    d = f"{OUT}/{name}"
    os.makedirs(d, exist_ok=True)
    np.stack([X, H, Z], -1).astype("<f4").tofile(d + "/verts.bin")
    np.stack([nx / L, 1 / L, nz / L], -1).astype("<f4").tofile(d + "/normals.bin")
    np.stack([sh, ao, clay, ripple], -1).astype("<f4").tofile(d + "/colors.bin")
    i = (np.arange(n - 1)[:, None] * n + np.arange(n - 1)[None]).ravel()
    np.stack([i, i + 1, i + n, i + 1, i + n + 1, i + n], -1).astype("<i4").tofile(d + "/index.bin")

    rng = np.random.default_rng(c["seed"])
    items = []
    for nm, x, z, sc, yaw in c.get("rocks", []):
        a = np.linspace(0, 2 * np.pi, 12)
        base = min(height(x + np.cos(a) * q * sc, z + np.sin(a) * q * sc)[0].min() for q in (0, 8, 14, 21))
        items.append([nm, x, float(base) - 0.6 * sc, z, sc, yaw])
    wind = c.get("wind", 128)
    extra = {}
    if place:
        h0 = c["at"][2]
        a = math.radians(h0)
        for nm, wx, wz, sc, yaw in world.rocks():
            dx, dz = wx - off[0], wz - off[1]
            x, z = dx * math.cos(a) + dz * math.sin(a), -dx * math.sin(a) + dz * math.cos(a)
            if math.hypot(x, z) < 1650 and z < 40:
                q = np.linspace(0, 2 * np.pi, 12)
                base = min(height(x + np.cos(q) * k * sc, z + np.sin(q) * k * sc)[0].min() for k in (0, 8, 14))
                items.append([nm, x, float(base) - 0.6 * sc, z, sc, yaw + h0])
        k = 512
        g = (np.arange(k) + 0.5) / k * 2 * R - R
        bx, bz = np.meshgrid(g, g)
        world.weights(*to_world(bx, bz, off, h0)).astype("<f4").tofile(d + "/biomes.bin")
        ahead = to_world(np.array([0.0]), np.array([-45.0]), off, h0)
        extra = dict(weights=world.weights(*ahead)[0].tolist(), biome_size=k, half=R)
        wind = 122 - h0
    grass, bushes, stones, veg = c["scatter"]

    def put(names, count, r0, r1, s0, s1, sink):
        for _ in range(count):
            r = r0 + (r1 - r0) * rng.uniform() ** 1.5
            a = rng.uniform(-1.05, 1.05)
            x, z = r * math.sin(a), 6 - r * math.cos(a)
            if abs(x) < 3.4 and -8 < z < 8:
                continue
            h, _ = height(np.array([x]), np.array([z]))
            sc = s0 + (s1 - s0) * rng.uniform() ** 3
            items.append([str(rng.choice(names)), x, float(h[0]) - sink * sc, z, float(sc), float(rng.uniform(0, 360))])
    put(["grass_a", "grass_b", "grass_a"], grass * 3, 5, 75, 0.7, 1.7, 0.02)
    put(["bush_a", "bush_b"], bushes, 9, 90, 0.7, 2.0, 0.03)
    put(["boulder_a", "boulder_b", "boulder_c"], stones, 12, 110, 0.25, 2.8, 0.25)
    put(["pebble"], stones * 9, 3.5, 40, 0.03, 0.16, 0.2)
    json.dump(dict(items=items, plane=[float(plane[0]), float(plane[1])], sun=sun.tolist(), car_yaw=c["car_yaw"], turn=c["turn"], wind=wind, n=n, **extra), open(d + "/meta.json", "w"))
    return sh


def tracks(c, name):
    """Tread prints from behind the car up to its wheels: normal xy, darkening, mask. 40×40 m."""
    n, S = 2048, 40.0
    g = (np.arange(n) + 0.5) / n * S - S / 2
    X, Z = np.meshgrid(g, g)
    Z = Z + 12
    yaw = math.radians(c["car_yaw"])
    fx, fz = math.sin(yaw), -math.cos(yaw)
    # distance back along the path (parabola) and sideways offset
    s = -(X * fx + Z * fz)
    side = X * -fz + Z * fx - c["turn"] * s * s
    h = np.zeros_like(X)
    m = np.zeros_like(X)
    for wx, wid in ((-0.80, 0.30), (0.80, 0.30)):
        o = (side - wx - 0.02 * np.sin(s * 0.9)) / (wid / 2)
        on = smooth(1.05, 1.35, s)                           # prints start under the rear axle
        inside = smooth(1.08, 0.88, np.abs(o)) * on
        berm = np.exp(-((np.abs(o) - 1.35) / 0.28) ** 2) * on
        tread = 0.5 + 0.5 * np.tanh(4 * np.sin((s + np.abs(o) * 0.055) * 2 * np.pi / 0.135))
        h += berm * 0.028 - inside * (0.034 - tread * 0.017)
        m = np.maximum(m, np.maximum(inside, berm * 0.55))
    h += fbm(X * 7, Z * 7, 0, 3, 3) * 0.006 * m
    px = S / n
    dx, dz = np.gradient(h, px, axis=1), np.gradient(h, px, axis=0)
    L = np.sqrt(dx**2 + dz**2 + 1)
    fade = smooth(20, 15, np.abs(X)) * smooth(32, 26, Z)
    import bpy
    pxs = np.ones((n, n, 4), np.float32)
    pxs[..., 0] = 0.5 - dx / L * 0.5 * fade
    pxs[..., 1] = 0.5 - dz / L * 0.5 * fade
    pxs[..., 2] = np.clip(0.5 + h * 9 * fade, 0, 1)
    pxs[..., 3] = m * fade
    im = bpy.data.images.new("t", n, n, alpha=True)
    im.colorspace_settings.name = "Non-Color"
    im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(pxs[::-1].ravel())
    im.filepath_raw = f"{OUT}/{name}/tracks.png"
    im.file_format = "PNG"
    im.save()


def choose(c):
    """A lit, gentle spot with an open view and dunes rising further away."""
    rng = np.random.default_rng(c["seed"] + 1)
    best, spot = -1e9, (0, 0)
    place = "at" in c
    az, el = np.radians(c["sun"][0]), np.radians(c["sun"][1])
    sd = np.array([np.sin(az) * np.cos(el), np.sin(el), -np.cos(az) * np.cos(el)])
    for _ in range(60 if place else 160):
        off = np.array(c["at"][:2]) + rng.uniform(-70, 70, 2) if place else rng.uniform(-900, 900, 2)
        hf, pl = make_height(c, off)
        tilt = math.degrees(math.atan(math.hypot(*pl)))
        near = hf(np.array([0, 0, 2, -2, 5, -5]), np.array([7, -8, -16, -16, -26, -26]))[0]
        k = np.geomspace(2, 300, 30)
        lit = min((sd[1] * k + 0.3 - hf(sd[0] * k, sd[2] * k)[0]) / k)
        far = hf(np.linspace(-90, 90, 13), np.full(13, -130.0))[0]
        score = -abs(tilt - 4) * 0.6 - abs(near[1:]).max() * 0.55 - max(0, near[0]) * 3 + min(0, lit) * 60 + min(far.max(), 20) * 0.35 + (far.max() - far.min()) * 0.12
        if score > best:
            best, spot = score, tuple(off)
    return spot


for name in sys.argv[2:] or V:
    c = V.get(name) or PLACES[name]
    if "at" in c:
        c["sun"] = (world.SUN[0] - c["at"][2], world.SUN[1])
    off = choose(c)
    bake(c, name, off)
    tracks(c, name)
    print(name, "ok", [round(v) for v in off])
