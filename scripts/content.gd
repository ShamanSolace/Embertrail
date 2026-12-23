extends Node

var balance: Dictionary = {}
var classes: Array = []
var rivals: Array = []
var roster: Dictionary = {}
var dialogue: Dictionary = {}
var ui := {}
var lines := {}
var ghoul: Dictionary = {}
var page: Dictionary = {}
var actors: Dictionary = {}
var wheels: Dictionary = {}
var world_map: Dictionary = {}
var maps: Dictionary = {}
var combat: Dictionary = {}
var enemies: Array = []
var skill_trees: Dictionary = {}

func _ready() -> void:
	balance = _json("res://data/balance.json")
	classes = _json("res://data/classes.json")
	rivals = _json("res://data/rivals.json")
	roster = _json("res://data/roster.json")
	dialogue = _json("res://data/dialogue.json")
	ui = _json("res://data/ui.json")
	lines = _json("res://data/lines.json")
	ghoul = _json("res://data/ghoul.json")
	page = _json("res://data/pages.json")
	actors = _json("res://data/actors.json")
	wheels = _json("res://data/wheels.json")
	world_map = _json("res://data/world_map.json")
	combat = _json("res://data/combat.json")
	enemies = _json("res://data/enemies.json")
	skill_trees = _json("res://data/skill_trees.json")
	for id in ["brindle", "south_road"]:
		var text := FileAccess.get_file_as_string("res://data/%s.map" % id).strip_edges()
		var rows: Array = []
		for row in text.split("\n"):
			if row != "":
				rows.append(row)
		maps[id] = rows


func _json(path: String):
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	if data == null:
		push_error("Bad JSON " + path)
		return {}
	return data


func t(key: String) -> String:
	return str(ui.get(key, key))


func line(path: String) -> String:
	var cur = lines
	for part in path.split("."):
		if typeof(cur) == TYPE_DICTIONARY:
			cur = cur.get(part, "")
		elif typeof(cur) == TYPE_ARRAY:
			cur = cur[int(part)]
		else:
			return ""
	return str(cur)


func class_def(id: String) -> Dictionary:
	for c in classes:
		if str(c.get("id", "")) == id:
			return c
	return {}


func rival_for(id: String) -> Dictionary:
	for r in rivals:
		if str(r.get("class", "")) == id:
			return r
	return {}


func ghoul_lines() -> Array:
	return ghoul.get("lines", [])


func map_rows(id: String) -> Array:
	return maps.get(id, [])


func symbol(map_id: String, x: int, y: int) -> String:
	var rows: Array = map_rows(map_id)
	if y < 0 or y >= rows.size():
		return "#"
	var row := str(rows[y])
	if x < 0 or x >= row.length():
		return "#"
	return row.substr(x, 1)


func b(key: String, fallback = null):
	if balance.has(key):
		return balance[key]
	return fallback


func bi(key: String) -> int:
	return int(b(key, 0))


func bf(key: String) -> float:
	return float(b(key, 0.0))
