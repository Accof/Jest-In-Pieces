class_name OpeningDev
extends CanvasLayer
## (Witzkrieg A19) Development tools for the authored opening, for comparing it
## with the approved reference. Only in the opening, only in development; never
## part of the player's experience.
##   F2  the reference camera (its fixed place and field of view; the player
##       and the view model put away) on or off
##   F3  the reference overlaid on the view: off / on; [ and ] its opacity
##   F4  capture: the view, the 50 % overlay and a side by side (16:9,
##       1920x1080, the reference's interface and pistol masked) to
##       .bench/opening/ in the project
##   F5  layers: all / structure (ground, walls, parapets, walkway) / props
##       and lights / background / the Stage C blockout
##   F6  geometry only: each layer one flat colour
## The overlay covers the centre 16:9 of the window at the window's height: the
## field of view is vertical, so it lines up whatever the window's shape.

const REFERENCE := "res://docs/witzkrieg/reference/opening/reference_crop_959x540.png"
## Masked in comparisons (reference pixels, 959x540): its "Edit" button, its
## share icon, the pistol and hand.
const MASKS := [Rect2(29, 440, 90, 70), Rect2(859, 440, 70, 70), Rect2(600, 355, 230, 185)]
## The reference's landmarks (OPENING_ENVIRONMENT.md §3.4), drawn with the overlay.
const LANDMARKS := {
	"L timber top": [[230, 195], [400, 205], [560, 226]],
	"L parapet top": [[0, 40], [200, 105], [380, 150], [520, 200]],
	"R timber top": [[959, 115], [819, 156], [680, 196]],
	"R parapet top": [[959, 75], [860, 115], [709, 165], [660, 200]],
	"walkway L": [[470, 530], [515, 445], [552, 325]],
	"walkway R": [[640, 530], [620, 445], [622, 325]],
	"crates": [[82, 330], [357, 330], [357, 470], [82, 470], [82, 330]],
	"barrel": [[405, 273], [475, 273], [475, 380], [405, 380], [405, 273]],
	"shovel": [[729, 400], [775, 255]],
	"horizon": [[0, 225], [959, 225]],
}
const LAYER_SETS := [
	["Ground", "Structure", "Parapets", "Duckboards", "Props", "Lights", "Background", "Collision"],
	["Ground", "Structure", "Parapets", "Duckboards", "Collision"],
	["Ground", "Props", "Lights", "Collision"],
	["Ground", "Background", "Collision"],
	["Ground", "Blockout", "Props", "Lights", "Background", "Collision"],
]
const LAYER_NAMES := ["all", "structure", "props and lights", "background", "the blockout (Stage C)"]

var opening: WitzkriegOpening
var player: FpsPlayer
var ref_cam: Camera3D
var ref_on := false
var opacity := 0.5
var _overlay: TextureRect
var _marks: Control
var _label: Label
var _tex: Texture2D
var _ref_img: Image
var _layer_set := 0
var _geom := false
var _player_mode := 0


func _ready() -> void:
	layer = 90
	_overlay = TextureRect.new()
	_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_overlay.stretch_mode = TextureRect.STRETCH_SCALE
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.visible = false
	add_child(_overlay)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.visible = false
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_label = Label.new()
	_label.position = Vector2(16, 40)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)
	var path := ProjectSettings.globalize_path(REFERENCE)
	_ref_img = Image.load_from_file(path)
	if _ref_img:
		_tex = ImageTexture.create_from_image(_ref_img)
		_overlay.texture = _tex
	get_viewport().size_changed.connect(_fit)
	_fit()
	_status()


## The overlay's rectangle: the centre 16:9 at the window's height.
func ref_rect() -> Rect2:
	var vs := get_viewport().get_visible_rect().size
	var w := vs.y * 16.0 / 9.0
	return Rect2((vs.x - w) * 0.5, 0.0, w, vs.y)


func _fit() -> void:
	var r := ref_rect()
	_overlay.position = r.position
	_overlay.size = r.size
	_marks.position = r.position
	_marks.size = r.size
	_marks.queue_redraw()


func _draw_marks() -> void:
	var k := _marks.size.x / 959.0
	for n: String in LANDMARKS:
		var pts := PackedVector2Array()
		for p: Array in LANDMARKS[n]:
			pts.append(Vector2(float(p[0]), float(p[1])) * k)
		_marks.draw_polyline(pts, Color(1.0, 0.15, 0.15, 0.9) if n != "horizon" else Color(0.2, 0.7, 1.0, 0.8), 2.0)


