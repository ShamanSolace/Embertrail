extends Node2D

const WeatherScript := preload("res://scripts/weather.gd")
const FolkSheet := preload("res://scripts/folk_sheet.gd")

signal interact(id: String)
signal exited(to_map: String)
signal zone(zone_name: String)

const TILE := 32
const SOLIDS := "YTHRSD*kKog~fi#"

var map_id := ""
var input_enabled := true
var move_vec := Vector2.ZERO
var walk_target := Vector2(-99999, -99999)
var sky_open := false
var _exit_lock := 0.0
var _lead: Node2D
var _followers: Array = []
var _actors: Dictionary = {}
var _anims: Array = []
var _trail: Array = []
var _cam: Camera2D
var _rows: Array = []
var _town_tex: Texture2D
var _route_tex: Texture2D
var _town_atlas: Dictionary = {}
var _route_atlas: Dictionary = {}
var _anim_clock := 0.0
var _last_zone := ""
var _last_cell := Vector2i(-999, -999)
var _sheet_cache: Dictionary = {}
var _puddles: Array = []
var _puddle_i := 0
var _puddle_acc := 0.0
var _puddle_frames := 4
var _puddle_step := 1.0 / 6.0
var _puddle_fw := 32
var _shake := Vector2.ZERO
var _shake_t := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_town_tex = load("res://assets/approved/tiles/tiles_town_32.png")
	_route_tex = load("res://assets/approved/tiles/tiles_route_32.png")
	_town_atlas = _read_atlas("res://assets/approved/tiles/tiles_town_32.atlas.json")
	_route_atlas = _read_atlas("res://assets/approved/tiles/tiles_route_32.atlas.json")
	_cam = Camera2D.new()
	_cam.enabled = true
	_cam.zoom = Vector2.ONE
	_cam.position_smoothing_enabled = false
	add_child(_cam)
	if not Game.presentation.is_connected(_on_presentation):
		Game.presentation.connect(_on_presentation)


func _read_atlas(path: String) -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if typeof(data) == TYPE_DICTIONARY else {}


func load_map(id: String, spawn) -> void:
	map_id = id
	_exit_lock = 0.7
	_last_zone = ""
	_trail.clear()
	for c in get_children():
		if c == _cam:
			continue
		c.queue_free()
	_actors.clear()
	_anims.clear()
	_followers.clear()
	_puddles.clear()
	_rows = Content.map_rows(id)
	if _rows.is_empty():
		return
	var h := _rows.size()
	var w := str(_rows[0]).length()
	_paint_ground(w, h)
	_paint_props(w, h)
	_spawn_puddles(w, h)
	_spawn_party(spawn)
	_spawn_people()
	_spawn_folk()
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = w * TILE
	_cam.limit_bottom = h * TILE
	_cam.reset_smoothing()
	_cam.position = _lead.position
	Game.map_id = id
	_last_cell = Vector2i(-999, -999)
	_note_cell()
	if id == "brindle":
		_decor_town()
	else:
		_decor_road()
	_spawn_weather(w, h)


func _paint_ground(w: int, h: int) -> void:
	var atlas_name := "town" if map_id == "brindle" else "route"
	for y in h:
		for x in w:
			var sym := _sym(x, y)
			var tile_name := _ground_name(sym, x, y)
			_ground_sprite(atlas_name, tile_name, x, y)


func _ground_name(sym: String, x: int, y: int) -> String:
	if map_id == "brindle":
		if sym == "=" or sym == "+":
			return "cobble_on_earth_" + _blob(x, y, func(tx, ty):
				var s := _sym(tx, ty)
				return s == "=" or s == "+")
		if sym == ",":
			return "earth_%d" % ((x + y) % 3)
		if sym == "p":
			return "earth_2"
		return "canopy_floor_%d" % ((x * 3 + y) % 3)
	if sym == "," or sym == "x" or sym == "+":
		return "trail_on_snow_" + _blob(x, y, func(tx, ty):
			var s := _sym(tx, ty)
			return s == "," or s == "x" or s == "+")
	if sym == "p":
		return "snow_footprints"
	return "snow_%d" % ((x + y * 2) % 4)


