# Witzkrieg A19: the authored opening's fitting tools. layout.py holds the layout (the source of
# truth); draw.py projects it through the reference camera onto the reference; gen.py writes
# scripts/witzkrieg/opening/opening_layout.gd from it; plan.py draws the plan and elevations.
# Run from the repository root: python3 tools/witzkrieg/opening_fit/draw.py out.jpg
# The opening's authored layout, in metres. X right, Z ahead of the reference camera,
# heights above the floor at that point. Mirrored 1:1 into Godot (world = (X, y, -Z)).
import math
EYE = 1.65
FOV_V = 60.0
PITCH = -5.5          # degrees, negative = down
YAW = 0.0             # degrees, positive = turned right
CAM_X = 0.0
CAM_Z = 0.0

def floor_y(z):
    # flat to Z0, then a smooth rise (the walkway climbs into the distance)
    z0, z1, rise = 5.0, 16.0, 0.30
    if z <= z0: return 0.0
    t = min((z - z0) / (z1 - z0), 1.0)
    return rise * t * t * (3 - 2 * t) if t < 1 else rise + (z - z1) * 0.0

# wall vertices: (X, Z, timber top, ground level, parapet top). Between the timber top and the
# ground level the face is a sandbag revetment (the near left); above the ground, the parapet.
LEFT = [(-1.35, -8.0, 1.00, 1.85, 2.15), (-1.40, 1.0, 1.00, 1.85, 2.20), (-1.40, 2.2, 1.00, 1.85, 2.22),
        (-1.40, 2.35, 1.82, 1.85, 2.25), (-1.40, 3.2, 1.82, 1.85, 2.25),
        (-0.86, 4.4, 1.85, 1.85, 2.30), (-0.86, 6.0, 1.80, 1.80, 2.20), (0.00, 7.1, 1.73, 1.73, 2.04),
        (1.00, 9.0, 1.70, 1.70, 2.00), (2.20, 10.8, 1.70, 1.70, 2.00), (3.60, 12.3, 1.70, 1.70, 2.00), (5.0, 13.5, 1.70, 1.70, 2.00)]
RIGHT = [(2.60, -8.0, 2.30, 2.30, 2.85), (2.70, 0.8, 2.30, 2.30, 2.85), (2.72, 3.6, 2.21, 2.21, 2.38),
         (2.72, 6.3, 2.05, 2.05, 2.10), (3.04, 7.8, 2.02, 2.02, 2.10), (3.80, 9.5, 2.00, 2.00, 2.10),
         (5.00, 11.0, 2.00, 2.00, 2.10), (6.40, 12.3, 2.00, 2.00, 2.10)]
# duckboard centreline (X, Z) and width
DUCK = [(0.35, -6.0), (0.38, 0.0), (0.40, 2.3), (0.64, 3.3), (1.10, 5.5), (1.69, 7.25), (2.42, 9.3), (3.6, 11.2), (5.0, 12.6)]
DUCK_W = 0.80
SLAT = 0.16
# prop volumes: name, centre X, Z, width (X), depth (Z), height, yaw deg  (boxes) / cylinders r
PROPS = [
 ("crate 1 (bottom)", -0.94, 1.70, 1.00, 0.40, 0.42, 0),
 ("crate 2", -0.94, 1.70, 1.00, 0.40, 0.84, 0),
 ("crate 3 (top)", -0.94, 1.70, 1.00, 0.40, 1.26, 0),
 ("barrel",      -0.47, 5.10, 0.70, 0.70, 1.02, 0),
 ("small box",    0.25, 5.55, 0.40, 0.70, 0.42, 0),
 ("small crate R",2.08, 2.95, 0.45, 0.70, 0.30, 0),
 ("barrel R1",    1.45, 1.55, 0.62, 0.62, 1.00, 0),
 ("barrel R2",    2.10, 1.05, 0.60, 0.60, 0.95, 0),
 ("stump post",  -1.15, 1.05, 0.22, 0.22, 1.45, 0),
]
# the reference's puddles beside the walkway: [X, Z, rx, rz] (Stage D)
PUDDLES = [(-0.15, 3.1, 0.42, 0.30), (1.25, 4.4, 0.25, 0.18), (-0.30, 6.6, 0.30, 0.20)]
LANTERNS = [(-1.08, 2.47, 1.57), (0.14, 6.9, 1.20), (1.78, 9.8, 1.37)]   # lantern 1 hangs on the trench side of its post

def cam_basis():
    p = math.radians(PITCH); y = math.radians(YAW)
    fwd = (math.sin(y) * math.cos(p), math.sin(p), math.cos(y) * math.cos(p))
    right = (math.cos(y), 0.0, -math.sin(y))
    up = (right[1]*fwd[2]-right[2]*fwd[1], right[2]*fwd[0]-right[0]*fwd[2], right[0]*fwd[1]-right[1]*fwd[0])
    # ensure up points up
    if up[1] < 0: up = tuple(-c for c in up)
    return fwd, right, up

def project(X, Y, Z, W=959, H=540):
    f = (H / 2) / math.tan(math.radians(FOV_V) / 2)
    fwd, right, up = cam_basis()
    d = (X - CAM_X, Y - EYE, Z - CAM_Z)
    zc = sum(a*b for a, b in zip(d, fwd))
    if zc <= 0.05: return None
    xc = sum(a*b for a, b in zip(d, right)); yc = sum(a*b for a, b in zip(d, up))
    return (W / 2 + f * xc / zc, H / 2 - f * yc / zc)

# beyond the trench (X, Z, height above the trench floor's datum)
CROSS = (5.3, 7.0, 2.4)           # X, Z, height: a tall wooden cross on the ground beyond the right parapet
SIGN = (-3.0, 9.0, 1.6)
LANTERN_POST = (-1.32, 2.45, 2.10)  # X, Z, height
# background: ridge crest (X, Z, height) points, the ruin (X, Z, base height, scale m), trees (X, Z, height)
RIDGE = [(-260, 120, 8), (-120, 150, 10), (-20, 170, 14), (40, 200, 26), (90, 220, 33), (150, 210, 28), (260, 180, 16), (400, 160, 10)]
RUIN = (55.0, 215.0, 35.0, 32.0)
TREES = [(-6, 55, 7), (-2, 70, 9), (4, 62, 6), (9, 80, 11), (14, 95, 8), (20, 75, 7), (-12, 90, 10), (30, 110, 9), (25, 130, 12), (-18, 120, 8)]
