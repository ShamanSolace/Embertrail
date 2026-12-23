extends Node

var world: Node2D
var hud: CanvasLayer
var mode := "title"
var class_index := 0
var body := "1"
var pname := ""
var dlg := ""
var dlg_i := 0
var pending: Array = []
var dlg_goto := ""
var battle_i := 0
var defeat_frame := -1
var roster_tab := "party"
var roster_i := 0
var roster_member := ""
var roster_skill := ""
var _defeat_playing := false
var picking_dose := false
var picking_sigil := ""
var sigil_ids: Array = []
var sigil_pays: Array = []
var _explore_key := ""
var wheel_i := 0
var wheel_place := ""
var wheel_ledger := false
var wheel_note := ""
var pause_menu: CanvasLayer
var _paused_world := false
var _map_held := Vector2.ZERO
var _note_time := 0.0
var _note_seen := ""
var _hold := 0.0
var _hold_gap := 0.0

func _ready() -> void:
	world = preload("res://scripts/world.gd").new()
	add_child(world)
	hud = preload("res://scripts/hud.gd").new()
	hud.world = world
	add_child(hud)
	hud.act.connect(_on_act)
	pause_menu = preload("res://scripts/pause_menu.gd").new()
	add_child(pause_menu)
	pause_menu.picked.connect(_on_pause_pick)
	world.interact.connect(_on_interact)
	world.exited.connect(_on_exit)
	world.zone.connect(_on_zone)
	_title()


func _title() -> void:
	mode = "title"
	world.input_enabled = false
	var buttons: Array = [{"id": "start", "label": Content.t("title_start")}]
	if SaveGame.has_save():
		buttons.append({"id": "continue", "label": Content.t("title_continue")})
	buttons.append({"id": "settings", "label": "Settings"})
	var body := "%s\n\n%s\n%s\n%s" % [Content.t("title_genre"), Content.t("title_slice"), Content.t("title_credit"), Content.t("title_font_credit")]
	hud.show_block(Content.t("title_name"), body, buttons)


func _on_act(what: String, extra: String) -> void:
	if what == "button":
		_button(extra)
	elif what == "name":
		pname = extra
	elif what == "body":
		body = extra
		_show_create()
	elif what == "class":
		class_index = int(extra)
		_show_create()
	elif what == "choice":
		var idx := int(extra)
		if _advance_only(idx):
			if hud.line_pending():
				hud.finish_line()
			elif hud.debounce_active():
				pass
			else:
				_take_choice(idx)
		else:
			_take_choice(idx)
	elif what == "line":
		_confirm_reading()
	elif what == "battle":
		battle_i = int(extra)
		_confirm_battle()
	elif what == "speak":
		_try_speak()
	elif what == "pack":
		_show_pack()
	elif what == "roster":
		_roster_act(extra)


func _button(id: String) -> void:
	if id == "menu":
		_open_pause()
		return
	if mode == "wheel":
		_wheel_button(id)
		return
	if mode == "map":
		if id == "map_close" or id == "map":
			_explore()
		elif id == "map_n":
			hud.map_nudge(Vector2(0, -48))
		elif id == "map_s":
			hud.map_nudge(Vector2(0, 48))
		elif id == "map_w":
			hud.map_nudge(Vector2(-48, 0))
		elif id == "map_e":
			hud.map_nudge(Vector2(48, 0))
		elif id == "map_in":
			hud.map_zoom(1)
		elif id == "map_out":
			hud.map_zoom(-1)
		return
	if mode == "explore" and id == "map":
		_show_map()
		return
	if mode == "explore" and id == "wheel":
		wheel_i = 0
		wheel_place = Game.map_id
		wheel_ledger = false
		wheel_note = ""
		_show_wheel()
		return
	if mode == "title" and id == "start":
		Jukebox.play_bed("town")
		if SaveGame.has_save():
			mode = "confirm"
			hud.show_block("", Content.t("char_create_new_game_warning"), [
				{"id": "again", "label": Content.t("char_create_new_game_warning_confirm")},
				{"id": "keep", "label": Content.t("char_create_new_game_warning_cancel")},
			])
		else:
			_begin_create()
	elif mode == "title" and id == "settings":
		_open_settings()
	elif mode == "title" and id == "continue":
		Jukebox.play_bed("town")
		if SaveGame.load_now():
			_enter_world()
	elif mode == "confirm" and id == "again":
		_begin_create()
	elif mode == "confirm" and id == "keep":
		_title()
	elif mode == "create" and id == "back":
		_title()
	elif mode == "create" and id == "lore":
		var def: Dictionary = Content.classes[class_index]
		mode = "lore"
		var lore := str(def.get("draft_lore", ""))
		if lore.begins_with("DRAFT. "):
			lore = lore.trim_prefix("DRAFT. ")
		hud.show_block("About this class", lore, [{"id": "lore_back", "label": Content.t("char_create_back")}])
	elif mode == "lore" and id == "lore_back":
		mode = "create"
		_show_create()
	elif mode == "create" and id == "confirm":
		if pname.strip_edges() == "":
			hud.show_block(Content.t("char_create_title"), Content.t("char_create_name_empty"), [{"id": "name_back", "label": Content.t("char_create_back")}])
			mode = "name_empty"
		else:
			var klass := str(Content.classes[class_index].get("id", "hunter"))
			Game.new_game(klass, body, pname.strip_edges())
			_enter_world()
			_open("intro1")
	elif mode == "name_empty":
		mode = "create"
		_show_create()
	elif (mode == "pack" or mode == "dose") and id == "close":
		if mode == "dose":
			_cue("menu_back")
			_show_pack()
		else:
			_cue("menu_close")
			_explore()
	elif mode == "barter" and id == "ok":
		_after_result()
	elif mode == "pack" and id == "save":
		if SaveGame.save_now():
			_cue("save_game")
			_show_pack("Saved.")
		else:
			_cue("menu_error")
			_show_pack("Could not save. Your earlier save is unchanged.")
	elif mode == "pack" and id == "dose":
		picking_dose = false
		_show_dose_targets()
	elif mode == "pack" and id == "memory":
		var woven = Game.find_class("woven")
		if woven:
			Game._spend_memory(woven)
		_show_pack()
	elif mode == "dose" and id.begins_with("who:"):
		var who = Game.member_by_id(id.trim_prefix("who:"))
		if who:
			var cleared := Game.clear_dose_on(who)
			if cleared != "":
				Game.last_result = "A dose lifts %s." % cleared
			elif who.conditions.has("Sigil"):
				Game.last_result = "A dose does not lift a Sigil, and nothing else is there to lift."
			else:
				Game.last_result = "%s is well. No dose used." % str(who.name)
		mode = "result"
		dlg_goto = ""
		hud.show_block("", _with_level(Game.last_result), [{"id": "ok", "label": "Continue"}], true)
	elif mode == "result" or mode == "song" or mode == "barter_result":
		if id == "ok" or id == "menu":
			if id == "menu":
				_open_pause()
			else:
				_after_result()
	elif mode == "barter" and id.begins_with("trade:"):
		Game.do_barter(id.trim_prefix("trade:"))
		mode = "result"
		hud.show_block("", _with_level(Game.last_result), [{"id": "ok", "label": "Continue"}], true)
	elif mode == "ending" and id == "keep":
		_show_ending("Saved." if SaveGame.save_now() else "Could not save. Your earlier save is unchanged.")
	elif mode == "ending" and id == "title":
		if SaveGame.save_now():
			_title()
		else:
			_show_ending("Could not save. Your earlier save is unchanged.")
	elif id == "menu":
		_open_pause()
	elif id == "ok" and mode == "talk":
		_confirm_choice()


