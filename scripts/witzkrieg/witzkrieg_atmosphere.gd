class_name WitzkriegAtmosphere
extends Node3D
## Witzkrieg's own weather (Andrew, 2 Dec: "a lonely, atmospheric WWI trench
## during an overcast, rainy day"), for the RPG experiment's region and its
## atmosphere test trench. Not the Drowned Front's: the roguelite never makes
## one of these, and everything it changes belongs to the level it is given
## (that level's own materials, mist and ambience) or is its own.
##
##   light     overcast daylight: a flat grey sky with no sun in it, soft
##             diffuse light from above, faint soft shadows; desaturated but
##             not crushed. Comfortably playable without a torch.
##   mist      volumetric (Forward+): a grey-green air that takes contrast
##             away with distance, the level's ground-mist volume lying low
##             and settling in the trenches, drifting in patches, and the
##             rolling banks now and then; a depth haze past the volume's
##             reach so the far sections go into it and do not reappear
##   rain      steady rain round the player: streaks, splashes where it
##             lands (stopped by roofs), rings on every puddle and shell
##             hole, drips off the dugout timbers
##   wet       the level's own scanned materials, wetter: darker, slicker
##             boards and bags, glassier standing water, soaked ground
##   sound     the rain (a bed, patter on the timber near you, drops on the
##             water near you), the wind and its gusts, creaking timber, and
##             the war far off: muffled guns and the odd distant burst
##
## Everything is in the constants below, so the look can be tuned without
## touching code elsewhere.

# --- the light ------------------------------------------------------------------
## Where the light comes from: high, behind the cloud (the sky's faint glow).
const LIGHT_DIR := Vector3(0.25, 0.85, -0.45)
const SKY_MASS := Color(0.40, 0.42, 0.42)
const SKY_BODY := Color(0.50, 0.52, 0.52)
const SKY_OPENING := Color(0.60, 0.62, 0.61)
const SKY_HORIZON := Color(0.56, 0.59, 0.56)
const SKY_ENERGY := 0.46
const AMBIENT := Color(0.64, 0.67, 0.66)
const AMBIENT_ENERGY := 1.0
const FOG_AMBIENT_INJECT := 1.0
const SUN_COLOR := Color(0.82, 0.85, 0.84)
const SUN_ENERGY := 0.65
const EXPOSURE := 0.95
const SATURATION := 0.7

# --- the mist --------------------------------------------------------------------
## The air's colour: grey-green.
const MIST_TINT := Color(0.55, 0.61, 0.56)
## The volumetric air everywhere (per metre): a thin veil, so the near trench
## stays sharp; the ground mist and the haze do the rest.
const AIR_DENSITY := 0.03
## How far the volume reaches (m).
const AIR_LENGTH := 64.0
## The depth haze: clear for the first few metres, then contrast going with
## distance, the far sections gone into it (HAZE_MAX at HAZE_END).
const HAZE_BEGIN := 2.0
const HAZE_END := 28.0
const HAZE_MAX := 0.9            ## (the art pass) the far skyline keeps a trace of itself
const HAZE_CURVE := 0.75
## The level's ground mist (its FogVolume): low, in drifting patches, some of
## it settling in the trenches.
const GROUND_MIST := {density = 0.08, height = 1.1, trench_keep = 0.55, nml_boost = 2.2}

# --- the rain --------------------------------------------------------------------
const RAIN_DROPS := 9000
const RAIN_BOX := Vector3(20.0, 1.0, 20.0)     ## half extents round the player
const RAIN_HEIGHT := 9.0
const RAIN_SPEED := 11.0                       ## m/s, a little slanted by the wind
const RAIN_WIND := Vector3(1.2, 0.0, 0.5)
const DRIP_EMITTERS := 14

# --- the sound -------------------------------------------------------------------
const RAIN_BED_DB := -11.0
const RAIN_WOOD_DB := -13.0
const RAIN_WATER_DB := -15.0
const FAR_WAR_DB := -9.0                       ## on every far gun, shell and rifle
const FAR_BUS := &"WitzkriegFar"               ## their own bus, low-passed (muffled)
const FAR_CUTOFF := 850.0