func _blob(x: int, y: int, is_member: Callable) -> String:
	var n := bool(is_member.call(x, y - 1))
	var e := bool(is_member.call(x + 1, y))
	var s := bool(is_member.call(x, y + 1))
	var w := bool(is_member.call(x - 1, y))
	var mask := (1 if n else 0) | (2 if e else 0) | (4 if s else 0) | (8 if w else 0)
	if mask == 0:
		return "c"
	var corner := {
		15: "c", 14: "t", 13: "r", 11: "b", 7: "l",
		6: "tl", 12: "tr", 3: "bl", 9: "br",
		5: "c", 10: "c", 1: "b", 2: "l", 4: "t", 8: "r", 0: "c",
	}
	var name := str(corner.get(mask, "c"))
	if mask == 15:
		if not is_member.call(x + 1, y - 1):
			name = "itr"
		elif not is_member.call(x - 1, y - 1):
			name = "itl"
		elif not is_member.call(x + 1, y + 1):
			name = "ibr"
		elif not is_member.call(x - 1, y + 1):
			name = "ibl"
	return name


func _ground_sprite(atlas_name: String, tile_name: String, x: int, y: int) -> void:
	var info := _info(atlas_name, tile_name)
	if info.is_empty():
		info = _info(atlas_name, "canopy_floor_0" if atlas_name == "town" else "snow_0")
	var spr := Sprite2D.new()
	spr.texture = _tex(atlas_name)
	spr.region_enabled = true
	spr.region_rect = info.rect
	spr.centered = false
	spr.position = Vector2(x * TILE, y * TILE)
	spr.z_index = 0
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(spr)


func _paint_props(w: int, h: int) -> void:
	var atlas_name := "town" if map_id == "brindle" else "route"
	var house_skip := {}
	var stall_skip := {}
	for y in h:
		var x := 0
		while x < w:
			var sym := _sym(x, y)
			if map_id == "brindle" and sym == "R" and not house_skip.has(Vector2i(x, y)):
				var x2 := x
				while _sym(x2, y) == "R":
					if (x2 - x) % 2 == 0:
						var which := "house_a" if ((x2 - x) / 2) % 2 == 0 else "house_b"
						_prop(atlas_name, which, (x2 + 1) * TILE, (y + 3) * TILE)
					house_skip[Vector2i(x2, y)] = true
					x2 += 1
				x = x2
				continue
			if map_id == "brindle" and sym == "S" and not stall_skip.has(Vector2i(x, y)):
				var whichs := "stall_linen" if int(x / 2) % 2 == 0 else "stall_madder"
				_prop(atlas_name, whichs, (x + 1) * TILE, (y + 2) * TILE)
				stall_skip[Vector2i(x, y)] = true
				stall_skip[Vector2i(x + 1, y)] = true
				stall_skip[Vector2i(x, y + 1)] = true
				stall_skip[Vector2i(x + 1, y + 1)] = true
			x += 1
	for y in h:
		for x in w:
			var sym := _sym(x, y)
			var anchor := Vector2((x + 0.5) * TILE, (y + 1) * TILE)
			if map_id == "brindle":
				if sym in ["Y", "T", "*"]:
					_prop(atlas_name, "canopy_trunk", anchor.x, anchor.y)
				elif sym == "L" or sym == "g":
					_prop_anim(atlas_name, "lantern_post_f0", "lantern_post_f1", anchor)
				elif sym == "o":
					_prop(atlas_name, "crate", anchor.x, anchor.y)
				elif sym == "~":
					_prop(atlas_name, "bucket", anchor.x, anchor.y)
			else:
				if sym == "Y" or sym == "K":
					_prop(atlas_name, "spruce_0" if (x + y) % 2 == 0 else "spruce_1", anchor.x, anchor.y)
				elif sym == "o" or sym == "i":
					_prop(atlas_name, "rocks_%d" % ((x + y) % 3), anchor.x, anchor.y)
				elif sym == "p":
					_prop(atlas_name, "pack", anchor.x, anchor.y)