func _begin_create() -> void:
	mode = "create"
	class_index = 0
	body = "1"
	pname = ""
	_show_create()


func _show_create() -> void:
	mode = "create"
	var ids: Array = []
	var names: Array = []
	for c in Content.classes:
		ids.append(str(c.get("id", "")))
		names.append(str(c.get("name", "")))
	if class_index >= Content.classes.size():
		class_index = 0
	var def: Dictionary = Content.classes[class_index]
	hud.show_create({
		"name": pname, "body": body, "index": class_index,
		"ids": ids, "names": names,
		"blurb": str(def.get("blurb", "")),
		"placeholder": str(def.get("art", "")) == "placeholder",
		"has_draft": def.get("draft", false),
	})


func _enter_world() -> void:
	var spawn = Game.pos if Game.pos.x >= 0 else "default"
	if Game.map_id == "south_road" and typeof(spawn) != TYPE_VECTOR2:
		spawn = "north"
	world.load_map(Game.map_id, spawn if Game.pos.x >= 0 else ("default" if Game.map_id == "brindle" else "north"))
	Jukebox.play_bed("town" if Game.map_id == "brindle" else ("night" if Game.watch == "night" else "road"))
	if Game.season_turned:
		_show_ending()
	else:
		_explore()


func _explore() -> void:
	_map_held = Vector2.ZERO
	if Game.season_turned:
		_show_ending()
		return
	mode = "explore"
	world.input_enabled = true
	world.sky_open = false
	_explore_key = ""
	_refresh_explore()


func _show_map() -> void:
	_cue("menu_open")
	mode = "map"
	world.input_enabled = false
	_map_held = Vector2.ZERO
	Game.dismiss_place_note()
	var img := Game.paint_map()
	var tex := ImageTexture.create_from_image(img)
	hud.show_map(tex, Game.map_legend(), Game.map_marks(), Game.map_focus())


func _show_wheel() -> void:
	if mode != "wheel":
		_cue("menu_open")
	mode = "wheel"
	world.input_enabled = false
	Game.dismiss_place_note()
	if wheel_place == "":
		wheel_place = Game.map_id
	var people: Array = Game.folk_in(wheel_place)
	if people.is_empty():
		wheel_i = 0
	elif wheel_i >= people.size():
		wheel_i = 0
	var person: Dictionary = {}
	var portraits: Array = []
	var portrait: Texture2D = null
	if not people.is_empty():
		person = people[wheel_i]
		for p in people:
			portraits.append(world.portrait_for(str(p.get("id", ""))))
		portrait = portraits[wheel_i]
	hud.show_wheel({
		"person": person,
		"portrait": portrait,
		"portraits": portraits,
		"index": wheel_i,
		"count": people.size(),
		"ledger": wheel_ledger,
		"ledger_text": Game.quest_ledger_text(),
		"note": wheel_note,
		"card": Game.wheel_card(person),
		"place": wheel_place,
	})


func _wheel_step(d: int) -> void:
	var n := Game.folk_in(wheel_place).size()
	if n == 0:
		return
	wheel_i = wrapi(wheel_i + d, 0, n)
	wheel_ledger = false
	wheel_note = ""
	_show_wheel()