var maze: TrenchMaze
var art: TrenchArt
var player: Node3D
var rain: GPUParticles3D
var splashes: GPUParticles3D
var collider: GPUParticlesCollisionHeightField3D
var drips: Array[GPUParticles3D] = []
var bed: AudioStreamPlayer
var wood: Array[AudioStreamPlayer3D] = []
var water: AudioStreamPlayer3D
## For the tests: what was changed on the level.
var wet_materials := 0
var rain_materials := 0
var _t_drips := 0.0
var _t_sound := 0.0
var _water_want := -80.0
var _rng := RandomNumberGenerator.new()


# --- the look (static: the game's WorldEnvironment and sun) ------------------------
## (trial, 3 Dec 2026, Andrew) Part of the ambient light from the sky, for
## shape: a constant ambient lights every face alike, so walls in shade read
## flat. With `ambient_sky` > 0, that share comes from the sky's radiance
## instead (tops and upward faces from the overcast, undersides from the dark
## lower sky), boosted by `ambient_sky_gain` because the overcast sky is dimmer
## than the constant (0.33-0.6 against 0.64); the constant share stays exactly
## as it was (its colour is divided by the gain the energy is multiplied by).
## 0: as approved. Tunable live (F8, "Ambient from sky").
## (3 Dec, Andrew: "is there a way to try volumetric fog off in game?") The
## volumetric air and, with it, the ground mist (a FogVolume, which needs it).
## The depth haze stays either way. Live on F8; on is the approved look. It
## cost 0.7-1.9 ms on the M2 (PERFORMANCE.md).
static var volumetric := true
## (3 Dec, A19, Andrew: "try the field of view change") The experiment's
## camera: the reference's ~60 degrees vertical (about 92 across at 16:9),
## not the roguelite's 80 (112 across). WitzkriegGame applies it to the player
## and restores the roguelite's on leaving. Live on F8.
static var fov := 60.0
static var ambient_sky := 0.0
static var ambient_sky_gain := 2.0

## (trial, 3 Dec 2026, Andrew) Depth occlusion of the ambient: down in the
## trench less of the sky's light reaches a surface. The trench bakes how
## open each spot of its floor is to the sky (TrenchMaze.sky_texture); a
## surface takes `depth_occlusion` of that darkening (the mud
## `depth_occlusion_mud`, from its own per-vertex bake), opening up toward
## the top of the wall along `depth_curve` (1 linear; >1 dark low down and
## light near the top, closer to a real trench's view of the sky).
## `ambient_lift` raises the ambient so the tops of the walls stay as bright
## while the depths darken. Approved look: 0.6, 1.0, 1, 1. (The mud's 1.0
## is the art pass's: the material milestone had set it to 0.6 by mistake,
## through the dressing's loop; the depth trial measured that as
## negligible on screen, and it is restored.) Trial (3 Dec): 1.0, 1.0, 1.8,
## 1.2 changed the trench by only a few percent, evenly: the walls are lit
## mostly by the sun, the bounce and the haze, not the ambient. Left as
## approved; live on F8.
static var depth_occlusion := 0.6
static var depth_occlusion_mud := 1.0
static var depth_curve := 1.0
static var ambient_lift := 1.0


## The trials' settings by name (for the tuning panel and the renders).
static func setting(name_: String) -> float:
	match name_:
		"ambient_sky": return ambient_sky
		"ambient_sky_gain": return ambient_sky_gain
		"depth_occlusion": return depth_occlusion
		"depth_occlusion_mud": return depth_occlusion_mud
		"depth_curve": return depth_curve
		"ambient_lift": return ambient_lift
		"sun_angular": return sun_angular
		"sun_shadow_opacity": return sun_shadow_opacity
		"sun_shadow_blur": return sun_shadow_blur
		"sun_specular": return sun_specular
	return 0.0


