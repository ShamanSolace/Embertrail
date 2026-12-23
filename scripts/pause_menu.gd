extends CanvasLayer

signal picked(action: String)

var open := false
var page := "root"
var index := 0
var can_save := true
var hide_save := false
var status := ""
var settings_only := false
var _stick_x := true
var _stick_y := true
var _rows: Array = []
var _root: Control
var font: Font
var _title_font: Font


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	font = _pixel_font("res://assets/fonts/monogram-extended.ttf")
	_title_font = _pixel_font("res://assets/fonts/Alkhemikal.ttf")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)


func open_pause(allow_save: bool, conceal_save := false) -> void:
	settings_only = false
	can_save = allow_save
	hide_save = conceal_save
	status = ""
	page = "root"
	index = 0
	_stick_x = true
	_stick_y = true
	open = true
	visible = true
	_draw_page()


func open_settings() -> void:
	settings_only = true
	can_save = false
	status = ""
	page = "settings"
	index = 0
	open = true
	visible = true
	_draw_page()


func close_menu() -> void:
	open = false
	visible = false
	settings_only = false
	for c in _root.get_children():
		c.queue_free()


func _input(event: InputEvent) -> void:
	if not open:
		return
	if event is InputEventJoypadButton and event.pressed and not event.is_echo():
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_DPAD_UP:
			_move(-1)
		elif button == JOY_BUTTON_DPAD_DOWN:
			_move(1)
		elif button == JOY_BUTTON_DPAD_LEFT:
			_nudge(-1)
		elif button == JOY_BUTTON_DPAD_RIGHT:
			_nudge(1)
		elif button == JOY_BUTTON_A:
			_activate()
		elif button == JOY_BUTTON_B:
			_back()
		elif button == JOY_BUTTON_START:
			picked.emit("resume")
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if motion.axis == JOY_AXIS_LEFT_Y:
			if absf(motion.axis_value) < 0.4:
				_stick_y = true
			elif _stick_y and motion.axis_value <= -0.5:
				_stick_y = false
				_move(-1)
				get_viewport().set_input_as_handled()
			elif _stick_y and motion.axis_value >= 0.5:
				_stick_y = false
				_move(1)
				get_viewport().set_input_as_handled()
		elif motion.axis == JOY_AXIS_LEFT_X:
			if absf(motion.axis_value) < 0.4:
				_stick_x = true
			elif _stick_x and motion.axis_value <= -0.5:
				_stick_x = false
				_nudge(-1)
				get_viewport().set_input_as_handled()
			elif _stick_x and motion.axis_value >= 0.5:
				_stick_x = false
				_nudge(1)
				get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key: Key = (event as InputEventKey).keycode
	if key == KEY_UP or key == KEY_W:
		_move(-1)
	elif key == KEY_DOWN or key == KEY_S:
		_move(1)
	elif key == KEY_LEFT or key == KEY_A:
		_nudge(-1)
	elif key == KEY_RIGHT or key == KEY_D:
		_nudge(1)
	elif key == KEY_Z or key == KEY_ENTER or key == KEY_SPACE:
		_activate()
	elif key == KEY_X or key == KEY_ESCAPE:
		_back()
	else:
		return
	get_viewport().set_input_as_handled()


func _rows_for() -> Array:
	if page == "quit":
		return [
			{"id": "stay", "label": "Stay"},
			{"id": "quit", "label": "Quit to Title"},
		]
	if page == "settings":
		var rows: Array = [
			{"id": "music", "label": "Music"},
			{"id": "sound", "label": "Sound"},
			{"id": "large_text", "label": "Larger text"},
			{"id": "still_rain", "label": "Still rain"},
			{"id": "text_speed", "label": "Text speed"},
			{"id": "screen_shake", "label": "Screen shake"},
			{"id": "less_motion", "label": "Less motion"},
		]
		if not OS.has_feature("mobile"):
			rows.append({"id": "fullscreen", "label": "Fullscreen"})
		rows.append({"id": "back", "label": "Back"})
		return rows
	var rows: Array = [{"id": "resume", "label": "Resume"}]
	if not hide_save:
		rows.append({"id": "save", "label": "Save this season"})
	rows.append({"id": "party", "label": "Party"})
	rows.append({"id": "foes", "label": "Foes"})
	rows.append({"id": "settings", "label": "Settings"})
	rows.append({"id": "ask_quit", "label": "Quit to Title"})
	return rows