func _wheel_button(id: String) -> void:
	if id == "wheel_close":
		_cue("menu_close")
		_explore()
	elif id == "wheel_prev":
		_cue("tab_switch")
		_wheel_step(-1)
	elif id == "wheel_next":
		_cue("tab_switch")
		_wheel_step(1)
	elif id.begins_with("wheel_pick:"):
		wheel_i = int(id.trim_prefix("wheel_pick:"))
		wheel_ledger = false
		wheel_note = ""
		_show_wheel()
	elif id == "wheel_place":
		wheel_place = "south_road" if wheel_place == "brindle" else "brindle"
		wheel_i = 0
		wheel_ledger = false
		wheel_note = ""
		_show_wheel()
	elif id == "wheel_ledger":
		wheel_ledger = not wheel_ledger
		_show_wheel()
	elif id == "wheel_seek":
		_seek_folk()


func _seek_folk() -> void:
	if wheel_ledger:
		return
	var people: Array = Game.folk_in(wheel_place)
	if people.is_empty():
		return
	var person: Dictionary = people[wheel_i]
	if str(person.get("place", "")) != Game.map_id:
		var where := "in Brindle Hollow" if str(person.get("place", "")) == "brindle" else "on the South Road"
		wheel_note = "%s is %s. Walk there." % [str(person.get("name", "They")), where]
		_show_wheel()
		return
	var nid := str(person.get("id", ""))
	if world._actors.has(nid):
		var node: Node2D = world._actors[nid]
		world.walk_target = node.position
	_explore()


func _refresh_explore() -> void:
	if mode != "explore":
		return
	var near: String = world.nearest_actor(42.0)
	var prompt := ""
	if near != "":
		var node: Node = world._actors[near]
		prompt = "Speak · " + str(node.get_meta("title", near))
	var key := Game.hud_line() + "\n" + Game.objective() + "\n" + prompt
	if key == _explore_key:
		return
	_explore_key = key
	hud.show_explore(Game.hud_line(), Game.objective(), prompt)


func _process(delta: float) -> void:
	if mode == "explore":
		if Game.map_note != _note_seen:
			_note_seen = Game.map_note
			_note_time = 0.0
		elif Game.map_note != "":
			_note_time += delta
			if _note_time >= 5.0:
				Game.dismiss_place_note()
		_refresh_explore()
	_tick_hold(delta)


func _choice_labels() -> Array:
	var labels: Array = []
	for c in _labels():
		labels.append(str(c.get("label", "")))
	if labels.is_empty():
		labels.append("Continue")
	return labels


func _tick_hold(delta: float) -> void:
	if hud == null or mode != "talk":
		_hold = 0.0
		_hold_gap = 0.0
		return
	var held := Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE)
	if not held:
		_hold = 0.0
		_hold_gap = 0.0
		return
	_hold += delta
	if _hold < 0.4:
		return
	if hud.line_pending():
		hud.finish_line()
		_hold_gap = 0.2
		return
	if hud.debounce_active() or _hold_gap > 0.0:
		_hold_gap = maxf(0.0, _hold_gap - delta)
		return
	if hud.hold_stops(_choice_labels()):
		return
	_confirm_choice()
	_hold_gap = 0.2


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and not event.is_echo():
		var pad := (event as InputEventJoypadButton).button_index
		if pad == JOY_BUTTON_START:
			if pause_menu != null and pause_menu.open:
				_on_pause_pick("resume")
			else:
				_open_pause()
			return
		if mode == "map" and (pause_menu == null or not pause_menu.open):
			_map_pad(pad)
			return
		if pause_menu != null and pause_menu.open:
			return
		if pad == JOY_BUTTON_A:
			_pad_confirm()
		elif pad == JOY_BUTTON_B:
			_pad_back()
		return
	if event is InputEventJoypadMotion and mode == "map" and (pause_menu == null or not pause_menu.open):
		_map_stick(event as InputEventJoypadMotion)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key: Key = (event as InputEventKey).keycode
	var confirm := key == KEY_Z or key == KEY_ENTER or key == KEY_SPACE
	var back := key == KEY_X
	var pause := key == KEY_ESCAPE
	if mode == "roster" or mode == "skills":
		if back or pause or key == KEY_ESCAPE:
			_roster_act("back" if mode == "roster" else "treeback")
		return
	if pause and _pause_screen() and mode != "map" and mode != "wheel" and mode != "talk":
		_open_pause()
		return
	if mode == "explore":
		if confirm:
			_try_speak()
		elif key == KEY_C or key == KEY_TAB:
			_show_pack()
		elif key == KEY_M:
			_show_map()
	elif mode == "map":
		if key == KEY_M or pause or back:
			_explore()
		elif key == KEY_UP or key == KEY_W:
			hud.map_nudge(Vector2(0, -48))
		elif key == KEY_DOWN or key == KEY_S:
			hud.map_nudge(Vector2(0, 48))
		elif key == KEY_LEFT or key == KEY_A:
			hud.map_nudge(Vector2(-48, 0))
		elif key == KEY_RIGHT or key == KEY_D:
			hud.map_nudge(Vector2(48, 0))
		elif key == KEY_EQUAL or key == KEY_KP_ADD:
			hud.map_zoom(1)
		elif key == KEY_MINUS or key == KEY_KP_SUBTRACT:
			hud.map_zoom(-1)
		elif key == KEY_PAGEUP:
			hud.scroll_body(-48)
		elif key == KEY_PAGEDOWN:
			hud.scroll_body(48)
	elif mode == "wheel":
		if key == KEY_LEFT or key == KEY_A:
			_wheel_step(-1)
		elif key == KEY_RIGHT or key == KEY_D:
			_wheel_step(1)
		elif pause or back:
			_explore()
	elif mode == "talk" or mode == "battle" or mode == "dose_pick" or mode == "sigil_pick" or mode == "withdraw_ask":
		if key == KEY_UP or key == KEY_W:
			_move_sel(-1)
		elif key == KEY_DOWN or key == KEY_S:
			_move_sel(1)
		elif confirm:
			_confirm_reading()
		elif back or (pause and mode == "talk"):
			if mode == "dose_pick" or mode == "sigil_pick":
				_picker_back()
			elif mode == "withdraw_ask":
				mode = "battle"
				_show_battle()
			elif mode == "talk":
				_cancel_talk()
		elif pause:
			_open_pause()
	elif mode == "pack" or mode == "dose" or mode == "barter" or mode == "result" or mode == "song" or mode == "barter_result" or mode == "ending":
		if key == KEY_UP or key == KEY_W:
			hud.nudge_marked(-1)
		elif key == KEY_DOWN or key == KEY_S:
			hud.nudge_marked(1)
		elif key == KEY_PAGEUP:
			hud.scroll_body(-40)
		elif key == KEY_PAGEDOWN:
			hud.scroll_body(40)
		elif confirm:
			hud.press_marked()
		elif back:
			_menu_back()