static func set_setting(name_: String, v: float) -> void:
	match name_:
		"ambient_sky": ambient_sky = v
		"ambient_sky_gain": ambient_sky_gain = v
		"depth_occlusion": depth_occlusion = v
		"depth_occlusion_mud": depth_occlusion_mud = v
		"depth_curve": depth_curve = v
		"ambient_lift": ambient_lift = v
		"sun_angular": sun_angular = v
		"sun_shadow_opacity": sun_shadow_opacity = v
		"sun_shadow_blur": sun_shadow_blur = v
		"sun_specular": sun_specular = v


## The depth occlusion onto the given materials (the dressing's and the
## milestone's; the mud by its kind).
static func apply_depth(mats: Array) -> void:
	for m: Variant in mats:
		var sm := m as ShaderMaterial
		if sm == null:
			continue
		if sm.shader and sm.shader.resource_path.ends_with("mud_terrain.gdshader"):
			sm.set_shader_parameter("sky_occlusion", depth_occlusion_mud)
		else:
			sm.set_shader_parameter("sky_occlusion", depth_occlusion)
			sm.set_shader_parameter("sky_curve", depth_curve)


static func apply_ambient(env: Environment) -> void:
	if env == null:
		return
	# the mist is lit by the ambient too: a lift is not to brighten the air
	env.volumetric_fog_ambient_inject = FOG_AMBIENT_INJECT / maxf(ambient_lift, 0.1)
	if ambient_sky <= 0.0:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = AMBIENT
		env.ambient_light_energy = AMBIENT_ENERGY * ambient_lift
		env.ambient_light_sky_contribution = 0.0
		return
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = clampf(ambient_sky, 0.0, 1.0)
	env.ambient_light_energy = AMBIENT_ENERGY * ambient_sky_gain * ambient_lift
	env.ambient_light_color = AMBIENT / ambient_sky_gain


