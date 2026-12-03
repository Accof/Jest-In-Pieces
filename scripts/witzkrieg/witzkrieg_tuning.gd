class_name WitzkriegTuning
extends CanvasLayer
## The material milestone's development controls (2 Dec 2026): a panel of
## sliders over the game, one per WitzkriegMaterials.TUNING entry. A slider
## changes that parameter on every material that has it, live; nothing is
## rebuilt. "Copy values" puts the current settings on the clipboard (to
## paste into a message or into WitzkriegMaterials' presets).
## Opened with F8 in the atmosphere test (WitzkriegGame). While it is open the
## mouse is free; click outside it to look around again.

var _panel: PanelContainer
var _labels := {}
var _sliders := {}


func _ready() -> void:
	layer = 80
	_panel = PanelContainer.new()
	_panel.position = Vector2(16, 64)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.05, 0.82)
	sb.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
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
	(_labels[k] as Label).text = "%s: %.2f" % [WitzkriegMaterials.TUNING[k][0], (_sliders[k] as HSlider).value]


func _copy() -> void:
	var lines := []
	for k: String in _sliders:
		lines.append("%s = %.2f" % [k, (_sliders[k] as HSlider).value])
	DisplayServer.clipboard_set("\n".join(lines))


func _reset() -> void:
	for k: String in _sliders:
		(_sliders[k] as HSlider).value = WitzkriegMaterials.default_value(k)
