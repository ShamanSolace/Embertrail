extends RefCounted

const SEA := "southern_open_sea"
const AREA_REGION := {
	"brindle": "brindle_hollow",
	"road_north": "route_segment_1",
	"road_camp": "winter_camp",
	"road_cairn": "route_segment_2",
	"road_sign": "route_segment_3",
	"road_ghoul": "ghoul_site",
}
# 4-connected edges of the approved region masks. The Unwritten Sea is listed
# so it can be skipped; nothing in the slice sets that region to a reveal.
const TOUCH := {
	"brindle_hollow": ["graveyard", "river_valleys", "route_segment_1", "southern_gulf"],
	"graveyard": ["brindle_hollow", "rain_flats", "river_valleys", "southern_gulf"],
	"route_segment_1": ["brindle_hollow", "ferry_crossing", "river_valleys", "southern_gulf"],
	"ferry_crossing": ["grey_cape", "river_valleys", "route_segment_1", "route_segment_2", "southern_gulf"],
	"route_segment_2": ["ferry_crossing", "ghoul_site", "grey_cape", "river_valleys", "route_segment_3"],
	"route_segment_3": ["ghoul_site", "grey_cape", "river_valleys", "route_segment_2", "winter_camp"],
	"winter_camp": ["grey_cape", "misty_highlands", "narrow_strait", "river_valleys", "route_segment_3"],
	"ghoul_site": ["grey_cape", "route_segment_2", "route_segment_3", "southern_gulf"],
	"rain_flats": ["graveyard", "north_reach", "northern_strait", "river_valleys"],
	"river_valleys": ["brindle_hollow", "ferry_crossing", "graveyard", "misty_highlands", "north_reach", "rain_flats", "route_segment_1", "route_segment_2", "route_segment_3", "winter_camp"],
	"north_reach": ["misty_highlands", "narrow_strait", "northern_strait", "rain_flats", "river_valleys"],
	"misty_highlands": ["narrow_strait", "north_reach", "river_valleys", "winter_camp"],
	"grey_cape": ["ferry_crossing", "ghoul_site", "narrow_strait", "route_segment_2", "route_segment_3", "southern_gulf", "southern_open_sea", "winter_camp"],
	"east_headlands": ["east_uplands", "narrow_strait", "northern_strait"],
	"east_uplands": ["east_headlands", "east_shores", "narrow_strait"],
	"east_shores": ["east_uplands", "narrow_strait", "southern_gulf", "southern_open_sea"],
	"northern_strait": ["east_headlands", "narrow_strait", "north_reach", "rain_flats"],
	"narrow_strait": ["east_headlands", "east_shores", "east_uplands", "grey_cape", "misty_highlands", "north_reach", "northern_strait", "southern_gulf", "winter_camp"],
	"southern_gulf": ["brindle_hollow", "east_shores", "ferry_crossing", "ghoul_site", "graveyard", "grey_cape", "narrow_strait", "route_segment_1", "southern_open_sea"],
	"southern_open_sea": ["east_shores", "grey_cape", "southern_gulf"],
}

var _ready := false
var unfitted_labels: Array = []
var wrap_log: Array = []
var _meta: Dictionary = {}
var _atlas: Dictionary = {}
var _layers: Dictionary = {}
var _masks: Dictionary = {}


func compose(game) -> Image:
	_ensure()
	var st := states(game)
	var rank := "unexplored"
	for slug in st.keys():
		if str(st[slug]) == "visited":
			rank = "visited"
			break
		if str(st[slug]) == "glimpsed":
			rank = "glimpsed"
	var out: Image = (_layers[rank] as Image).duplicate()
	for slug in st.keys():
		var want := str(st[slug])
		if want == rank:
			continue
		out.blit_rect_mask(_layers[want], _masks[slug], Rect2i(0, 0, 960, 540), Vector2i.ZERO)
	var base := out.duplicate()
	_restore_spilled_names(out, st)
	_seat_labels(out, base, st)
	return out


func _label_ink(c: Color) -> bool:
	return int(round(c.r * 255.0)) == 226 and int(round(c.g * 255.0)) == 201 and int(round(c.b * 255.0)) == 146