func _decor_town() -> void:
	var pluses: Array = []
	for y in _rows.size():
		for x in str(_rows[y]).length():
			if _sym(x, y) == "+":
				pluses.append(Vector2(x, y))
	if pluses.is_empty():
		return
	var acc := Vector2.ZERO
	for p in pluses:
		acc += p
	acc /= float(pluses.size())
	_prop("town", "gate_open", (acc.x + 0.5) * TILE, (acc.y + 0.2) * TILE)


func _decor_road() -> void:
	# Lean-to over the camp fire. The roof paints above people standing at the fire.
	# The flame is lifted back in front of the canvas so it stays in the opening.
	_prop("route", "camp_tarp", (13 + 0.5) * TILE, (12 + 1) * TILE)
	var tarp := get_child(get_child_count() - 1) as CanvasItem
	if tarp != null:
		tarp.z_index = 480
	if _actors.has("campfire"):
		(_actors["campfire"] as Node2D).z_index = 500
	_prop("route", "camp_tent", (16 + 1) * TILE, (12 + 1) * TILE)
	_prop("route", "bedroll_laid", (12 + 0.5) * TILE, (14 + 1) * TILE)


func _spawn_puddles(w: int, h: int) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/fx/fx_meta.json"))
	if typeof(data) != TYPE_DICTIONARY or not data.has("fx_puddle_ripples"):
		return
	var spec: Dictionary = data["fx_puddle_ripples"]
	var frame: Array = spec["frame"]
	_puddle_fw = int(frame[0])
	_puddle_frames = int(spec["frames"])
	_puddle_step = 1.0 / float(spec["fps"])
	_puddle_i = 0
	_puddle_acc = 0.0
	var tex: Texture2D = load("res://assets/approved/fx/fx_puddle_ripples.png")
	if tex == null:
		return
	for y in h:
		for x in w:
			if not _is_mud(x, y):
				continue
			var spr := Sprite2D.new()
			spr.texture = tex
			spr.region_enabled = true
			spr.region_rect = Rect2(0, 0, _puddle_fw, _puddle_fw)
			spr.centered = false
			spr.position = Vector2(x * TILE, y * TILE)
			spr.z_index = 1
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(spr)
			_puddles.append(spr)


func _is_mud(x: int, y: int) -> bool:
	var sym := _sym(x, y)
	if map_id == "brindle":
		return sym == ","
	if sym == "," or sym == "x" or sym == "+":
		return true
	if sym == "p":
		return false
	return _ground_name(sym, x, y) == "snow_3"


func _spawn_weather(w: int, h: int) -> void:
	var node: Node2D = WeatherScript.new()
	node.name = "Weather"
	add_child(node)
	node.call("setup", float(w * TILE), float(h * TILE))


func _prop(atlas_name: String, tile_name: String, anchor_x: float, anchor_y: float) -> void:
	var info := _info(atlas_name, tile_name)
	if info.is_empty():
		return
	var spr := Sprite2D.new()
	spr.texture = _tex(atlas_name)
	spr.region_enabled = true
	spr.region_rect = info.rect
	spr.centered = false
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = Vector2(anchor_x - info.pivot.x, anchor_y - info.pivot.y)
	spr.z_index = int(anchor_y)
	add_child(spr)


func _prop_anim(atlas_name: String, a: String, b: String, anchor: Vector2) -> void:
	var spr := Sprite2D.new()
	var info := _info(atlas_name, a)
	if info.is_empty():
		return
	spr.texture = _tex(atlas_name)
	spr.region_enabled = true
	spr.region_rect = info.rect
	spr.centered = false
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = Vector2(anchor.x - info.pivot.x, anchor.y - info.pivot.y)
	spr.z_index = int(anchor.y)
	add_child(spr)
	_anims.append({"spr": spr, "atlas": atlas_name, "frames": [a, b], "i": 0})


