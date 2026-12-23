extends RefCounted

const FW := 32
const FH := 48
const COLS := 4
const ROWS := 4
const _HIDE := ["wool_hood", "fur_lined_hood", "clergy_coif"]
const _AVOID := {
	"grey_bun": ["knit_cap", "child_knit", "leather_cap", "wide_brim_hat"],
}
const _CHILD := ["child_knit", "child_tunic", "toy_carving"]
const _FACING := ["down", "left", "right", "up"]

static var _meta: Dictionary = {}
static var _images: Dictionary = {}


static func composite(person: Dictionary) -> Image:
	_ensure_meta()
	var body := _clean(str(person.get("body", "average")))
	if body == "":
		body = "average"
	var hair := _clean(str(person.get("hair", "")))
	var hood := _clean(str(person.get("hood", "")))
	var garment := _clean(str(person.get("garment", "")))
	var accessory := _clean(str(person.get("accessory", "")))
	var carried := _clean(str(person.get("carried", "")))
	if carried == "song_drum":
		carried = ""
	if body != "small":
		if _CHILD.has(hood):
			hood = ""
		if _CHILD.has(garment):
			garment = ""
		if _CHILD.has(carried):
			carried = ""
	if hair == "grey_bun" and _AVOID["grey_bun"].has(hood):
		hood = ""
	if _HIDE.has(hood):
		hair = ""
	var sheet := Image.create(COLS * FW, ROWS * FH, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	var body_img := _image("body_" + body)
	var hair_img := _fitted("hair_" + hair, body) if hair != "" else null
	var hood_img := _fitted("headwear_" + hood, body) if hood != "" else null
	var coat_img := _fitted("outer_garment_" + garment, body) if garment != "" else null
	var extra_img := _fitted("accessory_" + accessory, body) if accessory != "" else null
	var carry_img := _image("carried_item_" + carried) if carried != "" else null
	var behind: Array = []
	if carried != "" and _meta.get("parts", {}).has("carried_item_" + carried):
		behind = _meta["parts"]["carried_item_" + carried].get("behind_body_rows", [])
	for row in ROWS:
		var facing: String = _FACING[row]
		var carry_back := carry_img != null and behind.has(facing)
		var shift: Array = _carry_shift(body, facing)
		for col in COLS:
			var dest := Vector2i(col * FW, row * FH)
			if carry_back:
				_stamp_cell(sheet, carry_img, col, row, dest, int(shift[0]), int(shift[1]))
			_stamp_cell(sheet, body_img, col, row, dest, 0, 0)
			if coat_img != null:
				_stamp_cell(sheet, coat_img, col, row, dest, 0, 0)
			if hair_img != null:
				_stamp_cell(sheet, hair_img, col, row, dest, 0, 0)
			if hood_img != null:
				_stamp_cell(sheet, hood_img, col, row, dest, 0, 0)
			if extra_img != null:
				_stamp_cell(sheet, extra_img, col, row, dest, 0, 0)
			if carry_img != null and not carry_back:
				_stamp_cell(sheet, carry_img, col, row, dest, int(shift[0]), int(shift[1]))
	return sheet


static func _carry_shift(body: String, facing: String) -> Array:
	var table: Dictionary = _meta.get("carry_offset_px", {})
	var row: Dictionary = table.get(body, {})
	var pair: Array = row.get(facing, [0, 0])
	if pair.size() < 2:
		return [0, 0]
	return [int(pair[0]), int(pair[1])]


static func _stamp_cell(dst: Image, src: Image, col: int, row: int, dest: Vector2i, dx: int, dy: int) -> void:
	if src == null:
		return
	var from := Rect2i(col * FW, row * FH, FW, FH)
	for y in FH:
		var sy := y - dy
		if sy < 0 or sy >= FH:
			continue
		for x in FW:
			var sx := x - dx
			if sx < 0 or sx >= FW:
				continue
			var px := src.get_pixel(from.position.x + sx, from.position.y + sy)
			if px.a < 0.5:
				continue
			dst.set_pixel(dest.x + x, dest.y + y, px)


static func _fitted(file: String, body: String) -> Image:
	var key := file + "|" + body
	if _images.has(key):
		return _images[key]
	var src := _image(file)
	var out := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for row in ROWS:
		for col in COLS:
			var cell := Image.create(FW, FH, false, Image.FORMAT_RGBA8)
			cell.blit_rect(src, Rect2i(col * FW, row * FH, FW, FH), Vector2i.ZERO)
			cell = _fit_cell(cell, body)
			out.blit_rect(cell, Rect2i(0, 0, FW, FH), Vector2i(col * FW, row * FH))
	_images[key] = out
	return out


static func _fit_cell(src: Image, body: String) -> Image:
	match body:
		"stooped":
			return _delete_rows(_insert_rows(src, 2), 34, 2)
		"broad":
			return _widen(src)
		"sturdy":
			return _delete_rows(_insert_rows(_widen(src), 1), 38, 1)
		"slight":
			return _narrow(src)
		"lean":
			return _dup_row(_delete_rows(_narrow(src), 0, 1), 37)
		"tall":
			var tall := _dup_row(_delete_rows(src, 0, 1), 37)
			tall = _dup_row(_delete_rows(tall, 0, 1), 26)
			return _dup_row(_delete_rows(tall, 0, 1), 36)
		"small":
			var grown := _insert_rows(src, 8)
			grown = _delete_rows(grown, 37, 4)
			grown = _delete_rows(grown, 24, 4)
			return _narrow(grown)
		_:
			return src


static func _widen(src: Image) -> Image:
	var out := _blank()
	for y in FH:
		for x in 15:
			out.set_pixel(x, y, src.get_pixel(x + 1, y))
		out.set_pixel(15, y, src.get_pixel(15, y))
		out.set_pixel(16, y, src.get_pixel(16, y))
		out.set_pixel(17, y, src.get_pixel(16, y))
		for x in range(18, FW):
			out.set_pixel(x, y, src.get_pixel(x - 1, y))
	return out


static func _narrow(src: Image) -> Image:
	var out := _blank()
	for y in FH:
		for x in 16:
			out.set_pixel(x, y, src.get_pixel(x, y))
		for x in range(16, FW - 1):
			out.set_pixel(x, y, src.get_pixel(x + 1, y))
	return out


static func _insert_rows(src: Image, n: int) -> Image:
	var out := Image.create(FW, FH + n, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	out.blit_rect(src, Rect2i(0, 0, FW, FH), Vector2i(0, n))
	return out


static func _delete_rows(src: Image, start: int, count: int) -> Image:
	var out := Image.create(FW, src.get_height() - count, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	if start > 0:
		out.blit_rect(src, Rect2i(0, 0, FW, start), Vector2i.ZERO)
	var tail := src.get_height() - (start + count)
	if tail > 0:
		out.blit_rect(src, Rect2i(0, start + count, FW, tail), Vector2i(0, start))
	return out


static func _dup_row(src: Image, row: int) -> Image:
	var out := Image.create(FW, src.get_height() + 1, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var at := clampi(row, 0, src.get_height() - 1)
	if at + 1 > 0:
		out.blit_rect(src, Rect2i(0, 0, FW, at + 1), Vector2i.ZERO)
	out.blit_rect(src, Rect2i(0, at, FW, 1), Vector2i(0, at + 1))
	var tail := src.get_height() - (at + 1)
	if tail > 0:
		out.blit_rect(src, Rect2i(0, at + 1, FW, tail), Vector2i(0, at + 2))
	return out


static func _blank() -> Image:
	var out := Image.create(FW, FH, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	return out


static func _image(file: String) -> Image:
	if file.ends_with("_") or file.ends_with("_song_drum"):
		return _blank_sheet()
	if _images.has(file):
		return _images[file]
	var path := "res://assets/approved/sprites/npc_parts/%s.png" % file
	if not ResourceLoader.exists(path):
		var empty := _blank_sheet()
		_images[file] = empty
		return empty
	var tex := load(path) as Texture2D
	var img := tex.get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_images[file] = img
	return img


static func _blank_sheet() -> Image:
	var out := Image.create(COLS * FW, ROWS * FH, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	return out


static func _clean(id: String) -> String:
	var name := id.strip_edges()
	if name == "song_drum" or name.ends_with("song_drum"):
		return ""
	return name


static func _ensure_meta() -> void:
	if not _meta.is_empty():
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/sprites/npc_parts/parts_meta.json"))
	if typeof(data) == TYPE_DICTIONARY:
		_meta = data
