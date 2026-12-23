extends Node

var bed: AudioStreamPlayer
var jingle: AudioStreamPlayer
var ui_player: AudioStreamPlayer
var blip_player: AudioStreamPlayer
var _blip_npc: AudioStream
var _blip_player: AudioStream
var _ui: Dictionary = {}
var _bed_base := -22.0
var _ducked := false
var _bed_name := ""


func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_bus("UI")
	_ensure_bus("Blip")
	bed = AudioStreamPlayer.new()
	jingle = AudioStreamPlayer.new()
	bed.bus = "Music"
	jingle.bus = "SFX"
	add_child(bed)
	add_child(jingle)
	jingle.finished.connect(_on_jingle_finished)
	_blip_npc = load("res://assets/audio/ui/typewriter_blip_npc.ogg")
	_blip_player = load("res://assets/audio/ui/typewriter_blip_player.ogg")
	for cue in ["menu_move", "menu_confirm", "menu_back", "menu_error", "menu_open", "menu_close", "tab_switch", "condition_gained", "save_game", "camp_choice_confirm"]:
		_ui[cue] = load("res://assets/audio/ui/%s.ogg" % cue)
	ui_player = _poly_player("UI", 6)
	blip_player = _poly_player("Blip", 2)
	apply_volumes()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _poly_player(bus_name: String, voices: int) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	var poly := AudioStreamPolyphonic.new()
	poly.polyphony = voices
	player.stream = poly
	add_child(player)
	player.play()
	return player


func play_bed(which: String) -> void:
	if which == _bed_name and bed.playing:
		return
	_bed_name = which
	var stream = load("res://assets/audio/%s_bed.wav" % which)
	if stream == null:
		return
	stream = stream.duplicate()
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	bed.stream = stream
	_bed_base = -22.0 if which == "town" else -16.0
	_ducked = false
	apply_volumes()
	bed.play()


func play_song(song_id: String, grade: String) -> void:
	var name := song_id
	if song_id == "a_name" and grade == "rewrite":
		name = "a_name_twisted"
	var stream = load("res://assets/audio/%s.wav" % name)
	if stream == null:
		return
	jingle.stream = stream
	_ducked = true
	apply_volumes()
	jingle.play()


func blip(pitch := 1.0, kind := "npc") -> void:
	var stream: AudioStream = _blip_player if kind == "party" else _blip_npc
	if stream == null or blip_player == null:
		return
	if not blip_player.playing:
		blip_player.play()
	var playback := blip_player.get_stream_playback()
	if playback == null or not (playback is AudioStreamPlaybackPolyphonic):
		return
	(playback as AudioStreamPlaybackPolyphonic).play_stream(stream, 0.0, 0.0, clampf(pitch, 0.8, 1.25))


func ui(cue: String) -> void:
	var stream: AudioStream = _ui.get(cue)
	if stream == null or ui_player == null:
		return
	if not ui_player.playing:
		ui_player.play()
	var playback := ui_player.get_stream_playback()
	if playback == null or not (playback is AudioStreamPlaybackPolyphonic):
		return
	(playback as AudioStreamPlaybackPolyphonic).play_stream(stream, 0.0, 0.0, 1.0)


func _on_jingle_finished() -> void:
	_ducked = false
	if _bed_name == "":
		return
	apply_volumes()


func apply_volumes() -> void:
	if bed == null or jingle == null:
		return
	var music := 10
	var sound := 10
	if has_node("/root/Settings"):
		music = int(get_node("/root/Settings").music)
		sound = int(get_node("/root/Settings").sound)
	var music_off := -80.0 if music <= 0 else linear_to_db(float(music) / 10.0)
	var sound_db := -80.0 if sound <= 0 else linear_to_db(float(sound) / 10.0)
	if music <= 0:
		bed.volume_db = -80.0
	elif _ducked:
		bed.volume_db = -28.0 + music_off
	else:
		bed.volume_db = _bed_base + music_off
	jingle.volume_db = sound_db
	if ui_player != null:
		ui_player.volume_db = sound_db
	if blip_player != null:
		blip_player.volume_db = sound_db