func _label_outline(c: Color) -> bool:
	return int(round(c.r * 255.0)) == 11 and int(round(c.g * 255.0)) == 15 and int(round(c.b * 255.0)) == 26


func _owner_at(x: int, y: int) -> String:
	for raw in _meta.get("regions", []):
		var bb: Array = raw.get("bbox", [0, 0, 0, 0])
		var x0 := int(bb[0])
		var y0 := int(bb[1])
		if x < x0 or y < y0 or x >= x0 + int(bb[2]) or y >= y0 + int(bb[3]):
			continue
		var mask: Image = _masks[str(raw.get("slug", ""))]
		if mask.get_pixel(x, y).a > 0.5:
			return str(raw.get("slug", ""))
	return ""


# The baked names sit a few pixels past their region mask. Copy those letters
# from the colour layer when the region is walked, so a neighbour still in ink
# does not cut the last letters off.
func _restore_spilled_names(out: Image, st: Dictionary) -> void:
	var src: Image = _layers["visited"]
	var seen := {}
	var q: Array = []
	for raw in _meta.get("regions", []):
		var slug := str(raw.get("slug", ""))
		if str(st.get(slug, "")) != "visited":
			continue
		var mask: Image = _masks[slug]
		var bb: Array = raw.get("bbox", [0, 0, 0, 0])
		var x0 := int(bb[0])
		var y0 := int(bb[1])
		var x1 := x0 + int(bb[2])
		var y1 := y0 + int(bb[3])
		for y in range(y0, y1):
			for x in range(x0, x1):
				if mask.get_pixel(x, y).a < 0.5:
					continue
				if not _label_ink(src.get_pixel(x, y)):
					continue
				var key := y * 960 + x
				if seen.has(key):
					continue
				seen[key] = true
				q.append(Vector2i(x, y))
	var head := 0
	while head < q.size():
		var p: Vector2i = q[head]
		head += 1
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var nx := p.x + dx
				var ny := p.y + dy
				if nx < 0 or ny < 0 or nx >= 960 or ny >= 540:
					continue
				var key2 := ny * 960 + nx
				if seen.has(key2):
					continue
				if not _letter_pixel(src, nx, ny):
					continue
				seen[key2] = true
				q.append(Vector2i(nx, ny))
				var owner := _owner_at(nx, ny)
				if owner != "" and str(st.get(owner, "")) != "visited":
					out.set_pixel(nx, ny, src.get_pixel(nx, ny))


func midword_wrap() -> bool:
	for raw in wrap_log:
		var item: Dictionary = raw
		if bool(item.get("midword", false)):
			return true
	return false


func _seat_labels(out: Image, base: Image, st: Dictionary) -> void:
	unfitted_labels = []
	wrap_log = []
	var src: Image = _layers["visited"]
	for raw in _meta.get("regions", []):
		var slug := str(raw.get("slug", ""))
		if str(st.get(slug, "")) != "visited":
			continue
		var mask: Image = _masks[slug]
		var lines := _label_lines(src, mask, raw.get("bbox", [0, 0, 0, 0]))
		for line in lines:
			var pix: Array = line
			if _label_fits(pix, mask, 0, 0, 2):
				continue
			var placed := _place_label(out, base, src, mask, pix, str(raw.get("name", slug)))
			if not placed:
				unfitted_labels.append(str(raw.get("name", slug)))


func _label_lines(src: Image, mask: Image, bb: Array) -> Array:
	var seen := {}
	var comps: Array = []
	var x0 := int(bb[0])
	var y0 := int(bb[1])
	var x1 := x0 + int(bb[2])
	var y1 := y0 + int(bb[3])
	for y in range(y0, y1):
		for x in range(x0, x1):
			var key := y * 960 + x
			if seen.has(key):
				continue
			if mask.get_pixel(x, y).a < 0.5 or not _label_ink(src.get_pixel(x, y)):
				continue
			var pix: Array = []
			var q: Array = [Vector2i(x, y)]
			seen[key] = true
			var head := 0
			while head < q.size():
				var p: Vector2i = q[head]
				head += 1
				pix.append(p)
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var nx := p.x + dx
						var ny := p.y + dy
						if nx < 0 or ny < 0 or nx >= 960 or ny >= 540:
							continue
						var key2 := ny * 960 + nx
						if seen.has(key2) or not _letter_pixel(src, nx, ny):
							continue
						seen[key2] = true
						q.append(Vector2i(nx, ny))
			var inside := 0
			for raw_p in pix:
				var at := raw_p as Vector2i
				if mask.get_pixel(at.x, at.y).a > 0.5:
					inside += 1
			if inside * 2 >= pix.size():
				comps.append(pix)
	comps.sort_custom(func(a, b): return _line_top(a) < _line_top(b))
	var lines: Array = []
	for pix in comps:
		var top := _line_top(pix)
		var bot := _line_bot(pix)
		var joined := false
		for i in lines.size():
			var line: Array = lines[i]
			if top <= _line_bot(line) + 2 and bot >= _line_top(line) - 2:
				line.append_array(pix)
				lines[i] = line
				joined = true
				break
		if not joined:
			lines.append(pix)
	return lines


