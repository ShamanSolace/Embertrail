extends Node

const PATH := "user://ember-trail-settings.json"
const KEY := "ember-trail-settings"

const VOLUME_WORDS := ["Off", "Faint", "Soft", "Medium", "Loud", "Full"]
const SPEEDS := ["slow", "normal", "fast", "instant"]

var music := 10
var sound := 10
var large_text := false
var still_rain := false
var fullscreen := false
var text_speed := "normal"
var screen_shake := true
var less_motion := false

func _ready() -> void:
	_load()
	_apply()


func set_value(key: String, value) -> void:
	if key == "music":
		music = clampi(int(value), 0, 10)
	elif key == "sound":
		sound = clampi(int(value), 0, 10)
	elif key == "large_text":
		large_text = bool(value)
	elif key == "still_rain":
		still_rain = bool(value)
	elif key == "fullscreen":
		fullscreen = bool(value)
	elif key == "text_speed":
		var speed := str(value)
		if SPEEDS.has(speed):
			text_speed = speed
	elif key == "screen_shake":
		screen_shake = bool(value)
	elif key == "less_motion":
		less_motion = bool(value)
		if less_motion:
			screen_shake = false
			still_rain = true
	_apply()
	if not _write():
		push_warning("Settings could not be written. They still apply for this session.")


func label_bonus() -> int:
	return 2 if large_text else 0


func button_bonus() -> int:
	return 1 if large_text else 0


func allows_shake() -> bool:
	return screen_shake and not less_motion


func text_cps() -> float:
	if text_speed == "slow":
		return 25.0
	if text_speed == "fast":
		return 70.0
	if text_speed == "instant":
		return 0.0
	return 40.0


func pause_scale() -> float:
	if text_speed == "slow":
		return 1.25
	if text_speed == "fast":
		return 0.5
	if text_speed == "instant":
		return 0.0
	return 1.0


func volume_pips(value: int) -> int:
	return clampi(int(round(float(value) / 2.0)), 0, 5)


func volume_word(value: int) -> String:
	return VOLUME_WORDS[volume_pips(value)]


func text_speed_word() -> String:
	if text_speed == "slow":
		return "Slow"
	if text_speed == "fast":
		return "Fast"
	if text_speed == "instant":
		return "Instant"
	return "Normal"


func cycle_text_speed(step: int) -> void:
	var at := SPEEDS.find(text_speed)
	if at < 0:
		at = 1
	var nxt := wrapi(at + step, 0, SPEEDS.size())
	set_value("text_speed", SPEEDS[nxt])


func _apply() -> void:
	if not OS.has_feature("mobile"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(mode)
	if has_node("/root/Jukebox"):
		get_node("/root/Jukebox").apply_volumes()


func _load() -> void:
	var raw := ""
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("localStorage.getItem('%s') || ''" % KEY, true)
		raw = str(v)
	if raw == "" and FileAccess.file_exists(PATH):
		raw = FileAccess.get_file_as_string(PATH)
	if raw == "":
		return
	var data = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY:
		return
	music = clampi(int(data.get("music", 10)), 0, 10)
	sound = clampi(int(data.get("sound", 10)), 0, 10)
	large_text = bool(data.get("large_text", false))
	still_rain = bool(data.get("still_rain", false))
	fullscreen = bool(data.get("fullscreen", false))
	var speed := str(data.get("text_speed", "normal"))
	text_speed = speed if SPEEDS.has(speed) else "normal"
	screen_shake = bool(data.get("screen_shake", true))
	less_motion = bool(data.get("less_motion", false))


func _write() -> bool:
	var text := JSON.stringify({
		"version": 1,
		"music": music,
		"sound": sound,
		"large_text": large_text,
		"still_rain": still_rain,
		"fullscreen": fullscreen,
		"text_speed": text_speed,
		"screen_shake": screen_shake,
		"less_motion": less_motion,
	})
	if OS.has_feature("web"):
		var web = JavaScriptBridge.eval("try { localStorage.setItem('%s', %s); 'ok'; } catch (e) { 'fail'; }" % [KEY, JSON.stringify(text)], true)
		if str(web) != "ok":
			return false
	return _swap_file(text)


func _swap_file(text: String) -> bool:
	var tmp := "user://ember-trail-settings.json.tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	var dir := DirAccess.open("user://")
	if dir == null:
		return false
	var dest := "ember-trail-settings.json"
	var bak := "ember-trail-settings.json.bak"
	if FileAccess.file_exists(PATH):
		dir.remove(bak)
		if dir.rename(dest, bak) != OK:
			return false
	if dir.rename("ember-trail-settings.json.tmp", dest) != OK:
		if FileAccess.file_exists("user://" + bak):
			dir.rename(bak, dest)
		return false
	dir.remove(bak)
	return true