static func make_environment() -> Environment:
	var sky_mat := ShaderMaterial.new()
	# (the art pass) Witzkrieg's own layered rain sky, not the Front's plate
	sky_mat.shader = load("res://shaders/witzkrieg_sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
	sky_mat.set_shader_parameter("energy", SKY_ENERGY / 0.46)
	sky_mat.set_shader_parameter("glow_dir", LIGHT_DIR.normalized())
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	apply_ambient(env)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = EXPOSURE
	env.tonemap_white = 6.0
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.5
	env.ssr_depth_tolerance = 0.3
	env.ssao_enabled = true
	env.ssao_intensity = 1.2
	env.ssao_radius = 1.2
	env.ssao_power = 1.2
	env.ssao_light_affect = 0.1
	env.ssil_enabled = true
	env.ssil_intensity = 0.4
	env.ssil_radius = 4.0
	# the depth haze: past the volume's reach the far trench goes into it, the
	# sky taking its colour at the horizon
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = MIST_TINT
	env.fog_light_energy = 0.92
	env.fog_sun_scatter = 0.0
	env.fog_density = HAZE_MAX
	env.fog_depth_begin = HAZE_BEGIN
	env.fog_depth_end = HAZE_END
	env.fog_depth_curve = HAZE_CURVE
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.3
	# the air itself: volumetric, lit by the overcast (ambient), grey-green
	env.volumetric_fog_enabled = volumetric
	env.volumetric_fog_density = AIR_DENSITY
	env.volumetric_fog_albedo = MIST_TINT
	env.volumetric_fog_emission = Color(0, 0, 0)
	env.volumetric_fog_ambient_inject = FOG_AMBIENT_INJECT / maxf(ambient_lift, 0.1)
	env.volumetric_fog_anisotropy = 0.2
	env.volumetric_fog_length = AIR_LENGTH
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = 0.85
	env.glow_enabled = true
	env.glow_intensity = 0.15
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = SATURATION
	env.adjustment_contrast = 1.04
	env.adjustment_color_correction = FrontAtmosphere.make_grade()
	return env


## The eye adapts a little (a dugout, the open), within a narrow range.
static func make_camera_attributes() -> CameraAttributesPractical:
	var ca := CameraAttributesPractical.new()
	ca.auto_exposure_enabled = true
	ca.auto_exposure_scale = 0.25
	ca.auto_exposure_speed = 0.4
	ca.auto_exposure_min_sensitivity = 100.0
	ca.auto_exposure_max_sensitivity = 140.0
	return ca


## No sun: a soft light from high behind the cloud, for relief and faint,
## very soft shadows; no glint on the water.
## (trial, 3 Dec 2026, Andrew) The direct light's shape: how big the sun is
## (its angular size softens its shadows), how dark its shadows are (opacity
## 0.45 left more than half the sun in the shade, so the parapets and boards
## barely shadowed the walls), their blur, and its highlight. Approved look:
## 14, 0.45, 4, 0.1. Live on F8.
## (3 Dec, Andrew approved, the frame-time benchmark) The size is now 0: any
## size above 0 makes Godot search for the penumbra (PCSS), which cost the M2
## 3.5-4.5 ms. The edges stay soft through the blur (a plain filter).
static var sun_angular := 0.0
static var sun_shadow_opacity := 0.45
static var sun_shadow_blur := 4.0
static var sun_specular := 0.1


static func apply_sun(sun: DirectionalLight3D) -> void:
	if sun == null:
		return
	sun.light_specular = sun_specular
	sun.light_angular_distance = sun_angular
	sun.shadow_opacity = sun_shadow_opacity
	sun.shadow_blur = sun_shadow_blur


static func setup_sun(sun: DirectionalLight3D) -> void:
	sun.light_color = SUN_COLOR
	sun.light_energy = SUN_ENERGY
	sun.light_volumetric_fog_energy = 0.4
	sun.shadow_enabled = true
	apply_sun(sun)
	sun.directional_shadow_max_distance = 36.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.look_at_from_position(Vector3.ZERO, -LIGHT_DIR.normalized(), Vector3.UP)
	sun.position = Vector3.ZERO


## The far war's bus: a low-pass, so the guns come through earth and rain.
static func ensure_far_bus() -> void:
	if AudioServer.get_bus_index(FAR_BUS) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, FAR_BUS)
	AudioServer.set_bus_send(i, &"Master")
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = FAR_CUTOFF
	lp.resonance = 0.4
	AudioServer.add_bus_effect(i, lp)


# --- the level ------------------------------------------------------------------
## Dress a built level (its TrenchArt) for the rain. Only that level's own
## materials, mist and ambience are changed.
func setup(m: TrenchMaze, a: TrenchArt, p: Node3D) -> void:
	maze = m
	art = a
	player = p
	_rng.seed = 1916
	_mist()
	_wet()
	_ambience()
	_quiet_battle()
	_rain()
	_drips_make()
	_sounds()


## (A19) The authored opening's weather: the same rain and drips (no rain
## sounds: Andrew, 3 Dec), from the opening's own spots ({drip, creak, water}: Array[Vector3]), with no
## maze or level art. The opening makes its own ground mist and ambience.
var _spots := {}


func setup_authored(spots: Dictionary, p: Node3D) -> void:
	player = p
	_spots = spots
	_rng.seed = 1916
	_rain()
	_drips_make()
	# (Andrew, 3 Dec) no rain or drip sounds in the opening: the patter and
	# the drops on the water were awful. The rain is seen, not heard here.


func _mist() -> void:
	if art.mist == null or not (art.mist.material is ShaderMaterial):
		return
	var fm := art.mist.material as ShaderMaterial
	fm.set_shader_parameter("tint", MIST_TINT)
	fm.set_shader_parameter("bank_tint", MIST_TINT.lightened(0.12))
	for k: String in GROUND_MIST:
		fm.set_shader_parameter(k, GROUND_MIST[k])