func _draw_page() -> void:
	for c in _root.get_children():
		c.queue_free()
	_rows = _rows_for()
	if index >= _rows.size():
		index = 0
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(1, 1, 1, 1)
	dim.material = _veil()
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	var settings_page := page == "settings"
	var panel := Panel.new()
	panel.position = Vector2(8, 8) if settings_page else Vector2(180, 16)
	panel.size = Vector2(624, 344) if settings_page else Vector2(280, 328)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := StyleBoxTexture.new()
	box.texture = load("res://assets/approved/ui/ui_panel_9slice.png")
	box.texture_margin_left = 14
	box.texture_margin_right = 14
	box.texture_margin_top = 14
	box.texture_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", box)
	_root.add_child(panel)
	var title := "Settings" if page == "settings" else "Menu"
	if page == "quit":
		title = "Quit"
	_text(panel, title, 16, 10, panel.size.x - 32, 22, 18, true)
	var body := ""
	if page == "quit":
		body = "Return to the title? Anything since your last save will be lost."
	elif status != "":
		body = status
	elif page == "root" and not can_save and not hide_save:
		body = "Save on the road or in town, outside a scene."
	_text(panel, body, 16, 34, panel.size.x - 32, 36, 13, false)
	if settings_page:
		_draw_settings_rows(panel)
		return
	var y := 82.0
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		var id := str(row.get("id", ""))
		var label := str(row.get("label", ""))
		if id == "large_text":
			label += " · " + ("On" if Settings.large_text else "Off")
		elif id == "still_rain":
			label += " · " + ("On" if Settings.still_rain else "Off")
		elif id == "fullscreen":
			label += " · " + ("On" if Settings.fullscreen else "Off")
		if i == index:
			label = "> " + label
		if id == "music" or id == "sound":
			_text(panel, label, 16, y, 248, 18, 15, false, true)
			var hit := Button.new()
			hit.position = Vector2(16, y)
			hit.size = Vector2(248, 18)
			hit.flat = true
			var empty := StyleBoxEmpty.new()
			hit.add_theme_stylebox_override("normal", empty)
			hit.add_theme_stylebox_override("hover", empty)
			hit.add_theme_stylebox_override("pressed", empty)
			hit.add_theme_stylebox_override("focus", empty)
			hit.pressed.connect(func():
				_select_id(id)
				_activate())
			panel.add_child(hit)
			_squares(panel, 70, y + 20, Settings.music if id == "music" else Settings.sound, id)
			y += 36
		else:
			var btn := Button.new()
			btn.text = label
			btn.position = Vector2(16, y)
			btn.size = Vector2(248, 24)
			btn.custom_minimum_size = Vector2(248, 24)
			btn.clip_text = true
			_style_button(btn)
			if id == "save" and not can_save:
				_quiet_button(btn)
			btn.pressed.connect(func():
				_select_id(id)
				_activate())
			panel.add_child(btn)
			y += 28


func _draw_settings_rows(panel: Panel) -> void:
	var col_x := [16.0, 324.0]
	var col_count := 5
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		var id := str(row.get("id", ""))
		var label := str(row.get("label", ""))
		var col := 0 if i < col_count else 1
		var line := i if i < col_count else i - col_count
		var x: float = float(col_x[col])
		var y := 48.0 + float(line) * 48.0
		if id == "large_text":
			label += " · " + ("On" if Settings.large_text else "Off")
		elif id == "still_rain":
			label += " · " + ("On" if Settings.still_rain else "Off")
		elif id == "fullscreen":
			label += " · " + ("On" if Settings.fullscreen else "Off")
		elif id == "screen_shake":
			label += " · " + ("On" if Settings.screen_shake else "Off")
		elif id == "less_motion":
			label += " · " + ("On" if Settings.less_motion else "Off")
		elif id == "text_speed":
			label += " · " + Settings.text_speed_word()
		elif id == "music" or id == "sound":
			var level := Settings.music if id == "music" else Settings.sound
			label += " · " + Settings.volume_word(level)
		if i == index:
			label = "> " + label
		if id == "music" or id == "sound":
			var row_bg := Panel.new()
			row_bg.position = Vector2(x, y)
			row_bg.size = Vector2(292, 44)
			row_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_bg.add_theme_stylebox_override("panel", _row_box())
			panel.add_child(row_bg)
			_text(panel, label, x + 8, y, 180, 44, 15, false)
			var hit := Button.new()
			hit.position = Vector2(x, y)
			hit.size = Vector2(292, 44)
			hit.flat = true
			var empty := StyleBoxEmpty.new()
			hit.add_theme_stylebox_override("normal", empty)
			hit.add_theme_stylebox_override("hover", empty)
			hit.add_theme_stylebox_override("pressed", empty)
			hit.add_theme_stylebox_override("focus", empty)
			var volume_id := id
			hit.pressed.connect(func():
				_select_id(volume_id)
				_activate())
			panel.add_child(hit)
			var pips := _pips(panel, x + 196, y + 18, Settings.music if id == "music" else Settings.sound, id)
			hit.button_down.connect(func(): pips.visible = false)
			hit.button_up.connect(func(): pips.visible = true)
		else:
			var btn := Button.new()
			btn.text = label
			btn.position = Vector2(x, y)
			btn.size = Vector2(292, 44)
			btn.custom_minimum_size = Vector2(292, 44)
			btn.clip_text = true
			_style_button(btn)
			var arrows := _arrow_pair(btn)
			btn.button_down.connect(func(): arrows.visible = false)
			btn.button_up.connect(func(): arrows.visible = true)
			var row_id := id
			btn.pressed.connect(func():
				_select_id(row_id)
				_activate())
			panel.add_child(btn)


