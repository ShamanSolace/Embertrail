extends CanvasLayer

const FolkSheet := preload("res://scripts/folk_sheet.gd")

const Markup := preload("res://scripts/markup.gd")

signal act(what: String, extra: String)

var world: Node2D
var font: Font
var font_b: Font
var font_i: Font
const INK := Color8(11, 15, 26)
const EARTH := Color8(53, 36, 24)
const VELLUM := Color8(226, 201, 146)
const SLATE := Color8(39, 65, 93)
const PARCHMENT_SHADOW := Color8(148, 106, 54)
var _root: Control
var _pads: Array = []
var _sky: TextureRect
var _fx_atlas: AtlasTexture
var _fx_frame := 0
var _fx_time := 0.0
var _map_clip: Control
var _map_pic: TextureRect
var _map_cam := Vector2(480, 270)
var _map_home := Vector2(480, 270)
var _map_scale := 1.0
var _map_marks: Array = []
var _map_nodes: Array = []
var _map_sheet: Texture2D
var _map_pulse := 0
var _map_pulse_t := 0.0
var _map_btns := {}
var _scroll: RichTextLabel
var _press_at := Vector2.ZERO
var _press_live := false
var _line_scroll_lock := false
var _cond_note := ""
var _cond_label: Control
var _log_rect := Rect2()
var _note_band := Rect2()
var _inset_test := Vector4(-1, -1, -1, -1)
var _safe_homes: Array = []
var _fit_groups: Array = []
var _map_side: Panel
var _map_legend: RichTextLabel
var _marked: Array = []
var _marked_plain: Array = []
var _marked_i := 0
var _type_body: RichTextLabel
var _type_shown := 0
var _type_wait := 0.0
var _type_acc := 0.0
var _type_done := true
var _type_debounce := 0.0
var _type_skip_stops := false
var _type_kind := "narration"
var _ui_atlas: Variant = {}
var _type_speaker := ""
var _type_glyphs := 0
var _type_blip_at := 0
var _cond_snap := {}
var _cond_ready := false
var _ring_opening := false
var _rings: Array = []
var _pending_conds: Array = []

func _ready() -> void:
	font = _pixel_font("res://assets/fonts/monogram-extended.ttf")
	font_i = _pixel_font("res://assets/fonts/monogram-extended-italic.ttf")
	font_b = _pixel_font("res://assets/fonts/Alkhemikal.ttf")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_sky = TextureRect.new()
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky.texture = load("res://assets/approved/tiles/bg_village_sky_view.png")
	_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sky.visible = false
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sky)
	if not get_viewport().size_changed.is_connected(_on_view_resized):
		get_viewport().size_changed.connect(_on_view_resized)
	if not Game.presentation.is_connected(_on_presentation):
		Game.presentation.connect(_on_presentation)


func _exit_tree() -> void:
	if Game.presentation.is_connected(_on_presentation):
		Game.presentation.disconnect(_on_presentation)


func _process(delta: float) -> void:
	offset = Game.fx_offset
	_tick_line(delta)
	_tick_rings(delta)
	if _fx_atlas != null:
		_fx_time += delta
		if _fx_time > 0.25:
			_fx_time = 0.0
			_fx_frame = (_fx_frame + 1) % 6
			_fx_atlas.region = Rect2(_fx_frame * 64, 0, 64, 64)
	if _map_clip != null:
		_map_pulse_t += delta
		if _map_pulse_t >= 0.25:
			_map_pulse_t = 0.0
			_map_pulse = (_map_pulse + 1) % 4
			_layout_map()


func clear() -> void:
	for c in _root.get_children():
		if c == _sky:
			continue
		c.queue_free()
	_fx_atlas = null
	_sky.visible = false
	_map_clip = null
	_map_pic = null
	_map_nodes.clear()
	_map_marks.clear()
	_map_btns = {}
	_scroll = null
	_press_live = false
	_cond_note = ""
	_cond_label = null
	_log_rect = Rect2()
	_note_band = Rect2()
	_safe_homes.clear()
	_fit_groups.clear()
	_map_side = null
	_map_legend = null
	_marked.clear()
	_marked_plain.clear()
	_marked_i = 0
	_type_body = null
	_type_done = true
	_type_skip_stops = false
	_type_wait = 0.0
	_type_acc = 0.0
	_rings.clear()
	_pending_conds.clear()


func show_explore(line: String, objective: String, prompt: String) -> void:
	clear()
	var crowded := line.find("Stunned") >= 0 or line.find("Shiver") >= 0 or line.find("Strain") >= 0 or line.find("Sigil") >= 0 or line.find("carry less") >= 0
	var extra := 18.0 if crowded else 0.0
	var edge := _explore_edges()
	var panel_w := float(edge.top_w)
	if line.find(Game.METER_LINE) >= 0:
		panel_w = minf(panel_w, float(edge.obj_w))
	var label_w := panel_w - 20.0
	var rows := line.split("\n")
	if rows.size() > 0 and font != null:
		var last := str(rows[rows.size() - 1])
		var fsize := 11 + Settings.label_bonus()
		if font.get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > label_w - 8.0:
			extra += 16.0
	var top_h := 78.0 + extra
	var lab_h := 66.0 + extra
	var top_y := _safe_top()
	var top := _panel(float(edge.x), top_y, panel_w, top_h)
	if line.find(Game.METER_LINE) >= 0:
		var used := _explore_with_meters(top, line, label_w, lab_h)
		var need := used + 8.0
		if need > top.size.y:
			top.size.y = need
			top.set_meta("designed_size", Vector2(top.size.x, need))
	else:
		_label(top, line, 10, 6, label_w, lab_h, 11)
	var obj_y := top.position.y + top.size.y + 2.0
	var tall := objective.find("\n") >= 0
	var obj_px := 32 if Settings.large_text else 16
	var obj_lh := float(obj_px)
	if font != null:
		obj_lh = maxf(obj_lh, font.get_height(obj_px))
	var obj_inner := float(edge.obj_w) - 20.0
	var obj_lines := _wrap_lines(objective, obj_inner, obj_px)
	var obj_h := maxf(44.0 if tall else 26.0, obj_lh * float(obj_lines) + 8.0)
	var obj_panel := _panel(float(edge.x), obj_y, float(edge.obj_w), obj_h)
	var obj_label := _label(obj_panel, objective, 10, 4, obj_inner, obj_h - 8.0, obj_px)
	_pin_px(obj_label, obj_px)
	if prompt != "":
		var py := 300.0
		if _has_insets():
			py = minf(py, _content_frame().end.y - 28.0)
		var p := _panel(160, py, 320, 28)
		_label(p, prompt, 8, 4, 304, 22, 14)
	var column := _dpad()
	_settle_column(top.position.y + top.size.y + 4.0, column)
	_drop_below(obj_panel.position.y + obj_panel.size.y + 6.0, _pads)


func _explore_edges() -> Dictionary:
	var s := safe_insets()
	var view := _view_size()
	var x := maxf(8.0, s.x + 4.0)
	var right := minf(632.0, view.x - s.z - 4.0)
	var pack_x := _inside(528.0, 116.0, 100.0, 28.0).x
	var obj_r := minf(x + 520.0, pack_x)
	return {"x": x, "top_w": right - x, "obj_w": obj_r - x}


func _dpad() -> Array:
	var pad: Array = [
		_hold_button("<", 16, 250, Vector2.LEFT),
		_hold_button(">", 112, 250, Vector2.RIGHT),
		_hold_button("^", 64, 206, Vector2.UP),
		_hold_button("v", 64, 294, Vector2.DOWN),
	]
	_pads = pad
	_keep(pad)
	var speak := _button("Speak", 520, 300, 104, 36)
	_place(speak, 520, 300, 104, 36)
	speak.pressed.connect(func(): act.emit("speak", ""))
	var pack := _button("Pack", 528, 116, 100, 28)
	_place(pack, 528, 116, 100, 28)
	pack.pressed.connect(func(): act.emit("pack", ""))
	var wheel_label := "Wheel *" if Game.has_held_errand() else "Wheel"
	var wheel := _button(wheel_label, 528, 148, 100, 28)
	_place(wheel, 528, 148, 100, 28)
	wheel.pressed.connect(func(): act.emit("button", "wheel"))
	var book := _button("Road book", 528, 180, 100, 28)
	_place(book, 528, 180, 100, 28)
	book.pressed.connect(func(): act.emit("button", "map"))
	var menu := _button("Menu", 528, 212, 100, 28)
	_place(menu, 528, 212, 100, 28)
	menu.pressed.connect(func(): act.emit("button", "menu"))
	return [pack, wheel, book, menu, speak]


func _hold_button(text: String, x: float, y: float, dir: Vector2) -> Button:
	var b := _button(text, x, y, 48, 40)
	b.button_down.connect(func():
		if world:
			world.move_vec += dir)
	b.button_up.connect(func():
		if world:
			world.move_vec -= dir)
	return b


func show_wheel(state: Dictionary) -> void:
	clear()
	var ledger: bool = state.get("ledger", false)
	var place := str(state.get("place", "brindle"))
	var panel := _panel(8, 4, 624, 292)
	if ledger:
		var ledger_title := _label(panel, "Who gives a quest", 16, 8, 480, 22, 18, true) as RichTextLabel
		ledger_title.set_meta("fit_line", true)
		var ledger_label := _label(panel, str(state.get("ledger_text", "")), 16, 32, 590, 250, 13) as RichTextLabel
		ledger_label.set_meta("whole_lines", true)
		ledger_label.scroll_active = true
		ledger_label.clip_contents = true
		ledger_label.mouse_filter = Control.MOUSE_FILTER_STOP
		_snap_whole_lines(ledger_label)
	else:
		var where := "Brindle Hollow" if place == "brindle" else "The South Road"
		var wheel_title := _label(panel, "The wheel  ·  %s" % where, 16, 6, 480, 20, 16, true) as RichTextLabel
		wheel_title.set_meta("fit_line", true)
		var hint := _label(panel, "Arrows turn it.", 92, 76, 200, 16, 12) as RichTextLabel
		hint.set_meta("fit_line", true)
		var portrait: Texture2D = state.get("portrait", null)
		if portrait != null:
			var pic := TextureRect.new()
			pic.texture = portrait
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.position = Vector2(16, 32)
			pic.size = Vector2(64, 96)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(pic)
		var person: Dictionary = state.get("person", {})
		var count := int(state.get("count", 0))
		var index := int(state.get("index", 0))
		var name_line := _label(panel, str(person.get("name", "No one here")), 92, 30, 420, 22, 18, true) as RichTextLabel
		name_line.set_meta("fit_line", true)
		var count_line := Game.crowd_words(index, count)
		var count_label := _label(panel, count_line, 92, 54, 420, 18, 13) as RichTextLabel
		count_label.set_meta("fit_line", true)
		var blurb := str(state.get("card", ""))
		var note := str(state.get("note", ""))
		if note != "":
			blurb += "\n\n" + note
		var card := _label(panel, blurb, 16, 128, 590, 108, 13) as RichTextLabel
		card.scroll_active = true
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var portraits: Array = state.get("portraits", [])
		var gap := 36.0
		var origin := 16.0
		for i in portraits.size():
			if i == index:
				var mark := ColorRect.new()
				mark.color = Color(0.75, 0.56, 0.2)
				mark.position = Vector2(origin + i * gap - 2, 236)
				mark.size = Vector2(36, 52)
				mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
				panel.add_child(mark)
			var face: Texture2D = portraits[i]
			if face == null:
				continue
			var pick := TextureButton.new()
			pick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pick.ignore_texture_size = true
			pick.stretch_mode = TextureButton.STRETCH_SCALE
			pick.texture_normal = face
			pick.position = Vector2(origin + i * gap, 238)
			pick.custom_minimum_size = Vector2(32, 48)
			pick.size = Vector2(32, 48)
			var idx := str(i)
			pick.pressed.connect(func(): act.emit("button", "wheel_pick:" + idx))
			panel.add_child(pick)
	var prev := _button("Prev", 16, 308, 72, 32)
	var nxt := _button("Next", 96, 308, 72, 32)
	var flip := _button("Road" if place == "brindle" else "Town", 176, 308, 88, 32)
	var quests := _button("People" if ledger else "Quests", 272, 308, 100, 32)
	var seek := _button("Seek", 380, 308, 80, 32)
	var close := _button("Close", 468, 308, 88, 32)
	prev.pressed.connect(func(): act.emit("button", "wheel_prev"))
	nxt.pressed.connect(func(): act.emit("button", "wheel_next"))
	flip.pressed.connect(func(): act.emit("button", "wheel_place"))
	quests.pressed.connect(func(): act.emit("button", "wheel_ledger"))
	seek.pressed.connect(func(): act.emit("button", "wheel_seek"))
	close.pressed.connect(func(): act.emit("button", "wheel_close"))
	_keep([prev, nxt, flip, quests, seek, close])
	_trim_panel(panel)
	if panel.position.y + panel.size.y > prev.position.y - 4.0:
		panel.size.y = maxf(40.0, prev.position.y - 4.0 - panel.position.y)
		_refit_panel_children(panel)
	_fit_marked_lines(panel)
	_seat_faces(panel)
	_corner_menu(532, 8)