func _wet() -> void:
	# the ground: soaked everywhere, the standing water glassier, rain on it
	var g := art.ground_material()
	if g:
		g.set_shader_parameter("rain", 1.0)
		g.set_shader_parameter("dry_ground", 0.0)
		g.set_shader_parameter("puddles", 1.0)
		# (render pass 6) glassier than this and every puddle mirrored the bright
		# overcast as a flat white cut-out; this keeps a dull sheen, broken by the rings
		g.set_shader_parameter("puddle_rough", 0.2)
		g.set_shader_parameter("floor_water_rough", 0.18)
		g.set_shader_parameter("water_rough_min", 0.16)
		g.set_shader_parameter("water_specular", 0.07)
		# (the art pass) the reusable wetness: saturated earth, streaked walls
		g.set_shader_parameter("wet_noise", TrenchArt.tex("noise"))
		g.set_shader_parameter("wetness", 1.0)
		g.set_shader_parameter("wet_porosity", 0.75)
		g.set_shader_parameter("wet_sheen", 0.55)
		g.set_shader_parameter("wet_sheen_rough", 0.26)
		g.set_shader_parameter("wet_streaks", 0.85)
		g.set_shader_parameter("wet_ground_band", 0.9)
		g.set_shader_parameter("wet_ground_y", -2.25)
		g.set_shader_parameter("churn_gloss", 0.24)
		# (the material milestone) the layered wetness instead, when switched on
		if WitzkriegMaterials.enabled:
			WitzkriegMaterials.ground(g)
		rain_materials += 1
	# the timber, bags and iron: the scanned sets, wetter
	for mat: Variant in art._mats.values():
		if mat is ShaderMaterial and (mat as ShaderMaterial).shader and (mat as ShaderMaterial).shader.resource_path.ends_with("pbr_object.gdshader"):
			var sm := mat as ShaderMaterial
			var w: Variant = sm.get_shader_parameter("wet")
			sm.set_shader_parameter("wet", maxf(float(w) if w != null else 0.4, 0.8))
			var we: Variant = sm.get_shader_parameter("wet_edges")
			sm.set_shader_parameter("wet_edges", maxf(float(we) if we != null else 0.0, 0.6))
			var rs: Variant = sm.get_shader_parameter("rough_scale")
			sm.set_shader_parameter("rough_scale", (float(rs) if rs != null else 1.0) * 0.82)
			sm.set_shader_parameter("wet_noise", TrenchArt.tex("noise"))
			sm.set_shader_parameter("wetness", 1.0)
			sm.set_shader_parameter("wet_porosity", 0.55)
			sm.set_shader_parameter("wet_streaks", 0.5)
			sm.set_shader_parameter("wet_mud_stain", 0.5)
			wet_materials += 1
	# every pool, puddle and shell hole: rings
	var seen := {}
	for n in art.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = []
		if n is GeometryInstance3D and (n as GeometryInstance3D).material_override:
			mats.append((n as GeometryInstance3D).material_override)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mesh := (n as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(s))
		for mm: Variant in mats:
			if mm is ShaderMaterial and not seen.has(mm) and (mm as ShaderMaterial).shader and (mm as ShaderMaterial).shader.resource_path.ends_with("water_mud.gdshader"):
				seen[mm] = true
				(mm as ShaderMaterial).set_shader_parameter("rain", 1.0)
				rain_materials += 1


func _ambience() -> void:
	var amb := art.get_node_or_null("Ambience") as TrenchAmbience
	if amb == null:
		return
	ensure_far_bus()
	amb.far_db = FAR_WAR_DB
	amb.far_bus = FAR_BUS
	amb.battle = 0.8          # the far war at its ordinary pace, not the Front's battle
	amb._t_charge = INF       # no men going over the top down the line


