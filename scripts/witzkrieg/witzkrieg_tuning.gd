class_name WitzkriegTuning
extends CanvasLayer
## The material milestone's development controls (2 Dec 2026): a panel of
## sliders over the game, one per WitzkriegMaterials.TUNING entry. A slider
## changes that parameter on every material that has it, live; nothing is
## rebuilt. "Copy values" puts the current settings on the clipboard (to
## paste into a message or into WitzkriegMaterials' presets).
## Opened with F8 in the atmosphere test (WitzkriegGame). While it is open the
## mouse is free; click outside it to look around again.

## The environment's controls (not materials): the ambient and depth
## trials (WitzkriegAtmosphere): name -> [label, min, max, its static var,
## the approved value].
const AMBIENT := {
	"ambient_sky": ["Ambient from sky (share)", 0.0, 1.0, "ambient_sky", 0.0],
	"ambient_gain": ["Sky ambient gain", 0.5, 4.0, "ambient_sky_gain", 2.0],
	"depth_occlusion": ["Depth occlusion: timber, props", 0.0, 1.0, "depth_occlusion", 0.6],
	"depth_occlusion_mud": ["Depth occlusion: mud", 0.0, 1.0, "depth_occlusion_mud", 1.0],
	"depth_curve": ["Depth curve (1 linear)", 0.5, 3.0, "depth_curve", 1.0],
	"ambient_lift": ["Ambient lift", 0.6, 1.8, "ambient_lift", 1.0],
	"sun_angular": ["Sun size (degrees; above 0 costs 3-4 ms)", 0.0, 20.0, "sun_angular", 0.0],
	"sun_shadow_opacity": ["Sun shadow darkness", 0.0, 1.0, "sun_shadow_opacity", 0.45],
	"sun_shadow_blur": ["Sun shadow blur", 0.0, 6.0, "sun_shadow_blur", 4.0],
	"sun_specular": ["Sun highlight", 0.0, 1.0, "sun_specular", 0.1],
}

var _panel: PanelContainer
var _labels := {}
var _sliders := {}
var _fog: CheckButton
var _fov: HSlider
var _fov_label: Label


func _ready() -> void:
	layer = 80
	_panel = PanelContainer.new()
	_panel.position = Vector2(16, 64)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.05, 0.82)
	sb.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	# (22 controls: scrolls on a small screen)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, minf(get_viewport().get_visible_rect().size.y - 110.0, 900.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)
	var title := Label.new()
	title.text = "MATERIALS  (F8 close · F7 old/new)"
	box.add_child(title)
	for k: String in WitzkriegMaterials.TUNING:
		var t: Array = WitzkriegMaterials.TUNING[k]
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 13)
		box.add_child(l)
		var s := HSlider.new()
		s.min_value = t[1]
		s.max_value = t[2]
		s.step = 0.01
		s.custom_minimum_size = Vector2(300, 16)
		s.value = WitzkriegMaterials.value(k)
		s.value_changed.connect(_changed.bind(k))
		box.add_child(s)
		_labels[k] = l
		_sliders[k] = s
		_label(k)
	# (3 Dec) the volumetric air and ground mist, on or off (the depth haze stays)
	_fog = CheckButton.new()
	_fog.text = "Volumetric fog and ground mist"
	_fog.add_theme_font_size_override("font_size", 13)
	_fog.button_pressed = WitzkriegAtmosphere.volumetric
	_fog.toggled.connect(_fog_toggled)
	box.add_child(_fog)
	# (A19) the camera's field of view (vertical; the roguelite's is 80)
	_fov_label = Label.new()
	_fov_label.add_theme_font_size_override("font_size", 13)
	box.add_child(_fov_label)
	_fov = HSlider.new()
	_fov.min_value = 50.0
	_fov.max_value = 90.0
	_fov.step = 1.0
	_fov.custom_minimum_size = Vector2(300, 16)
	_fov.value = WitzkriegAtmosphere.fov
	_fov.value_changed.connect(_fov_changed)
	box.add_child(_fov)
	_fov_changed(_fov.value)
	# (the ambient trial) the environment's share of ambient from the sky
	for k: String in AMBIENT:
		var t: Array = AMBIENT[k]
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 13)
		box.add_child(l)
		var s := HSlider.new()
		s.min_value = t[1]
		s.max_value = t[2]
		s.step = 0.01 if t[2] <= 6.0 else 0.1
		s.custom_minimum_size = Vector2(300, 16)
		s.value = WitzkriegAtmosphere.setting(t[3])
		s.value_changed.connect(_ambient.bind(k))
		box.add_child(s)
		_labels[k] = l
		_sliders[k] = s
		_label(k)
	var row := HBoxContainer.new()
	box.add_child(row)
	var copy := Button.new()
	copy.text = "Copy values"
	copy.pressed.connect(_copy)
	row.add_child(copy)
	var reset := Button.new()
	reset.text = "Reset"
	reset.pressed.connect(_reset)
	row.add_child(reset)
	visible = false


func toggle() -> void:
	visible = not visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED


func _changed(v: float, k: String) -> void:
	WitzkriegMaterials.set_param(k, v)
	_label(k)


func _label(k: String) -> void:
	var name_: String = AMBIENT[k][0] if AMBIENT.has(k) else WitzkriegMaterials.TUNING[k][0]
	(_labels[k] as Label).text = "%s: %.2f" % [name_, (_sliders[k] as HSlider).value]


func _ambient(v: float, k: String) -> void:
	WitzkriegAtmosphere.set_setting(AMBIENT[k][3], v)
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		WitzkriegAtmosphere.apply_ambient((we as WorldEnvironment).environment)
	var mats: Array = WitzkriegMaterials.materials()
	for n: String in WitzkriegKit.SIZE:
		var mm: Variant = WitzkriegKit.model(n).material
		if mm and not mm in mats:
			mats.append(mm)
	WitzkriegAtmosphere.apply_depth(mats)
	for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		WitzkriegAtmosphere.apply_sun(l as DirectionalLight3D)
	_label(k)


func _fog_toggled(on: bool) -> void:
	WitzkriegAtmosphere.volumetric = on
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		var env := (we as WorldEnvironment).environment
		if env:
			env.volumetric_fog_enabled = on


func _fov_changed(v: float) -> void:
	WitzkriegAtmosphere.fov = v
	FpsPlayer.base_fov = v
	for p in get_tree().root.find_children("*", "CharacterBody3D", true, false):
		if p is FpsPlayer:
			(p as FpsPlayer).apply_fov()
	var across := 2.0 * rad_to_deg(atan(tan(deg_to_rad(v) * 0.5) * 16.0 / 9.0))
	_fov_label.text = "Field of view: %.0f° vertical (%.0f° across at 16:9; roguelite 80)" % [v, across]


func _copy() -> void:
	var lines := []
	for k: String in _sliders:
		lines.append("%s = %.2f" % [k, (_sliders[k] as HSlider).value])
	lines.append("volumetric = %s" % str(WitzkriegAtmosphere.volumetric))
	lines.append("fov = %.0f" % WitzkriegAtmosphere.fov)
	DisplayServer.clipboard_set("\n".join(lines))


func _reset() -> void:
	_fog.button_pressed = true
	_fov.value = 60.0
	for k: String in _sliders:
		if AMBIENT.has(k):
			(_sliders[k] as HSlider).value = AMBIENT[k][4]
		else:
			(_sliders[k] as HSlider).value = WitzkriegMaterials.default_value(k)
