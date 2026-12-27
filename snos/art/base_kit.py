"""What the scripts of the brigade's yard share: turns, painted pictures and dark planks."""
import math
import bmesh
from mathutils import Matrix, Vector

R, T = Matrix.Rotation, Matrix.Translation
rad = math.radians
OLD, DARK, RUST, BOARD, IRON = "wood_old", "steel_dark", "rust", "board_dark", "iron"
SHEET = 1024
face = R(rad(-90), 4, "Z")        # a plate drawn as (x, z) that looks to -Y: thick from -x0 to -x1


def up(x, y, z): return T((x, y, z)) @ R(rad(90), 4, "X")      # turned parts: axis up
def out(x, y, z): return T((x, y, z)) @ R(rad(180), 4, "Z")    # axis towards the one who looks


def ring(m, part, mat, middle, r, thick, turn=None, sides=32, tube=10):
    """A torus round the Y axis."""
    line = [(r + thick * math.cos(a), thick * math.sin(a)) for a in [i * math.tau / tube for i in range(tube + 1)]]
    return m.turned(part, mat, line, T(middle) @ (turn or Matrix.Identity(4)), sides)


def picture(m, part, surface, box, x0, x1, z0, z1, y, sheet=(SHEET, SHEET)):
    """A piece of a painted sheet, `box` in its pixels from the upper left corner."""
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in ((x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1))]; bm.faces.new(vs)
    ob = m._keep(part, bm, surface, None, False)
    u0, v1, u1, v0 = box[0] / sheet[0], 1 - box[1] / sheet[1], box[2] / sheet[0], 1 - box[3] / sheet[1]
    for i, c in zip(ob.data.polygons[0].loop_indices, ((u0, v0), (u1, v0), (u1, v1), (u0, v1))): ob.data.uv_layers[0].data[i].uv = c
    return ob


def boards(m, part, x0, x1, z0, z1, n, y=0.0, thick=0.03):
    """Lying planks, painted dark so that chalk shows."""
    h = (z1 - z0) / n
    for i in range(n): m.block(part, BOARD, ((x0 + x1) / 2, y + thick / 2, z0 + (i + 0.5) * h), (x1 - x0, thick, h - 0.006), 0.004, 1)


def tin_lamp(m, part, x, y, z, out_by=0.55):
    """A tin shade on a bent pipe: comes over the edge of the board and shines down on it."""
    m.pipe(part, DARK, [(x, y, z - 0.25), (x, y, z + 0.22), (x, y - out_by, z + 0.30), (x, y - out_by, z + 0.16)], 0.014, 8, 0.12, 5)
    m.turned(part, "machine_green", [(0.030, 0.17), (0.045, 0.15), (0.05, 0.10), (0.17, 0.0), (0.175, -0.005), (0.165, 0.0), (0.045, 0.092), (0.0, 0.10)], up(x, y - out_by, z), 22)