## The far battle's set dressing (FrontBattlefield, the Front's own smoke
## columns): the fires, embers, tracers, planes and black columns are the
## Drowned Front's battle, not a quiet sector's. Hidden here (the trees,
## ruins and wrecks stay); the war stays in the sound.
var hidden_battle := 0
func _quiet_battle() -> void:
	var centre := Vector3(maze.w * maze.cell * 0.5, 0, maze.d * maze.cell * 0.5)
	for c in art.get_children():
		if c is CPUParticles3D and (c as Node3D).position.distance_to(centre) > 100.0:
			(c as CPUParticles3D).emitting = false
			(c as Node3D).visible = false
			hidden_battle += 1
	var bf: Node = art.get("battlefield") if "battlefield" in art else null
	if bf == null:
		return
	bf.set_process(false)
	for n in bf.find_children("*", "", true, false):
		if n is CPUParticles3D or n is GPUParticles3D or n is OmniLight3D:
			(n as Node3D).visible = false
			hidden_battle += 1
	for t: Array in bf._tracers:
		if t.size() > 0 and is_instance_valid(t[0]):
			(t[0] as Node3D).visible = false
	for e: Dictionary in bf._planes:
		var pl: Node = e.get("node")
		if is_instance_valid(pl):
			pl.queue_free()
	bf._planes.clear()


func _rain() -> void:
	# the streaks: thin, pale, falling a little slanted, round the player
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = RAIN_BOX
	var v := (Vector3.DOWN * RAIN_SPEED + RAIN_WIND)
	pm.direction = v.normalized()
	pm.spread = 2.0
	pm.initial_velocity_min = v.length() * 0.92
	pm.initial_velocity_max = v.length() * 1.08
	pm.gravity = Vector3.ZERO
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	pm.collision_use_scale = false
	pm.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
	pm.sub_emitter_amount_at_collision = 2
	rain = GPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = RAIN_DROPS
	rain.lifetime = (RAIN_HEIGHT + 4.0) / RAIN_SPEED
	rain.preprocess = rain.lifetime
	rain.local_coords = false
	rain.fixed_fps = 0
	rain.collision_base_size = 0.02
	rain.visibility_aabb = AABB(Vector3(-RAIN_BOX.x - 4, -RAIN_HEIGHT - 6, -RAIN_BOX.z - 4), Vector3(RAIN_BOX.x * 2 + 8, RAIN_HEIGHT + 10, RAIN_BOX.z * 2 + 8))
	rain.process_material = pm
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.42)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	mat.albedo_color = Color(0.76, 0.79, 0.8, 0.24)     # (the art pass) fine, translucent: there without dominating
	mat.proximity_fade_enabled = true          # the drops right by your face: gone, not thick white bars
	mat.proximity_fade_distance = 1.5
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.6
	mat.distance_fade_max_distance = 2.5
	mat.albedo_texture = _streak_tex()
	mat.disable_receive_shadows = true
	q.material = mat
	rain.draw_pass_1 = q
	add_child(rain)
	# the splashes where it lands
	var sp := ParticleProcessMaterial.new()
	sp.direction = Vector3.UP
	sp.spread = 55.0
	sp.initial_velocity_min = 0.6
	sp.initial_velocity_max = 1.6
	sp.gravity = Vector3(0, -9.8, 0)
	sp.scale_min = 0.6
	sp.scale_max = 1.2
	splashes = GPUParticles3D.new()
	splashes.name = "Splashes"
	splashes.amount = 3000
	splashes.lifetime = 0.28
	splashes.emitting = false
	splashes.local_coords = false
	splashes.visibility_aabb = rain.visibility_aabb
	splashes.process_material = sp
	splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sq := QuadMesh.new()
	sq.size = Vector2(0.016, 0.016)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.albedo_color = Color(0.5, 0.52, 0.52, 0.2)
	smat.albedo_texture = _dot_tex()
	sq.material = smat
	splashes.draw_pass_1 = sq
	add_child(splashes)
	rain.sub_emitter = rain.get_path_to(splashes)
	# what the rain lands on: the ground and everything over it near the player
	collider = GPUParticlesCollisionHeightField3D.new()
	collider.name = "RainGround"
	collider.size = Vector3(RAIN_BOX.x * 2 + 4, 30.0, RAIN_BOX.z * 2 + 4)
	collider.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	collider.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	collider.follow_camera_enabled = true
	add_child(collider)