func handle_key(k: Key) -> bool:
	match k:
		KEY_F2:
			set_reference(not ref_on)
		KEY_F3:
			_overlay.visible = not _overlay.visible and _tex != null
			_marks.visible = _overlay.visible
		KEY_BRACKETLEFT:
			opacity = clampf(opacity - 0.1, 0.0, 1.0)
		KEY_BRACKETRIGHT:
			opacity = clampf(opacity + 0.1, 0.0, 1.0)
		KEY_F4:
			capture()
		KEY_F5:
			_layer_set = (_layer_set + 1) % LAYER_SETS.size()
			for n: String in opening.layers:
				(opening.layers[n] as Node3D).visible = n in LAYER_SETS[_layer_set]
		KEY_F6:
			_geom = not _geom
			opening.set_geometry_only(_geom)
		KEY_F7:
			# (4 Dec) the walls' trial: the Tripo panels or single planks
			# (4 Dec eve) the Tripo walls kept; F7 does nothing unless the planks are built
			opening.set_wall_style("planks" if WitzkriegOpening.wall_style != "planks" else "tripo")
		KEY_F10:
			# (4 Dec pm) the lanterns lit faintly, or out
			opening.set_lanterns(not WitzkriegOpening.lanterns_lit)
		_:
			return false
	_overlay.modulate.a = opacity
	_status()
	return true


func _status() -> void:
	_label.text = "OPENING (development)   F2 reference camera: %s   F3 overlay: %s  [ ] %.0f%%   F4 capture   F5 layers: %s   F6 geometry only: %s   F7 walls: %s   F10 lanterns: %s" % [
		"on" if ref_on else "off", "on" if _overlay.visible else "off", opacity * 100.0, LAYER_NAMES[_layer_set], "on" if _geom else "off", WitzkriegOpening.wall_style,
		"lit" if WitzkriegOpening.lanterns_lit else "out"]


## The fixed reference camera: the reference's place, pitch and field of view;
## the player frozen and the view model hidden while it is on.
func set_reference(on: bool) -> void:
	ref_on = on
	if ref_cam == null:
		ref_cam = Camera3D.new()
		ref_cam.name = "ReferenceCamera"
		ref_cam.fov = OpeningLayout.FOV_V
		ref_cam.keep_aspect = Camera3D.KEEP_HEIGHT
		ref_cam.near = 0.05
		ref_cam.far = 1500.0
		opening.add_child(ref_cam)
		ref_cam.global_transform = OpeningLayout.camera_transform()
	if is_instance_valid(player):
		if on:
			_player_mode = player.process_mode
			player.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			player.process_mode = _player_mode as Node.ProcessMode
		player.view.visible = not on
		for c in player.hud_layer.get_children():
			if c is CanvasItem:
				(c as CanvasItem).visible = not on
	if on:
		ref_cam.make_current()
	elif is_instance_valid(player):
		player.camera.make_current()


## Capture the view (centre 16:9, 1920x1080), the 50 % overlay with the masks
## and landmarks, and a side by side; written to .bench/opening/.
func capture(tag := "") -> Array:
	var was_label := _label.visible
	var was_overlay := _overlay.visible
	var was_marks := _marks.visible
	_label.visible = false
	_overlay.visible = false
	_marks.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_label.visible = was_label
	_overlay.visible = was_overlay
	_marks.visible = was_marks
	var vs := Vector2(img.get_width(), img.get_height())
	var w := vs.y * 16.0 / 9.0
	var crop := img.get_region(Rect2i(int((vs.x - w) * 0.5), 0, int(w), int(vs.y)))
	crop.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
	var stamp := tag if tag != "" else Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	var dir := ProjectSettings.globalize_path("res://.bench/opening")
	DirAccess.make_dir_recursive_absolute(dir)
	var out := [dir.path_join("%s_game.png" % stamp)]
	crop.save_png(out[0])
	if _ref_img:
		var ref := _ref_img.duplicate() as Image
		ref.convert(Image.FORMAT_RGB8)
		ref.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
		crop.convert(Image.FORMAT_RGB8)
		var mix := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
		for y in 1080:
			for x in 1920:
				mix.set_pixel(x, y, crop.get_pixel(x, y).lerp(ref.get_pixel(x, y), 0.5))
		for m: Rect2 in MASKS:
			mix.fill_rect(Rect2i(int(m.position.x * 2.0), int(m.position.y * 2.0), int(m.size.x * 2.0), int(m.size.y * 2.0)), Color(0.0, 0.0, 0.0))
		out.append(dir.path_join("%s_overlay50.png" % stamp))
		mix.save_png(out[1])
		var side := Image.create(1920 * 2 + 16, 1080, false, Image.FORMAT_RGB8)
		side.fill(Color(0.05, 0.05, 0.05))
		side.blit_rect(ref, Rect2i(0, 0, 1920, 1080), Vector2i(0, 0))
		side.blit_rect(crop, Rect2i(0, 0, 1920, 1080), Vector2i(1936, 0))
		out.append(dir.path_join("%s_side_by_side.png" % stamp))
		side.save_png(out[2])
	print("OPENING capture: ", out)
	return out