func _pips(parent: Node, x: float, y: float, value: int, which: String) -> Control:
	var filled := Settings.volume_pips(value)
	var row := Control.new()
	row.position = Vector2(x, y)
	row.size = Vector2(40, 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_meta("volume_pips", true)
	parent.add_child(row)
	for i in 5:
		var mark := TextureRect.new()
		mark.texture = _chrome("vol_pip_filled" if i < filled else "vol_pip_empty")
		mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_SCALE
		mark.position = Vector2(i * 8, 0)
		mark.size = Vector2(6, 6)
		mark.mouse_filter = Control.MOUSE_FILTER_STOP
		var level := (i + 1) * 2
		var key := which
		mark.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
				Settings.set_value(key, level)
				_draw_page())
		row.add_child(mark)
	return row


func _squares(parent: Node, x: float, y: float, filled: int, which: String) -> void:
	for i in 10:
		var mark := ColorRect.new()
		mark.position = Vector2(x + i * 14, y)
		mark.size = Vector2(10, 10)
		mark.color = Color8(11, 15, 26) if i < filled else Color8(148, 106, 54)
		mark.mouse_filter = Control.MOUSE_FILTER_STOP
		var level := i + 1
		var key := which
		mark.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
				Settings.set_value(key, level)
				_draw_page())
		parent.add_child(mark)


func _row_box() -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load("res://assets/approved/ui/ui_small_9slice.png")
	box.texture_margin_left = 6
	box.texture_margin_right = 6
	box.texture_margin_top = 6
	box.texture_margin_bottom = 6
	return box


func _text(parent: Node, text: String, x: float, y: float, w: float, h: float, _size: int, bold: bool, _center := false) -> void:
	var lab := RichTextLabel.new()
	lab.bbcode_enabled = false
	lab.scroll_active = false
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.position = Vector2(round(x), round(y))
	lab.size = Vector2(round(w), round(h))
	lab.text = text
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := _title_font if bold else font
	var px := 32 if Settings.large_text and h >= 32.0 else 16
	lab.add_theme_font_override("normal_font", face)
	lab.add_theme_font_override("bold_font", face)
	lab.add_theme_font_size_override("normal_font_size", px)
	lab.add_theme_constant_override("line_separation", 0)
	lab.add_theme_color_override("default_color", Color8(11, 15, 26))
	parent.add_child(lab)


func _center_rich(lab: RichTextLabel) -> void:
	for prop in lab.get_property_list():
		if str(prop.get("name", "")) == "vertical_alignment":
			lab.set("vertical_alignment", VERTICAL_ALIGNMENT_CENTER)
			return


func _style_button(b: Button) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color8(11, 15, 26))
	b.add_theme_color_override("font_hover_color", Color8(11, 15, 26))
	b.add_theme_color_override("font_pressed_color", Color8(226, 201, 146))
	b.add_theme_stylebox_override("normal", _camp_style(0, false))
	b.add_theme_stylebox_override("hover", _camp_style(1, false))
	b.add_theme_stylebox_override("focus", _camp_style(1, false))
	b.add_theme_stylebox_override("pressed", _camp_style(2, true))
	var disabled := StyleBoxFlat.new()
	disabled.bg_color = Color8(148, 106, 54)
	b.add_theme_stylebox_override("disabled", disabled)


func _move(d: int) -> void:
	if _rows.is_empty():
		return
	index = wrapi(index + d, 0, _rows.size())
	_draw_page()


func _nudge(d: int) -> void:
	if index >= _rows.size():
		return
	var id := str(_rows[index].get("id", ""))
	if id == "music":
		Settings.set_value("music", Settings.music + d * 2)
	elif id == "sound":
		Settings.set_value("sound", Settings.sound + d * 2)
	elif id == "large_text":
		Settings.set_value("large_text", not Settings.large_text)
	elif id == "still_rain":
		Settings.set_value("still_rain", not Settings.still_rain)
	elif id == "fullscreen":
		Settings.set_value("fullscreen", not Settings.fullscreen)
	elif id == "text_speed":
		Settings.cycle_text_speed(d)
	elif id == "screen_shake":
		Settings.set_value("screen_shake", not Settings.screen_shake)
	elif id == "less_motion":
		Settings.set_value("less_motion", not Settings.less_motion)
	else:
		return
	_draw_page()


