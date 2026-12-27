"""Where the brigade drinks its tea in the evening and keeps what it has found: a roof on four posts, a shelf along the
back, a table and benches, a rug on the wall; and the tags for what has not been found yet. base_things.py puts it into its file."""
import math
from base_kit import DARK, OLD, R, RUST, T, out, picture, rad, up

W, D = 2.10, 1.30           # half of the floor
SHELF = 1.36                # height of the shelf, see BaseShelf.FINDS


def nook(m):
    p = "nook"; low, high = 2.22, 2.66
    for i in range(12): m.block(p, OLD, (-W + (i + 0.5) * 2 * W / 12, 0, 0.055), (2 * W / 12 - 0.010, 2 * D, 0.030), 0, 1)
    for y in (-D + 0.1, 0, D - 0.1): m.block(p, OLD, (0, y, 0.02), (2 * W, 0.09, 0.04), 0, 1)
    for q in (-1, 1):
        m.block(p, "log", (q * (W - 0.07), -D + 0.07, high / 2), (0.11, 0.11, high), 0.012, 1); m.block(p, "log", (q * (W - 0.07), D - 0.07, low / 2), (0.11, 0.11, low), 0.012, 1)
        m.pipe(p, "log", [(q * (W - 0.12), -D + 0.09, high - 0.52), (q * (W - 0.55), -D + 0.09, high - 0.08)], 0.034, 6)
    slope = math.atan2(high - low, 2 * D - 0.14); at = T((0, 0, (high + low) / 2 + 0.05)) @ R(-slope, 4, "X")
    for y in (-D + 0.07, D - 0.07): m.block(p, "log", (0, y, (high if y < 0 else low) + 0.03), (2 * W + 0.30, 0.10, 0.10), 0.010, 1)
    for i in range(5): m.block(p, "log", (0, 0, 0), (0.06, 2 * D + 0.36, 0.08), 0.006, 1).matrix_world = at @ T((-W + 0.1 + i * (2 * W - 0.2) / 4, 0, 0.055))
    # corrugated sheets, one of them newer than the others
    n = 40; wave = [(-W - 0.28 + i * (2 * W + 0.56) / n, 0.022 * math.cos(i * math.pi)) for i in range(n + 1)]
    for k, mat in enumerate((RUST, RUST, "zinc", RUST)):
        part = wave[k * 10:k * 10 + 11]; line = [(x, z) for x, z in part] + [(x, z + 0.006) for x, z in part[::-1]]
        ob = m.plate(p, mat, line, -D - 0.34, D + 0.22, 0, 1); ob.matrix_world = at @ T((0, 0, 0.10 + 0.006 * (k % 2))) @ R(rad(90), 4, "Z") @ R(rad(180), 4, "Z")
    # the back and half a side, boards with gaps where the evening shines through
    h = 0.150
    for i in range(12): m.block(p, "fence" if i % 4 else OLD, (0, D - 0.015, 0.22 + i * (h + 0.012)), (2 * W, 0.024, h), 0, 1)
    for i in range(6): m.block(p, "fence" if i % 3 else OLD, (W - 0.012, 0.40, 0.22 + i * (h + 0.012)), (0.024, 2 * D - 0.95, h), 0, 1)
    # the shelf and the rug
    m.block(p, OLD, (0, D - 0.19, SHELF - 0.016), (2 * W - 0.30, 0.34, 0.032), 0.004, 1)
    for i in range(5): x = -W + 0.3 + i * (2 * W - 0.6) / 4; m.pipe(p, DARK, [(x, D - 0.035, SHELF - 0.24), (x, D - 0.32, SHELF - 0.04)], 0.010, 6)
    picture(m, p, "sign_plates", (1, 491, 519, 809), -0.95, 0.55, 0.40, 1.24, D - 0.036)
    # over the way in
    m.block(p, OLD, (0.0, -D - 0.005, high + 0.02), (1.40, 0.022, 0.26), 0.004, 1); picture(m, p, "sign_plates", (1, 819, 519, 907), -0.68, 0.68, high - 0.09, high + 0.13, -D - 0.0175)
    furniture(m, p)
    tags(m)


