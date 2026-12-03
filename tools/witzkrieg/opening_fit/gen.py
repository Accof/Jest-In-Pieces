# Witzkrieg A19: the authored opening's fitting tools. layout.py holds the layout (the source of
# truth); draw.py projects it through the reference camera onto the reference; gen.py writes
# scripts/witzkrieg/opening/opening_layout.gd from it; plan.py draws the plan and elevations.
# Run from the repository root: python3 tools/witzkrieg/opening_fit/draw.py out.jpg
import sys; import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import layout as L
def v(t): return "[" + ", ".join(f"{x:g}" if isinstance(x,(int,float)) else f'"{x}"' for x in t) + "]"
out = '''class_name OpeningLayout
extends RefCounted
## (Witzkrieg A19, Stage C) The authored opening's layout: every number
## measured from the approved reference (docs/witzkrieg/OPENING_ENVIRONMENT.md),
## fitted through the reference camera. Generated from the fitting script; edit
## both together. Layout space: X to the right, Z ahead of the reference camera,
## heights above the walkway's datum (the floor at the camera). In the world:
## Vector3(X, y, -Z). Deterministic: no dice anywhere.

## The reference camera: the player's eye, the reference's field of view, a
## little pitched down (the horizon 45 px above the centre of 540).
const EYE := %(EYE)g
const FOV_V := %(FOV)g
const PITCH := %(PITCH)g
const YAW := %(YAW)g
const CAM := Vector2(%(CX)g, %(CZ)g)
## Where the player wakes: behind the reference view, facing along the trench.
const WAKE := Vector2(0.35, -5.0)

## The floor: flat to FLOOR_Z0, then rising smoothly by FLOOR_RISE by FLOOR_Z1
## (the walkway climbs gently into the distance).
const FLOOR_Z0 := 5.0
const FLOOR_Z1 := 16.0
const FLOOR_RISE := 0.30

## The walls, as board-face vertices: [X, Z, timber top, ground level, parapet
## top]. Between the timber top and the ground the face is a sandbag
## revetment (the near left); above the ground, the parapet.
const LEFT := [
%(LEFT)s
]
const RIGHT := [
%(RIGHT)s
]
## The duckboard's centreline [X, Z], its width and its slat pitch.
const DUCK := [%(DUCK)s]
const DUCK_W := %(DW)g
const SLAT := %(SLAT)g
## Prop volumes: [name, X, Z, width (X), depth (Z), top height, yaw degrees].
## Real sizes (A19). Barrels are cylinders of that width.
const PROPS := [
%(PROPS)s
]
## The reference's puddles beside the walkway [X, Z, rx, rz].
const PUDDLES := [%(PUD)s]
## Lanterns [X, Z, height]; lantern 1's post [X, Z, height].
const LANTERNS := [%(LANT)s]
const LANTERN_POST := %(POST)s
## Beyond the trench: the cross [X, Z, height] on the ground behind the right
## parapet, the signboard [X, Z, height] behind the left.
const CROSS := %(CROSS)s
const SIGN := %(SIGN)s
## The background: the ridge's crest [X, Z, height], the ruin [X, Z, base, size],
## shattered trees [X, Z, height].
const RIDGE := [%(RIDGE)s]
const RUIN := %(RUIN)s
const TREES := [%(TREES)s]


static func floor_y(z: float) -> float:
	if z <= FLOOR_Z0:
		return 0.0
	var t := clampf((z - FLOOR_Z0) / (FLOOR_Z1 - FLOOR_Z0), 0.0, 1.0)
	return FLOOR_RISE * t * t * (3.0 - 2.0 * t)


## Layout to world.
static func world(x: float, h: float, z: float) -> Vector3:
	return Vector3(x, h, -z)


## The reference camera's transform in the world.
static func camera_transform() -> Transform3D:
	var b := Basis.from_euler(Vector3(deg_to_rad(PITCH), -deg_to_rad(YAW), 0.0), EULER_ORDER_YXZ)
	return Transform3D(b, world(CAM.x, floor_y(CAM.y) + EYE, CAM.y))
''' % dict(EYE=L.EYE, FOV=L.FOV_V, PITCH=L.PITCH, YAW=L.YAW, CX=L.CAM_X, CZ=L.CAM_Z,
    LEFT=",\n".join("\t"+v(t) for t in L.LEFT), RIGHT=",\n".join("\t"+v(t) for t in L.RIGHT),
    DUCK=", ".join(v(t) for t in L.DUCK), DW=L.DUCK_W, SLAT=L.SLAT,
    PROPS=",\n".join("\t"+v(t) for t in L.PROPS), LANT=", ".join(v(t) for t in L.LANTERNS),
    POST=v(L.LANTERN_POST), PUD=", ".join(v(t) for t in L.PUDDLES), CROSS=v(L.CROSS), SIGN=v(L.SIGN), RIDGE=", ".join(v(t) for t in L.RIDGE),
    RUIN=v(L.RUIN), TREES=", ".join(v(t) for t in L.TREES))
open('scripts/witzkrieg/opening/opening_layout.gd','w').write(out)
print('ok')