func _drips_make() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.5, 0.02, 0.15)
	pm.direction = Vector3.DOWN
	pm.spread = 0.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.2
	pm.gravity = Vector3(0, -9.8, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.albedo_color = Color(0.82, 0.85, 0.85, 0.55)
	mat.albedo_texture = _streak_tex()
	q.material = mat
	for i in DRIP_EMITTERS:
		var d := GPUParticles3D.new()
		d.name = "Drip%d" % i
		d.amount = 6
		d.lifetime = 0.75
		d.randomness = 0.8
		d.explosiveness = 0.0
		d.local_coords = false
		d.process_material = pm
		d.draw_pass_1 = q
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.emitting = false
		add_child(d)
		drips.append(d)


# --- sound ---------------------------------------------------------------------
func _sounds() -> void:
	bed = AudioStreamPlayer.new()
	bed.name = "RainBed"
	bed.stream = rain_stream("bed")
	bed.volume_db = RAIN_BED_DB
	bed.autoplay = true
	add_child(bed)
	for i in 3:
		var p := AudioStreamPlayer3D.new()
		p.name = "RainOnWood%d" % i
		p.stream = rain_stream("wood")
		p.volume_db = -80.0
		p.unit_size = 3.0
		p.max_distance = 18.0
		p.autoplay = true
		add_child(p)
		p.play(i * 1.7)
		wood.append(p)
	water = AudioStreamPlayer3D.new()
	water.name = "RainOnWater"
	water.stream = rain_stream("water")
	water.volume_db = -80.0
	water.unit_size = 4.0
	water.max_distance = 20.0
	water.autoplay = true
	add_child(water)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group(&"player") as Node3D
		if player == null:
			return
	var at := player.global_position
	if rain:
		rain.global_position = at + Vector3.UP * RAIN_HEIGHT - RAIN_WIND * (RAIN_HEIGHT / RAIN_SPEED)
	_t_drips -= delta
	if _t_drips <= 0.0:
		_t_drips = 1.5
		_place_drips(at)
	_t_sound -= delta
	if _t_sound <= 0.0:
		_t_sound = 0.5
		_place_sounds(at)
	if water:
		water.volume_db = move_toward(water.volume_db, _water_want, delta * 20.0)
	for w in wood:
		w.volume_db = move_toward(w.volume_db, RAIN_WOOD_DB if w.has_meta(&"on") else -80.0, delta * 20.0)


## The drips: from the nearest timber edges (the level's drip spots: dugout
## doors, revetments), a few at a time.
func _place_drips(at: Vector3) -> void:
	var spots: Array = (art.drip_spots if art else _spots.get("drip", [])).duplicate()
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at))
	for i in drips.size():
		var d := drips[i]
		if i < spots.size() and (spots[i] as Vector3).distance_to(at) < 16.0:
			d.global_position = spots[i] as Vector3
			d.emitting = true
		else:
			d.emitting = false


## The patter on the nearest timber, and the drops on the nearest water.
func _place_sounds(at: Vector3) -> void:
	if bed == null:
		return                                    # the opening: no rain sounds
	var spots: Array = (art.creak_spots if art else _spots.get("creak", [])).duplicate()
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at))
	for i in wood.size():
		if i < spots.size() and (spots[i] as Vector3).distance_to(at) < 14.0:
			wood[i].global_position = spots[i] as Vector3
			wood[i].set_meta(&"on", true)
		else:
			wood[i].remove_meta(&"on")
	var best := Vector3.INF
	var bd := INF
	if art == null:
		for q: Vector3 in _spots.get("water", []):
			if q.distance_to(at) < 8.0 and q.distance_to(at) < bd:
				bd = q.distance_to(at)
				best = q
	for k in (12 if art else 0):
		var a := TAU * k / 12.0
		for r: float in [1.0, 3.0, 6.0]:
			var q := at + Vector3(cos(a), 0, sin(a)) * r
			if maze.surface_at(q) == "water":
				var dd := q.distance_to(at)
				if dd < bd:
					bd = dd
					best = Vector3(q.x, maze.water_level(q), q.z)
	if best != Vector3.INF:
		water.global_position = best
		_water_want = RAIN_WATER_DB
	else:
		_water_want = -80.0


