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
        (1.00, 9.0, 1.70, 1.70, 2.00),
        # (Andrew, 4-5 Dec: the T-junction, as the reference's, seen from its camera in the
        # haze) the trench runs on, bending gently right, ~21 m to a cross-trench: the left wall
        # turns west along the short left arm's near side, round its blocked end, and back east
        # along the cross-trench's far wall; the right arm runs off east into the haze (the way
        # on, for Stage I)
        # (Andrew, 5 Dec: entering a labyrinth) from here the walls climb, the opening's lower,
        # wider trench giving way to a tall, tight one at the T (3.2-3.35 m of boarding, three
        # courses of bags on top); in places a lower, slumped stretch and then up again, as the
        # reference's left wall does. Heights here are per vertex; SUBDIV below cuts the long
        # runs into ~1.8 m bays so the boarding steps up bay by bay.
        (2.40, 12.0, 1.85, 1.85, 2.17), (3.30, 14.28, 1.70, 1.70, 2.02), (3.90, 15.8, 1.70, 1.70, 2.02),
        (4.05, 16.25, 1.70, 1.70, 2.02), (4.50, 17.6, 2.25, 2.25, 2.60), (5.10, 19.4, 2.65, 2.65, 3.02),
        (5.60, 21.3, 2.90, 2.90, 3.30), (3.50, 21.6, 3.00, 3.00, 3.42), (2.90, 21.55, 2.50, 2.50, 2.88),
        (1.20, 21.4, 2.50, 2.50, 2.88), (-1.00, 21.6, 3.05, 3.05, 3.47), (-1.20, 23.0, 3.05, 3.05, 3.47),
        (-1.00, 24.4, 3.05, 3.05, 3.47), (2.00, 24.5, 3.10, 3.10, 3.52), (5.00, 24.3, 3.20, 3.20, 3.62),
        (8.00, 24.6, 3.25, 3.25, 3.67), (9.80, 24.48, 2.60, 2.60, 2.98), (11.50, 24.45, 2.60, 2.60, 2.98),
        (13.00, 24.6, 3.25, 3.25, 3.67), (14.00, 24.7, 3.30, 3.30, 3.72), (17.50, 24.5, 3.35, 3.35, 3.77),
        (21.00, 24.9, 3.30, 3.30, 3.72), (24.50, 24.7, 3.25, 3.25, 3.67), (28.00, 25.1, 3.20, 3.20, 3.62)]
RIGHT = [(2.60, -8.0, 2.30, 2.30, 2.85), (2.70, 0.8, 2.30, 2.30, 2.85), (2.72, 3.6, 2.21, 2.21, 2.38),
         (2.72, 6.3, 2.05, 2.05, 2.10), (3.04, 7.8, 2.02, 2.02, 2.10), (3.80, 9.5, 2.00, 2.00, 2.10),
         (5.00, 12.0, 2.15, 2.15, 2.47), (6.60, 15.5, 2.40, 2.40, 2.74), (7.80, 18.6, 2.70, 2.70, 3.08),
         (8.40, 21.4, 3.00, 3.00, 3.40), (11.00, 21.6, 3.10, 3.10, 3.52), (12.60, 21.49, 2.55, 2.55, 2.93),
         (14.00, 21.4, 2.55, 2.55, 2.93), (14.90, 21.5, 2.55, 2.55, 2.93), (17.50, 21.8, 3.25, 3.25, 3.67),
         (21.00, 21.6, 3.30, 3.30, 3.72), (24.50, 22.0, 3.25, 3.25, 3.67), (28.00, 21.9, 3.20, 3.20, 3.62)]

def _subdiv(wall, z_from, max_len=1.8):
    """Cut every run beyond Z z_from into bays of at most max_len (heights interpolated): the
    boarding is one panel set per run at the run's higher end, so a climbing wall steps up bay
    by bay instead of jumping at the corners."""
    out = [wall[0]]
    for a, b in zip(wall, wall[1:]):
        if a[1] >= z_from - 1e-6 and b[1] >= z_from - 1e-6:
            d = math.hypot(b[0] - a[0], b[1] - a[1])
            n = max(1, math.ceil(d / max_len - 1e-6))
            for k in range(1, n):
                t = k / n
                out.append(tuple(round(a[j] + (b[j] - a[j]) * t, 3) for j in range(5)))
        out.append(b)
    return out
LEFT = _subdiv(LEFT, 9.0)
RIGHT = _subdiv(RIGHT, 9.5)
# duckboard centreline (X, Z) and width
DUCK = [(0.35, -6.0), (0.38, 0.0), (0.40, 2.3), (0.64, 3.3), (1.10, 5.5), (1.69, 7.25), (2.42, 9.3), (3.40, 12.0),
        (4.80, 15.8), (5.95, 19.0), (6.90, 22.6), (10.0, 22.95), (14.0, 22.85), (18.0, 23.1), (22.0, 23.05), (27.5, 23.4)]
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
SIGN = (-3.0, 8.3, 1.6)            # (4 Dec: clear of the left arm's wire)
LANTERN_POST = (-1.32, 2.45, 2.10)  # X, Z, height
# background: ridge crest (X, Z, height) points, the ruin (X, Z, base height, scale m), trees (X, Z, height)
# (Andrew, 5 Dec: the church on its hill far away, as in the reference; something dark between)
RIDGE = [(-260, 120, 8), (-120, 150, 10), (-20, 160, 14), (40, 178, 26), (90, 190, 33), (150, 190, 28), (260, 180, 16), (400, 160, 10)]
RUIN = (55.0, 186.0, 35.0, 32.0)   # (5 Dec) a little nearer than at first (215), so it shows through the haze over the mid hill
TREES = [(-6, 55, 7), (-2, 70, 9), (4, 62, 6), (9, 80, 11), (14, 95, 8), (20, 75, 7), (-12, 90, 10), (30, 110, 9), (25, 130, 12), (-18, 120, 8)]