func _advance_only(idx: int) -> bool:
	if idx < 0 or idx >= hud._marked_plain.size():
		return true
	return str(hud._marked_plain[idx]) == "Continue"


func _take_choice(idx: int) -> void:
	if mode == "dose_pick" or mode == "sigil_pick":
		battle_i = idx
		_confirm_battle()
	else:
		dlg_i = idx
		_confirm_choice()


func _confirm_reading() -> void:
	if hud.line_pending():
		hud.finish_line()
	elif hud.debounce_active():
		pass
	elif mode == "talk":
		_confirm_choice()
	elif mode == "withdraw_ask":
		_confirm_withdraw()
	elif mode == "battle" or mode == "dose_pick" or mode == "sigil_pick":
		_confirm_battle()


func _pad_confirm() -> void:
	if mode == "explore":
		_try_speak()
	elif mode == "talk" or mode == "battle" or mode == "dose_pick" or mode == "sigil_pick" or mode == "withdraw_ask":
		_confirm_reading()
	elif mode == "pack" or mode == "dose" or mode == "barter" or mode == "result" or mode == "song" or mode == "barter_result" or mode == "ending":
		hud.press_marked()


func _pad_back() -> void:
	if mode == "dose_pick" or mode == "sigil_pick":
		_picker_back()
	elif mode == "withdraw_ask":
		mode = "battle"
		_show_battle()
	elif mode == "talk":
		_cancel_talk()
	elif mode == "wheel":
		_explore()
	elif mode == "pack" or mode == "dose" or mode == "barter" or mode == "result" or mode == "song" or mode == "barter_result" or mode == "ending":
		_menu_back()


func _map_pad(pad: JoyButton) -> void:
	if pad == JOY_BUTTON_DPAD_UP:
		hud.map_nudge(Vector2(0, -48))
	elif pad == JOY_BUTTON_DPAD_DOWN:
		hud.map_nudge(Vector2(0, 48))
	elif pad == JOY_BUTTON_DPAD_LEFT:
		hud.map_nudge(Vector2(-48, 0))
	elif pad == JOY_BUTTON_DPAD_RIGHT:
		hud.map_nudge(Vector2(48, 0))
	elif pad == JOY_BUTTON_B:
		_explore()
	elif pad == JOY_BUTTON_RIGHT_SHOULDER or pad == JOY_BUTTON_Y:
		hud.map_zoom(1)
	elif pad == JOY_BUTTON_LEFT_SHOULDER or pad == JOY_BUTTON_X:
		hud.map_zoom(-1)


func _map_stick(event: InputEventJoypadMotion) -> void:
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return
	var which := 0 if event.axis == JOY_AXIS_LEFT_X else 1
	var prev := _map_held[which]
	var now := 0.0
	if absf(event.axis_value) >= 0.5:
		now = signf(event.axis_value)
	elif absf(event.axis_value) > 0.4 and prev != 0.0:
		now = prev
	_map_held[which] = now
	if now == 0.0 or prev != 0.0:
		return
	if which == 0:
		hud.map_nudge(Vector2(now * 48.0, 0))
	else:
		hud.map_nudge(Vector2(0, now * 48.0))


func _move_sel(d: int) -> void:
	if mode == "withdraw_ask":
		battle_i = wrapi(battle_i + d, 0, 2)
		hud.show_choices("Withdraw", "Withdraw from the meeting?", ["Withdraw", "Stay"], battle_i, true)
		return
	if mode == "dose_pick" or mode == "sigil_pick":
		var n := int(hud._marked.size())
		if n == 0:
			return
		battle_i = wrapi(battle_i + d, 0, n)
		if mode == "dose_pick":
			_show_dose_as_battle(_dose_labels())
		elif picking_sigil == "who":
			_show_sigil_who()
		else:
			_show_sigil_pay(str(sigil_ids[0]) if not sigil_ids.is_empty() else "")
		return
	if mode == "talk":
		var labels := _labels()
		if labels.is_empty():
			return
		dlg_i = wrapi(dlg_i + d, 0, labels.size())
		_cue("menu_move")
		_present()
	elif mode == "battle":
		var n := Game.battle_commands().size()
		if n == 0:
			return
		battle_i = wrapi(battle_i + d, 0, n)
		_cue("menu_move")
		_show_battle()


func _try_speak() -> void:
	var near: String = world.nearest_actor(48.0)
	if near != "":
		_on_interact(near)


