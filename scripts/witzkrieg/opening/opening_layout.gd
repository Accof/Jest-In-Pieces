class_name OpeningLayout
extends RefCounted
## (Witzkrieg A19, Stage C) The authored opening's layout: every number
## measured from the approved reference (docs/witzkrieg/OPENING_ENVIRONMENT.md),
## fitted through the reference camera. Generated from the fitting script; edit
## both together. Layout space: X to the right, Z ahead of the reference camera,
## heights above the walkway's datum (the floor at the camera). In the world:
## Vector3(X, y, -Z). Deterministic: no dice anywhere.

## The reference camera: the player's eye, the reference's field of view, a
## little pitched down (the horizon 45 px above the centre of 540).
const EYE := 1.65
const FOV_V := 60
const PITCH := -5.5
const YAW := 0
const CAM := Vector2(0, 0)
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
	[-1.35, -8, 1, 1.85, 2.15],
	[-1.4, 1, 1, 1.85, 2.2],
	[-1.4, 2.2, 1, 1.85, 2.22],
	[-1.4, 2.35, 1.82, 1.85, 2.25],
	[-1.4, 3.2, 1.82, 1.85, 2.25],
	[-0.86, 4.4, 1.85, 1.85, 2.3],
	[-0.86, 6, 1.8, 1.8, 2.2],
	[0, 7.1, 1.73, 1.73, 2.04],
	[1, 9, 1.7, 1.7, 2],
	[1.6, 10.6, 1.7, 1.7, 2],
	[-0.5, 10.9, 1.7, 1.7, 2],
	[-2.6, 10.7, 1.7, 1.7, 2],
	[-4.4, 11, 1.7, 1.7, 2],
	[-4.6, 12.3, 1.7, 1.7, 2],
	[-4.4, 13.6, 1.7, 1.7, 2],
	[-2.2, 13.7, 1.7, 1.7, 2],
	[0.5, 13.5, 1.7, 1.7, 2],
	[3.2, 13.8, 1.7, 1.7, 2],
	[6, 13.6, 1.7, 1.7, 2],
	[9, 13.9, 1.7, 1.7, 2],
	[12, 13.7, 1.7, 1.7, 2],
	[14.5, 14.2, 1.7, 1.7, 2],
	[16.5, 15.6, 1.7, 1.7, 2],
	[18, 17.5, 1.7, 1.7, 2]
]
const RIGHT := [
	[2.6, -8, 2.3, 2.3, 2.85],
	[2.7, 0.8, 2.3, 2.3, 2.85],
	[2.72, 3.6, 2.21, 2.21, 2.38],
	[2.72, 6.3, 2.05, 2.05, 2.1],
	[3.04, 7.8, 2.02, 2.02, 2.1],
	[3.8, 9.5, 2, 2, 2.1],
	[4.6, 10.8, 2, 2, 2.1],
	[7, 11, 2, 2, 2.1],
	[9.6, 10.8, 2, 2, 2.1],
	[12.2, 11.1, 2, 2, 2.1],
	[15, 11.4, 2, 2, 2.1],
	[17.5, 12.6, 2, 2, 2.1],
	[19.8, 14.8, 2, 2, 2.1],
	[21, 16.6, 2, 2, 2.1]
]
## The duckboard's centreline [X, Z], its width and its slat pitch.
const DUCK := [[0.35, -6], [0.38, 0], [0.4, 2.3], [0.64, 3.3], [1.1, 5.5], [1.69, 7.25], [2.42, 9.3], [3.3, 11.3], [5.2, 12.25], [8.5, 12.35], [12, 12.4], [15.2, 12.9], [17.4, 14.3], [19.2, 16.6]]
const DUCK_W := 0.8
const SLAT := 0.16
## Prop volumes: [name, X, Z, width (X), depth (Z), top height, yaw degrees].
## Real sizes (A19). Barrels are cylinders of that width.
const PROPS := [
	["crate 1 (bottom)", -0.94, 1.7, 1, 0.4, 0.42, 0],
	["crate 2", -0.94, 1.7, 1, 0.4, 0.84, 0],
	["crate 3 (top)", -0.94, 1.7, 1, 0.4, 1.26, 0],
	["barrel", -0.47, 5.1, 0.7, 0.7, 1.02, 0],
	["small box", 0.25, 5.55, 0.4, 0.7, 0.42, 0],
	["small crate R", 2.08, 2.95, 0.45, 0.7, 0.3, 0],
	["barrel R1", 1.45, 1.55, 0.62, 0.62, 1, 0],
	["barrel R2", 2.1, 1.05, 0.6, 0.6, 0.95, 0],
	["stump post", -1.15, 1.05, 0.22, 0.22, 1.45, 0]
]
## The reference's puddles beside the walkway [X, Z, rx, rz].
const PUDDLES := [[-0.15, 3.1, 0.42, 0.3], [1.25, 4.4, 0.25, 0.18], [-0.3, 6.6, 0.3, 0.2]]
## Lanterns [X, Z, height]; lantern 1's post [X, Z, height].
const LANTERNS := [[-1.08, 2.47, 1.57], [0.14, 6.9, 1.2], [1.78, 9.8, 1.37]]
const LANTERN_POST := [-1.32, 2.45, 2.1]
## Beyond the trench: the cross [X, Z, height] on the ground behind the right
## parapet, the signboard [X, Z, height] behind the left.
const CROSS := [5.3, 7, 2.4]
const SIGN := [-3, 8.3, 1.6]
## The background: the ridge's crest [X, Z, height], the ruin [X, Z, base, size],
## shattered trees [X, Z, height].
const RIDGE := [[-260, 130, 10], [-120, 140, 14], [-30, 136, 20], [20, 132, 26], [60, 134, 28], [110, 140, 24], [170, 150, 18], [260, 160, 12], [400, 160, 10]]
const RUIN := [42, 134, 35, 42]
const TREES := [[-6, 55, 7], [-2, 70, 9], [4, 62, 6], [9, 80, 11], [14, 95, 8], [20, 75, 7], [-12, 90, 10], [30, 110, 9], [25, 130, 12], [-18, 120, 8]]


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