func _spawn_party(spawn) -> void:
	var cell := Vector2i(18, 14)
	if typeof(spawn) == TYPE_STRING:
		var spawns: Dictionary = Content.actors.get(map_id, {}).get("spawns", {})
		var pair = spawns.get(spawn, [18, 14])
		cell = Vector2i(int(pair[0]), int(pair[1]))
	elif spawn is Vector2 and spawn.x >= 0:
		cell = Vector2i(int(spawn.x), int(spawn.y))
	_lead = _make_walker(Game.party[0], true)
	_lead.position = _feet(cell.x, cell.y)
	add_child(_lead)
	_followers.clear()
	for i in range(1, Game.party.size()):
		var node := _make_walker(Game.party[i], false)
		node.position = _lead.position + Vector2(0, -i * 8)
		add_child(node)
		_followers.append(node)
	_trail.append(_lead.position)


func _spawn_people() -> void:
	var people: Array = Content.actors.get(map_id, {}).get("people", [])
	for p in people:
		var id := str(p.get("id", ""))
		var node := Node2D.new()
		node.position = _feet(int(p.get("x", 0)), int(p.get("y", 0)))
		node.z_index = int(node.position.y)
		var sprite_name := str(p.get("sprite", ""))
		if sprite_name == "cairn":
			_add_cairn(node)
		elif sprite_name == "fire":
			_add_fire(node, str(p.get("anim", "fire_ring")))
		elif id == "sky" or id == "shrine" or id == "sign" or id == "pit":
			var atlas_name := "town" if map_id == "brindle" else "route"
			var tile_name := "leaf_litter" if atlas_name == "town" else "rocks_0"
			var info := _info(atlas_name, tile_name)
			if not info.is_empty():
				var mark := Sprite2D.new()
				mark.texture = _tex(atlas_name)
				mark.region_enabled = true
				mark.region_rect = info.rect
				mark.centered = false
				mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				mark.position = Vector2(-info.pivot.x, -info.pivot.y)
				mark.material = _shimmer_mat()
				mark.set_meta("shimmer", true)
				node.add_child(mark)
		elif sprite_name != "":
			var spr := Sprite2D.new()
			spr.texture = _walker_tex(sprite_name, false)
			spr.region_enabled = true
			spr.region_rect = Rect2(0, 0, 32, 48)
			spr.centered = false
			spr.offset = Vector2(0, -48)
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			node.add_child(spr)
			node.set_meta("sprite", spr)
		node.set_meta("id", id)
		node.set_meta("title", str(p.get("name", id)))
		add_child(node)
		_actors[id] = node


func _spawn_folk() -> void:
	for p in Game.populace:
		if str(p.get("place", "")) != map_id:
			continue
		var id := str(p.get("id", ""))
		var node := Node2D.new()
		node.position = _feet(int(p.get("x", 0)), int(p.get("y", 0)))
		node.z_index = int(node.position.y)
		var sheet := _folk_sheet(p)
		var spr := Sprite2D.new()
		spr.texture = sheet
		spr.region_enabled = true
		spr.region_rect = Rect2(0, 0, 32, 48)
		spr.centered = false
		spr.offset = Vector2(0, -48)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.add_child(spr)
		node.set_meta("sprite", spr)
		node.set_meta("sheet", sheet)
		node.set_meta("id", id)
		node.set_meta("title", str(p.get("name", id)))
		add_child(node)
		_actors[id] = node


func portrait_for(id: String) -> Texture2D:
	var sheet: Texture2D = null
	if _actors.has(id) and (_actors[id] as Node).has_meta("sheet"):
		sheet = (_actors[id] as Node).get_meta("sheet")
	else:
		var person := Game.folk_by_id(id)
		if person.is_empty():
			return null
		sheet = _folk_sheet(person)
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0, 0, 32, 48)
	atlas.filter_clip = true
	return atlas


func _folk_sheet(p: Dictionary) -> Texture2D:
	var carried := str(p.get("carried", ""))
	if carried == "song_drum":
		carried = ""
	var key := "%s|%s|%s|%s|%s|%s" % [str(p.get("body", "")), str(p.get("hair", "")), str(p.get("hood", "")), str(p.get("garment", "")), str(p.get("accessory", "")), carried]
	if _sheet_cache.has(key):
		return _sheet_cache[key]
	var tex := ImageTexture.create_from_image(FolkSheet.composite(p))
	tex.resource_local_to_scene = true
	_sheet_cache[key] = tex
	return tex