def furniture(m, p):
    # the table, oilcloth on it, mugs, sugar and a game of dominoes left where it was
    for i in range(4): m.block(p, OLD, (0, -0.36 + i * 0.19, 0.79), (1.50, 0.18, 0.035), 0.005, 1)
    for q in (-1, 1):
        for s in (-1, 1): m.block(p, OLD, (q * 0.62, -0.075 + s * 0.26, 0.42), (0.075, 0.075, 0.71), 0.005, 1)
        m.block(p, OLD, (q * 0.62, -0.075, 0.70), (0.05, 0.56, 0.09), 0.004, 1)
    for x, y, mat, turn in ((-0.48, -0.26, "paint_white", 0.6), (0.50, -0.20, "paint_blue", 2.4), (0.34, 0.12, "paint_white", 5.2), (-0.40, 0.14, "paint_red", 4.0)):
        m.turned(p, mat, [(0.036, 0.808), (0.042, 0.814), (0.043, 0.896), (0.038, 0.896), (0.038, 0.874)], up(x, y, 0), 11); m.turned(p, RUST, [(0, 0.874), (0.038, 0.874)], up(x, y, 0), 11)
        c, s = math.cos(turn), math.sin(turn); m.pipe(p, mat, [(x + c * 0.040, y + s * 0.040, 0.878), (x + c * 0.074, y + s * 0.074, 0.872), (x + c * 0.074, y + s * 0.074, 0.836), (x + c * 0.040, y + s * 0.040, 0.828)], 0.0055, 5, 0.012, 2)
    for x, y, a in ((0.10, -0.33, 0), (0.15, -0.33, 0), (0.20, -0.32, 6), (0.245, -0.30, 60), (0.255, -0.25, 86), (0.04, -0.29, 40), (-0.02, -0.30, 14)): m.block(p, "tape", (x, y, 0.816), (0.044, 0.023, 0.010), 0.002, 1, R(rad(a), 4, "Z"))
    m.block(p, "paint_yellow", (-0.62, 0.02, 0.835), (0.13, 0.085, 0.055), 0.006, 1)
    # benches: one along the back with a blanket on it, one at the side, two logs before the table
    m.block(p, OLD, (-0.10, 0.80, 0.50), (3.10, 0.36, 0.045), 0.006, 1)
    for x in (-1.45, -0.10, 1.25): m.block(p, OLD, (x, 0.80, 0.27), (0.06, 0.32, 0.42), 0.004, 1)
    blanket = [(-0.36, 0.532), (0.36, 0.532), (0.36, 0.545), (-0.36, 0.545)]
    m.block(p, "cloth_blue", (-1.10, 0.79, 0.533), (0.74, 0.39, 0.018), 0.006, 1); m.block(p, "cloth_blue", (-1.10, 0.600, 0.42), (0.74, 0.014, 0.23), 0.005, 1)
    for z in (0.34, 0.37): m.block(p, "paint_white", (-1.10, 0.592, z), (0.742, 0.004, 0.014), 0, 1)
    for x, y, r, h in ((-0.42, -0.86, 0.17, 0.46), (0.50, -0.90, 0.19, 0.43)):
        m.turned(p, "bark", [(r, 0.07), (r * 1.03, 0.10), (r, 0.07 + h * 0.5), (r * 1.02, 0.06 + h)], up(x, y, 0), 14); m.turned(p, "wood_end", [(0, 0.0605 + h), (r * 1.02, 0.06 + h)], up(x, y, 0), 14)
    # a calendar of another year, a padded jacket on its hook and a box of tools under the bench
    m.block(p, "paint_white", (1.10, 1.265, 0.98), (0.26, 0.006, 0.34), 0, 1); m.block(p, "paint_red", (1.10, 1.261, 1.09), (0.26, 0.004, 0.11), 0, 1); m.block(p, "paint_grey", (1.10, 1.261, 0.93), (0.21, 0.003, 0.17), 0, 1)
    m.block(p, "machine_green", (0.62, 0.78, 0.20), (0.52, 0.24, 0.22), 0.010, 1); m.pipe(p, DARK, [(0.46, 0.78, 0.31), (0.46, 0.78, 0.37), (0.78, 0.78, 0.37), (0.78, 0.78, 0.31)], 0.009, 6, 0.02, 3)


def tags(m):
    """A card that stands on the shelf, and a peg for the ground: something is still missing here."""
    box = (309, 913, 437, 1022)
    m.plate("ask", OLD, [(-0.05, 0.0), (0.0, 0.0), (0.0, 0.004), (-0.05, 0.004)], -0.05, 0.05, 0, 1); ob = m.block("ask", OLD, (0, 0, 0.082), (0.18, 0.008, 0.155), 0.002, 1); ob2 = picture(m, "ask", "sign_plates", box, -0.086, 0.086, 0.009, 0.155, -0.0048)
    for o in (ob, ob2): o.matrix_world = R(rad(-12), 4, "X") @ o.matrix_world
    m.block("ask_big", OLD, (0, 0.02, 0.32), (0.05, 0.035, 0.66), 0.004, 1); m.block("ask_big", OLD, (0, -0.005, 0.56), (0.40, 0.016, 0.34), 0.003, 1); picture(m, "ask_big", "sign_plates", box, -0.185, 0.185, 0.402, 0.718, -0.0140)
    for x in (-0.012, 0.012): m.turned("ask_big", RUST, [(0, 0), (0.007, 0), (0, 0.005)], out(x, -0.014, 0.70), 6)