func _select_id(id: String) -> void:
	for i in _rows.size():
		if str(_rows[i].get("id", "")) == id:
			index = i
			return


func _activate() -> void:
	if index >= _rows.size():
		return
	var id := str(_rows[index].get("id", ""))
	if id == "resume":
		picked.emit("resume")
	elif id == "save":
		if can_save:
			picked.emit("save")
		else:
			Jukebox.ui("menu_error")
			status = "Save on the road or in town, outside a scene."
			_draw_page()
	elif id == "party" or id == "foes":
		picked.emit(id)
	elif id == "settings":
		Jukebox.ui("tab_switch")
		page = "settings"
		index = 0
		_draw_page()
	elif id == "ask_quit":
		page = "quit"
		index = 0
		_draw_page()
	elif id == "stay" or id == "back":
		_back()
	elif id == "quit":
		picked.emit("quit")
	elif id == "large_text":
		Settings.set_value("large_text", not Settings.large_text)
		_draw_page()
	elif id == "still_rain":
		Settings.set_value("still_rain", not Settings.still_rain)
		_draw_page()
	elif id == "fullscreen":
		Settings.set_value("fullscreen", not Settings.fullscreen)
		_draw_page()
	elif id == "text_speed":
		Settings.cycle_text_speed(1)
		_draw_page()
	elif id == "screen_shake":
		Settings.set_value("screen_shake", not Settings.screen_shake)
		_draw_page()
	elif id == "less_motion":
		Settings.set_value("less_motion", not Settings.less_motion)
		_draw_page()


func _back() -> void:
	if page == "settings" and settings_only:
		picked.emit("resume")
		return
	if page == "root":
		picked.emit("resume")
		return
	page = "root"
	index = 0
	_draw_page()


func note(text: String) -> void:
	status = text
	_draw_page()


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


func _veil() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/bayer.gdshader")
	mat.set_shader_parameter("coverage", 0.5)
	mat.set_shader_parameter("keep_rgb", 0.0)
	return mat


func _quiet_button(btn: Button) -> void:
	btn.set_meta("disabled_look", true)
	btn.add_theme_color_override("font_color", Color8(39, 65, 93))
	btn.add_theme_color_override("font_hover_color", Color8(39, 65, 93))
	var box := StyleBoxFlat.new()
	box.bg_color = Color8(148, 106, 54)
	btn.add_theme_stylebox_override("normal", box)
	btn.add_theme_stylebox_override("hover", box)
	btn.add_theme_stylebox_override("pressed", box)
	btn.add_theme_stylebox_override("focus", box)


func _camp_style(column: int, pressed: bool) -> StyleBoxTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/approved/ui/ui_camp_buttons.png")
	atlas.region = Rect2(column * 32, 0, 32, 22)
	atlas.filter_clip = true
	var box := StyleBoxTexture.new()
	box.texture = atlas
	box.texture_margin_left = 8
	box.texture_margin_right = 8
	box.texture_margin_top = 4
	box.texture_margin_bottom = 4
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.content_margin_left = 8
	box.content_margin_right = 18
	box.content_margin_top = 1 if pressed else 0
	return box


func _chrome(key: String) -> AtlasTexture:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/ui/ui_atlas.json"))
	var group: Dictionary = data.get("textbox_chrome", {}) if typeof(data) == TYPE_DICTIONARY else {}
	var spec: Dictionary = group.get(key, {})
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/approved/ui/ui_textbox_chrome.png")
	atlas.region = Rect2(float(spec.get("x", 0)), float(spec.get("y", 0)), float(spec.get("w", 1)), float(spec.get("h", 1)))
	atlas.filter_clip = true
	return atlas


func _arrow_pair(btn: Button) -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(btn.size.x - 20.0, 18.0)
	box.size = Vector2(16, 7)
	var left := TextureRect.new()
	left.texture = _chrome("arrow_left")
	left.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left.stretch_mode = TextureRect.STRETCH_SCALE
	left.position = Vector2(0, 0)
	left.size = Vector2(5, 7)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var right := TextureRect.new()
	right.texture = _chrome("arrow_right")
	right.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right.stretch_mode = TextureRect.STRETCH_SCALE
	right.position = Vector2(10, 0)
	right.size = Vector2(5, 7)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(left)
	box.add_child(right)
	btn.add_child(box)
	return box