func _shimmer_mat() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/bayer.gdshader")
	mat.set_shader_parameter("keep_rgb", 1.0)
	mat.set_shader_parameter("coverage", 1.0)
	return mat


func _add_cairn(node: Node2D) -> void:
	var spr := Sprite2D.new()
	spr.texture = _route_tex
	spr.centered = false
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_child(spr)
	node.set_meta("cairn", spr)
	_apply_cairn(spr)
	# 64-wide cache art sits on the 2x2 of k tiles. Actor is the top-left.
	spr.position = Vector2(-16, -32)


func _apply_cairn(spr: Sprite2D) -> void:
	var name := "cairn_earth_ancestor"
	if Game.cache_state == "kept":
		name = "cache_restocked"
	elif Game.cache_state == "scarred":
		name = "cache_scarred"
	var info := _info("route", name)
	if info.is_empty():
		return
	spr.region_enabled = true
	spr.region_rect = info.rect


func refresh_cairn() -> void:
	if _actors.has("cache"):
		var spr = _actors["cache"].get_node_or_null("Sprite2D")
		# cairn sprite is the first child
		var node: Node2D = _actors["cache"]
		if node.get_child_count() > 0 and node.get_child(0) is Sprite2D:
			_apply_cairn(node.get_child(0))


func _add_fire(node: Node2D, anim: String) -> void:
	var atlas_name := "town" if anim == "fire_ring" else "route"
	var frames := ["fire_ring_f0", "fire_ring_f1", "fire_ring_f2"] if anim == "fire_ring" else ["campfire_f0", "campfire_f1", "campfire_f2"]
	var info := _info(atlas_name, frames[0])
	var spr := Sprite2D.new()
	spr.texture = _tex(atlas_name)
	spr.region_enabled = true
	spr.region_rect = info.rect
	spr.centered = false
	spr.offset = Vector2(-16, -32)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_child(spr)
	_anims.append({"spr": spr, "atlas": atlas_name, "frames": frames, "i": 0})


func _make_walker(member: Dictionary, is_lead: bool) -> Node2D:
	var node := Node2D.new()
	var spr := Sprite2D.new()
	var klass := str(member["class"])
	var rival := false
	spr.texture = _class_tex(klass, rival, false)
	spr.region_enabled = true
	spr.region_rect = Rect2(0, 0, 32, 48)
	spr.centered = false
	spr.offset = Vector2(0, -48)
	if str(member.id) == "you" and Game.body == "2":
		spr.offset.y += 2
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_child(spr)
	node.set_meta("sprite", spr)
	node.set_meta("class", klass)
	node.set_meta("lead", is_lead)
	node.set_meta("dir", Vector2.DOWN)
	return node


func _art_slug(klass: String) -> String:
	if klass == "graveyard":
		return "graveyard_keeper"
	return klass


func _class_tex(klass: String, rival: bool, battle: bool) -> Texture2D:
	var folder := "battle" if battle else "walk"
	var prefix := "battle" if battle else "walk"
	var slug := _art_slug(klass)
	var file := "%s_rival_%s.png" % [prefix, slug] if rival else "%s_%s.png" % [prefix, slug]
	var approved := "res://assets/approved/sprites/%s/%s" % [folder, file]
	if FileAccess.file_exists(approved):
		return load(approved)
	var file2 := "%s_rival_%s.png" % [prefix, klass] if rival else "%s_%s.png" % [prefix, klass]
	return load("res://assets/placeholders/%s" % file2)


func _walker_tex(sprite_name: String, _rival: bool) -> Texture2D:
	if sprite_name == "rival":
		return _class_tex(Game.player_class, true, false)
	if sprite_name == "ghoul":
		return load("res://assets/approved/sprites/walk/walk_ghoul.png")
	if sprite_name.begins_with("npc_"):
		return load("res://assets/npcs/%s.png" % sprite_name)
	return _class_tex("hunter", false, false)


