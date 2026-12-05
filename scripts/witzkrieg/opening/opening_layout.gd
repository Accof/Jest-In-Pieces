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
	[1.7, 10.5, 1.775, 1.775, 2.085],
	[2.4, 12, 1.85, 1.85, 2.17],
	[2.85, 13.14, 1.775, 1.775, 2.095],
	[3.3, 14.28, 1.7, 1.7, 2.02],
	[3.9, 15.8, 1.7, 1.7, 2.02],
	[4.05, 16.25, 1.7, 1.7, 2.02],
	[4.5, 17.6, 2.25, 2.25, 2.6],
	[4.8, 18.5, 2.45, 2.45, 2.81],
	[5.1, 19.4, 2.65, 2.65, 3.02],
	[5.35, 20.35, 2.775, 2.775, 3.16],
	[5.6, 21.3, 2.9, 2.9, 3.3],
	[4.55, 21.45, 2.95, 2.95, 3.36],
	[3.5, 21.6, 3, 3, 3.42],
	[2.9, 21.55, 2.5, 2.5, 2.88],
	[1.2, 21.4, 2.5, 2.5, 2.88],
	[0.1, 21.5, 2.775, 2.775, 3.175],
	[-1, 21.6, 3.05, 3.05, 3.47],
	[-1.2, 23, 3.05, 3.05, 3.47],
	[-1, 24.4, 3.05, 3.05, 3.47],
	[0.5, 24.45, 3.075, 3.075, 3.495],
	[2, 24.5, 3.1, 3.1, 3.52],
	[3.5, 24.4, 3.15, 3.15, 3.57],
	[5, 24.3, 3.2, 3.2, 3.62],
	[6.5, 24.45, 3.225, 3.225, 3.645],
	[8, 24.6, 3.25, 3.25, 3.67],
	[8.9, 24.54, 2.925, 2.925, 3.325],
	[9.8, 24.48, 2.6, 2.6, 2.98],
	[11.5, 24.45, 2.6, 2.6, 2.98],
	[13, 24.6, 3.25, 3.25, 3.67],
	[14, 24.7, 3.3, 3.3, 3.72],
	[15.75, 24.6, 3.325, 3.325, 3.745],
	[17.5, 24.5, 3.35, 3.35, 3.77],
	[19.25, 24.7, 3.325, 3.325, 3.745],
	[21, 24.9, 3.3, 3.3, 3.72],
	[22.75, 24.8, 3.275, 3.275, 3.695],
	[24.5, 24.7, 3.25, 3.25, 3.67],
	[26.25, 24.9, 3.225, 3.225, 3.645],
	[28, 25.1, 3.2, 3.2, 3.62]
]
const RIGHT := [
	[2.6, -8, 2.3, 2.3, 2.85],
	[2.7, 0.8, 2.3, 2.3, 2.85],
	[2.72, 3.6, 2.21, 2.21, 2.38],
	[2.72, 6.3, 2.05, 2.05, 2.1],
	[3.04, 7.8, 2.02, 2.02, 2.1],
	[3.8, 9.5, 2, 2, 2.1],
	[4.4, 10.75, 2.075, 2.075, 2.285],
	[5, 12, 2.15, 2.15, 2.47],
	[5.533, 13.167, 2.233, 2.233, 2.56],
	[6.067, 14.333, 2.317, 2.317, 2.65],
	[6.6, 15.5, 2.4, 2.4, 2.74],
	[7.2, 17.05, 2.55, 2.55, 2.91],
	[7.8, 18.6, 2.7, 2.7, 3.08],
	[8.1, 20, 2.85, 2.85, 3.24],
	[8.4, 21.4, 3, 3, 3.4],
	[9.7, 21.5, 3.05, 3.05, 3.46],
	[11, 21.6, 3.1, 3.1, 3.52],
	[12.6, 21.49, 2.55, 2.55, 2.93],
	[14, 21.4, 2.55, 2.55, 2.93],
	[14.9, 21.5, 2.55, 2.55, 2.93],
	[16.2, 21.65, 2.9, 2.9, 3.3],
	[17.5, 21.8, 3.25, 3.25, 3.67],
	[19.25, 21.7, 3.275, 3.275, 3.695],
	[21, 21.6, 3.3, 3.3, 3.72],
	[22.75, 21.8, 3.275, 3.275, 3.695],
	[24.5, 22, 3.25, 3.25, 3.67],
	[26.25, 21.95, 3.225, 3.225, 3.645],
	[28, 21.9, 3.2, 3.2, 3.62]
]
## The duckboard's centreline [X, Z], its width and its slat pitch.
const DUCK := [[0.35, -6], [0.38, 0], [0.4, 2.3], [0.64, 3.3], [1.1, 5.5], [1.69, 7.25], [2.42, 9.3], [3.4, 12], [4.8, 15.8], [5.95, 19], [6.9, 22.6], [10, 22.95], [14, 22.85], [18, 23.1], [22, 23.05], [27.5, 23.4]]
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
const RIDGE := [[-260, 120, 8], [-120, 150, 10], [-20, 160, 14], [40, 178, 26], [90, 190, 33], [150, 190, 28], [260, 180, 16], [400, 160, 10]]
const RUIN := [55, 186, 35, 32]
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