func show_map(tex: Texture2D, legend: String, marks: Array, focus: Vector2) -> void:
	clear()
	_map_sheet = load("res://assets/approved/map/map_marks.png")
	_map_scale = 1.0
	_map_pulse = 0
	_map_pulse_t = 0.0
	_map_home = focus
	_map_cam = focus
	_map_marks = marks
	_clamp_map()
	_map_clip = Control.new()
	_map_clip.position = Vector2(8, 8)
	_map_clip.size = Vector2(480, 270)
	_map_clip.clip_contents = true
	_map_clip.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_clip.gui_input.connect(_map_drag)
	_root.add_child(_map_clip)
	_map_pic = TextureRect.new()
	_map_pic.texture = tex
	_map_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_clip.add_child(_map_pic)
	for raw in marks:
		var node := TextureRect.new()
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.texture = _mark_tex(raw, 0)
		_map_clip.add_child(node)
		_map_nodes.append(node)
	_layout_map()
	var side := _panel(496, 8, 136, 270)
	_map_side = side
	var words := _label(side, legend, 6, 40, 124, 224, 11) as RichTextLabel
	words.scroll_active = true
	words.mouse_filter = Control.MOUSE_FILTER_STOP
	words.gui_input.connect(_drag_scroll)
	_scroll = words
	_map_legend = words
	_corner_menu(522, 12)
	_map_button("West", 8, 286, "map_w")
	_map_button("East", 96, 286, "map_e")
	_map_button("North", 184, 286, "map_n")
	_map_button("South", 272, 286, "map_s")
	_map_button("Closer", 360, 286, "map_in")
	_map_button("Wider", 448, 286, "map_out")
	_map_button("Close", 536, 286, "map_close")
	_apply_map_frame()


func _map_button(text: String, x: float, id_y: float, id: String) -> void:
	var btn := _button(text, x, id_y, 84, 64)
	_map_btns[id] = btn
	btn.pressed.connect(func(): act.emit("button", id))


func map_nudge(step: Vector2) -> void:
	if _map_clip == null:
		return
	_map_cam += step
	_clamp_map()
	_layout_map()
	_map_limits()


func map_zoom(dir: int) -> void:
	if _map_clip == null:
		return
	var steps: Array = [0.5, 1.0, 2.0, 3.0]
	var here := 0
	var best := 100.0
	for n in steps.size():
		var gap := absf(float(steps[n]) - _map_scale)
		if gap < best:
			best = gap
			here = n
	var nxt := clampi(here + dir, 0, steps.size() - 1)
	var prev := _map_scale
	_map_scale = float(steps[nxt])
	if prev <= 0.51 and _map_scale > 0.51:
		_map_cam = _map_home
	_clamp_map()
	_layout_map()
	_map_limits()


func _map_limits() -> void:
	if _map_btns.is_empty():
		return
	var steps: Array = [0.5, 1.0, 2.0, 3.0]
	var here := 0
	var best := 100.0
	for n in steps.size():
		var gap := absf(float(steps[n]) - _map_scale)
		if gap < best:
			best = gap
			here = n
	_map_dim("map_out", here <= 0)
	_map_dim("map_in", here >= steps.size() - 1)
	var frame := _map_view()
	var view_w := frame.x / _map_scale
	var view_h := frame.y / _map_scale
	var min_x := view_w * 0.5
	var max_x := 960.0 - view_w * 0.5
	var min_y := view_h * 0.5
	var max_y := 540.0 - view_h * 0.5
	_map_dim("map_w", _map_cam.x <= min_x + 1.0)
	_map_dim("map_e", _map_cam.x >= max_x - 1.0)
	_map_dim("map_n", _map_cam.y <= min_y + 1.0)
	_map_dim("map_s", _map_cam.y >= max_y - 1.0)


func _map_dim(id: String, at_limit: bool) -> void:
	var btn := _map_btns.get(id) as Button
	if btn == null:
		return
	btn.modulate = Color(1, 1, 1, 1)
	if at_limit:
		_quiet_button(btn)


func _clamp_map() -> void:
	var frame := _map_view()
	var view_w := frame.x / float(_map_scale)
	var view_h := frame.y / float(_map_scale)
	_map_cam.x = clampf(_map_cam.x, view_w * 0.5, 960.0 - view_w * 0.5)
	_map_cam.y = clampf(_map_cam.y, view_h * 0.5, 540.0 - view_h * 0.5)


func _map_view() -> Vector2:
	if _map_clip != null and _map_clip.size.x > 8.0 and _map_clip.size.y > 8.0:
		return _map_clip.size
	return Vector2(480, 270)


func _layout_map() -> void:
	if _map_pic == null:
		return
	var scale := float(_map_scale)
	var view := _map_view() / scale
	var top := _map_cam - view * 0.5
	_map_pic.position = -top * scale
	_map_pic.size = Vector2(960, 540) * scale
	for i in _map_nodes.size():
		var raw: Dictionary = _map_marks[i]
		var node: TextureRect = _map_nodes[i]
		var frame := _map_pulse if bool(raw.get("pulse", false)) else 0
		node.texture = _mark_tex(raw, frame)
		var at := Vector2(float(raw.get("x", 0)), float(raw.get("y", 0)))
		var pivot := Vector2(float(raw.get("px", 0)), float(raw.get("py", 0)))
		node.position = (at - top) * scale - pivot * scale
		node.size = Vector2(float(raw.get("w", 16)), float(raw.get("h", 16))) * scale


func _mark_tex(raw: Dictionary, frame: int) -> Texture2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = _map_sheet
	atlas.filter_clip = true
	var w := int(raw.get("w", 16))
	atlas.region = Rect2(int(raw.get("sx", 0)) + frame * w, int(raw.get("sy", 0)), w, int(raw.get("h", 16)))
	return atlas


func _map_drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		var motion := event as InputEventMouseMotion
		_map_cam -= motion.relative / float(_map_scale)
		_clamp_map()
		_layout_map()


func _explore_with_meters(panel: Control, line: String, label_w: float, _lab_h: float) -> float:
	var px := 32 if Settings.large_text else 16
	var lh := float(px)
	if font != null:
		lh = maxf(lh, font.get_height(px))
	var y := 6.0
	for row in line.split("\n"):
		if str(row) == Game.METER_LINE:
			_paint_meters(panel, 10.0, y, label_w, true)
			y += maxf(16.0, lh)
		else:
			var bits := _carry_bits(str(row))
			if bits.is_empty():
				y = _paint_fitted_line(panel, str(row), 10.0, y, label_w, px, lh)
			else:
				y = _paint_carry_chips(panel, bits, 10.0, y, label_w, px, lh)
	return y


func _pin_px(lab: Control, px: int) -> void:
	lab.add_theme_font_size_override("normal_font_size", px)
	lab.add_theme_font_size_override("bold_font_size", px)
	lab.add_theme_font_size_override("italics_font_size", px)


func _ink_width(text: String, px: int) -> float:
	if font == null:
		return float(text.length()) * float(px) * 0.5
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _longest_word(text: String, px: int) -> float:
	var widest := 0.0
	for word in text.split(" ", false):
		widest = maxf(widest, _ink_width(str(word), px))
	return widest


func _wrap_lines(text: String, width: float, px: int) -> int:
	var words := text.split(" ", false)
	if words.is_empty():
		return 1
	var lines := 1
	var used := 0.0
	var space := _ink_width(" ", px)
	for word in words:
		var ww := _ink_width(str(word), px)
		if used > 0.0 and used + space + ww > width + 0.5:
			lines += 1
			used = ww
		elif used <= 0.0:
			used = ww
		else:
			used += space + ww
	return lines


func _paint_fitted_line(panel: Control, text: String, x: float, y: float, width: float, px: int, lh: float) -> float:
	var room := maxf(8.0, width)
	var full := _ink_width(text, px) + 4.0
	var lines := 1
	var use_w := minf(full, room)
	if full > room:
		lines = _wrap_lines(text, room, px)
		use_w = room
	var h := lh * float(lines)
	var lab := _label(panel, text, x, y, use_w, h, px)
	_pin_px(lab, px)
	return y + h


func _paint_carry_chips(panel: Control, bits: Array, left: float, y: float, row_w: float, px: int, lh: float) -> float:
	var x := left
	var row_y := y
	var row_h := lh
	var right := left + row_w
	for bit in bits:
		var member: Dictionary = bit.m
		var text := str(bit.text)
		var word_w := _longest_word(text, px)
		var full_w := _ink_width(text, px) + 4.0
		var room := right - x
		var chip := 16.0 + 2.0 + full_w
		if x > left + 0.5 and chip > room:
			row_y += row_h + 2.0
			x = left
			row_h = lh
			room = right - x
		var side := 16.0
		while side > 8.0 and side + 2.0 + word_w > room:
			side -= 2.0
		var text_room := room - side - 2.0
		if text_room < word_w:
			text_room = maxf(8.0, word_w)
		var use_w := full_w
		var lines := 1
		if full_w > text_room:
			use_w = text_room
			lines = _wrap_lines(text, use_w, px)
		var h := lh * float(lines)
		var icon_y := row_y + maxf(0.0, (lh - side) * 0.5)
		_paint_carry_icon(panel, member, x, icon_y, side)
		var words := _label(panel, text, x + side + 2.0, row_y, use_w, h, px)
		_pin_px(words, px)
		words.set_meta("carry_chip", true)
		words.clip_contents = false
		x += side + 2.0 + use_w + 8.0
		row_h = maxf(row_h, h)
	return row_y + row_h


func _meter_fill(kind: String) -> Color:
	match kind:
		"food":
			return Color8(196, 111, 36)
		"doses":
			return Color8(66, 80, 47)
		"wood":
			return Color8(122, 82, 48)
		_:
			return Color8(59, 77, 107)


func _meter_row_h() -> float:
	return 20.0 if Settings.large_text else 16.0


func _ui_group(name: String) -> Dictionary:
	if not _ui_atlas is Dictionary or (_ui_atlas as Dictionary).is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/ui/ui_atlas.json"))
		_ui_atlas = data if typeof(data) == TYPE_DICTIONARY else {}
	var group = (_ui_atlas as Dictionary).get(name, {})
	return group if typeof(group) == TYPE_DICTIONARY else {}


func _ui_region(group_name: String, key: String) -> AtlasTexture:
	var group := _ui_group(group_name)
	var spec = group.get(key, {})
	var atlas := AtlasTexture.new()
	var file := str(group.get("file", ""))
	atlas.atlas = load("res://assets/approved/" + file)
	if typeof(spec) == TYPE_DICTIONARY:
		atlas.region = Rect2(float(spec.get("x", 0)), float(spec.get("y", 0)), float(spec.get("w", 1)), float(spec.get("h", 1)))
	atlas.filter_clip = true
	return atlas


func _carry_bits(row: String) -> Array:
	var parts := row.split("   ", false)
	if parts.size() < 2:
		return []
	var out: Array = []
	for part in parts:
		var member := _carry_member(str(part))
		if member.is_empty():
			return []
		out.append({"m": member, "text": str(part)})
	return out


func _carry_member(row: String) -> Dictionary:
	for m in Game.party:
		var line := "%s %s" % [str(m.get("name", "")), Game.carry_word(m)]
		if row.begins_with(line):
			return m
	return {}


func _paint_carry_icon(parent: Control, m: Dictionary, x: float, y: float, side := 16.0) -> void:
	var band := "stunned_strap" if Game.carry_penalty(m) > 0 else Game.carry_band(m)
	var icon := TextureRect.new()
	icon.texture = _ui_region("carry_packs", "pack_" + band)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(round(x), round(y))
	icon.size = Vector2(side, side)
	icon.set_meta("carry_icon", band)
	parent.add_child(icon)


func _paint_carry_strip(parent: Control, x: float, y: float, w: float) -> void:
	var party: Array = Game.party
	if party.is_empty():
		return
	var slot := w / float(party.size())
	for i in party.size():
		var m: Dictionary = party[i]
		_paint_carry_icon(parent, m, x + slot * float(i), y)
		_label(parent, Game.carry_word(m), x + slot * float(i) + 18.0, y, maxf(16.0, slot - 20.0), 16.0, 16, false, EARTH)


func _paint_meters(parent: Control, x: float, y: float, w: float, horizontal: bool) -> void:
	var kinds: Array = ["food", "doses", "wood", "level"]
	if horizontal:
		var slot := w / float(kinds.size())
		for i in kinds.size():
			_paint_one_meter(parent, str(kinds[i]), x + float(i) * slot, y, slot - 4.0, 14.0, true)
	else:
		var row := _meter_row_h()
		for i in kinds.size():
			_paint_one_meter(parent, str(kinds[i]), x, y + float(i) * row, w, row - 2.0, false)


func _paint_one_meter(parent: Control, kind: String, x: float, y: float, w: float, h: float, compact: bool) -> void:
	var spec: Dictionary = Game.meter_state(kind)
	var label_w := 52.0 if compact else 64.0
	var lab := _label(parent, str(spec.get("label", kind)), x, y, label_w, h, 16, false, EARTH)
	lab.set_meta("meter_label", kind)
	var scale := 1
	var frame := TextureRect.new()
	frame.texture = _ui_region("bars_10seg", "bar_frame")
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(x + label_w, y + 2.0)
	frame.size = Vector2(51, 8) * float(scale)
	frame.set_meta("meter_frame", kind)
	parent.add_child(frame)
	var frame_spec: Dictionary = _ui_group("bars_10seg").get("bar_frame", {})
	var slots: Array = frame_spec.get("segment_slots", [])
	var lit := int(spec.get("lit", 0))
	var seg_n := int(spec.get("segments", 10))
	for i in mini(seg_n, slots.size()):
		var slot: Dictionary = slots[i]
		var bit := TextureRect.new()
		var key := "bar_seg_" + kind if i < lit else "bar_seg_empty"
		bit.texture = _ui_region("bars_10seg", key)
		bit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bit.stretch_mode = TextureRect.STRETCH_SCALE
		bit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bit.position = frame.position + Vector2(float(slot.get("x", 0)), float(slot.get("y", 0))) * float(scale)
		bit.size = Vector2(float(slot.get("w", 4)), float(slot.get("h", 6))) * float(scale)
		bit.set_meta("meter_segment", true)
		bit.set_meta("meter_kind", kind)
		bit.set_meta("meter_lit", i < lit)
		bit.set_meta("draft_meter", bool(spec.get("draft", false)))
		if bit.size.x < 8.0 or bit.size.y < 8.0:
			bit.set_meta("designed_w", 8)
			bit.set_meta("designed_h", 8)
		bit.position -= frame.position
		frame.add_child(bit)


