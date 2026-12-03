class_name OpeningAmbience
extends Node3D
## (Witzkrieg A19) The opening's sound beyond the rain: wind, a low rumble,
## and the war continuing somewhere else (far guns, machine guns and rifles on
## the far bus, muffled), with the odd flash low on the horizon ahead. Quiet
## (the opening brief: "eerily quiet, apart from distant artillery and
## battlefield activity"); no shells land anywhere near. Seeded.

var rng := RandomNumberGenerator.new()
var player: Node3D
var flashes := 0
var booms := 0
var _t_boom := 6.0
var _t_mg := 14.0
var _t_rifle := 5.0
var _flash_mat: StandardMaterial3D


func setup(p: Node3D) -> void:
	player = p
	rng.seed = 1916
	WitzkriegAtmosphere.ensure_far_bus()
	_loop("wind", -18.0)
	_loop("rumble", -23.0)
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_flash_mat.albedo_texture = load("res://art/level/fx_fire.png")
	_flash_mat.albedo_color = Color(1.0, 0.75, 0.5, 0.0)


func _loop(name_: String, db: float) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = SfxSynth.stream(name_)
	a.volume_db = db
	a.autoplay = true
	add_child(a)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var at := player.global_position
	_t_boom -= delta
	_t_mg -= delta
	_t_rifle -= delta
	if _t_boom <= 0.0:
		_t_boom = rng.randf_range(7.0, 20.0)
		_shell(at)
	if _t_mg <= 0.0:
		_t_mg = rng.randf_range(12.0, 32.0)
		_far("mg_far", at, -16.0)
	if _t_rifle <= 0.0:
		_t_rifle = rng.randf_range(4.0, 12.0)
		_far("rifle_far", at, -15.0)


## A gun somewhere ahead and beyond the ridge: a dim flash on the horizon
## (now and then), its sound arriving after it.
func _shell(at: Vector3) -> void:
	booms += 1
	var a := rng.randf_range(-PI * 0.85, -PI * 0.15)            # ahead (world -z), either side
	var r := rng.randf_range(300.0, 700.0)
	var where := Vector3(at.x + cos(a) * r, 25.0, at.z + sin(a) * r)
	if flashes == 0 or rng.randf() < 0.45:
		flashes += 1
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * rng.randf_range(18.0, 34.0)
		mi.mesh = q
		var m := _flash_mat.duplicate() as StandardMaterial3D
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = where
		var tw := create_tween()
		tw.tween_property(m, "albedo_color:a", 0.35, 0.06)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
		tw.tween_callback(mi.queue_free)
	get_tree().create_timer(r / 343.0, false).timeout.connect(func() -> void:
		if is_inside_tree():
			_far("artillery", at, lerpf(-9.0, -16.0, (r - 300.0) / 400.0)))


func _far(name_: String, at: Vector3, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	SfxSynth.air(p)
	p.stream = SfxSynth.stream(name_)
	if p.stream == null:
		p.queue_free()
		return
	p.volume_db = db + WitzkriegAtmosphere.FAR_WAR_DB
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.bus = WitzkriegAtmosphere.FAR_BUS
	p.pitch_scale = rng.randf_range(0.9, 1.08)
	add_child(p)
	var a := rng.randf_range(-PI * 0.9, -PI * 0.1)
	p.global_position = at + Vector3(cos(a), 0.1, sin(a)) * 40.0
	p.finished.connect(p.queue_free)
	p.play()