func _on_interact(id: String) -> void:
	if mode != "explore":
		return
	if id == "linnet" and Game.map_id == "brindle":
		_open("linnet_town")
	elif id == "linnet":
		_open("linnet_road")
	elif id == "edrun":
		_open("edrun_after" if Game.ghoul_settled else "edrun")
	elif id == "elder":
		_open("camp_elder_after" if Game.medicine != "" else "camp1")
	elif id == "healer":
		_open("camp4" if Game.medicine != "" else "camp1")
	elif id == "campfire":
		_open("camp4" if Game.medicine != "" else "camp1")
	elif id == "sky":
		_open("sky")
	else:
		_open(id)


func _on_exit(_from: String) -> void:
	if mode != "explore":
		return
	if Game.map_id == "brindle":
		Game.watch = "day"
		world.load_map("south_road", "north")
		Jukebox.play_bed("road")
	else:
		world.load_map("brindle", "from_road")
		Jukebox.play_bed("town")
		if Game.watch == "night":
			pass
		else:
			Game.watch = "day"
	_explore()


func _on_zone(zone_name: String) -> void:
	if mode != "explore":
		return
	if zone_name == "dusk" and Game.watch == "day":
		Game.watch = "dusk"
	elif zone_name == "night" and not Game.night_meal_done:
		Game.begin_night()
		Jukebox.play_bed("night")
		_open("night")


func _open(id: String) -> void:
	if id == "sky":
		Game.flags["sky_seen"] = true
	var seen := int(Game.flags.get("visits_" + id, 0))
	Game.flags["visits_" + id] = seen + 1
	dlg = id
	dlg_i = 0
	pending = []
	mode = "talk"
	world.input_enabled = false
	if not id.begins_with("intro"):
		Game.dismiss_place_note()
	_present()


func _node() -> Dictionary:
	if dlg.begins_with("folk_"):
		return Game.folk_node(dlg)
	return Content.dialogue.get(dlg, {})


func _body() -> String:
	var again := Game.repeat_line(dlg)
	var text := again
	if text == "":
		var node := _node()
		if node.has("text_fn"):
			text = Game.dynamic_text(str(node.text_fn))
		elif node.has("text_key"):
			text = str(Content.rival_for(Game.player_class).get(node.text_key, ""))
		elif node.has("text_line"):
			text = Content.line(str(node.text_line))
		else:
			text = str(node.get("text", ""))
	return _with_level(text)


func _labels() -> Array:
	var node := _node()
	var out: Array = []
	for c in node.get("choices", []):
		if Game.passes(str(c.get("if", ""))):
			out.append(c)
	if dlg == "tavi" and bool(Game.flags.get("tavi_told", false)):
		out.append({"label": "Leave Tavi to it.", "do": [], "goto": ""})
	if dlg == "bram" and (bool(Game.flags.get("bram_met", false)) or Game.bram_safe):
		out.append({"label": "Leave Bram waiting.", "do": [], "goto": ""})
	if dlg == "linnet_gate" or dlg == "linnet_town" or dlg == "linnet_road":
		if int(Game.flags.get("visits_" + dlg, 0)) >= 2:
			var has_walk := false
			for c in out:
				if str(c.get("label", "")) == "Walk on.":
					has_walk = true
			if not has_walk:
				out.append({"label": "Walk on.", "do": [], "goto": ""})
	return out


func _present() -> void:
	var labels: Array = []
	for c in _labels():
		labels.append(str(c.get("label", "")))
	if labels.is_empty():
		labels.append("Continue")
	var speaker := str(_node().get("speaker", ""))
	var side := str(_node().get("side", ""))
	if dlg == "sky":
		hud.show_sky_dialogue(speaker, _body(), labels, dlg_i)
	else:
		hud.show_choices(speaker, _body(), labels, dlg_i, true, side)


func _confirm_choice() -> void:
	var choices := _labels()
	if choices.is_empty():
		var nxt := str(_node().get("next", ""))
		if nxt == "":
			_explore()
		else:
			dlg = nxt
			dlg_i = 0
			_present()
		return
	if dlg_i >= choices.size():
		dlg_i = 0
	var choice: Dictionary = choices[dlg_i]
	var chosen := str(choice.get("label", ""))
	if ["Teach the camp.", "Carry it on. Teach the town.", "Keep it within the party.", "Step back from the fire."].has(chosen):
		_cue("camp_choice_confirm")
	else:
		_cue("menu_confirm")
	_run_ops(choice.get("do", []), str(choice.get("goto", "")))


func _cancel_talk() -> void:
	if _labels().is_empty():
		_confirm_choice()


func _run_ops(ops: Array, goto: String) -> void:
	Game.result_goto = "@choice"
	var i := 0
	while i < ops.size():
		var kind := Game.apply_op(str(ops[i]))
		if kind == "song":
			pending = ops.slice(i + 1)
			dlg_goto = goto
			_show_song()
			return
		if kind == "battle":
			pending = ops.slice(i + 1)
			dlg_goto = goto
			battle_i = 0
			picking_dose = false
			_show_battle()
			return
		if kind == "barter":
			dlg_goto = goto
			_show_barter()
			return
		if kind == "ending":
			_show_ending()
			return
		if kind == "result":
			var dest := Game.result_goto
			if dest == "@choice":
				dest = goto
			dlg_goto = dest
			mode = "result"
			var title := Game.result_title
			Game.result_title = ""
			hud.show_block(title, _with_level(Game.last_result), [{"id": "ok", "label": "Continue"}], true)
			world.refresh_cairn()
			return
		i += 1
	if goto == "":
		_explore()
	else:
		dlg = goto
		dlg_i = 0
		_present()