func battle_texture(klass: String, rival: bool) -> Texture2D:
	if klass == "ghoul":
		return load("res://assets/approved/sprites/battle/battle_ghoul.png")
	return _class_tex(klass, rival, true)


func _feet(tx: int, ty: int) -> Vector2:
	return Vector2(tx * TILE + TILE * 0.5, (ty + 1) * TILE)


func _sym(x: int, y: int) -> String:
	return Content.symbol(map_id, x, y)


func _info(atlas_name: String, tile_name: String) -> Dictionary:
	var atlas := _town_atlas if atlas_name == "town" else _route_atlas
	if not atlas.has(tile_name):
		return {}
	var raw: Dictionary = atlas[tile_name]
	var piv = raw.get("pivot", [0, 0])
	return {
		"rect": Rect2(float(raw.x), float(raw.y), float(raw.w), float(raw.h)),
		"pivot": Vector2(float(piv[0]), float(piv[1])),
	}


func _tex(atlas_name: String) -> Texture2D:
	return _town_tex if atlas_name == "town" else _route_tex


func _on_presentation(kind: String) -> void:
	if kind != "ghoul" and kind != "out" and kind != "sigil":
		return
	if not Settings.allows_shake():
		_shake = Vector2.ZERO
		_shake_t = 0.0
		Game.fx_offset = Vector2.ZERO
		return
	var ox := randi_range(-2, 2)
	var oy := randi_range(-2, 2)
	if ox == 0 and oy == 0:
		ox = 2
	_shake = Vector2(ox, oy)
	_shake_t = 0.15
	Game.fx_offset = _shake


func _process(delta: float) -> void:
	var shimmer_step := int(_anim_clock * 4.0) % 4
	var cover := 0.35 + float(shimmer_step) * 0.2
	for node in _actors.values():
		for child in node.get_children():
			if child.has_meta("shimmer") and child.material is ShaderMaterial:
				(child.material as ShaderMaterial).set_shader_parameter("coverage", cover)
	_anim_clock += delta
	if _anim_clock > 0.28:
		_anim_clock = 0.0
		_tick_anims()
	_tick_puddles(delta)
	if _exit_lock > 0.0:
		_exit_lock -= delta
	if _shake_t > 0.0:
		_shake_t -= delta
		if _shake_t <= 0.0:
			_shake = Vector2.ZERO
			Game.fx_offset = Vector2.ZERO
	if _lead == null:
		return
	_cam.position = (_lead.position + _shake).round()
	if not input_enabled:
		_animate(_lead, Vector2.ZERO)
		return
	var wish := move_vec
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		wish.x -= 1
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		wish.x += 1
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		wish.y -= 1
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		wish.y += 1
	if wish.length() > 0.1:
		walk_target = Vector2(-99999, -99999)
		wish = wish.normalized()
	elif walk_target.x > -10000:
		var to := walk_target - _lead.position
		if to.length() < 4:
			walk_target = Vector2(-99999, -99999)
			wish = Vector2.ZERO
		else:
			wish = to.normalized()
	if wish.length() > 0.1:
		var step := wish * 96.0 * delta
		var nxt: Vector2 = _lead.position + step
		if _blocked(nxt):
			var slide_x := Vector2(_lead.position.x + step.x, _lead.position.y)
			var slide_y := Vector2(_lead.position.x, _lead.position.y + step.y)
			if not _blocked(slide_x):
				nxt = slide_x
			elif not _blocked(slide_y):
				nxt = slide_y
			else:
				nxt = _lead.position
				wish = Vector2.ZERO
		_lead.position = nxt
		if wish.length() > 0.1:
			_trail.push_front(_lead.position)
			if _trail.size() > 80:
				_trail.pop_back()
			_check_exit()
			_check_zone()
	_animate(_lead, wish)
	for i in _followers.size():
		var idx := mini((i + 1) * 14, _trail.size() - 1)
		var follow := Vector2.ZERO
		if idx >= 0:
			_followers[i].position = _followers[i].position.lerp(_trail[idx], 10.0 * delta)
			follow = _followers[i].position.direction_to(_trail[idx])
		_animate(_followers[i], follow)
		_followers[i].z_index = int(_followers[i].position.y)
	_lead.z_index = int(_lead.position.y)
	_note_cell()