func _line_top(pix: Array) -> int:
	var y := 9999
	for p in pix:
		y = mini(y, (p as Vector2i).y)
	return y


func _line_bot(pix: Array) -> int:
	var y := 0
	for p in pix:
		y = maxi(y, (p as Vector2i).y)
	return y


func _label_fits(pix: Array, mask: Image, dx: int, dy: int, pad: int) -> bool:
	for raw in pix:
		var p := raw as Vector2i
		var x := p.x + dx
		var y := p.y + dy
		if x < 0 or y < 0 or x >= 960 or y >= 540:
			return false
		if mask.get_pixel(x, y).a <= 0.5:
			return false
		for k in range(1, pad + 1):
			if not _mask_at(mask, x + k, y) or not _mask_at(mask, x - k, y) or not _mask_at(mask, x, y + k) or not _mask_at(mask, x, y - k):
				return false
	return true


func _mask_at(mask: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= 960 or y >= 540:
		return false
	return mask.get_pixel(x, y).a > 0.5


func _place_label(out: Image, base: Image, src: Image, mask: Image, pix: Array, label_name := "") -> bool:
	var shift := _find_shift(pix, mask)
	var wrap := false
	var split := 0
	var drop := 0
	var left := 0
	if shift == Vector2i(9999, 9999):
		var plan: Array = _find_wrap(pix, mask)
		if plan.is_empty():
			return _widen_label(out, base, src, mask, pix, label_name)
		wrap = true
		split = int(plan[0])
		drop = int(plan[1])
		left = int(plan[2])
		wrap_log.append({
			"name": label_name,
			"split": split,
			"midword": _split_midword(pix, split),
		})
	else:
		left = shift.x
		drop = shift.y
	for raw in pix:
		var p := raw as Vector2i
		if mask.get_pixel(p.x, p.y).a > 0.5:
			out.set_pixel(p.x, p.y, _ground_near(src, p.x, p.y))
		else:
			out.set_pixel(p.x, p.y, base.get_pixel(p.x, p.y))
	for raw in pix:
		var p := raw as Vector2i
		var nx := p.x
		var ny := p.y
		if wrap:
			if p.x >= split:
				nx = p.x - split + left
				ny = p.y + drop
		else:
			nx = p.x + left
			ny = p.y + drop
		if _mask_at(mask, nx, ny):
			out.set_pixel(nx, ny, src.get_pixel(p.x, p.y))
	return true


func _find_shift(pix: Array, mask: Image) -> Vector2i:
	for dist in range(0, 18):
		for dy in range(-dist, dist + 1):
			for dx in range(-dist, dist + 1):
				if maxi(absi(dx), absi(dy)) != dist:
					continue
				if _label_fits(pix, mask, dx, dy, 2):
					return Vector2i(dx, dy)
	return Vector2i(9999, 9999)


func _find_wrap(pix: Array, mask: Image) -> Array:
	var bounds := _pix_bounds(pix)
	var min_x := int(bounds.x)
	var max_y := int(bounds.w)
	var min_y := int(bounds.y)
	var height := max_y - min_y + 1
	for split in _word_splits(pix):
		var drop := height + 1
		if _wrap_fits(pix, mask, split, drop, min_x + 2):
			return [split, drop, min_x + 2]
		if _wrap_fits(pix, mask, split, drop, min_x):
			return [split, drop, min_x]
	return []


func _pix_bounds(pix: Array) -> Vector4:
	var min_x := 9999
	var max_x := 0
	var min_y := 9999
	var max_y := 0
	for raw in pix:
		var p := raw as Vector2i
		min_x = mini(min_x, p.x)
		max_x = maxi(max_x, p.x)
		min_y = mini(min_y, p.y)
		max_y = maxi(max_y, p.y)
	return Vector4(min_x, min_y, max_x, max_y)


func _word_splits(pix: Array) -> Array:
	var bounds := _pix_bounds(pix)
	var min_x := int(bounds.x)
	var max_x := int(bounds.z)
	var ink := {}
	for raw in pix:
		ink[(raw as Vector2i).x] = true
	var gaps: Array = []
	var run := 0
	for x in range(min_x, max_x + 1):
		if ink.has(x):
			if run >= 2:
				gaps.append(x)
			run = 0
		else:
			run += 1
	return gaps


func _split_midword(pix: Array, split: int) -> bool:
	var before := false
	var at := false
	for raw in pix:
		var x := (raw as Vector2i).x
		if x == split - 1:
			before = true
		elif x == split:
			at = true
	return before and at


func _widen_label(out: Image, base: Image, src: Image, mask: Image, pix: Array, label_name: String) -> bool:
	for pad in [1, 0]:
		var shift := _find_shift_pad(pix, mask, pad)
		if shift != Vector2i(9999, 9999):
			_stamp_shift(out, base, src, mask, pix, shift.x, shift.y)
			wrap_log.append({"name": label_name, "split": -1, "midword": false, "widened": true})
			return true
	var bounds := _pix_bounds(pix)
	var min_x := int(bounds.x)
	var min_y := int(bounds.y)
	var src_w := int(bounds.z) - min_x + 1
	var src_h := int(bounds.w) - min_y + 1
	if src_w < 2 or src_h < 2:
		return false
	var mask_box := _mask_bounds(mask)
	if mask_box == Rect2i():
		return false
	var dest_w := maxi(8, mask_box.size.x - 4)
	var dest_h := src_h
	if dest_h + 4 > mask_box.size.y:
		dest_h = maxi(6, mask_box.size.y - 4)
	var origin := Vector2i(mask_box.position.x + 2, mask_box.position.y + 2)
	if not _scaled_fits(mask, origin, dest_w, dest_h):
		origin = Vector2i(mask_box.position.x + 1, mask_box.position.y + 1)
		if not _scaled_fits(mask, origin, dest_w, dest_h):
			return false
	_clear_label(out, base, src, mask, pix)
	for dy in dest_h:
		for dx in dest_w:
			var sx := min_x + mini(src_w - 1, int(float(dx) * float(src_w) / float(dest_w)))
			var sy := min_y + mini(src_h - 1, int(float(dy) * float(src_h) / float(dest_h)))
			if not _letter_pixel(src, sx, sy):
				continue
			var nx := origin.x + dx
			var ny := origin.y + dy
			if _mask_at(mask, nx, ny):
				out.set_pixel(nx, ny, src.get_pixel(sx, sy))
	wrap_log.append({"name": label_name, "split": -1, "midword": false, "widened": true})
	return true


func _find_shift_pad(pix: Array, mask: Image, pad: int) -> Vector2i:
	for dist in range(0, 24):
		for dy in range(-dist, dist + 1):
			for dx in range(-dist, dist + 1):
				if maxi(absi(dx), absi(dy)) != dist:
					continue
				if _label_fits(pix, mask, dx, dy, pad):
					return Vector2i(dx, dy)
	return Vector2i(9999, 9999)


func _stamp_shift(out: Image, base: Image, src: Image, mask: Image, pix: Array, left: int, drop: int) -> void:
	_clear_label(out, base, src, mask, pix)
	for raw in pix:
		var p := raw as Vector2i
		var nx := p.x + left
		var ny := p.y + drop
		if _mask_at(mask, nx, ny):
			out.set_pixel(nx, ny, src.get_pixel(p.x, p.y))


func _clear_label(out: Image, base: Image, src: Image, mask: Image, pix: Array) -> void:
	for raw in pix:
		var p := raw as Vector2i
		if mask.get_pixel(p.x, p.y).a > 0.5:
			out.set_pixel(p.x, p.y, _ground_near(src, p.x, p.y))
		else:
			out.set_pixel(p.x, p.y, base.get_pixel(p.x, p.y))


func _mask_bounds(mask: Image) -> Rect2i:
	var min_x := 9999
	var min_y := 9999
	var max_x := 0
	var max_y := 0
	var any := false
	for y in mask.get_height():
		for x in mask.get_width():
			if mask.get_pixel(x, y).a <= 0.5:
				continue
			any = true
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
	if not any:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _scaled_fits(mask: Image, origin: Vector2i, w: int, h: int) -> bool:
	if origin.x < 1 or origin.y < 1:
		return false
	if origin.x + w >= 959 or origin.y + h >= 539:
		return false
	for dy in [0, h - 1]:
		for dx in [0, w - 1]:
			if not _mask_at(mask, origin.x + dx, origin.y + dy):
				return false
	return true


func _wrap_fits(pix: Array, mask: Image, split: int, drop: int, left: int) -> bool:
	for raw in pix:
		var p := raw as Vector2i
		var x := p.x
		var y := p.y
		if p.x >= split:
			x = p.x - split + left
			y = p.y + drop
		if not _mask_at(mask, x, y):
			return false
		if not _mask_at(mask, x + 1, y) or not _mask_at(mask, x - 1, y) or not _mask_at(mask, x, y + 1) or not _mask_at(mask, x, y - 1):
			return false
	return true


func _ground_near(src: Image, x: int, y: int) -> Color:
	for r in range(2, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var nx := x + dx
				var ny := y + dy
				if nx < 0 or ny < 0 or nx >= 960 or ny >= 540:
					continue
				if not _letter_pixel(src, nx, ny):
					return src.get_pixel(nx, ny)
	return src.get_pixel(x, y)


func _letter_pixel(src: Image, x: int, y: int) -> bool:
	var c := src.get_pixel(x, y)
	if _label_ink(c):
		return true
	if not _label_outline(c):
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var nx := x + dx
			var ny := y + dy
			if nx < 0 or ny < 0 or nx >= 960 or ny >= 540:
				continue
			if _label_ink(src.get_pixel(nx, ny)):
				return true
	return false


func states(game) -> Dictionary:
	_ensure()
	var out := {}
	for raw in _meta.get("regions", []):
		out[str(raw.get("slug", ""))] = "unexplored"
	for area_id in AREA_REGION.keys():
		var slug := str(AREA_REGION[area_id])
		var walked := str(game.explored_areas.get(area_id, ""))
		if walked == "visited":
			out[slug] = "visited"
		elif walked == "rough" and str(out.get(slug, "")) != "visited":
			out[slug] = "glimpsed"
	var visited: Array = []
	for slug in out.keys():
		if str(out[slug]) == "visited":
			visited.append(slug)
	for slug in visited:
		for n in TOUCH.get(slug, []):
			var nid := str(n)
			if nid == SEA:
				continue
			if str(out.get(nid, "")) == "unexplored":
				out[nid] = "glimpsed"
	out[SEA] = "unexplored"
	return out


func known_lines(game) -> Array:
	_ensure()
	var st := states(game)
	var lines: Array = []
	for raw in _meta.get("regions", []):
		var slug := str(raw.get("slug", ""))
		if slug == SEA:
			continue
		var walked := str(st.get(slug, "unexplored"))
		if walked == "unexplored":
			continue
		if bool(raw.get("draft_name", false)):
			continue
		var word := "visited" if walked == "visited" else "glimpsed"
		lines.append({"slug": slug, "line": "%s, %s" % [_region_title(raw as Dictionary), word]})
	return lines


func _region_title(raw: Dictionary) -> String:
	if str(raw.get("slug", "")) == "ferry_crossing":
		return "Ferry crossing"
	return str(raw.get("name", str(raw.get("slug", ""))))


func focus(game) -> Vector2:
	_ensure()
	if str(game.map_id) == "brindle":
		return _town_stand(game)
	return _road_stand(float(game.pos.y))


func _town_stand(game) -> Vector2:
	var base := Vector2(150, 372)
	var dx := clampf((float(game.pos.x) - 10.0) * 1.5, -24.0, 24.0)
	var dy := clampf((float(game.pos.y) - 14.0) * 1.5, -18.0, 18.0)
	return base + Vector2(dx, dy)


func _road_stand(y: float) -> Vector2:
	var ys: Array = [0.0, 6.0, 15.0, 23.0, 31.0, 40.0, 44.0]
	var at: Array = [
		Vector2(150, 372),
		Vector2(214, 362),
		Vector2(354, 290),
		Vector2(300, 354),
		Vector2(334, 324),
		Vector2(334, 406),
		Vector2(350, 414),
	]
	if y <= float(ys[0]):
		return at[0]
	for i in range(1, ys.size()):
		if y <= float(ys[i]):
			var span := float(ys[i]) - float(ys[i - 1])
			var t := 0.0 if span <= 0.0 else (y - float(ys[i - 1])) / span
			return (at[i - 1] as Vector2).lerp(at[i], t)
	return at[at.size() - 1]


func marks(game) -> Array:
	_ensure()
	var st := states(game)
	var here := _current_region(game)
	var out: Array = []
	for raw in _meta.get("landmarks", []):
		if bool(raw.get("draft_name", false)):
			continue
		var slug := str(raw.get("region", ""))
		var walked := str(st.get(slug, "unexplored"))
		if walked == "unexplored":
			continue
		var pos: Array = raw.get("pos", [0, 0])
		var at := Vector2(float(pos[0]), float(pos[1]))
		var key := str(raw.get("mark", "visited"))
		if key == "cache_found" and walked == "glimpsed":
			key = "cache_unfound"
		var open_mission := _open_mission(game, str(raw.get("id", "")), walked)
		if open_mission:
			out.append(_mark(at, "mission_objective_pulse_0", true))
		else:
			out.append(_mark(at, key, false))
	if here != "" and str(st.get(here, "")) == "visited":
		out.append(_mark(focus(game), "arrived", false))
	return out


func _open_mission(game, landmark_id: String, walked: String) -> bool:
	if walked == "unexplored":
		return false
	var mark_id := ""
	if landmark_id == "brindle_hollow":
		mark_id = "brindle_hollow"
	elif landmark_id == "winter_camp":
		mark_id = "camp"
	elif landmark_id == "ghoul_site":
		mark_id = "edrun"
	else:
		return false
	return str(game.explored_marks.get(mark_id, "")) != "visited"


func _current_region(game) -> String:
	if str(game.map_id) == "brindle":
		return "brindle_hollow"
	var y := int(game.pos.y)
	if y <= 11:
		return "route_segment_1"
	if y <= 18:
		return "winter_camp"
	if y <= 27:
		return "route_segment_2"
	if y <= 35:
		return "route_segment_3"
	return "ghoul_site"


func _mark(at: Vector2, key: String, pulse: bool) -> Dictionary:
	var spec: Dictionary = _atlas.get(key, {})
	var piv: Array = spec.get("pivot", [8, 8])
	return {
		"x": at.x,
		"y": at.y,
		"sx": int(spec.get("x", 0)),
		"sy": int(spec.get("y", 0)),
		"w": int(spec.get("w", 16)),
		"h": int(spec.get("h", 16)),
		"px": int(piv[0]),
		"py": int(piv[1]),
		"pulse": pulse,
		"key": "mission_objective" if pulse else key,
	}


func _ensure() -> void:
	if _ready:
		return
	_meta = _json("res://assets/approved/map/world_map_regions.json")
	var atlas_file := _json("res://assets/approved/map/map_marks.atlas.json")
	_atlas = atlas_file.get("regions", {})
	_layers = {
		"unexplored": _image("res://assets/approved/map/world_map_unexplored.png"),
		"glimpsed": _image("res://assets/approved/map/world_map_glimpsed.png"),
		"visited": _image("res://assets/approved/map/world_map_visited.png"),
	}
	for raw in _meta.get("regions", []):
		var slug := str(raw.get("slug", ""))
		_masks[slug] = _image("res://assets/approved/map/regions/region_%s.png" % slug)
	_ready = true


func _json(path: String) -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if typeof(data) == TYPE_DICTIONARY else {}


func _image(path: String) -> Image:
	var tex := load(path) as Texture2D
	var img := tex.get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img