func _after_result() -> void:
	if mode == "song":
		_run_ops(pending, dlg_goto)
		pending = []
		return
	var dest := dlg_goto
	if dest == "":
		_explore()
	elif dest == "ending":
		_show_ending()
	else:
		dlg = dest
		dlg_i = 0
		mode = "talk"
		_present()


func _show_song() -> void:
	mode = "song"
	var s: Dictionary = Game.last_song
	Jukebox.play_song(str(s.get("song_id", "a_name")), str(s.get("grade", "")))
	var body := str(s.get("summary", "")) + "\n\n" + str(s.get("text", ""))
	hud.show_block("A carried song", _with_level(body), [{"id": "ok", "label": "Continue"}], true)


func _show_barter() -> void:
	mode = "barter"
	var buttons: Array = []
	for o in Game.barter_offers():
		var give: Dictionary = o.give
		var get: Dictionary = o.get
		var label := "%s  (give %s, receive %s)" % [o.label, _pairs(give), _pairs(get)]
		buttons.append({"id": "trade:" + str(o.id), "label": label})
	buttons.append({"id": "ok", "label": "Close"})
	# Close uses result path. Handle trade in _button. Close id ok while mode barter needs a branch.
	hud.show_block("Barter", "Need sets the price. There is no coin.", buttons, true)


func _pairs(d: Dictionary) -> String:
	var bits: Array = []
	for k in d.keys():
		bits.append("%s %s" % [Game.trade_amount_word(int(d[k])), str(k)])
	return ", ".join(bits)


func _show_battle() -> void:
	mode = "battle"
	world.input_enabled = false
	if Game.battle.get("over", false) and defeat_frame < 0 and not _defeat_playing:
		_battle_over()
		return
	var cmds := Game.battle_commands()
	var labels: Array = []
	for c in cmds:
		labels.append(str(c.label))
	if battle_i >= labels.size():
		battle_i = 0
	var duel := str(Game.battle.get("kind", "")) == "duel" or str(Game.battle.get("kind", "")) == "standard"
	var members: Array = Game.party
	if duel and not Game.party.is_empty():
		members = [Game.party[0]]
	var party: Array = []
	var active := -1
	var actor_now = Game.current_actor()
	for i in members.size():
		var m = members[i]
		var conds := ", ".join(m.conditions)
		if Game.carry_penalty(m) > int(Content.b("conditions", {}).get("STUNNED_CARRY_PENALTY", 2)):
			conds += ",worse"
		if actor_now != null and str(m.get("id", "")) == str(actor_now.get("id", "")):
			active = i
		var pose: Texture2D = world.battle_texture(str(m["class"]), false)
		var pose_row := 0 if not m.out else 4
		if duel and str(Game.battle.get("player_stance", "")) == "guard" and not bool(m.out):
			var guard_path := "res://assets/approved/sprites/battle/battle_%s_guard_item.png" % str(m["class"])
			if FileAccess.file_exists(guard_path):
				pose = load(guard_path)
				pose_row = 0
		party.append({
			"name": m.name,
			"tex": _battle_frame(pose, pose_row),
			"conds": conds,
			"out": bool(m.out),
			"hp": int(m.get("hp", 0)),
			"max_hp": int(m.get("max_hp", 0)),
			"atk": Game.member_atk(m),
			"pop": str(m.get("pop", "")),
		})
	var foe_name := ""
	var foe_conds := ""
	var foe_tex := _battle_frame(world.battle_texture("ghoul", false), 0)
	var status := ""
	if duel:
		var foe: Dictionary = Game.battle.get("foe", {})
		foe_name = str(foe.get("name", ""))
		var row := 4 if bool(foe.get("out", false)) else 0
		foe_tex = _battle_frame(world.battle_texture(str(foe.get("class", Game.player_class)), true), row)
		foe_conds = ", ".join(foe.get("conditions", []))
		if bool(foe.get("stunned_worse", false)):
			foe_conds += ",worse"
		status = Game.duel_status_text()
		if str(Game.battle.get("winner", "")) == "foe_yield":
			var ypath := "res://assets/approved/sprites/battle/battle_rival_%s_yield.png" % str(foe.get("class", ""))
			if FileAccess.file_exists(ypath):
				foe_tex = _battle_frame(load(ypath), 0)
	else:
		var actor = Game.current_actor()
		var who := str(actor.name) if actor else ""
		var order: Array = []
		for m in Game.living():
			order.append(str(m.name))
		var wline := "window open" if int(Game.battle.get("window", 0)) > 0 else "window shut"
		status = "Edrun · Written · %s\n%s\n%s's action" % [wline, ", ".join(order), who]
	var log_src: Array = Game.battle.get("log", [])
	var log := ""
	if duel:
		log_src = Game.battle.get("exchange", [])
		if log_src.is_empty():
			log = Game.duel_hint()
		else:
			log = "\n".join(log_src)
	else:
		log = "\n".join(log_src)
	hud.show_battle({
		"party": party,
		"ghoul_tex": foe_tex,
		"duel": duel,
		"foe_name": foe_name,
		"foe_conds": foe_conds,
		"status": status,
		"log": log,
		"labels": labels,
		"selected": battle_i,
		"active": active,
		"window": int(Game.battle.get("window", 0)),
		"window_cap": Content.bi("WINDOW_CAP"),
		"defeat_frame": defeat_frame,
		"foe_hp": int(Game.battle.get("foe", {}).get("hp", 0)),
		"foe_max_hp": int(Game.battle.get("foe", {}).get("max_hp", 0)),
		"foe_atk": Game.member_atk(Game.battle.get("foe", {})) if duel else 0,
		"foe_pop": "",
	})