func _note_cell() -> void:
	if _lead == null:
		return
	var t := _tile_of(_lead.position)
	var cell := Vector2i(int(t.x), int(t.y))
	Game.pos = Vector2(cell)
	if cell == _last_cell:
		return
	_last_cell = cell
	Game.note_explore(map_id, cell.x, cell.y)


func _animate(node: Node2D, wish: Vector2) -> void:
	var spr: Sprite2D = node.get_meta("sprite")
	var dir: Vector2 = node.get_meta("dir")
	if wish.length() > 0.2:
		dir = wish
		node.set_meta("dir", dir)
	var row := 0
	if abs(dir.x) > abs(dir.y):
		row = 2 if dir.x > 0 else 1
	elif dir.y < 0:
		row = 3
	var col := 0
	if wish.length() > 0.2:
		col = int(Time.get_ticks_msec() / 140) % 4
	spr.region_rect = Rect2(col * 32, row * 48, 32, 48)


func _tick_puddles(delta: float) -> void:
	if _puddles.is_empty():
		return
	_puddle_acc += delta
	if _puddle_acc < _puddle_step:
		return
	_puddle_acc = 0.0
	_puddle_i = (_puddle_i + 1) % _puddle_frames
	var rect := Rect2(_puddle_i * _puddle_fw, 0, _puddle_fw, _puddle_fw)
	for spr in _puddles:
		(spr as Sprite2D).region_rect = rect


func _tick_anims() -> void:
	for a in _anims:
		var frames: Array = a.frames
		a.i = (int(a.i) + 1) % frames.size()
		var info := _info(str(a.atlas), str(frames[a.i]))
		if info.is_empty():
			continue
		var spr: Sprite2D = a.spr
		spr.region_rect = info.rect


func _blocked(feet: Vector2) -> bool:
	var tx := int(floor(feet.x / TILE))
	var ty := int(floor((feet.y - 1) / TILE))
	if tx < 0 or ty < 0:
		return true
	if ty >= _rows.size() or tx >= str(_rows[0]).length():
		return true
	return SOLIDS.find(_sym(tx, ty)) >= 0


func _tile_of(feet: Vector2) -> Vector2:
	return Vector2(int(floor(feet.x / TILE)), int(floor((feet.y - 1) / TILE)))


func _check_exit() -> void:
	if _exit_lock > 0.0:
		return
	var t := _tile_of(_lead.position)
	if _sym(int(t.x), int(t.y)) == "+":
		_exit_lock = 1.0
		exited.emit(map_id)


func _check_zone() -> void:
	if map_id != "south_road":
		return
	var row := int(_tile_of(_lead.position).y)
	var spec: Dictionary = Content.actors.get("south_road", {})
	var dusk := int(spec.get("dusk_row", 16))
	var night := int(spec.get("night_row", 29))
	if row >= night and _last_zone != "night":
		_last_zone = "night"
		zone.emit("night")
	elif row >= dusk and _last_zone != "dusk" and _last_zone != "night":
		_last_zone = "dusk"
		zone.emit("dusk")


func lead_pos() -> Vector2:
	if _lead == null:
		return Vector2.ZERO
	return _lead.position


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world := get_global_mouse_position()
		var near := actor_near(world, 28.0)
		if near != "":
			interact.emit(near)
		else:
			walk_target = world


func actor_near(world: Vector2, radius: float) -> String:
	var best := ""
	var best_d := radius
	for id in _actors.keys():
		var node: Node2D = _actors[id]
		var d := node.position.distance_to(world)
		if d < best_d:
			best_d = d
			best = id
	return best


func nearest_actor(radius: float) -> String:
	if _lead == null:
		return ""
	return actor_near(_lead.position, radius)