func _camp_atlas(column: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/approved/ui/ui_camp_buttons.png")
	atlas.region = Rect2(column * 32, 0, 32, 22)
	atlas.filter_clip = true
	return atlas


func _camp_look(btn: Button, focused: bool, pressed: bool) -> void:
	var art := btn.get_node_or_null("art") as NinePatchRect
	var words := btn.get_node_or_null("words") as Label
	var pointer := btn.get_node_or_null("pointer") as TextureRect
	if art == null or words == null:
		return
	var column := 0
	if pressed:
		column = 2
	elif focused:
		column = 1
	art.texture = _camp_atlas(column)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	words.add_theme_color_override("font_color", Color8(226, 201, 146) if pressed else Color8(11, 15, 26))
	words.add_theme_font_override("font", font_b if focused and not pressed else font)
	words.position.y = 12.0 if pressed else 11.0
	if pointer != null:
		pointer.visible = focused and not pressed


func _camp_button(text: String, x: float, y: float, focused: bool) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = ""
	b.clip_text = true
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("pressed", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.custom_minimum_size = Vector2(236, 44)
	b.position = Vector2(x, y)
	b.size = Vector2(236, 44)
	b.set_meta("laid_w", 236.0)
	b.set_meta("laid_h", 44.0)
	b.set_meta("camp_button", true)
	b.set_meta("plain", text)
	var art := NinePatchRect.new()
	art.name = "art"
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.patch_margin_left = 8
	art.patch_margin_top = 4
	art.patch_margin_right = 8
	art.patch_margin_bottom = 4
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = Vector2(-4, 11)
	art.size = Vector2(244, 22)
	b.add_child(art)
	var pointer := TextureRect.new()
	pointer.name = "pointer"
	pointer.texture = load("res://assets/approved/ui/ui_pointer.png")
	pointer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pointer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer.position = Vector2(0, 16)
	pointer.size = Vector2(8, 8)
	b.add_child(pointer)
	var words := Label.new()
	words.name = "words"
	words.text = text
	words.position = Vector2(12, 11)
	words.size = Vector2(212, 22)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.clip_text = true
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_font_size_override("font_size", 12)
	b.add_child(words)
	_camp_look(b, focused, false)
	b.button_down.connect(func(): _camp_look(b, focused, true))
	b.button_up.connect(func(): _camp_look(b, bool(b.get_meta("camp_focused", focused)), false))
	_root.add_child(b)
	return b


func show_block(title: String, body: String, buttons: Array, with_menu := false) -> void:
	clear()
	var panel := _panel(24, 16, 592, 328)
	var title_h := 32.0 if Settings.large_text else 16.0
	var title_w := 450.0
	if with_menu:
		title_w = minf(title_w, 516.0 - 24.0 - 16.0 - 8.0)
	_label(panel, title, 16, 8, title_w, title_h, 20, true)
	var n := buttons.size()
	var cols := 2 if n > 5 else 1
	var bh := 31.0
	var pitch := 33.0
	var rows := int(ceil(float(maxi(1, n)) / float(cols)))
	var stack := float(rows) * pitch
	var btn_top := 16.0 + 328.0 - 12.0 - stack
	if btn_top < 108.0:
		btn_top = 108.0
	var meters := title == "Pack" or title == "The season turns"
	var note_bar := body.find("Your practice deepens.") >= 0 and not meters
	var row_h := _meter_row_h()
	var meter_h := 0.0
	if meters:
		meter_h = row_h * 4.0
	elif note_bar:
		meter_h = row_h
	var meter_y := 8.0 + title_h + 4.0
	var carry_h := 18.0 if title == "Pack" else 0.0
	var words_y := meter_y + meter_h + carry_h + 4.0
	var body_h := btn_top - panel.position.y - words_y - 6.0
	if body_h < 24.0:
		body_h = maxf(16.0, btn_top - panel.position.y - words_y - 6.0)
	var meter_w := 540.0
	if with_menu:
		meter_w = minf(meter_w, 516.0 - 24.0 - 16.0 - 8.0)
	if meters:
		_paint_meters(panel, 16, meter_y, meter_w, false)
		if title == "Pack":
			_paint_carry_strip(panel, 16, meter_y + meter_h, meter_w)
	elif note_bar:
		_paint_one_meter(panel, "level", 16, meter_y, minf(280.0, meter_w), row_h - 2.0, false)
	var words := _label(panel, body, 16, words_y, 560, body_h, 15) as RichTextLabel
	words.fit_content = false
	words.clip_contents = true
	words.custom_minimum_size = Vector2(560, body_h)
	words.size = Vector2(560, body_h)
	words.set_meta("block_body", true)
	words.set_meta("laid_h", body_h)
	words.scroll_active = true
	words.mouse_filter = Control.MOUSE_FILTER_STOP
	words.gui_input.connect(_drag_scroll)
	_scroll = words
	if (title == "Pack" and Settings.large_text) or title == "The season turns":
		words.set_meta("whole_lines", true)
		words.custom_minimum_size = Vector2(560, 0)
		_snap_whole_lines(words, body_h)
		words.set_meta("laid_h", words.size.y)
		words.set_meta("line_scroll", true)
		_arm_line_scroll(words)
	for i in n:
		var col := i % cols
		var row := int(i / cols)
		var x := 36.0 + float(col) * (280.0 if cols == 2 else 0.0)
		var w := 260.0 if cols == 2 else 540.0
		var y := btn_top + float(row) * pitch
		var plain := str(buttons[i].get("label", ""))
		var label := ("> " if i == 0 else "") + plain
		var btn := _button(label, x, y, w, bh)
		_marked.append(btn)
		_marked_plain.append(plain)
		var id := str(buttons[i].get("id", ""))
		btn.pressed.connect(func(): act.emit("button", id))
	var block: Array = [panel]
	block.append_array(_marked)
	_keep(block)
	if with_menu:
		_corner_menu()


func show_create(state: Dictionary) -> void:
	clear()
	var panel := _panel(8, 4, 624, 352)
	_label(panel, Content.t("char_create_title"), 12, 4, 600, 22, 18, true)
	_label(panel, Content.t("char_create_intro"), 12, 26, 600, 18, 13)
	_label(panel, Content.t("char_create_name_label"), 12, 46, 200, 16, 13)
	var edit := LineEdit.new()
	edit.position = Vector2(12, 64)
	edit.size = Vector2(220, 24)
	edit.placeholder_text = Content.t("char_create_name_placeholder")
	edit.text = str(state.get("name", ""))
	edit.add_theme_font_override("font", font)
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", INK)
	edit.add_theme_color_override("font_placeholder_color", Color(0.4, 0.28, 0.14))
	edit.add_theme_color_override("caret_color", INK)
	_style_line(edit)
	edit.text_changed.connect(func(t): act.emit("name", t))
	panel.add_child(edit)
	_label(panel, Content.t("char_create_body_label") + " — " + Content.t("char_create_body_tooltip"), 250, 46, 360, 32, 12)
	var b1 := _button(Content.t("char_create_body_type_1"), 250, 78, 160, 26)
	var b2 := _button(Content.t("char_create_body_type_2"), 420, 78, 180, 26)
	b1.pressed.connect(func(): act.emit("body", "1"))
	b2.pressed.connect(func(): act.emit("body", "2"))
	if str(state.get("body", "1")) == "1":
		b1.text = "> " + b1.text
	else:
		b2.text = "> " + b2.text
	_label(panel, Content.t("char_create_class_prompt") + " " + Content.t("char_create_class_hint"), 12, 108, 600, 28, 12)
	var list := ItemList.new()
	list.position = Vector2(12, 136)
	list.size = Vector2(220, 150)
	list.add_theme_font_override("font", font)
	list.add_theme_font_size_override("font_size", 14)
	list.add_theme_color_override("font_color", INK)
	list.add_theme_color_override("font_selected_color", INK)
	var list_bg := StyleBoxFlat.new()
	list_bg.bg_color = Color(0.93, 0.86, 0.7)
	list.add_theme_stylebox_override("panel", list_bg)
	var picked := StyleBoxTexture.new()
	picked.texture = load("res://assets/approved/ui/ui_small_9slice.png")
	picked.texture_margin_left = 6
	picked.texture_margin_right = 6
	picked.texture_margin_top = 6
	picked.texture_margin_bottom = 6
	list.add_theme_stylebox_override("selected", picked)
	list.add_theme_stylebox_override("hovered", picked)
	list.add_theme_stylebox_override("cursor", picked)
	var ids: Array = state.get("ids", [])
	var names: Array = state.get("names", [])
	for n in names:
		list.add_item(str(n))
	list.select(int(state.get("index", 0)))
	list.item_selected.connect(func(i): act.emit("class", str(i)))
	panel.add_child(list)
	_label(panel, Content.t("char_create_preview_label"), 244, 136, 360, 16, 13, true)
	var blurb := str(state.get("blurb", ""))
	_label(panel, blurb, 244, 154, 360, 90, 12)
	if state.get("has_draft", false):
		var lore := _button("About this class", 244, 248, 180, 24)
		lore.pressed.connect(func(): act.emit("button", "lore"))
	var back := _button(Content.t("char_create_back"), 12, 300, 140, 32)
	var go := _button(Content.t("char_create_confirm"), 400, 300, 200, 32)
	back.pressed.connect(func(): act.emit("button", "back"))
	go.pressed.connect(func(): act.emit("button", "confirm"))


func show_choices(speaker: String, body: String, labels: Array, selected: int, with_menu := false, side := "") -> void:
	clear()
	if sky_wanted():
		_sky.visible = true
	var kind := _speaker_kind(speaker, side)
	_choice_panel(speaker, body, labels, selected, 16.0, false, kind)
	if with_menu:
		_corner_menu(548, 6)


func sky_wanted() -> bool:
	return false


func show_sky_dialogue(speaker: String, body: String, labels: Array, selected: int) -> void:
	clear()
	_sky.visible = true
	_choice_panel(speaker, body, labels, selected, 168.0, true, "sky")
	_corner_menu(548, 6)


func show_battle(state: Dictionary) -> void:
	clear()
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.07, 0.08, 0.12)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(bg)
	_fx_atlas = AtlasTexture.new()
	_fx_atlas.atlas = load("res://assets/approved/fx/fx_aurora_ward.png")
	_fx_atlas.region = Rect2(0, 0, 64, 64)
	var aurora := TextureRect.new()
	aurora.texture = _fx_atlas
	aurora.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	aurora.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	aurora.stretch_mode = TextureRect.STRETCH_SCALE
	aurora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aurora.position = Vector2(192, 4)
	aurora.size = Vector2(256, 128)
	aurora.set_meta("backdrop", true)
	bg.set_meta("backdrop", true)
	_root.add_child(aurora)
	var duel := bool(state.get("duel", false))
	var battle_labels: Array = state.get("labels", [])
	var battle_rows := int(ceil(float(maxi(1, battle_labels.size())) / 3.0))
	var lay := _battle_place(duel, battle_rows)
	aurora.position.y = float(lay.status_y)
	var portrait_y := float(lay.portrait_y)
	var name_y := float(lay.name_y)
	var stat_y := float(lay.get("stat_y", name_y + 14.0))
	var icon_y := float(lay.icon_y)
	var pointer_y := float(lay.pointer_y)
	var pitch := 96.0
	var party_nodes: Array = []
	var foe_nodes: Array = []
	var party: Array = state.get("party", [])
	var portrait_h := minf(64.0, name_y - portrait_y - 2.0)
	portrait_h = maxf(16.0, portrait_h)
	for i in party.size():
		var m: Dictionary = party[i]
		var tex: Texture2D = m.get("tex")
		var spr := TextureRect.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_SCALE
		spr.position = Vector2(16 + i * pitch, portrait_y)
		spr.size = Vector2(64, portrait_h)
		_root.add_child(spr)
		party_nodes.append(spr)
		if i == int(state.get("active", -1)) and not bool(m.get("out", false)):
			var pointer := TextureRect.new()
			pointer.texture = load("res://assets/approved/ui/ui_pointer.png")
			pointer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pointer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pointer.position = Vector2(16 + i * pitch, pointer_y)
			pointer.size = Vector2(16, 16)
			pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_root.add_child(pointer)
			party_nodes.append(pointer)
		var name_line := str(m.get("name", ""))
		if bool(m.get("out", false)):
			name_line += " · out"
		party_nodes.append(_label(_root, name_line, 12 + i * pitch, name_y, 86, 14, 11, false, Color(0.89, 0.79, 0.57)))
		var hp_now := int(m.get("hp", 0))
		var hp_max := int(m.get("max_hp", 0))
		var atk_now := int(m.get("atk", 0))
		party_nodes.append(_stat_row("%d/%d" % [hp_now, hp_max], str(atk_now), 12 + i * pitch, stat_y))
		party_nodes.append_array(_condition_row(str(m.get("conds", "")), 12 + i * pitch, icon_y, "p%d" % i))
		if str(m.get("pop", "")) != "":
			party_nodes.append(_pop_chip(str(m.get("pop", "")), 16 + i * pitch, portrait_y - 4.0))
	var gtex: Texture2D = state.get("ghoul_tex")
	if int(state.get("defeat_frame", -1)) >= 0:
		var defeat := AtlasTexture.new()
		defeat.atlas = load("res://assets/approved/sprites/battle/battle_ghoul_defeat.png")
		defeat.region = Rect2(int(state.get("defeat_frame", 0)) * 64, 0, 64, 64)
		gtex = defeat
	var gh := TextureRect.new()
	gh.texture = gtex
	gh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gh.stretch_mode = TextureRect.STRETCH_SCALE
	gh.flip_h = true
	if duel:
		gh.position = Vector2(540, portrait_y)
		gh.size = Vector2(64, portrait_h)
	else:
		gh.position = Vector2(520, maxf(portrait_y - 8.0, 70.0))
		gh.size = Vector2(96, 96)
	_root.add_child(gh)
	foe_nodes.append(gh)
	if duel:
		foe_nodes.append(_label(_root, str(state.get("foe_name", "")), 500, name_y, 130, 14, 11, false, Color(0.89, 0.79, 0.57)))
		foe_nodes.append(_stat_row("%d/%d" % [int(state.get("foe_hp", 0)), int(state.get("foe_max_hp", 0))], str(int(state.get("foe_atk", 0))), 500, stat_y))
		foe_nodes.append_array(_condition_row(str(state.get("foe_conds", "")), 500, icon_y, "foe"))
		if str(state.get("foe_pop", "")) != "":
			foe_nodes.append(_pop_chip(str(state.get("foe_pop", "")), 540, portrait_y - 4.0))
	else:
		var tag := TextureRect.new()
		tag.texture = load("res://assets/approved/ui/ui_enemy_tag_ghoul_remnant.png")
		tag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var tag_y := gh.position.y - 18.0
		var status_bottom := float(lay.status_y) + float(lay.status_h)
		if tag_y < status_bottom:
			tag_y = status_bottom
		if tag_y + 18.0 > gh.position.y:
			gh.position.y = tag_y + 18.0
		var room := float(lay.log_y) - gh.position.y - 16.0
		if gh.size.y > room:
			gh.size = Vector2(minf(96.0, maxf(16.0, room)), maxf(16.0, room))
		tag.position = Vector2(500, tag_y)
		tag.size = Vector2(120, 18)
		_root.add_child(tag)
		foe_nodes.append(tag)
		foe_nodes.append_array(_recognition_pips(int(state.get("window", 0)), int(state.get("window_cap", 6)), 500, gh.position.y + gh.size.y + 2.0))
	var status_x := 340.0
	var status_w := 180.0
	if _has_insets():
		var frame := _content_frame()
		var menu_at := _inside(548.0, 6.0, 84.0, 22.0)
		var status_bottom := float(lay.status_y) + float(lay.status_h)
		if status_bottom > menu_at.y and float(lay.status_y) < menu_at.y + 31.0 and status_x + status_w > menu_at.x - 4.0:
			status_w = maxf(60.0, menu_at.x - 4.0 - status_x)
		if status_x + status_w > frame.end.x:
			status_x = maxf(frame.position.x, frame.end.x - status_w)
		if status_x < frame.position.x:
			status_x = frame.position.x
			status_w = minf(status_w, frame.end.x - status_x)
	_label(_root, str(state.get("status", "")), status_x, float(lay.status_y), status_w, float(lay.status_h), 12, false, Color(0.89, 0.79, 0.57))
	var log_y := float(lay.log_y)
	var log_h := float(lay.log_h)
	var button_y := float(lay.button_y)
	var strip_h := float(lay.strip_h)
	_log_rect = Rect2(16, log_y, 608, log_h)
	_note_band = Rect2(16, button_y - 2.0 - strip_h, 608, strip_h)
	var log_label := _label(_root, str(state.get("log", "")), _log_rect.position.x, _log_rect.position.y, _log_rect.size.x, _log_rect.size.y, 12, false, Color(0.89, 0.79, 0.57))
	var labels: Array = battle_labels
	var selected := int(state.get("selected", 0))
	var commands: Array = [log_label]
	var btn_pitch := float(lay.button_pitch)
	var btn_h := float(lay.button_h)
	for i in labels.size():
		var text := str(labels[i])
		if i == selected:
			text = "> " + text
		var col := i % 3
		var row := int(i / 3)
		var btn := _button(text, 8 + col * 210, button_y + float(row) * btn_pitch, 200, btn_h)
		var plain_cmd := text.trim_prefix("> ")
		if plain_cmd == Content.t("cmd_cure"):
			btn.tooltip_text = Content.t("cmd_cure_tip")
		commands.append(btn)
		var idx := str(i)
		btn.pressed.connect(func(): act.emit("battle", idx))
	_keep(party_nodes)
	_keep(foe_nodes)
	_keep(commands)
	_anchor_note(log_label)
	_sync_condition_rings()
	_type_skip_stops = true
	_corner_menu(548, 6)


func _note_strip_h() -> float:
	return 30.0 if Settings.large_text else 26.0


func _battle_layout(duel: bool) -> Dictionary:
	var button_y := 246.0 if duel else 230.0
	var strip_h := _note_strip_h()
	var log_h := 44.0 if duel else 28.0
	var log_y := button_y - strip_h - 4.0 - log_h
	return {
		"button_y": button_y,
		"button_pitch": 32.0,
		"button_h": 28.0,
		"strip_h": strip_h,
		"log_h": log_h,
		"log_y": log_y,
		"icon_y": log_y - 24.0,
		"stat_y": log_y - 40.0,
		"name_y": log_y - 54.0,
		"portrait_y": log_y - 116.0,
		"pointer_y": log_y - 132.0,
		"status_y": 4.0,
		"status_h": 48.0,
	}


func _battle_place(duel: bool, rows: int) -> Dictionary:
	var lay := _battle_layout(duel)
	if not _has_insets():
		return lay
	var frame := _content_frame()
	var dy := frame.position.y - 4.0
	var pitch := float(lay.button_pitch)
	var button_h := _realized_button_h(float(lay.button_h))
	lay.button_h = button_h
	var bottom := float(lay.button_y) + float(maxi(0, rows - 1)) * pitch + button_h
	var top := float(lay.pointer_y) + dy
	if bottom + dy <= frame.end.y + 0.5 and top >= frame.position.y - 0.5:
		lay.button_y = float(lay.button_y) + dy
		lay.log_y = float(lay.log_y) + dy
		lay.icon_y = float(lay.icon_y) + dy
		lay.stat_y = float(lay.get("stat_y", float(lay.name_y) + 14.0)) + dy
		lay.name_y = float(lay.name_y) + dy
		lay.portrait_y = float(lay.portrait_y) + dy
		lay.pointer_y = float(lay.pointer_y) + dy
		lay.status_y = float(lay.status_y) + dy
		return lay
	return _pack_battle(rows, frame, float(lay.strip_h), float(lay.log_h), button_h)


func _realized_button_h(requested: float) -> float:
	if DisplayServer.get_name() == "headless":
		return requested
	var probe := _button(" ", -2000.0, -2000.0, 200.0, requested)
	probe.visible = false
	var recorded := float(probe.get_meta("laid_h", requested))
	var measured := probe.size.y
	probe.queue_free()
	if measured > recorded + 8.0:
		return recorded
	return maxf(requested, measured)


func _pack_battle(rows: int, frame: Rect2, strip_h: float, log_h: float, button_floor: float) -> Dictionary:
	var button_h := maxf(28.0, button_floor)
	var pitch := maxf(32.0, button_h)
	var portrait := 64.0
	var status_h := 48.0
	var gap_after_status := 12.0
	var name_h := 14.0
	var stat_h := 14.0
	var icon := 22.0
	var gap := 2.0
	var avail := frame.size.y
	var guard := 0
	while guard < 40:
		guard += 1
		var buttons_h := button_h + float(maxi(0, rows - 1)) * pitch
		var total := status_h + gap_after_status + portrait + gap + name_h + gap + stat_h + gap + icon + gap + log_h + 4.0 + strip_h + 2.0 + buttons_h
		if total <= avail + 0.5:
			break
		var over := total - avail
		if portrait > 36.0:
			var cut := minf(over, portrait - 36.0)
			portrait -= cut
		elif pitch > button_h and rows > 1:
			var slack := (pitch - button_h) * float(rows - 1)
			var cut_pitch := minf(over, slack)
			pitch -= cut_pitch / float(rows - 1)
		elif log_h > 16.0:
			log_h -= minf(over, log_h - 16.0)
		elif gap_after_status > 4.0:
			gap_after_status -= minf(over, gap_after_status - 4.0)
		elif status_h > 32.0:
			status_h -= minf(over, status_h - 32.0)
		else:
			break
	var y := frame.position.y
	var status_y := y
	y += status_h + gap_after_status
	var portrait_y := y
	y += portrait + gap
	var name_y := y
	y += name_h + gap
	var stat_y := y
	y += stat_h + gap
	var icon_y := y
	y += icon + gap
	var log_y := y
	y += log_h + 4.0 + strip_h + 2.0
	var button_y := y
	return {
		"button_y": button_y,
		"button_pitch": pitch,
		"button_h": button_h,
		"strip_h": strip_h,
		"log_h": log_h,
		"log_y": log_y,
		"icon_y": icon_y,
		"stat_y": stat_y,
		"name_y": name_y,
		"portrait_y": portrait_y,
		"pointer_y": maxf(frame.position.y, portrait_y - 16.0),
		"status_y": status_y,
		"status_h": status_h,
	}


func _sigil_blots(icon: Control, count: int) -> void:
	var cap := Content.bi("SIGIL_MAX_STACKS")
	if cap < 1:
		cap = 3
	var n := mini(maxi(0, count), cap)
	if n < 1:
		return
	var ink := Color8(11, 15, 26)
	var blot := 3.0
	var gap := 1.0
	for i in n:
		var dot := ColorRect.new()
		dot.color = ink
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_meta("sigil_blot", true)
		dot.position = Vector2(1.0 + float(i) * (blot + gap), 12.0)
		dot.size = Vector2(blot, blot)
		icon.add_child(dot)


func _token_count(packed: String, token: String) -> int:
	var n := 0
	for part in packed.split(","):
		if part.strip_edges() == token:
			n += 1
	return n


func _condition_strip(x: float, y: float) -> NinePatchRect:
	var strip := NinePatchRect.new()
	strip.texture = load("res://assets/approved/ui/ui_condition_strip.png")
	strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	strip.patch_margin_left = 4
	strip.patch_margin_top = 4
	strip.patch_margin_right = 4
	strip.patch_margin_bottom = 4
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(x - 2.0, y - 2.0)
	strip.size = Vector2(92, 26)
	strip.set_meta("condition_strip", true)
	strip.set_meta("laid_w", 92.0)
	strip.set_meta("laid_h", 26.0)
	_root.add_child(strip)
	return strip


func _text_line_h(label: RichTextLabel) -> float:
	var fnt: Font = label.get_theme_font("normal_font")
	if fnt == null:
		return 0.0
	var line_h := fnt.get_height(label.get_theme_font_size("normal_font_size"))
	if label.has_theme_constant("line_separation"):
		line_h += float(label.get_theme_constant("line_separation"))
	return line_h


func _snap_whole_lines(label: RichTextLabel, limit := -1.0) -> void:
	var line_h := _text_line_h(label)
	if line_h < 1.0:
		return
	var room := label.size.y
	if limit >= 1.0:
		room = minf(room, limit)
	var lines := int(floor(room / line_h))
	if lines < 1:
		if limit >= 1.0:
			return
		lines = 1
	if limit >= 1.0:
		label.custom_minimum_size = Vector2(label.size.x, 0)
	label.size = Vector2(label.size.x, float(lines) * line_h)
	label.scroll_active = true
	label.clip_contents = true


func _fit_marked_lines(panel: Panel) -> void:
	var lines: Array = []
	for c in panel.get_children():
		if c is RichTextLabel and c.get_meta("fit_line", false) and not c.is_queued_for_deletion():
			lines.append(c)
	lines.sort_custom(func(a, b): return (a as Control).position.y < (b as Control).position.y)
	for i in lines.size():
		var lab := lines[i] as RichTextLabel
		var fnt: Font = lab.get_theme_font("normal_font")
		if fnt == null:
			continue
		var sz := lab.get_theme_font_size("normal_font_size")
		var need := fnt.get_height(sz) + 2.0
		var measured := fnt.get_string_size(str(lab.text), HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
		need = maxf(need, measured.y)
		var limit := panel.size.y - 4.0
		if i + 1 < lines.size():
			limit = minf(limit, (lines[i + 1] as Control).position.y - 2.0)
		var room := limit - lab.position.y
		if room < 8.0:
			continue
		var h := minf(maxf(lab.size.y, need), room)
		var w := lab.size.x
		if measured.x > w:
			w = minf(panel.size.x - lab.position.x - 12.0, measured.x)
		lab.size = Vector2(maxf(8.0, w), h)


func _seat_faces(panel: Panel) -> void:
	if not _has_insets():
		return
	var frame := _content_frame()
	var faces: Array = []
	var bottom := frame.position.y
	for c in panel.get_children():
		if c is TextureButton or (c is ColorRect and c.size.y > 20.0):
			faces.append(c)
			bottom = maxf(bottom, panel.position.y + c.position.y + c.size.y)
	var over := bottom - frame.end.y
	if over <= 0.5:
		return
	for raw in faces:
		var face := raw as Control
		face.position.y -= over
		var top := panel.position.y + face.position.y
		if top < frame.position.y:
			var cut := frame.position.y - top
			face.position.y += cut
			face.size.y = maxf(16.0, face.size.y - cut)
			face.custom_minimum_size = face.size


func _condition_row(packed: String, x: float, y: float, owner := "") -> Array:
	var sheet: Texture2D = load("res://assets/approved/ui/ui_conditions.png")
	var order := ["Stunned", "Shiver", "Strain", "Sigil"]
	var hit := 22.0
	var art := 16.0
	var sigils := _token_count(packed, "Sigil")
	var made: Array = []
	made.append(_condition_strip(x, y))
	for i in order.size():
		var has := _token_count(packed, order[i]) > 0
		var col := 1 if has else 0
		if order[i] == "Stunned" and has and packed.find("worse") >= 0:
			col = 2
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(col * 16, i * 16, 16, 16)
		atlas.filter_clip = true
		var r := Button.new()
		r.flat = true
		r.focus_mode = Control.FOCUS_NONE
		var empty := StyleBoxEmpty.new()
		r.add_theme_stylebox_override("normal", empty)
		r.add_theme_stylebox_override("hover", empty)
		r.add_theme_stylebox_override("pressed", empty)
		r.add_theme_stylebox_override("focus", empty)
		r.add_theme_stylebox_override("disabled", empty)
		r.custom_minimum_size = Vector2(hit, hit)
		r.position = Vector2(x + float(i) * hit, y)
		r.size = Vector2(hit, hit)
		var icon := TextureRect.new()
		icon.texture = atlas
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = Vector2((hit - art) * 0.5, (hit - art) * 0.5)
		icon.size = Vector2(art, art)
		r.add_child(icon)
		if order[i] == "Sigil" and sigils > 0:
			_sigil_blots(icon, sigils)
		_pending_conds.append({
			"owner": owner,
			"cond": order[i],
			"count": _token_count(packed, order[i]),
			"button": r,
		})
		r.tooltip_text = Game.condition_tooltip(order[i])
		var tip := Game.condition_tooltip(order[i])
		r.pressed.connect(func():
			_cond_note = "" if _cond_note == tip else tip
			_show_cond_note())
		_root.add_child(r)
		r.size = Vector2(hit, hit)
		made.append(r)
	return made


func _show_cond_note() -> void:
	if _cond_label != null and is_instance_valid(_cond_label):
		_cond_label.queue_free()
		_cond_label = null
	if _cond_note == "" or _note_band.size.y < 1.0:
		return
	var band := Panel.new()
	band.position = _note_band.position
	band.size = _note_band.size
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.86, 0.74, 0.52)
	box.border_color = Color(0.42, 0.28, 0.12)
	box.set_border_width_all(1)
	band.add_theme_stylebox_override("panel", box)
	_root.add_child(band)
	var words := _label(band, _cond_note, 6, 0, band.size.x - 12, band.size.y, 11)
	words.add_theme_constant_override("line_separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cond_label = band


func _split_level_note(body: String) -> PackedStringArray:
	if body.begins_with("Your practice deepens."):
		return PackedStringArray(["", body])
	var mark := "\n\nYour practice deepens."
	var at := body.rfind(mark)
	if at < 0:
		return PackedStringArray([body, ""])
	var tail := body.substr(at + 2)
	if not tail.begins_with("Your practice deepens."):
		return PackedStringArray([body, ""])
	return PackedStringArray([body.substr(0, at), tail])


func _choice_panel(speaker: String, body: String, labels: Array, selected: int, min_y: float, keep_sky: bool, kind: String) -> void:
	var split := _split_level_note(body)
	body = split[0]
	var level_note := split[1]
	var note_h := 0.0
	if level_note != "":
		note_h = 24.0 if Settings.large_text else 20.0
	var n := labels.size()
	var camp := false
	for raw_label in labels:
		if str(raw_label) == "Teach the camp.":
			camp = true
	var title := speaker.strip_edges()
	if kind == "sky" and title == "":
		title = "The sky"
	if kind == "narration":
		title = ""
	var show_meters := camp or speaker.find("Camp") >= 0 or title.find("Camp") >= 0
	var frame := _box_frame()
	var box_w := minf(608.0, frame.size.x)
	var box_x := frame.position.x + (frame.size.x - box_w) * 0.5
	var box_h := 124.0 if Settings.large_text else 100.0
	if body.length() > 180:
		box_h += 36.0
	box_h += note_h
	var cols := 1 if camp else (2 if n > 6 else 1)
	var bh := 44.0 if camp else 31.0
	var pitch := 48.0 if camp else 33.0
	var rows := int(ceil(float(maxi(1, n)) / float(cols)))
	var stack := float(rows) * pitch
	var gap := 8.0
	var room := frame.end.y - frame.position.y
	if stack + gap + box_h + gap > room:
		box_h = maxf(64.0, room - stack - gap - gap)
	var panel_y := frame.end.y - gap - box_h
	if keep_sky:
		panel_y = maxf(panel_y, min_y)
		box_h = maxf(64.0, frame.end.y - gap - panel_y)
	var btn_bottom := panel_y - gap
	var first_y := btn_bottom - stack
	if first_y < frame.position.y:
		var overflow := frame.position.y - first_y
		box_h = maxf(64.0, box_h - overflow)
		panel_y = frame.end.y - gap - box_h
		if keep_sky:
			panel_y = maxf(panel_y, min_y)
			box_h = maxf(64.0, frame.end.y - gap - panel_y)
		btn_bottom = panel_y - gap
		first_y = maxf(frame.position.y, btn_bottom - stack)
	var panel := _panel(box_x, panel_y, box_w, box_h)
	var plate: Control = null
	var portrait_side := ""
	if (kind == "npc" or kind == "sky") and title != "":
		plate = _nameplate(title, box_x + 12.0, panel_y - 8.0, false)
		portrait_side = "left"
	elif kind == "party" and title != "":
		var plate_w := _plate_width(title, true)
		plate = _nameplate(title, box_x + box_w - plate_w - 12.0, panel_y - 8.0, true)
		portrait_side = "right"
	var inner_top := 12.0
	var text_x := 12.0
	var text_w := box_w - 24.0
	if portrait_side != "":
		var portrait_x := 12.0 if portrait_side == "left" else box_w - 12.0 - 66.0
		_paint_portrait(panel, title, portrait_x, 8.0)
		if portrait_side == "left":
			text_x = 12.0 + 66.0 + 4.0
		text_w = box_w - text_x - 12.0
		if portrait_side == "right":
			text_w -= 66.0 + 4.0
	if show_meters:
		_paint_meters(panel, text_x, 14, text_w, true)
		inner_top = 34.0
	var body_h := box_h - inner_top - note_h - 12.0
	if body_h < 16.0:
		body_h = 16.0
	var words := _label(panel, body, text_x, inner_top, text_w - 10.0, body_h, 13) as RichTextLabel
	words.bbcode_enabled = true
	words.text = Markup.to_bbcode(body)
	words.fit_content = false
	words.scroll_active = true
	words.clip_contents = true
	words.mouse_filter = Control.MOUSE_FILTER_STOP
	words.gui_input.connect(_drag_scroll)
	_scroll = words
	_arm_line(words, speaker, kind)
	if level_note != "":
		var note := _label(panel, level_note, text_x, inner_top + body_h, 240, note_h, 13)
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_paint_one_meter(panel, "level", text_x + 248.0, inner_top + body_h, minf(280.0, maxf(40.0, text_w - 248.0)), note_h, true)
	if kind == "npc" or kind == "party" or kind == "sky":
		var chev := TextureRect.new()
		chev.texture = _ui_region("textbox_chrome", "advance_chevron")
		chev.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		chev.stretch_mode = TextureRect.STRETCH_SCALE
		chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chev.position = Vector2(text_x + text_w - 10.0, inner_top + body_h - 2.0)
		chev.size = Vector2(7, 4)
		chev.set_meta("designed_w", 8)
		chev.set_meta("designed_h", 8)
		panel.add_child(chev)
	var choices: Array = []
	var col_w := 280.0 if cols == 2 else minf(360.0, box_w - 24.0)
	var span := col_w * float(cols) + 12.0 * float(maxi(0, cols - 1))
	var row_left := box_x + box_w - 12.0 - span
	for i in n:
		var plain := str(labels[i])
		var text := ("> " if i == selected else "") + plain
		var col := i % cols
		var row := int(i / cols)
		var x := row_left + float(col) * (col_w + 12.0)
		var w := col_w
		var y := first_y + float(row) * pitch
		var btn: Button
		if camp:
			w = 236.0
			x = box_x + box_w - 16.0 - w
			btn = _camp_button(plain, x, y, i == selected)
			btn.set_meta("camp_focused", i == selected)
		else:
			btn = _button(text, x, y, w, bh)
		_marked.append(btn)
		_marked_plain.append(plain)
		choices.append(btn)
		if i == selected:
			_marked_i = i
		var idx := str(i)
		btn.pressed.connect(func(): act.emit("choice", idx))
	var group: Array = [panel]
	if plate != null:
		group.append(plate)
	group.append_array(choices)
	_keep(group)


func _corner_menu(x := 516.0, y := 20.0) -> void:
	var menu := _button("Menu", x, y, 84, 22)
	_place(menu, x, y, 84, 22)
	menu.pressed.connect(func(): act.emit("button", "menu"))
	_clear_text_from_buttons()


func _clear_text_from_buttons() -> void:
	if not _has_insets():
		return
	var labels: Array = []
	var buttons: Array = []
	var pending: Array = [_root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		for child in node.get_children():
			pending.append(child)
		if node is RichTextLabel:
			labels.append(node)
		elif node is BaseButton and node.visible:
			buttons.append(node)
	for raw_label in labels:
		var label := raw_label as Control
		var rect := label.get_global_rect()
		for raw_btn in buttons:
			var btn := raw_btn as Control
			var br := btn.get_global_rect()
			var inter := rect.intersection(br)
			if inter.size.x <= 0.5 or inter.size.y <= 0.5:
				continue
			var on_top := br.position.y < rect.position.y + 36.0
			if on_top and br.position.x > rect.position.x + rect.size.x * 0.5:
				var new_w := br.position.x - rect.position.x - 4.0
				if new_w >= 40.0 and new_w < rect.size.x - 0.5:
					label.custom_minimum_size = Vector2(new_w, label.custom_minimum_size.y)
					label.size = Vector2(new_w, label.size.y)
					rect.size.x = new_w
			elif br.position.y > rect.position.y + 4.0:
				var new_h := br.position.y - rect.position.y - 4.0
				if new_h >= 8.0 and new_h < rect.size.y - 0.5:
					label.custom_minimum_size = Vector2(label.custom_minimum_size.x, 0)
					label.size = Vector2(label.size.x, new_h)
					rect.size.y = new_h


func _on_view_resized() -> void:
	_apply_map_frame()
	_reflow_safe()
	_refit_saved()


func _safe_top() -> float:
	return maxf(4.0, safe_insets().y + 4.0)


func _drop_below(floor_y: float, nodes: Array) -> void:
	var shift := 0.0
	for raw in nodes:
		var n := raw as Control
		if n != null:
			shift = maxf(shift, floor_y - n.position.y)
	if shift <= 0.5:
		return
	for raw in nodes:
		var n := raw as Control
		if n != null:
			n.position.y += shift
	var limit := _content_frame().end.y
	var lowest := 0.0
	for raw in nodes:
		var n2 := raw as Control
		if n2 != null:
			lowest = maxf(lowest, n2.position.y + n2.size.y)
	if lowest <= limit + 0.5:
		return
	var back := lowest - limit
	for raw in nodes:
		var n3 := raw as Control
		if n3 != null:
			n3.position.y = maxf(floor_y, n3.position.y - back)


func _settle_column(floor_y: float, nodes: Array) -> void:
	if not _has_insets() or nodes.is_empty():
		return
	var frame := _content_frame()
	var top := 10000.0
	for raw in nodes:
		var n := raw as Control
		if n != null and n.position.y < top:
			top = n.position.y
	var shift := maxf(0.0, floor_y - top)
	for raw in nodes:
		var n := raw as Control
		if n != null:
			n.position.y += shift
	var cursor := frame.end.y
	for i in range(nodes.size() - 1, -1, -1):
		var n := nodes[i] as Control
		if n == null:
			continue
		if n.position.y + n.size.y > cursor:
			n.position.y = cursor - n.size.y
		if n.position.y < floor_y:
			n.position.y = floor_y
		cursor = n.position.y - 2.0
	var jammed := false
	for i in range(nodes.size() - 1):
		var a := nodes[i] as Control
		var b := nodes[i + 1] as Control
		if a != null and b != null and a.position.y + a.size.y > b.position.y + 0.5:
			jammed = true
	if not jammed:
		return
	var heights := 0.0
	for raw in nodes:
		var n2 := raw as Control
		if n2 != null:
			heights += n2.size.y
	var gaps := float(maxi(0, nodes.size() - 1))
	var gap := 2.0
	var avail := frame.end.y - floor_y
	if heights + gap * gaps > avail and heights > 1.0:
		var sy := maxf(0.55, (avail - gap * gaps) / heights)
		for raw in nodes:
			var n3 := raw as Control
			if n3 == null:
				continue
			var h := maxf(16.0, n3.size.y * sy)
			n3.custom_minimum_size = Vector2(n3.custom_minimum_size.x, h)
			n3.size.y = h
	var y := floor_y
	for raw in nodes:
		var n4 := raw as Control
		if n4 == null:
			continue
		n4.position.y = y
		y += n4.size.y + gap


func _has_insets() -> bool:
	var s := safe_insets()
	return s.x > 0.5 or s.y > 0.5 or s.z > 0.5 or s.w > 0.5


func _box_frame() -> Rect2:
	var frame := _content_frame()
	if DisplayServer.get_name() != "headless" or frame.end.y <= 356.0:
		return frame
	var bottom := 356.0
	if frame.position.y + 80.0 >= bottom:
		return frame
	frame.size.y = bottom - frame.position.y
	return frame


func _content_frame() -> Rect2:
	var s := safe_insets()
	var view := _view_size()
	var x := s.x + 4.0
	var y := s.y + 4.0
	return Rect2(x, y, maxf(80.0, view.x - s.z - 4.0 - x), maxf(80.0, view.y - s.w - 4.0 - y))


func _bounds_of(nodes: Array) -> Rect2:
	var box := Rect2()
	var started := false
	for raw in nodes:
		var c := raw as Control
		if c == null or not is_instance_valid(c):
			continue
		var r := Rect2(c.position, c.size)
		if not started:
			box = r
			started = true
		else:
			box = box.merge(r)
	return box


func _keep(nodes: Array) -> void:
	var rec: Array = []
	var live: Array = []
	for raw in nodes:
		var c := raw as Control
		if c == null or not is_instance_valid(c):
			continue
		rec.append({"node": c, "x": c.position.x, "y": c.position.y, "w": c.size.x, "h": c.size.y})
		live.append(c)
	if rec.is_empty():
		return
	_fit_groups.append(rec)
	_fit_group(live)


func _refit_saved() -> void:
	for raw_group in _fit_groups:
		var group: Array = raw_group
		var live: Array = []
		for raw in group:
			var home: Dictionary = raw
			var node := home.get("node") as Control
			if node == null or not is_instance_valid(node):
				continue
			node.position = Vector2(float(home.get("x", 0)), float(home.get("y", 0)))
			node.custom_minimum_size = Vector2(float(home.get("w", 8)), float(home.get("h", 8)))
			node.size = node.custom_minimum_size
			live.append(node)
		_fit_group(live)
		for node in live:
			if node is Panel:
				_refit_panel_children(node)


func _fit_group(nodes: Array) -> void:
	if not _has_insets() or nodes.is_empty():
		return
	var frame := _content_frame()
	var box := _bounds_of(nodes)
	if box.size.x < 1.0 or box.size.y < 1.0:
		return
	var sx := 1.0
	var sy := 1.0
	var ox := box.position.x
	var oy := box.position.y
	if box.size.x > frame.size.x + 0.5:
		sx = frame.size.x / box.size.x
		ox = frame.position.x
	else:
		ox = clampf(box.position.x, frame.position.x, frame.end.x - box.size.x)
	if box.size.y > frame.size.y + 0.5:
		sy = frame.size.y / box.size.y
		oy = frame.position.y
	else:
		oy = clampf(box.position.y, frame.position.y, frame.end.y - box.size.y)
	if absf(ox - box.position.x) < 0.5 and absf(oy - box.position.y) < 0.5 and sx > 0.999 and sy > 0.999:
		return
	for raw in nodes:
		var c := raw as Control
		if c == null or not is_instance_valid(c):
			continue
		var rel := c.position - box.position
		c.position = Vector2(ox, oy) + Vector2(rel.x * sx, rel.y * sy)
		if sx < 0.999 or sy < 0.999:
			var laid_w := float(c.get_meta("laid_w", c.size.x))
			var laid_h := float(c.get_meta("laid_h", c.size.y))
			var sz := Vector2(maxf(8.0, laid_w * sx), maxf(8.0, laid_h * sy))
			c.set_meta("laid_w", sz.x)
			c.set_meta("laid_h", sz.y)
			c.custom_minimum_size = sz
			c.size = sz
	for raw in nodes:
		var panel := raw as Panel
		if panel != null and is_instance_valid(panel):
			_refit_panel_children(panel)
	_clear_text_from_buttons()


func _trim_panel(panel: Panel) -> void:
	if panel == null or not _has_insets():
		return
	var frame := _content_frame()
	var r := Rect2(panel.position, panel.size)
	var left := maxf(0.0, frame.position.x - r.position.x)
	var top := maxf(0.0, frame.position.y - r.position.y)
	var right := maxf(0.0, r.end.x - frame.end.x)
	var bottom := maxf(0.0, r.end.y - frame.end.y)
	if left + top + right + bottom < 0.5:
		return
	panel.position = Vector2(r.position.x + left, r.position.y + top)
	panel.size = Vector2(maxf(40.0, r.size.x - left - right), maxf(40.0, r.size.y - top - bottom))
	_refit_panel_children(panel)


func _refit_panel_children(panel: Panel) -> void:
	var designed_size: Vector2 = panel.get_meta("designed_size", panel.size)
	var sx := panel.size.x / maxf(1.0, designed_size.x)
	var sy := panel.size.y / maxf(1.0, designed_size.y)
	var button_top := panel.size.y
	for raw in _root.get_children():
		var b := raw as BaseButton
		if b == null or b.is_queued_for_deletion():
			continue
		var local_y := b.position.y - panel.position.y
		var overlaps_x := b.position.x < panel.position.x + panel.size.x and b.position.x + b.size.x > panel.position.x
		if overlaps_x and local_y > panel.size.y * 0.35 and local_y < button_top:
			button_top = local_y
	for raw in panel.get_children():
		var c := raw as Control
		if c == null:
			continue
		if not c.has_meta("designed_w"):
			c.set_meta("designed_w", c.size.x)
			c.set_meta("designed_h", c.size.y)
			c.set_meta("designed_x", c.position.x)
			c.set_meta("designed_y", c.position.y)
		var x := float(c.get_meta("designed_x")) * sx
		var y := float(c.get_meta("designed_y")) * sy
		var w := float(c.get_meta("designed_w")) * sx
		var h := float(c.get_meta("designed_h")) * sy
		w = minf(w, maxf(20.0, panel.size.x - x - 12.0))
		h = minf(h, maxf(8.0, panel.size.y - y - 8.0))
		var meter_piece: bool = c.has_meta("meter_segment") or c.has_meta("meter_label")
		if y + h > button_top - 4.0 and not meter_piece:
			h = maxf(8.0, button_top - 4.0 - y)
		c.position = Vector2(x, y)
		c.custom_minimum_size = Vector2(w, 0)
		c.size = Vector2(w, h)
		if c.has_meta("laid_h"):
			c.set_meta("laid_h", h)
		if c is RichTextLabel and c.get_meta("whole_lines", false):
			_snap_whole_lines(c)
	_seat_block_body(panel, button_top)
	_fit_marked_lines(panel)


func _seat_block_body(panel: Panel, button_top: float) -> void:
	var body: RichTextLabel = null
	var meter_bottom := 0.0
	for raw in panel.get_children():
		var c := raw as Control
		if c == null:
			continue
		if c is RichTextLabel and c.has_meta("block_body"):
			body = c
		elif c.has_meta("meter_segment") or c.has_meta("meter_label"):
			meter_bottom = maxf(meter_bottom, c.position.y + c.size.y)
	if body == null:
		return
	var top := body.position.y
	if meter_bottom > 0.0:
		top = maxf(top, meter_bottom + 4.0)
	var room := button_top - 6.0 - top
	if room < 16.0:
		room = 16.0
		top = maxf(4.0, button_top - 6.0 - room)
	body.position.y = top
	body.size = Vector2(body.size.x, room)
	body.custom_minimum_size = Vector2(body.size.x, 0)
	if body.get_meta("whole_lines", false):
		_snap_whole_lines(body, room)
	body.scroll_active = true
	body.clip_contents = true
	body.set_meta("laid_h", body.size.y)
	if body.get_meta("line_scroll", false):
		_arm_line_scroll(body)


func _anchor_note(log_label: Control) -> void:
	if not _has_insets() or log_label == null:
		return
	var btn_top := 1000.0
	for c in _root.get_children():
		if c is Button and not c.is_queued_for_deletion() and c.position.y > log_label.position.y + 8.0 and c.custom_minimum_size.x > 40.0 and c.position.y < btn_top:
			btn_top = c.position.y
	if btn_top > 900.0:
		return
	_log_rect = Rect2(log_label.position, log_label.size)
	var room := btn_top - (log_label.position.y + log_label.size.y)
	var wanted := _note_strip_h()
	var band_h := minf(wanted, maxf(16.0, room - 4.0))
	if absf(wanted - band_h) <= 1.0:
		band_h = wanted
	var band_y := btn_top - 2.0 - band_h
	if band_y < log_label.position.y + log_label.size.y:
		band_y = log_label.position.y + log_label.size.y
	_note_band = Rect2(log_label.position.x, band_y, log_label.size.x, band_h)


func _view_size() -> Vector2:
	var view := get_viewport().get_visible_rect().size
	if view.x < 2.0 or view.y < 2.0:
		return Vector2(640, 360)
	return view


func safe_insets() -> Vector4:
	if _inset_test.x >= 0.0:
		return _inset_test
	return _display_insets()


func _display_insets() -> Vector4:
	var safe := DisplayServer.get_display_safe_area()
	var win := Vector2(DisplayServer.window_get_size())
	if win.x < 2.0 or win.y < 2.0 or safe.size.x < 1 or safe.size.y < 1:
		return Vector4.ZERO
	var view := _view_size()
	var sx := view.x / win.x
	var sy := view.y / win.y
	var left := maxf(0.0, float(safe.position.x) * sx)
	var top := maxf(0.0, float(safe.position.y) * sy)
	var right := maxf(0.0, (win.x - float(safe.position.x + safe.size.x)) * sx)
	var bottom := maxf(0.0, (win.y - float(safe.position.y + safe.size.y)) * sy)
	if left < 1.0 and top < 1.0 and right < 1.0 and bottom < 1.0:
		return Vector4.ZERO
	return Vector4(left, top, right, bottom)


func _inside(x: float, y: float, w: float, h: float) -> Vector2:
	var s := safe_insets()
	var view := _view_size()
	var nx := x
	var ny := y
	var right_limit := view.x - s.z - 4.0
	if nx + w > right_limit:
		nx = right_limit - w
	if nx < s.x + 4.0:
		nx = s.x + 4.0
	var bottom_limit := view.y - s.w - 4.0
	if ny + h > bottom_limit:
		ny = bottom_limit - h
	if ny < s.y + 4.0:
		ny = s.y + 4.0
	return Vector2(nx, ny)


func _place(node: Control, x: float, y: float, w: float, h: float) -> void:
	node.position = _inside(x, y, w, h)
	_safe_homes.append({"node": node, "x": x, "y": y, "w": w, "h": h})


func _reflow_safe() -> void:
	var keep: Array = []
	for raw in _safe_homes:
		var home: Dictionary = raw
		var node := home.get("node") as Control
		if node == null or not is_instance_valid(node):
			continue
		var at := _inside(float(home.get("x", 0)), float(home.get("y", 0)), float(home.get("w", 0)), float(home.get("h", 0)))
		node.position = at
		keep.append(home)
	_safe_homes = keep


func _apply_map_frame() -> void:
	if _map_clip == null:
		return
	var s := safe_insets()
	var view := _view_size()
	var x0 := maxf(8.0, s.x + 4.0)
	var right := view.x - maxf(8.0, s.z + 4.0)
	var top := maxf(8.0, s.y + 4.0)
	var bh := 64.0
	var btn_y := minf(286.0, view.y - s.w - bh - 4.0)
	if btn_y < top + 80.0:
		btn_y = top + 80.0
	var map_h := btn_y - 8.0 - top
	var legend_w := 136.0
	var legend_x := right - legend_w
	var map_w := legend_x - 8.0 - x0
	if map_w < 240.0:
		map_w = 240.0
		legend_x = x0 + map_w + 8.0
		legend_w = maxf(72.0, right - legend_x)
	_map_clip.position = Vector2(x0, top)
	_map_clip.size = Vector2(map_w, map_h)
	if _map_side != null and is_instance_valid(_map_side):
		_map_side.position = Vector2(legend_x, top)
		_map_side.size = Vector2(legend_w, map_h)
	if _map_legend != null and is_instance_valid(_map_legend):
		_map_legend.position = Vector2(6, 40)
		_map_legend.size = Vector2(maxf(40.0, legend_w - 12.0), maxf(40.0, map_h - 46.0))
		_map_legend.custom_minimum_size = Vector2(maxf(40.0, legend_w - 12.0), 0)
	var gap := 4.0
	var n := 7
	var span := right - x0
	var bw := minf(84.0, (span - gap * float(n - 1)) / float(n))
	var ids := ["map_w", "map_e", "map_n", "map_s", "map_in", "map_out", "map_close"]
	for i in ids.size():
		var btn := _map_btns.get(ids[i]) as Button
		if btn == null:
			continue
		btn.position = Vector2(x0 + float(i) * (bw + gap), btn_y)
		btn.custom_minimum_size = Vector2(bw, bh)
		btn.size = Vector2(bw, bh)
	_clamp_map()
	_layout_map()
	_map_limits()


func nudge_marked(d: int) -> void:
	if _marked.is_empty():
		return
	_mark_look(_marked[_marked_i], false)
	_marked_i = wrapi(_marked_i + d, 0, _marked.size())
	_mark_look(_marked[_marked_i], true)


func _mark_look(btn: Button, on: bool) -> void:
	if bool(btn.get_meta("camp_button", false)):
		btn.set_meta("camp_focused", on)
		_camp_look(btn, on, false)
		btn.text = ""
		return
	var plain := str(btn.get_meta("plain", btn.text.trim_prefix("> ")))
	btn.text = ("> " + plain) if on else plain


func press_marked() -> void:
	if _marked_i < _marked.size():
		_marked[_marked_i].pressed.emit()


func scroll_body(amount: float) -> void:
	if _scroll == null:
		return
	var bar := _scroll.get_v_scroll_bar()
	if _scroll.get_meta("line_scroll", false):
		var line_h := _text_line_h(_scroll)
		if line_h >= 1.0:
			var steps := int(round(amount / line_h))
			if steps == 0:
				steps = 1 if amount > 0.0 else -1
			amount = float(steps) * line_h
	bar.value += amount


func _arm_line_scroll(label: RichTextLabel) -> void:
	var bar := label.get_v_scroll_bar()
	# Leave the scrollbar step free. A line-sized step cannot sit on an end that
	# is not a whole number of lines, and the handler below does the snapping.
	bar.step = 0
	if not bar.value_changed.is_connected(_on_line_scroll):
		bar.value_changed.connect(_on_line_scroll)


func _on_line_scroll(_value: float) -> void:
	if _line_scroll_lock or _scroll == null or not _scroll.get_meta("line_scroll", false):
		return
	var line_h := _text_line_h(_scroll)
	if line_h < 1.0:
		return
	var bar := _scroll.get_v_scroll_bar()
	if bar.page < 1.0:
		return
	var limit := maxf(0.0, bar.max_value - bar.page)
	var snapped: float = round(bar.value / line_h) * line_h
	# Whole-line steps until the tail. The final step is the scrollbar max, so a
	# content end that is not a whole number of lines still shows the last line.
	var last_whole: float = floor(limit / line_h) * line_h
	if bar.value > last_whole + 0.5 or snapped > limit:
		snapped = limit
	snapped = clampf(snapped, 0.0, limit)
	if absf(snapped - bar.value) < 0.25:
		return
	_line_scroll_lock = true
	bar.value = snapped
	_line_scroll_lock = false


func _drag_scroll(event: InputEvent) -> void:
	if _scroll == null:
		return
	if event is InputEventScreenDrag:
		_press_live = false
		_scroll.get_v_scroll_bar().value -= (event as InputEventScreenDrag).relative.y
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var motion := event as InputEventMouseMotion
		if _press_live and motion.position.distance_to(_press_at) > 8.0:
			_press_live = false
		_scroll.get_v_scroll_bar().value -= motion.relative.y
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		if click.pressed:
			_press_at = click.position
			_press_live = true
		elif _press_live and click.position.distance_to(_press_at) <= 8.0:
			_press_live = false
			_tap_line()
		else:
			_press_live = false
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_press_at = touch.position
			_press_live = true
		elif _press_live and touch.position.distance_to(_press_at) <= 8.0:
			_press_live = false
			_tap_line()
		else:
			_press_live = false


func _tap_line() -> void:
	if _type_body == null or _scroll != _type_body:
		return
	act.emit("line", "")


func _panel(x: float, y: float, w: float, h: float) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := StyleBoxTexture.new()
	box.texture = load("res://assets/approved/ui/ui_panel_9slice.png")
	box.texture_margin_left = 14
	box.texture_margin_right = 14
	box.texture_margin_top = 14
	box.texture_margin_bottom = 14
	box.draw_center = true
	p.add_theme_stylebox_override("panel", box)
	p.clip_contents = true
	p.set_meta("designed_size", Vector2(w, h))
	_root.add_child(p)
	return p


func _pixel_font(path: String) -> Font:
	var loaded: Font = load(path)
	var face := loaded as FontFile
	if face == null:
		return loaded
	face = face.duplicate()
	face.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	face.hinting = TextServer.HINTING_NONE
	face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	face.multichannel_signed_distance_field = false
	face.generate_mipmaps = false
	return face


func _px(box_h: float) -> int:
	if Settings.large_text and box_h >= 32.0:
		return 32
	return 16


func _label(parent: Node, text: String, x: float, y: float, w: float, h: float, _size: int, bold := false, color: Color = INK) -> Control:
	var lab := RichTextLabel.new()
	lab.bbcode_enabled = false
	lab.scroll_active = false
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.position = Vector2(round(x), round(y))
	lab.size = Vector2(round(w), round(h))
	lab.custom_minimum_size = Vector2(round(w), 0)
	lab.text = text
	var face := font_b if bold else font
	var px := _px(h)
	lab.add_theme_font_override("normal_font", face)
	lab.add_theme_font_override("bold_font", face)
	lab.add_theme_font_override("italics_font", font_i if font_i != null else face)
	lab.add_theme_font_override("bold_italics_font", face)
	lab.add_theme_font_size_override("normal_font_size", px)
	lab.add_theme_font_size_override("bold_font_size", px)
	lab.add_theme_font_size_override("italics_font_size", px)
	lab.add_theme_color_override("default_color", color)
	lab.add_theme_constant_override("line_separation", 0)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lab)
	return lab


func _button(text: String, x: float, y: float, w: float, h: float) -> Button:
	var b := Button.new()
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(w, h)
	b.clip_text = true
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.set_meta("laid_w", w)
	b.set_meta("laid_h", h)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", VELLUM)
	b.add_theme_color_override("font_disabled_color", SLATE)
	b.add_theme_stylebox_override("normal", _camp_style(0, false))
	b.add_theme_stylebox_override("hover", _camp_style(1, false))
	b.add_theme_stylebox_override("focus", _camp_style(1, false))
	b.add_theme_stylebox_override("pressed", _camp_style(2, true))
	var disabled := StyleBoxFlat.new()
	disabled.bg_color = PARCHMENT_SHADOW
	b.add_theme_stylebox_override("disabled", disabled)
	_root.add_child(b)
	return b


func _camp_style(column: int, pressed: bool) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = _camp_atlas(column)
	box.texture_margin_left = 8
	box.texture_margin_right = 8
	box.texture_margin_top = 4
	box.texture_margin_bottom = 4
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.content_margin_left = 4
	box.content_margin_right = 4
	box.content_margin_top = 1 if pressed else 0
	box.content_margin_bottom = 0
	return box


func _quiet_button(btn: Button) -> void:
	btn.set_meta("disabled_look", true)
	btn.add_theme_color_override("font_color", SLATE)
	btn.add_theme_color_override("font_hover_color", SLATE)
	btn.add_theme_color_override("font_pressed_color", SLATE)
	var box := StyleBoxFlat.new()
	box.bg_color = PARCHMENT_SHADOW
	btn.add_theme_stylebox_override("normal", box)
	btn.add_theme_stylebox_override("hover", box)
	btn.add_theme_stylebox_override("pressed", box)
	btn.add_theme_stylebox_override("focus", box)


func _speaker_kind(speaker: String, side: String) -> String:
	var hint := side.strip_edges().to_lower()
	if hint == "party" or hint == "npc" or hint == "sky" or hint == "narration":
		return hint
	var name := speaker.strip_edges()
	if name == "" :
		return "narration"
	if name == "The sky":
		return "sky"
	for m in Game.party:
		if str(m.get("name", "")) == name:
			return "party"
	return "npc"


func _plate_width(text: String, party: bool) -> float:
	var pad := 10.0 if party else 20.0
	return maxf(21.0, float(text.length()) * 8.0 + pad)


func _nameplate(text: String, x: float, y: float, party: bool) -> NinePatchRect:
	var key := "nameplate_party" if party else "nameplate_npc"
	var spec: Dictionary = _ui_group("textbox_chrome").get(key, {})
	var margins: Array = spec.get("margins", [4, 4, 4, 4])
	var plate := NinePatchRect.new()
	plate.texture = load("res://assets/approved/ui/ui_textbox_chrome.png")
	plate.region_rect = Rect2(float(spec.get("x", 0)), float(spec.get("y", 0)), float(spec.get("w", 32)), float(spec.get("h", 15)))
	plate.patch_margin_left = int(margins[0])
	plate.patch_margin_top = int(margins[1])
	plate.patch_margin_right = int(margins[2])
	plate.patch_margin_bottom = int(margins[3])
	plate.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	plate.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var w := _plate_width(text, party)
	plate.position = Vector2(x, y)
	plate.size = Vector2(w, 15)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_meta("nameplate", true)
	_root.add_child(plate)
	var ink := VELLUM if party else INK
	_label(plate, text, float(margins[0]), 1, w - float(margins[0]) - float(margins[2]), 13, 16, true, ink)
	return plate


func _paint_portrait(panel: Control, speaker: String, x: float, y: float) -> void:
	var picture := _speaker_picture(speaker)
	if picture != null:
		var face := TextureRect.new()
		face.texture = picture
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_SCALE
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.position = Vector2(x + 17.0, y + 8.0)
		face.size = Vector2(32, 48)
		panel.add_child(face)
	var frame := TextureRect.new()
	frame.texture = _ui_region("textbox_chrome", "portrait_frame")
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(x, y)
	frame.size = Vector2(66, 66)
	frame.set_meta("portrait_frame", true)
	panel.add_child(frame)


func _speaker_picture(speaker: String) -> Texture2D:
	for person in Game.populace:
		if str(person.get("name", "")) == speaker:
			var sheet := FolkSheet.composite(person)
			var atlas := AtlasTexture.new()
			atlas.atlas = ImageTexture.create_from_image(sheet)
			atlas.region = Rect2(0, 0, 32, 48)
			atlas.filter_clip = true
			return atlas
	return null


func _arm_line(words: RichTextLabel, speaker: String, kind: String) -> void:
	_type_body = words
	_type_speaker = speaker
	_type_kind = kind
	_type_shown = 0
	_type_wait = 0.0
	_type_acc = 0.0
	_type_glyphs = 0
	_type_skip_stops = false
	words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	if Settings.text_speed == "instant" or words.text.strip_edges() == "":
		words.visible_ratio = 1.0
		_type_done = true
		return
	words.visible_characters = 0
	_type_done = false


func line_pending() -> bool:
	return _type_body != null and not _type_done


func debounce_active() -> bool:
	return _type_debounce > 0.0


func finish_line() -> void:
	if _type_body != null and is_instance_valid(_type_body):
		_type_body.visible_ratio = 1.0
	_type_done = true
	_type_wait = 0.0
	_type_debounce = 0.15


func hold_stops(labels: Array) -> bool:
	if _type_skip_stops:
		return true
	if labels.size() == 1 and str(labels[0]) == "Continue":
		return false
	return true


func _tick_line(delta: float) -> void:
	if _type_debounce > 0.0:
		_type_debounce = maxf(0.0, _type_debounce - delta)
	if _type_body == null or _type_done or not is_instance_valid(_type_body):
		return
	if Settings.text_speed == "instant":
		_type_body.visible_ratio = 1.0
		_type_done = true
		return
	var total := _type_body.get_total_character_count()
	if total <= 0:
		return
	if _type_wait > 0.0:
		_type_wait -= delta
		return
	_type_acc += delta * Settings.text_cps()
	var parsed := _type_body.get_parsed_text()
	while _type_acc >= 1.0 and _type_shown < total:
		_type_acc -= 1.0
		_type_shown += 1
		_type_body.visible_characters = _type_shown
		var i := _type_shown - 1
		if i >= 0 and i < parsed.length():
			_maybe_blip(parsed[i])
			var pause := _pause_for(parsed, i)
			if pause > 0.0:
				_type_wait = pause
				break
	if _type_shown >= total:
		_type_body.visible_ratio = 1.0
		_type_done = true


func _pause_for(text: String, i: int) -> float:
	var scale := Settings.pause_scale()
	if scale <= 0.0 or i < 0 or i >= text.length():
		return 0.0
	var ch := text[i]
	if ch == "\n":
		return 0.25 * scale
	if ch == "—" or ch == "–":
		return 0.15 * scale
	if ch == "." or ch == "!" or ch == "?":
		if ch == "." and i + 2 < text.length() and text[i + 1] == "." and text[i + 2] == ".":
			return 0.3 * scale
		if ch == "." and i > 0 and text[i - 1] == ".":
			return 0.0
		return 0.22 * scale
	if ch == "," or ch == ";" or ch == ":":
		return 0.09 * scale
	return 0.0


func _maybe_blip(ch: String) -> void:
	if _type_kind == "narration" or _type_kind == "sky":
		return
	if not _speakable(ch):
		return
	_type_glyphs += 1
	if _type_glyphs % 2 != 0:
		return
	var now := Time.get_ticks_msec()
	if now - _type_blip_at < 45:
		return
	_type_blip_at = now
	Jukebox.blip(_blip_pitch(), "party" if _type_kind == "party" else "npc")


func _speakable(ch: String) -> bool:
	if ch.length() != 1:
		return false
	var code := ch.unicode_at(0)
	if code >= 65 and code <= 90:
		return true
	if code >= 97 and code <= 122:
		return true
	return code > 127


func _blip_pitch() -> float:
	var base := 1.0
	if _type_kind == "party":
		var index := 0
		for m in Game.party:
			if str(m.get("name", "")) == _type_speaker.strip_edges():
				base = 1.0 + (float(index) - 1.5) * 0.04
				break
			index += 1
		base = clampf(base, 0.94, 1.06)
	else:
		var spread := absi(_type_speaker.hash()) % 46
		base = 0.80 + float(spread) / 100.0
	var jitter := 1.0 + (randf() * 0.06 - 0.03)
	return clampf(base * jitter, 0.80, 1.25)


func _on_presentation(kind: String) -> void:
	if kind == "ghoul":
		_ring_opening = true


func _sync_condition_rings() -> void:
	var now := {}
	for raw in _pending_conds:
		var item: Dictionary = raw
		var owner := str(item.get("owner", ""))
		if not now.has(owner):
			now[owner] = {}
		now[owner][str(item.get("cond", ""))] = int(item.get("count", 0))
	if not _cond_ready and not _ring_opening:
		_cond_snap = now
		_cond_ready = true
		return
	for raw in _pending_conds:
		var item: Dictionary = raw
		var owner := str(item.get("owner", ""))
		var cond := str(item.get("cond", ""))
		var count := int(item.get("count", 0))
		var prev: Dictionary = _cond_snap.get(owner, {})
		var was := int(prev.get(cond, 0))
		var opening_sigil := _ring_opening and cond == "Sigil" and count > was
		var gained := _cond_ready and count > was
		if opening_sigil or gained:
			var btn := item.get("button") as Button
			if btn != null:
				_add_condition_ring(btn)
	_cond_snap = now
	_cond_ready = true
	_ring_opening = false


func _add_condition_ring(btn: Button) -> void:
	var host := Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.set_meta("condition_ring", true)
	host.position = Vector2.ZERO
	host.size = btn.size
	var gilt := Color("c08f32")
	var w := btn.size.x
	var h := btn.size.y
	var bars := [
		[0.0, 0.0, w, 1.0],
		[0.0, h - 1.0, w, 1.0],
		[0.0, 0.0, 1.0, h],
		[w - 1.0, 0.0, 1.0, h],
	]
	for spec in bars:
		var bar := ColorRect.new()
		bar.position = Vector2(float(spec[0]), float(spec[1]))
		bar.size = Vector2(float(spec[2]), float(spec[3]))
		bar.color = gilt
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_meta("condition_ring", true)
		host.add_child(bar)
	btn.add_child(host)
	_rings.append({"node": host, "t": 0.0, "still": Settings.less_motion})


func _tick_rings(delta: float) -> void:
	var keep: Array = []
	for raw in _rings:
		var item: Dictionary = raw
		var node := item.get("node") as CanvasItem
		if node == null or not is_instance_valid(node):
			continue
		item.t = float(item.get("t", 0.0)) + delta
		var t := float(item.t)
		if bool(item.get("still", false)):
			node.visible = t < 0.8
			if t < 0.8:
				keep.append(item)
			continue
		var on := t < 0.2 or (t >= 0.35 and t < 0.55)
		node.visible = on and t < 0.7
		if t < 0.7:
			keep.append(item)
	_rings = keep


func _stat_row(hp_text: String, atk_text: String, x: float, y: float) -> Control:
	var row := ColorRect.new()
	row.color = Color8(226, 201, 146)
	row.position = Vector2(x, y)
	row.size = Vector2(92, 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(row)
	_label(row, hp_text, 2, 0, 52, 14, 10, false, INK)
	_label(row, atk_text, 54, 0, 36, 14, 10, false, INK)
	return row


func _pop_chip(text: String, x: float, y: float) -> Control:
	var chip := ColorRect.new()
	chip.color = Color8(226, 201, 146)
	chip.position = Vector2(x, y)
	chip.size = Vector2(36, 14)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(chip)
	_label(chip, text, 1, 0, 34, 14, 10, true, Color8(122, 42, 28))
	return chip


func _recognition_pips(window: int, cap: int, x: float, y: float) -> Array:
	var nodes: Array = []
	var sheet: Texture2D = load("res://assets/approved/ui/ui_recognition_pips.png")
	var n := clampi(cap, 1, 6)
	for i in n:
		var pip := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(0 if i < window else 11, 0, 11, 11)
		pip.texture = atlas
		pip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.position = Vector2(x + i * 13, y)
		pip.size = Vector2(11, 11)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.set_meta("recognition_pip", i < window)
		_root.add_child(pip)
		nodes.append(pip)
	return nodes


func show_party(selected: int, tab: String) -> void:
	clear()
	_roster_back()
	_label(_root, "Party" if tab == "party" else "Foes", 16, 8, 160, 20, 16, true, INK)
	var party_tab := _button("Party", 180, 8, 80, 22)
	party_tab.pressed.connect(func(): act.emit("roster", "tab:party"))
	var foes_tab := _button("Foes", 266, 8, 80, 22)
	foes_tab.pressed.connect(func(): act.emit("roster", "tab:foes"))
	var back := _button("Back", 548, 8, 76, 22)
	back.pressed.connect(func(): act.emit("roster", "back"))
	if tab == "foes":
		_draw_foes(selected)
	else:
		_draw_party(selected)


func _roster_back() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color8(226, 201, 146)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(bg)


func _draw_party(selected: int) -> void:
	var rows: Array = []
	for m in Game.party:
		rows.append({"m": m, "bench": false})
	for m in Game.bench:
		rows.append({"m": m, "bench": true})
	if selected < 0 or selected >= rows.size():
		selected = 0
	var y := 40.0
	_label(_root, "Active", 16, y, 120, 16, 12, false, EARTH)
	y += 18
	for i in rows.size():
		var row: Dictionary = rows[i]
		if bool(row.bench) and (i == 0 or not bool(rows[i - 1].bench)):
			_label(_root, "Bench", 16, y, 120, 16, 12, false, EARTH)
			y += 18
		var m: Dictionary = row.m
		var label := str(m.get("name", ""))
		if i == selected:
			label = "> " + label
		var btn := _button(label, 16, y, 220, 22)
		var idx := i
		btn.pressed.connect(func(): act.emit("roster", "pick:%d" % idx))
		y += 24
	if rows.is_empty():
		return
	var chosen: Dictionary = rows[selected].m
	var on_bench := bool(rows[selected].bench)
	_label(_root, str(chosen.get("name", "")), 260, 40, 240, 20, 16, true, INK)
	var klass := str(Content.class_def(str(chosen.get("class", ""))).get("name", chosen.get("class", "")))
	_label(_root, klass, 260, 62, 240, 16, 12, false, EARTH)
	_label(_root, "Level %d" % Game.level, 260, 80, 120, 16, 12, false, INK)
	_label(_root, "HP %d/%d" % [int(chosen.get("hp", 0)), int(chosen.get("max_hp", 0))], 260, 98, 160, 16, 12, false, INK)
	_label(_root, "ATK %d" % Game.member_atk(chosen), 430, 98, 80, 16, 12, false, INK)
	_label(_root, "XP %d" % Game.xp, 260, 116, 160, 16, 12, false, INK)
	var known: Array = chosen.get("skills", [])
	var skill_line := "No skills learned."
	if known.size() > 0:
		var names: Array = []
		for sid in known:
			names.append(str(Game.skill_for(str(sid)).get("name", sid)))
		skill_line = ", ".join(names)
	_label(_root, skill_line, 260, 140, 350, 48, 12, false, INK)
	_label(_root, "Skill points %d" % int(chosen.get("sp", 0)), 260, 192, 200, 16, 12, false, INK)
	var tree := _button("Skill tree", 260, 220, 140, 24)
	var cid := str(chosen.get("id", ""))
	tree.pressed.connect(func(): act.emit("roster", "tree:" + cid))
	if on_bench:
		var swap_in := _button("Swap in", 410, 220, 120, 24)
		swap_in.pressed.connect(func(): act.emit("roster", "in:" + cid))
	elif str(chosen.get("id", "")) != "you":
		var swap_out := _button("Swap out", 410, 220, 120, 24)
		swap_out.pressed.connect(func(): act.emit("roster", "out:" + cid))
	else:
		_label(_root, "You stay with the party.", 410, 222, 180, 16, 12, false, EARTH)


func _draw_foes(selected: int) -> void:
	var foes: Array = Content.enemies
	if selected < 0 or selected >= foes.size():
		selected = 0
	var y := 40.0
	for i in foes.size():
		var foe: Dictionary = foes[i]
		var met := Game.foes_met.has(str(foe.get("id", "")))
		var label := str(foe.get("name", "")) if met else "Unknown foe"
		if i == selected:
			label = "> " + label
		var btn := _button(label, 16, y, 220, 20)
		var idx := i
		btn.pressed.connect(func(): act.emit("roster", "foe:%d" % idx))
		y += 22
		if y > 330:
			break
	if foes.is_empty():
		return
	var foe: Dictionary = foes[selected]
	var met := Game.foes_met.has(str(foe.get("id", "")))
	if not met:
		var sil := TextureRect.new()
		sil.texture = load("res://assets/approved/ui/ui_unknown_foe_silhouette.png")
		sil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sil.position = Vector2(280, 48)
		sil.size = Vector2(64, 64)
		_root.add_child(sil)
		_label(_root, "Meet this foe to learn more.", 360, 64, 240, 32, 12, false, EARTH)
		return
	_label(_root, str(foe.get("name", "")), 270, 44, 300, 20, 16, true, INK)
	if bool(foe.get("recognition_only", false)):
		_label(_root, "Recognition and survival.", 270, 68, 340, 20, 12, false, INK)
		_label(_root, "No Health. Leaves whole.", 270, 90, 340, 20, 12, false, INK)
		_label(_root, "XP %d" % Game.enemy_xp_for(foe, true), 270, 114, 160, 20, 12, false, INK)
	else:
		_label(_root, "HP %d" % int(foe.get("hp", 0)), 270, 70, 120, 16, 12, false, INK)
		_label(_root, "ATK %d" % int(foe.get("atk", 0)), 400, 70, 120, 16, 12, false, INK)
		_label(_root, "XP %d" % Game.enemy_xp_for(foe, false), 270, 92, 160, 16, 12, false, INK)
	var conds: Array = foe.get("conditions", [])
	_label(_root, ", ".join(conds), 270, 140, 320, 32, 12, false, EARTH)


func show_skill_tree(member_id: String, selected_id: String) -> void:
	clear()
	_roster_back()
	var who: Variant = Game.member_by_id(member_id)
	if who == null:
		for m in Game.bench:
			if str(m.get("id", "")) == member_id:
				who = m
	if not (who is Dictionary):
		return
	var member: Dictionary = who
	var klass := str(member.get("class", ""))
	var title := str(Content.class_def(klass).get("name", klass))
	_label(_root, title, 16, 6, 220, 18, 16, true, INK)
	_label(_root, "Skill tree", 240, 6, 140, 18, 14, false, EARTH)
	_label(_root, "Skill points %d" % int(member.get("sp", 0)), 390, 6, 140, 18, 12, false, INK)
	var back := _button("Back", 548, 6, 76, 22)
	back.pressed.connect(func(): act.emit("roster", "treeback"))
	var branches: Dictionary = Content.skill_trees.get("branches", {}).get(klass, {})
	var skills: Array = Game.skills_for_class(klass)
	if selected_id == "" and skills.size() > 0:
		selected_id = str(skills[0].get("id", ""))
	var sheet: Texture2D = load("res://assets/approved/ui/ui_skill_nodes.png")
	for bi in 3:
		var branch: String = ["A", "B", "C"][bi]
		var bx := 16.0 + bi * 208.0
		_label(_root, str(branches.get(branch, branch)), bx, 30, 196, 16, 12, true, INK)
		for tier in range(1, 5):
			var sk: Dictionary = {}
			for raw in skills:
				if str(raw.get("branch", "")) == branch and int(raw.get("tier", 0)) == tier:
					sk = raw
					break
			if sk.is_empty():
				continue
			var sid := str(sk.get("id", ""))
			var known: Array = member.get("skills", [])
			var col := 0
			if known.has(sid):
				col = 2
			elif Game.can_learn(member, sid):
				col = 1
			if sid == selected_id:
				col = 4 if col == 1 else col
			var node := TextureRect.new()
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(col * 28, 0, 28, 28)
			node.texture = atlas
			node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			node.position = Vector2(bx, 50 + (tier - 1) * 38)
			node.size = Vector2(28, 28)
			_root.add_child(node)
			var hit := Button.new()
			hit.flat = true
			hit.position = node.position
			hit.size = Vector2(196, 28)
			hit.pressed.connect(func(): act.emit("roster", "skill:" + sid))
			_root.add_child(hit)
			_label(_root, str(sk.get("name", "")), bx + 32, 54 + (tier - 1) * 38, 160, 16, 11, false, INK)
	var picked := Game.skill_for(selected_id)
	_label(_root, str(picked.get("name", "")), 16, 210, 300, 18, 14, true, INK)
	_label(_root, str(picked.get("effect", "")), 16, 230, 500, 48, 12, false, INK)
	var learn := _button("Learn", 16, 286, 120, 24)
	var chosen := selected_id
	var mid := member_id
	learn.pressed.connect(func(): act.emit("roster", "learn:%s:%s" % [mid, chosen]))
	if not Game.can_learn(member, selected_id):
		_label(_root, "Not ready yet.", 148, 290, 180, 20, 12, false, EARTH)


func _style_line(edit: LineEdit) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.93, 0.86, 0.7)
	box.border_color = Color(0.28, 0.16, 0.08)
	box.set_border_width_all(2)
	edit.add_theme_stylebox_override("normal", box)