func _battle_frame(tex: Texture2D, row: int) -> Texture2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(0, row * 64, 64, 64)
	return atlas


func _confirm_battle() -> void:
	if picking_sigil == "who":
		if battle_i >= sigil_ids.size():
			_picker_back()
			return
		var next_i := battle_i
		battle_i = 0
		_show_sigil_pay(str(sigil_ids[next_i]))
		return
	if picking_sigil == "pay":
		if battle_i >= sigil_pays.size():
			picking_sigil = "who"
			battle_i = 0
			_show_sigil_who()
			return
		var target := ""
		if not sigil_ids.is_empty():
			target = str(sigil_ids[0])
		Game.battle_act("ease_other", target + "|" + str(sigil_pays[battle_i]))
		picking_sigil = ""
		_after_battle_act()
		return
	if picking_dose:
		var live := []
		for m in Game.party:
			if not m.out:
				live.append(m)
		if battle_i >= live.size():
			picking_dose = false
			battle_i = 0
			_show_battle()
			return
		Game.battle_act("dose", str(live[battle_i].id))
		picking_dose = false
		_after_battle_act()
		return
	var cmds := Game.battle_commands()
	if cmds.is_empty():
		return
	if battle_i >= cmds.size():
		battle_i = 0
	var cmd := str(cmds[battle_i].id)
	if cmd == "ease_other":
		battle_i = 0
		_show_sigil_who()
		return
	if cmd == "withdraw":
		mode = "withdraw_ask"
		battle_i = 1
		hud.show_choices("Withdraw", "Withdraw from the meeting?", ["Withdraw", "Stay"], 1, true)
		return
	if cmd == "dose":
		picking_dose = true
		battle_i = 0
		_show_dose_as_battle(_dose_labels())
		return
	Game.battle_act(cmd, "")
	_after_battle_act()


func _show_sigil_who() -> void:
	var actor = Game.current_actor()
	var actor_id := ""
	if actor != null:
		actor_id = str(actor.get("id", ""))
	sigil_ids = []
	var labels: Array = []
	for m in Game.party:
		if str(m.get("id", "")) == actor_id:
			continue
		if Game.sigil_count(m) < 1:
			continue
		sigil_ids.append(str(m.get("id", "")))
		labels.append("Ease " + str(m.get("name", "")))
	if labels.is_empty():
		return
	labels.append("Back")
	picking_sigil = "who"
	if battle_i >= labels.size():
		battle_i = 0
	hud.show_choices("Clear a Sigil", Content.t("sigil_help_who"), labels, battle_i, true)
	mode = "sigil_pick"


func _show_sigil_pay(target_id: String) -> void:
	sigil_ids = [target_id]
	sigil_pays = Game.sigil_help_pays()
	var labels: Array = []
	var body := Content.t("sigil_help_pay")
	if not sigil_pays.has("dose"):
		body = Content.t("sigil_help_only_strain")
	for pay in sigil_pays:
		if str(pay) == "dose":
			labels.append(Content.t("sigil_help_dose"))
		else:
			labels.append(Content.t("sigil_help_strain"))
	labels.append("Back")
	picking_sigil = "pay"
	if battle_i >= labels.size():
		battle_i = 0
	hud.show_choices("Clear a Sigil", body, labels, battle_i, true)
	mode = "sigil_pick"


func _dose_labels() -> Array:
	var labels: Array = []
	for m in Game.party:
		if m.out:
			continue
		var tag := "well" if m.conditions.is_empty() else ", ".join(m.conditions)
		labels.append("Dose · %s · %s" % [str(m.name), tag])
	labels.append("Back")
	return labels


func _show_dose_as_battle(labels: Array) -> void:
	if battle_i >= labels.size():
		battle_i = 0
	hud.show_choices("A dose", "Choose who receives the dose. A dose does not lift a Sigil.", labels, battle_i, true)
	mode = "dose_pick"


func _after_battle_act() -> void:
	if Game.battle.get("over", false):
		_battle_over()
	else:
		battle_i = 0
		_show_battle()


func _battle_over() -> void:
	var kind := str(Game.battle.get("kind", ""))
	if kind != "duel" and kind != "standard" and not _defeat_playing:
		_defeat_playing = true
		for frame in 8:
			defeat_frame = frame
			_show_battle_frame()
			await get_tree().create_timer(0.1).timeout
		defeat_frame = -1
		_defeat_playing = false
	if kind == "duel" or kind == "standard":
		mode = "result"
		dlg_goto = ""
		var title := "The duel" if kind == "duel" else "The fight"
		hud.show_block(title, _with_level(Game.last_result), [{"id": "ok", "label": "Continue"}], true)
		return
	var wreck := Game.ghoul_result == "wrecked"
	mode = "result"
	dlg_goto = "edrun_after" if Game.ghoul_settled else ""
	if wreck:
		world.load_map("south_road", "cairn")
		dlg_goto = ""
	hud.show_block("Edrun", _with_level(Game.last_result), [{"id": "ok", "label": "Continue"}], true)


func _show_pack(note := "") -> void:
	if mode != "pack":
		_cue("menu_open")
	mode = "pack"
	world.input_enabled = false
	Game.dismiss_place_note()
	var buttons: Array = [
		{"id": "dose", "label": "Use a dose"},
		{"id": "save", "label": "Save this season"},
		{"id": "close", "label": "Close"},
	]
	if Game.party_has("woven") and not Game.woven_memory_spent:
		buttons.insert(0, {"id": "memory", "label": Content.t("cmd_memory")})
	var body := Game.pack_text()
	Game.last_level_note = ""
	if note != "":
		body = note + "\n\n" + body
	hud.show_block("Pack", body, buttons, true)