# --- synthesized rain (no recordings in the project) ---------------------------------
static var _streams := {}
const RATE := 22050


static func rain_stream(kind: String) -> AudioStreamWAV:
	if _streams.has(kind):
		return _streams[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + 1916
	var data: PackedFloat32Array
	match kind:
		"bed": data = _rain_bed(9.0, rng)
		"wood": data = _rain_wood(7.0, rng)
		_: data = _rain_water(6.0, rng)
	var w := SfxSynth._loop(data)
	_streams[kind] = w
	return w


## Steady rain on open ground: a hiss of countless small drops, slowly
## swelling and easing, with nearer individual drops ticking through it.
static func _rain_bed(len: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(len * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var hp := 0.0
	for i in n:
		var t := float(i) / RATE
		var swell := 0.82 + 0.12 * sin(t * TAU / len * 2.0 + 0.4) + 0.06 * sin(t * TAU / len * 7.0)
		var x := rng.randf_range(-1.0, 1.0)
		hp += (x - hp) * 0.12
		var hi := x - hp
		lp += (hi - lp) * 0.55
		lp2 += (lp - lp2) * 0.7
		out[i] = lp2 * 0.16 * swell
	# the nearer drops: tiny filtered clicks
	var drops := int(len * 260.0)
	for k in drops:
		var at := rng.randi() % n
		var amp := pow(rng.randf(), 2.2) * 0.22
		var dur := int(RATE * rng.randf_range(0.0015, 0.005))
		var f := 0.0
		for j in dur:
			var e := exp(-float(j) / (dur * 0.3))
			var y := rng.randf_range(-1.0, 1.0)
			f += (y - f) * 0.6
			out[(at + j) % n] += (y - f) * amp * e
	return out


## Rain on timber near you: hollow little knocks, dense and irregular.
static func _rain_wood(len: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(len * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var knocks := int(len * 45.0)
	for k in knocks:
		var at := rng.randi() % n
		var amp := pow(rng.randf(), 1.6) * 0.35 + 0.03
		var f := rng.randf_range(650.0, 1700.0)
		var tau := rng.randf_range(0.004, 0.014)
		var dur := int(RATE * tau * 6.0)
		for j in dur:
			var t := float(j) / RATE
			var e := exp(-t / tau)
			out[(at + j) % n] += (sin(TAU * f * t) * 0.8 + rng.randf_range(-1.0, 1.0) * 0.35 * exp(-t / 0.0015)) * amp * e
	# a soft wash under it
	var lp := 0.0
	for i in n:
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.3
		out[i] += lp * 0.03
	return out


## Drops into standing water: small rising plinks and soft bloops.
static func _rain_water(len: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(len * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var drops := int(len * 28.0)
	for k in drops:
		var at := rng.randi() % n
		var amp := pow(rng.randf(), 1.5) * 0.3 + 0.02
		var f0 := rng.randf_range(700.0, 1600.0)
		var tau := rng.randf_range(0.012, 0.03)
		var dur := int(RATE * tau * 5.0)
		var ph := 0.0
		for j in dur:
			var t := float(j) / RATE
			var f := f0 * (1.0 + 1.4 * minf(t / (tau * 2.0), 1.0))
			ph += TAU * f / RATE
			out[(at + j) % n] += sin(ph) * amp * exp(-t / tau) * minf(t * 3000.0, 1.0)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.4
		lp2 += (lp - lp2) * 0.5
		out[i] += (lp - lp2) * 0.06
	return out


# --- textures -----------------------------------------------------------------------
static var _streak: Texture2D
static var _dot: Texture2D


## A raindrop's streak: fading in at the top and out at the bottom.
static func _streak_tex() -> Texture2D:
	if _streak:
		return _streak
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 1))
	g.add_point(0.75, Color(1, 1, 1, 0.8))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 4
	t.height = 64
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	_streak = t
	return t


static func _dot_tex() -> Texture2D:
	if _dot:
		return _dot
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	_dot = t
	return t
