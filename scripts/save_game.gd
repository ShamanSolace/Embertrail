extends Node

const KEY := "ember-trail-one-save"
const PATH := "user://ember-trail-one-save.json"


func has_save() -> bool:
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("localStorage.getItem('%s') || ''" % KEY, true)
		if str(v) != "":
			return true
	return FileAccess.file_exists(PATH)


func save_now() -> bool:
	if Game.battle_open():
		return false
	var text := JSON.stringify(Game.to_dict())
	if OS.has_feature("web"):
		var web = JavaScriptBridge.eval("try { localStorage.setItem('%s', %s); 'ok'; } catch (e) { 'fail'; }" % [KEY, JSON.stringify(text)], true)
		if str(web) != "ok":
			return false
	return _swap_in(text)


func _swap_in(text: String) -> bool:
	var tmp := "user://ember-trail-one-save.json.tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	var dir := DirAccess.open("user://")
	if dir == null:
		return false
	var dest := "ember-trail-one-save.json"
	var bak := "ember-trail-one-save.json.bak"
	if FileAccess.file_exists(PATH):
		dir.remove(bak)
		if dir.rename(dest, bak) != OK:
			return false
	if dir.rename("ember-trail-one-save.json.tmp", dest) != OK:
		if FileAccess.file_exists("user://" + bak):
			dir.rename(bak, dest)
		return false
	dir.remove(bak)
	return true


func load_now() -> bool:
	var raw := ""
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("localStorage.getItem('%s') || ''" % KEY, true)
		raw = str(v)
	if raw == "":
		if not FileAccess.file_exists(PATH):
			return false
		raw = FileAccess.get_file_as_string(PATH)
	var data = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	Game.from_dict(data)
	return true