func _show_dose_targets() -> void:
	mode = "dose"
	var buttons: Array = []
	for m in Game.party:
		var tag := "well" if m.conditions.is_empty() else ", ".join(m.conditions)
		buttons.append({"id": "who:" + str(m.id), "label": "%s · %s" % [str(m.name), tag]})
	buttons.append({"id": "close", "label": "Close"})
	hud.show_block("Dose", "A dose lifts Stunned, Shiver, or Strain. It does not lift a Sigil.", buttons, true)


func _show_ending(note := "") -> void:
	mode = "ending"
	world.input_enabled = false
	var text := "\n\n".join(Game.ending_lines())
	if note != "":
		text = note + "\n\n" + text
	hud.show_block("The season turns", text, [
		{"id": "keep", "label": "Keep this one save"},
		{"id": "title", "label": "Back to the title"},
	], true)


func _with_level(text: String) -> String:
	var note := Game.take_level_note()
	if note == "":
		return text
	return text + "\n\n" + note


func _pause_screen() -> bool:
	return mode != "title" and mode != "create" and mode != "lore" and mode != "confirm" and mode != "name_empty"


func _save_allowed() -> bool:
	return mode == "explore" or mode == "pack" or mode == "dose" or mode == "map" or mode == "wheel"


func _open_pause() -> void:
	if not _pause_screen():
		return
	world.move_vec = Vector2.ZERO
	world.input_enabled = false
	Game.dismiss_place_note()
	_paused_world = true
	get_tree().paused = true
	_cue("menu_open")
	pause_menu.open_pause(_save_allowed(), mode == "ending")


func _cue(which: String) -> void:
	if has_node("/root/Jukebox"):
		Jukebox.ui(which)


func _open_settings() -> void:
	_paused_world = false
	pause_menu.open_settings()


func _on_pause_pick(action: String) -> void:
	if action == "save":
		if SaveGame.save_now():
			_cue("save_game")
			pause_menu.note("Saved.")
		else:
			_cue("menu_error")
			pause_menu.note("Could not save. Your earlier save is unchanged.")
		return
	_close_pause()
	if action == "quit":
		_title()
	elif action == "party" or action == "foes":
		_open_roster(action)


func _close_pause() -> void:
	if _paused_world:
		get_tree().paused = false
		_paused_world = false
	_cue("menu_close")
	pause_menu.close_menu()
	if mode == "explore":
		world.input_enabled = true
		_explore_key = ""


func _show_battle_frame() -> void:
	_show_battle()


func _open_roster(tab: String) -> void:
	mode = "roster"
	roster_tab = "foes" if tab == "foes" else "party"
	roster_i = 0
	world.input_enabled = false
	hud.show_party(roster_i, roster_tab)


func _member_anywhere(id: String):
	var found = Game.member_by_id(id)
	if found != null:
		return found
	for m in Game.bench:
		if str(m.get("id", "")) == id:
			return m
	return null


func _roster_act(extra: String) -> void:
	if extra == "back":
		mode = "explore"
		world.input_enabled = true
		hud.show_explore(Game.hud_line(), Game.objective(), "")
		return
	if extra == "treeback":
		mode = "roster"
		hud.show_party(roster_i, roster_tab)
		return
	if extra.begins_with("tab:"):
		roster_tab = extra.substr(4)
		roster_i = 0
		hud.show_party(roster_i, roster_tab)
		return
	if extra.begins_with("pick:"):
		roster_i = int(extra.substr(5))
		hud.show_party(roster_i, roster_tab)
		return
	if extra.begins_with("foe:"):
		roster_i = int(extra.substr(4))
		hud.show_party(roster_i, "foes")
		return
	if extra.begins_with("out:"):
		Game.bench_member(extra.substr(4))
		roster_i = 0
		hud.show_party(roster_i, "party")
		return
	if extra.begins_with("in:"):
		Game.unbench_member(extra.substr(3))
		roster_i = 0
		hud.show_party(roster_i, "party")
		return
	if extra.begins_with("tree:"):
		roster_member = extra.substr(5)
		roster_skill = ""
		mode = "skills"
		hud.show_skill_tree(roster_member, roster_skill)
		return
	if extra.begins_with("skill:"):
		roster_skill = extra.substr(6)
		hud.show_skill_tree(roster_member, roster_skill)
		return
	if extra.begins_with("learn:"):
		var bits := extra.split(":")
		if bits.size() >= 3:
			var who = _member_anywhere(str(bits[1]))
			if who is Dictionary:
				Game.learn_skill(who, str(bits[2]))
			roster_skill = str(bits[2])
		hud.show_skill_tree(roster_member, roster_skill)


func _menu_back() -> void:
	_cue("menu_back")
	if mode == "dose":
		_show_pack()
	elif mode == "ending":
		if SaveGame.save_now():
			_cue("save_game")
			_title()
		else:
			_show_ending("Could not save. Your earlier save is unchanged.")
	elif mode == "result" or mode == "song" or mode == "barter_result":
		_after_result()
	else:
		_explore()


func _picker_back() -> void:
	if picking_sigil == "pay":
		picking_sigil = "who"
		battle_i = 0
		_show_sigil_who()
		return
	picking_dose = false
	picking_sigil = ""
	battle_i = 0
	_show_battle()


func _confirm_withdraw() -> void:
	if battle_i == 0:
		Game.battle_act("withdraw", "")
		_after_battle_act()
	else:
		mode = "battle"
		_show_battle()
