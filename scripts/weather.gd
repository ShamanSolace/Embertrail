extends Node2D

var _sheets: Array = []
var _map_px := Vector2.ZERO


func setup(width_px: float, height_px: float) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 4096
	z_as_relative = false
	_map_px = Vector2(width_px, height_px)
	_sheets.clear()
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/fx/fx_meta.json"))
	if typeof(data) != TYPE_DICTIONARY:
		return
	for id in ["fx_rain_overlay", "fx_mist_overlay"]:
		var spec: Dictionary = data[id]
		var frame: Array = spec["frame"]
		_sheets.append({
			"tex": load("res://assets/approved/fx/%s.png" % id),
			"fw": int(frame[0]),
			"fh": int(frame[1]),
			"frames": int(spec["frames"]),
			"fps": float(spec["fps"]),
			"acc": 0.0,
			"i": 0,
		})
	queue_redraw()


func _process(delta: float) -> void:
	if Settings.still_rain:
		return
	var changed := false
	for sheet in _sheets:
		var acc := float(sheet["acc"]) + delta
		var step := 1.0 / float(sheet["fps"])
		if acc >= step:
			acc = 0.0
			sheet["i"] = (int(sheet["i"]) + 1) % int(sheet["frames"])
			changed = true
		sheet["acc"] = acc
	if changed:
		queue_redraw()


func _draw() -> void:
	for sheet in _sheets:
		var tex: Texture2D = sheet["tex"]
		if tex == null:
			continue
		var fw := int(sheet["fw"])
		var fh := int(sheet["fh"])
		var src := Rect2(int(sheet["i"]) * fw, 0, fw, fh)
		var x := 0
		while x < int(_map_px.x):
			var y := 0
			while y < int(_map_px.y):
				draw_texture_rect_region(tex, Rect2(x, y, fw, fh), src)
				y += fh
			x += fw
