extends Node

var fails: PackedStringArray = []


func _ready() -> void:
	_classes()
	_songs()
	_hoard_versus_sigil()
	_conditions()
	_window_and_ghoul()
	_xp()
	_copy_and_canon()
	_art()
	_populace()
	_save()
	_maps()
	_road_book()
	_duel()
	_polish()
	_run7()
	_run8()
	_run9()
	await _run10()
	_run11()
	_run13()
	_run14()
	_run15()
	_run16()
	_odds()
	_run20()
	if fails.is_empty():
		print("SIM_OK")
		get_tree().quit(0)
	else:
		for f in fails:
			print("SIM_FAIL ", f)
		get_tree().quit(1)


func fail(msg: String) -> void:
	fails.append(msg)
	push_error(msg)


func check(ok: bool, msg: String) -> void:
	if not ok:
		fail(msg)


func _classes() -> void:
	check(Content.classes.size() == 13, "class count %d" % Content.classes.size())
	check(Content.rivals.size() == 13, "rival count %d" % Content.rivals.size())
	var seen := {}
	for c in Content.classes:
		var id := str(c.get("id", ""))
		seen[id] = true
		Game.new_game(id, "1", "Walker")
		check(Game.party.size() == 4, "%s party size %d" % [id, Game.party.size()])
		check(Game.ghoul_stage == 3, "%s stage" % id)
		for m in Game.party:
			var w := Game.weight_of(m)
			var cap := Game.capacity_of(m)
			check(w <= cap and w <= Content.bi("CAPACITY"), "%s %s weight %d cap %d" % [id, m.name, w, cap])
			check(m.conditions.is_empty(), "%s starts with a condition" % m.name)
		var rival: Dictionary = Content.rival_for(id)
		var opening := str(rival.get("opening", ""))
		check(opening != "" and opening.find("TODO") < 0, "%s rival line" % id)
	for need in ["clergy", "wanderer", "prophet", "hunter", "gatherer", "coder", "bard", "prince", "shaman", "woven", "rogue", "ferryman", "graveyard"]:
		check(seen.has(need), "missing class " + need)


func _songs() -> void:
	check(Content.bi("SONG_DICE") == 3, "dice count")
	check(Content.bi("SONG_DIE_SIZE") == 6, "die size")
	check(Content.bi("SONG_TARGET_EMBER") == 10, "ember target")
	check(Content.bi("SONG_TARGET_NORTHLIGHT") == 14, "northlight target")
	for bad in [5, 6, 7]:
		check(Content.bi("SONG_TARGET_EMBER") != bad and Content.bi("SONG_TARGET_NORTHLIGHT") != bad, "stray target %d" % bad)
	Game.new_game("bard", "1", "Walker")
	Game.map_id = "brindle"
	Game.set_medicine("camp")
	check(Game.medicine == "camp", "camp medicine")
	check(not Game.has_thread("thread7"), "camp is not hoarding")
	Game.forced_dice = [6, 6, 6]
	Game.resolve_song("help_heal_fix", "carry")
	check(str(Game.last_song.get("grade", "")) == "clean", "camp-taught 18 stays clean, got %s" % str(Game.last_song.get("grade", "")))
	check(not _digits(str(Game.last_song.get("summary", ""))) and not _digits(str(Game.last_song.get("text", ""))), "the song panel has no digits")
	check(str(Game.last_song.get("summary", "")).find("This song carries.") >= 0, "camp-taught song carries in words")
	Game.set_medicine("kept")
	Game.forced_dice = [6, 6, 6]
	Game.resolve_song("help_heal_fix", "carry")
	check(str(Game.last_song.get("grade", "")) == "thin", "hoard caps at thin, got %s" % str(Game.last_song.get("grade", "")))
	check(Game.has_thread("thread7"), "keep writes thread7")
	Game.level = 1
	check(Game.song_level_bonus() == 0, "bonus at 1")
	Game.level = 4
	check(Game.song_level_bonus() == 0, "bonus at 4")
	Game.level = 5
	check(Game.song_level_bonus() == 1, "bonus at 5")
	Game.level = 9
	check(Game.song_level_bonus() == 1, "bonus at 9")
	Game.level = 12
	check(Game.song_level_bonus() == 1, "bonus at 12")
	Game.level = 13
	check(Game.song_level_bonus() == 2, "bonus at 13")
	Game.level = 17
	check(Game.song_level_bonus() == 2, "bonus at 17")
	Game.level = 20
	check(Game.song_level_bonus() == 2, "bonus at 20")
	check(Content.bi("SONG_BONUS_MAX") == 4, "song bonus cap stays 4")
	check(Content.b("SONG_BONUS_EVERY_N_LEVELS", null) == null, "old every-4 key is gone")
	var steps = Content.b("SONG_BONUS_LEVELS", [])
	check(typeof(steps) == TYPE_ARRAY and steps.size() == 2, "song bonus level count")
	check(int(steps[0]) == 5 and int(steps[1]) == 13, "song bonus levels are 5 and 13")
	check(bool(Content.b("SONG_BONUS_LEVELS_DRAFT", false)), "song bonus levels are draft")
	check(bool(Content.b("SONG_PENALTY_DRAFT", false)), "song penalty is draft")
	check(Content.bi("SONG_PENALTY_FLOOR") == -3, "song penalty floor")
	check(bool(Content.b("CONDITIONS_COUNT_DISTINCT", false)), "distinct conditions are on")
	check(bool(Content.b("CONDITIONS_COUNT_DISTINCT_DRAFT", false)), "distinct count is draft")
	check(bool(Content.b("SIGIL_CLEAR_MID_FIGHT", false)), "sigil clear is on")
	check(Content.bi("SIGIL_CLEAR_COST_ACTIONS") == 1, "sigil clear costs one action")
	check(bool(Content.b("SIGIL_CLEAR_DRAFT", false)), "sigil clear cost is draft")
	Game.new_game("hunter", "1", "Walker")
	Game.level = 13
	Game.forced_dice = [6, 6, 6]
	Game.resolve_song("a_name", "carry")
	var with_bonus: int = int(Game.last_song.get("total", 0))
	Game.party[0].conditions = ["Strain", "Shiver", "Sigil", "Sigil"]
	Game.forced_dice = [6, 6, 6]
	Game.resolve_song("a_name", "carry")
	var penalized: int = int(Game.last_song.get("total", 0))
	check(Game.song_condition_penalty(Game.party[0]) == -3, "strain shiver and two sigils floor at -3")
	check(penalized == with_bonus - 3, "penalty applies after the level bonus, %d vs %d" % [penalized, with_bonus])
	var mods: Array = Game.last_song.get("mods", [])
	var practiced_at := -1
	var conditions_at := -1
	for i in mods.size():
		var row: Array = mods[i]
		if str(row[0]) == "Practiced":
			practiced_at = i
		if str(row[0]) == "Conditions":
			conditions_at = i
	check(practiced_at >= 0 and conditions_at > practiced_at, "condition penalty follows the capped level bonus")
	check(Game.song_target() == 10, "ember songs aim at ten")
	check(Game.grade_for(14) == "clean" and Game.grade_for(10) == "clean" and Game.grade_for(9) == "partial", "ember full and partial")
	check(Game.grade_for(6) == "partial" and Game.grade_for(5) == "failure", "ember partial reaches four under and failure starts at five under")
	check(Content.bi("SONG_PENALTY_STRAIN") == -2, "strain penalty is minus two")
	Game.party[0].conditions = ["Strain"]
	check(Game.song_condition_penalty(Game.party[0]) == -2, "strain alone is minus two")
	Game.map_id = "northlight"
	check(Game.song_target() == 14, "northlight songs aim higher")
	check(Game.grade_for(14) == "clean" and Game.grade_for(13) == "partial" and Game.grade_for(10) == "partial" and Game.grade_for(9) == "failure", "northlight bands follow their target")
	Game.map_id = "brindle"


func _hoard_versus_sigil() -> void:
	Game.new_game("hunter", "1", "Walker")
	Game.set_medicine("kept")
	check(Game.has_thread("thread7"), "thread7 after keep")
	check(not Game.any_sigil(), "keep itself writes no Sigil")
	Game.edrun_known = true
	Game.start_battle("window")
	check(not Game.any_sigil(), "window battle after hoarding lights no Sigil")
	check(Game.has_thread("thread7"), "thread7 still set in that battle")
	check(Game.ghoul_stage == 3, "stage stays 3")
	var sigils := 0
	for m in Game.party:
		if m.conditions.has("Sigil"):
			sigils += 1
	check(sigils == 0, "sigil count after window start is %d" % sigils)
	Game.new_game("hunter", "1", "Walker")
	Game.rng.seed = 1
	Game.start_battle("hostile")
	check(Game.any_sigil(), "a hostile strike writes a Sigil")
	check(not Game.has_thread("thread7"), "that Sigil is not Thread 7")
	check(int(Game.battle.get("window", -1)) == 0, "a strike closes the window")


func _conditions() -> void:
	var spec: Dictionary = Content.b("conditions", {})
	check(bool(spec.get("STUNNED_SKIPS_TURN", true)) == false, "STUNNED_SKIPS_TURN")
	var tip := Game.condition_tooltip("Stunned")
	check(tip == Content.t("cond_stunned"), "stunned tooltip text")
	check(tip.find("lost") < 0 and tip.find("skip") < 0 and tip.find("turn") < 0, "tooltip mentions a lost turn: " + tip)
	var digit := RegEx.new()
	digit.compile("[0-9]")
	check(digit.search(tip) == null, "tooltip has a digit: " + tip)
	check(Content.t("carry_less").find("2") < 0 and Content.t("carry_less").find("3") < 0, "carry line has a number")
	Game.new_game("gatherer", "1", "Walker")
	var you: Dictionary = Game.party[0]
	you.conditions = ["Stunned", "Sigil"]
	var cleared := Game.clear_dose_on(you)
	check(cleared == "Stunned", "dose clears Stunned, got " + cleared)
	check(you.conditions.has("Sigil") and not you.conditions.has("Stunned"), "Sigil remains after a dose")
	you.conditions = ["Stunned"]
	you.out = false
	Game.inflict(you, "Stunned")
	check(you.conditions.has("Shiver"), "duplicate Stunned spills to Shiver")
	you.conditions = []
	you.out = false
	Game.inflict(you, "Stunned")
	Game.inflict(you, "Shiver")
	Game.inflict(you, "Strain")
	check(you.out, "three distinct conditions take a traveller out")
	var living := Game.living()
	check(living.size() == 3, "the downed traveller is out of the turn order")
	you.conditions = ["Stunned", "Sigil", "Sigil", "Sigil", "Sigil"]
	you.out = false
	Game.refresh_out(you)
	check(Game.distinct_condition_count(you) == 2, "sigils count as one condition")
	check(not you.out, "a pile of Sigils does not take someone out")
	check(Game.song_condition_penalty(you) == Content.bi("SONG_PENALTY_FLOOR"), "sigil pile stops at the song floor, got %d" % Game.song_condition_penalty(you))
	you.conditions = ["Stunned"]
	check(Game.song_condition_penalty(you) == 0, "Stunned does not penalize a song")
	you.conditions = ["Sigil"]
	you.out = false
	Game.inflict(you, "Sigil")
	check(Game.sigil_count(you) == 2 and not you.conditions.has("Shiver"), "a second Sigil stacks and does not spill")
	check(not you.out, "two Sigils are still one condition")
	var pen_before := Game.song_condition_penalty(you)
	Game.set_medicine("kept")
	check(Game.has_thread("thread7") and Game.song_condition_penalty(you) == pen_before, "Thread 7 is not a song penalty")
	Game.edrun_known = true
	Game.start_battle("window")
	var labels: Array = []
	for c in Game.battle_commands():
		labels.append(str(c.get("label", "")))
	check(labels.has("Clear a Sigil"), "sigil clear is offered")
	check(not _digits("Clear a Sigil"), "clear label has no digits")
	Game.battle_act("ease_sigil", "")
	check(Game.sigil_count(you) == 1, "one action eases one Sigil")
	check(Game.has_thread("thread7"), "easing a Sigil leaves Thread 7")
	var eased := "\n".join(Game.battle.get("log", []))
	check(eased.find("A Sigil eases.") >= 0 and not _digits(eased), "clear log is words only: %s" % eased)
	Game.new_game("hunter", "1", "Walker")
	var helper: Dictionary = Game.party[0]
	var ally: Dictionary = Game.party[1]
	helper.conditions = []
	ally.conditions = ["Sigil", "Sigil"]
	var before_doses := Game.count_item("doses")
	check(before_doses > 0, "the party has a dose to spend")
	Game.edrun_known = true
	Game.start_battle("window")
	var help_labels: Array = []
	for c2 in Game.battle_commands():
		help_labels.append(str(c2.get("label", "")))
	check(not help_labels.has("Clear a Sigil"), "a clear self is not offered without a Sigil")
	check(help_labels.has(Content.t("cmd_ease_other")), "a teammate clear is offered")
	check(not _digits(Content.t("cmd_ease_other")) and not _digits(Content.t("sigil_help_dose")) and not _digits(Content.t("sigil_help_strain")) and not _digits(Content.t("sigil_help_only_strain")), "teammate clear words have no digits")
	Game.battle.turn = 0
	Game.battle_act("ease_other", str(ally.get("id", "")) + "|dose")
	check(Game.sigil_count(ally) == 0, "a dose clears every Sigil on the teammate")
	check(Game.count_item("doses") == before_doses - 1, "the teammate clear spends a dose")
	check(not helper.conditions.has("Strain"), "paying with a dose does not Strain the helper")
	check(not Game.has_thread("thread7"), "a teammate clear does not write Thread 7")
	var dose_log := "\n".join(Game.battle.get("log", []))
	check(dose_log.find("A dose is spent. The Sigils ease.") >= 0 and not _digits(dose_log), "dose clear is words only: %s" % dose_log)
	ally.conditions = ["Sigil", "Sigil"]
	ally.out = false
	Game.battle.turn = 0
	Game.battle_act("ease_other", str(ally.get("id", "")) + "|strain")
	check(Game.sigil_count(ally) == 1, "Strain eases one Sigil")
	check(helper.conditions.has("Strain"), "the helper takes Strain")
	check(Game.count_item("doses") == before_doses - 1, "the Strain choice spends no dose")
	Game.battle.turn = 0
	var blocked: Array = Game.sigil_help_pays()
	check(not blocked.has("strain"), "Strain is not offered when the helper already has it")
	for m in Game.party:
		m.doses = 0
	ally.conditions = ["Sigil"]
	helper.conditions = []
	helper.out = false
	Game.battle.turn = 0
	Game.battle_act("ease_other", str(ally.get("id", "")) + "|dose")
	check(Game.sigil_count(ally) == 1, "a dose is not spent when none remain")
	var pays: Array = Game.sigil_help_pays()
	check(pays.size() == 1 and str(pays[0]) == "strain", "Strain is the only pay when no dose remains")
	Game.battle.turn = 0
	Game.battle_act("ease_other", str(ally.get("id", "")) + "|strain")
	check(Game.sigil_count(ally) == 0 and helper.conditions.has("Strain"), "Strain still eases the Sigil")
	check(Content.bi("SIGIL_TEAMMATE_CLEAR_COST_ACTIONS") == 1, "teammate clear costs one action")
	check(Content.bi("SIGIL_TEAMMATE_CLEAR_MEDICINE_DOSES") == 1, "teammate clear can spend one dose")
	check(bool(Content.b("SIGIL_TEAMMATE_CLEAR_ALT_HELPER_STRAIN", false)), "teammate clear can take Strain")
	check(bool(Content.b("SIGIL_TEAMMATE_CLEAR_DRAFT", false)), "teammate clear is draft")


func _window_and_ghoul() -> void:
	var lines: Array = Content.ghoul_lines()
	check(lines.size() == 6, "ghoul lines %d" % lines.size())
	Game.new_game("graveyard", "1", "Walker")
	Game.cache_state = "kept"
	Game.chorus = true
	Game.last_song = {"grade": "clean", "intent": "carry"}
	var n := Game._window_for("from_song")
	check(n == Content.bi("WINDOW_CAP"), "window clamps to cap, got %d" % n)
	check(n <= 6, "window above 6")
	Game.edrun_known = true
	Game.start_battle("window")
	var cap := Content.bi("WINDOW_CAP")
	var spoken := 0
	while not Game.battle.get("over", false) and spoken < 48:
		for m in Game.party:
			m.conditions = []
			m.out = false
		for m in Game.party:
			m.hp = int(m.get("max_hp", 1))
			m.out = false
		Game.forced_wear = 0
		var can_speak := false
		for cmd in Game.battle_commands():
			if str(cmd.get("id", "")) == "speak":
				can_speak = true
		if can_speak:
			Game.battle_act("speak", "")
			spoken += 1
		else:
			Game.battle_act("interpose", "")
	check(Game.battle.get("over", false), "speaking through the window ends it, result %s sentences %s" % [Game.ghoul_result, Game.battle.get("sentences", 0)])
	check(int(Game.battle.get("sentences", 0)) <= cap, "sentences above cap")
	check(int(Game.battle.get("sentences", 0)) > 0, "no sentence was counted")
	check(Game.ghoul_stage == 3, "stage after the window")
	check(Game.ghoul_settled, "the window resolves the meeting")
	check(str(Game.ghoul_result).find("banish") < 0, "result name")


func _xp() -> void:
	Game.new_game("hunter", "1", "Walker")
	check(Game.enemy_xp(false) == 153, "edrun xp %d" % Game.enemy_xp(false))
	check(Game.enemy_xp(true) == 191, "recognized xp %d" % Game.enemy_xp(true))
	check(Game.xp_to_next(1) == int(floor(80.0 * pow(1.0, 1.6) + 0.5)), "xp curve")


func _copy_and_canon() -> void:
	check(Content.t("char_create_title") == "Who walks the trail?", "title")
	check(Content.t("char_create_intro") == "Set down who you are before the first fire is lit.", "intro")
	check(Content.t("char_create_name_placeholder") == "A name for the trail", "placeholder")
	check(Content.t("char_create_name_empty") == "A name is needed before the trail begins.", "empty name")
	check(Content.t("char_create_body_type_1") == "An even stance", "body 1")
	check(Content.t("char_create_body_type_2") == "A lower stance", "body 2")
	check(Content.t("char_create_body_tooltip") == "Changes only how your traveller looks. Any body type can take any class.", "body tooltip")
	check(Content.t("char_create_class_hint") == "Every class is open to you, whichever body type you choose.", "class hint")
	check(Content.t("char_create_preview_label") == "Your traveller", "preview")
	check(Content.t("char_create_confirm") == "Begin the trail", "confirm")
	check(Content.t("char_create_back") == "Back", "back")
	check(Content.t("char_create_new_game_warning") == "Starting a new game will replace your saved season. Begin again?", "warn")
	check(Content.t("char_create_new_game_warning_confirm") == "Begin again", "warn yes")
	check(Content.t("char_create_new_game_warning_cancel") == "Keep my save", "warn no")
	for id in Content.dialogue.keys():
		var node: Dictionary = Content.dialogue[id]
		var nxt := str(node.get("next", ""))
		if nxt != "":
			check(Content.dialogue.has(nxt), "%s next %s missing" % [id, nxt])
		for c in node.get("choices", []):
			var goto := str(c.get("goto", ""))
			if goto != "":
				check(Content.dialogue.has(goto), "%s goto %s missing" % [id, goto])
	var banned := ["TODO-LORE", "2d6", "Mercy Gap", "Sacred Fire", "Hearthfen", "Mara"]
	var dene := RegEx.new()
	dene.compile("\\bDene\\b")
	var holt := RegEx.new()
	holt.compile("\\bHolt\\b")
	_scan_dir("res://data", banned, dene, holt)
	_scan_dir("res://scripts", banned, dene, holt)
	var world := FileAccess.get_file_as_string("res://scripts/world.gd")
	check(world.find("rival_swaps") < 0, "runtime recolors rivals")
	check(world.find("_rival_") >= 0, "rival sheets are not referenced")
	check(world.find("bg_village_sky_view") < 0, "sky backdrop is painted into the route")
	check(world.find("position_smoothing_enabled = false") >= 0, "camera smoothing")
	check(world.find("zoom = Vector2.ONE") >= 0, "camera zoom")


func _scan_dir(root: String, banned: Array, dene: RegEx, holt: RegEx) -> void:
	var dir := DirAccess.open(root)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var path := root + "/" + name
		if dir.current_is_dir():
			_scan_dir(path, banned, dene, holt)
		elif name == "sim.gd":
			pass
		elif name.ends_with(".gd") or name.ends_with(".json") or name.ends_with(".map") or name.ends_with(".md"):
			var text := FileAccess.get_file_as_string(path)
			for word in banned:
				if text.find(word) >= 0:
					if str(word) == "Sacred Fire" and path.ends_with("skill_trees.json"):
						continue
					fail("%s contains %s" % [path, word])
			if dene.search(text) != null:
				fail(path + " contains Dene")
			if holt.search(text) != null:
				fail(path + " contains Holt")
		name = dir.get_next()


func _art() -> void:
	var approved := ["clergy", "wanderer", "prophet", "hunter", "gatherer", "coder", "bard", "prince", "shaman", "woven"]
	var held := ["rogue", "ferryman", "graveyard"]
	for id in approved:
		for kind in ["walk", "battle"]:
			check(FileAccess.file_exists("res://assets/approved/sprites/%s/%s_%s.png" % [kind, kind, id]), "missing %s %s" % [kind, id])
			check(FileAccess.file_exists("res://assets/approved/sprites/%s/%s_rival_%s.png" % [kind, kind, id]), "missing rival %s %s" % [kind, id])
	for id in held:
		var slug: String = "graveyard_keeper" if id == "graveyard" else id
		for kind in ["walk", "battle"]:
			check(FileAccess.file_exists("res://assets/approved/sprites/%s/%s_%s.png" % [kind, kind, slug]), "missing held %s %s" % [kind, slug])
			check(FileAccess.file_exists("res://assets/approved/sprites/%s/%s_rival_%s.png" % [kind, kind, slug]), "missing held rival %s %s" % [kind, slug])
		check(not FileAccess.file_exists("res://assets/approved/sprites/battle/battle_%s_guard_item.png" % slug), "held guard sheet stays unwired for %s" % slug)
	check(FileAccess.file_exists("res://assets/approved/sprites/battle/battle_ghoul_defeat.png"), "ghoul defeat sheet")
	check(not FileAccess.file_exists("res://assets/approved/fx/fx_drum_rings.png"), "drum rings stay removed")
	check(_png_size("res://assets/approved/sprites/battle/battle_ferryman.png") == Vector2i(256, 384), "ferryman battle sheet stays six rows")
	check(_png_size("res://assets/approved/sprites/battle/battle_ghoul_defeat.png") == Vector2i(512, 64), "ghoul defeat is eight frames")
	for need in [
		"res://assets/approved/tiles/tiles_town_32.png",
		"res://assets/approved/tiles/tiles_route_32.png",
		"res://assets/approved/tiles/bg_village_sky_view.png",
		"res://assets/approved/fx/fx_aurora_ward.png",
		"res://assets/approved/ui/ui_conditions.png",
		"res://assets/approved/ui/ui_panel_9slice.png",
		"res://assets/approved/palette/ember-palette.json",
		"res://assets/approved/palette/ember-palette.gpl",
		"res://assets/approved/palette/ember-palette.hex",
		"res://assets/approved/palette/rival_swaps.json",
		"res://assets/approved/sprites/walk/walk_ghoul.png",
		"res://assets/approved/sprites/battle/battle_ghoul.png",
	]:
		check(FileAccess.file_exists(need), "missing " + need)
	var hud := FileAccess.get_file_as_string("res://scripts/hud.gd")
	check(hud.find("bg_village_sky_view") >= 0, "sky view is wired")
	check(hud.find("fx_aurora_ward") >= 0, "battle aurora is wired")
	check(hud.find("ui_conditions") >= 0, "condition icons are wired")
	var world := FileAccess.get_file_as_string("res://scripts/world.gd") + FileAccess.get_file_as_string("res://scripts/weather.gd")
	check(world.find("camp_tarp") >= 0, "camp tarp is placed")
	check(world.find("fx_rain_overlay") >= 0, "rain overlay is wired")
	check(world.find("fx_mist_overlay") >= 0, "mist overlay is wired")
	check(world.find("fx_puddle_ripples") >= 0, "puddle ripples are wired")
	check(world.find("fx_frost_vines") < 0 and world.find("frost vines") < 0, "frost vines still named in the world")
	check(world.find("fx_aurora") < 0 and world.find("bg_village_sky_view") < 0, "aurora or sky is painted into travel")
	check(world.find("CPUParticles") < 0 and world.find("GPUParticles") < 0, "a particle weather system is still in the world")
	check(not FileAccess.file_exists("res://assets/approved/fx/fx_frost_vines.png"), "frost vines sheet still shipped")
	for fx_id in ["fx_wet_brambles", "fx_rain_overlay", "fx_mist_overlay", "fx_puddle_ripples"]:
		check(FileAccess.file_exists("res://assets/approved/fx/%s.png" % fx_id), "missing " + fx_id)
	var route_size := _png_size("res://assets/approved/tiles/tiles_route_32.png")
	check(route_size == Vector2i(320, 352), "route sheet is %s" % route_size)
	var route_atlas = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/tiles/tiles_route_32.atlas.json"))
	check(typeof(route_atlas) == TYPE_DICTIONARY and route_atlas.has("camp_tarp"), "camp tarp region")
	var tarp: Dictionary = route_atlas["camp_tarp"]
	check(int(tarp["x"]) == 0 and int(tarp["y"]) == 288 and int(tarp["w"]) == 64 and int(tarp["h"]) == 64, "camp tarp rect")
	var town_atlas = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/tiles/tiles_town_32.atlas.json"))
	check(typeof(town_atlas) == TYPE_DICTIONARY and town_atlas.size() == 92, "town region count")
	var fx_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/fx/fx_meta.json"))
	check(typeof(fx_meta) == TYPE_DICTIONARY and fx_meta.has("fx_wet_brambles") and not fx_meta.has("fx_frost_vines"), "wet brambles replaced frost vines")
	check(int(fx_meta["fx_wet_brambles"]["frames"]) == 6 and int(fx_meta["fx_wet_brambles"]["fps"]) == 8, "wet brambles timing")
	check(int(fx_meta["fx_rain_overlay"]["frames"]) == 4 and int(fx_meta["fx_rain_overlay"]["fps"]) == 8, "rain timing")
	check(int(fx_meta["fx_mist_overlay"]["frames"]) == 4 and int(fx_meta["fx_mist_overlay"]["fps"]) == 2, "mist timing")
	check(int(fx_meta["fx_puddle_ripples"]["frames"]) == 4 and int(fx_meta["fx_puddle_ripples"]["fps"]) == 6, "puddle timing")
	var spoken := FileAccess.get_file_as_string("res://data/lines.json") + FileAccess.get_file_as_string("res://data/wheels.json")
	check(spoken.find("frost vines") < 0 and spoken.find("snow") < 0, "spoken weather still says snow or frost vines")
	var face := spoken
	for data_name in ["dialogue.json", "ui.json", "classes.json", "rivals.json", "ghoul.json", "actors.json", "world_map.json"]:
		face += FileAccess.get_file_as_string("res://data/" + data_name)
	var winter := RegEx.new()
	winter.compile("(?i)\\b(snow|ice|frost|blizzard|frozen)\\b")
	var hit := winter.search(face)
	check(hit == null, "player-facing data still names a cold winter: %s" % (hit.get_string() if hit else ""))


func _populace() -> void:
	Game.new_game("clergy", "1", "Sable")
	check(Game.populace.size() == 18, "populace count %d" % Game.populace.size())
	check(Game.folk_in("brindle").size() == 12, "town crowd")
	check(Game.folk_in("south_road").size() == 6, "road crowd")
	var sig := _folk_sig()
	var looks := {}
	var slots := {}
	var solids := "YTHRSD*kKog~fi#"
	var quests := 0
	for p in Game.populace:
		check(str(p.get("story", "")) != "" and str(p.get("look", "")) != "", "missing story")
		check(str(p.get("name", "")) != "", "missing name")
		var key := "%s:%s,%s" % [str(p.get("place", "")), str(p.get("x", "")), str(p.get("y", ""))]
		check(not slots.has(key), "slot clash " + key)
		slots[key] = true
		var cell := Content.symbol(str(p.get("place", "")), int(p.get("x", 0)), int(p.get("y", 0)))
		check(solids.find(cell) < 0, "solid slot " + key)
		var look := "%s|%s|%s" % [str(p.get("body", "")), str(p.get("hood", "")), str(p.get("garment", ""))]
		looks[look] = true
		if str(p.get("hood", "")) != "":
			check(str(p.get("hair", "")) == "", "hood shows hair")
		if str(p.get("quest", "")) != "":
			quests += 1
			check(str(p.get("quest_title", "")) != "" and str(p.get("state", "")) == "open", "errand not open")
			if str(p.get("quest", "")) == "word":
				check(str(p.get("deliver_to", "")) != "" and str(p.get("deliver_to", "")) != str(p.get("id", "")), "word has no listener")
	check(looks.size() >= 8, "appearances collapsed")
	check(quests >= 4, "too few errands")
	var ledger := Game.quest_ledger_text()
	for who in ["Auntie Bresk", "Nim", "Pell", "Ossa", "Tavi", "Camp elder", "Bram", "Linnet Cairn", "Edrun"]:
		check(ledger.find(who) >= 0, "ledger missing " + who)
	Game.new_game("clergy", "1", "Sable")
	check(_folk_sig() == sig, "a name spins the same crowd")
	Game.new_game("clergy", "1", "Walker")
	check(_folk_sig() != sig, "another name spins another crowd")
	Game.new_game("clergy", "1", "Sable")
	var heel := {}
	var word := {}
	var sky := {}
	for p in Game.populace:
		if str(p.get("quest", "")) == "heel" and heel.is_empty():
			heel = p
		if str(p.get("quest", "")) == "word" and word.is_empty():
			word = p
		if str(p.get("quest", "")) == "sky" and sky.is_empty():
			sky = p
	check(not heel.is_empty() and not word.is_empty() and not sky.is_empty(), "missing an errand kind")
	var food_before := Game.count_item("food")
	var trust_key := "town" if str(heel.get("place", "")) == "brindle" else "camp"
	var trust_before := Game.trust_of(trust_key)
	check(Game.apply_op("errand_take:" + str(heel.get("id", ""))) == "result", "take heel")
	check(str(heel.get("state", "")) == "held", "heel held")
	check(Game.apply_op("errand_turn:" + str(heel.get("id", ""))) == "result", "turn heel")
	check(str(heel.get("state", "")) == "done", "heel done")
	check(Game.count_item("food") == food_before - 1, "heel spent food")
	check(Game.trust_of(trust_key) == trust_before + 1, "heel trust")
	check(Game.story_marks.is_empty(), "errand wrote a story mark")
	check(Game.apply_op("errand_take:" + str(sky.get("id", ""))) == "result", "take sky")
	check(not Game._errand_ready(sky), "sky before looking")
	Game.flags["sky_seen"] = true
	check(Game._errand_ready(sky), "sky after looking")
	check(Game.apply_op("errand_turn:" + str(sky.get("id", ""))) == "result", "turn sky")
	check(str(sky.get("state", "")) == "done", "sky done")
	check(Game.apply_op("errand_take:" + str(word.get("id", ""))) == "result", "take word")
	check(Game.apply_op("errand_turn:" + str(word.get("id", ""))) == "result", "word does not finish on the asker")
	check(str(word.get("state", "")) == "held", "word still held")
	check(Game.apply_op("errand_deliver:" + str(word.get("id", ""))) == "result", "deliver word")
	check(str(word.get("state", "")) == "done", "word done")
	var node := Game.folk_node(str(heel.get("id", "")))
	check(str(node.get("speaker", "")) == str(heel.get("name", "")), "folk speaker")
	check(str(node.get("text", "")).find(str(heel.get("look", ""))) >= 0, "folk shows the look")


func _folk_sig() -> String:
	var bits: Array = []
	for p in Game.populace:
		bits.append("%s:%s:%s" % [str(p.get("name", "")), str(p.get("body", "")), str(p.get("quest", ""))])
	return "|".join(bits)


func _save() -> void:
	Game.new_game("woven", "2", "Sable")
	var spun := ""
	if Game.populace.size() > 0:
		spun = str(Game.populace[0].get("name", ""))
	Game.set_medicine("kept")
	Game.map_id = "south_road"
	Game.pos = Vector2(8, 4)
	check(SaveGame.save_now(), "save")
	Game.new_game("clergy", "1", "Other")
	check(SaveGame.load_now(), "load")
	check(Game.player_name == "Sable" and Game.player_class == "woven" and Game.body == "2", "save identity")
	check(Game.populace.size() == 18 and str(Game.populace[0].get("name", "")) == spun, "save crowd")
	check(Game.medicine == "kept" and Game.has_thread("thread7"), "save medicine")
	check(Game.map_id == "south_road", "save map")
	check(Game.ghoul_stage == 3, "save keeps stage 3")
	Game.start_battle("window")
	check(not SaveGame.save_now(), "no save during a battle")


func _maps() -> void:
	var world = preload("res://scripts/world.gd").new()
	add_child(world)
	Game.new_game("hunter", "2", "Walker")
	world.load_map("brindle", "default")
	check(world.get_child_count() > 20, "town drew %d nodes" % world.get_child_count())
	var folk_tex := false
	for id in world._actors.keys():
		if str(id).begins_with("folk_"):
			var node: Node2D = world._actors[id]
			var spr: Sprite2D = node.get_child(0)
			check(spr.texture.get_width() == 128 and spr.region_rect.size == Vector2(32, 48), "folk frame")
			folk_tex = true
			break
	check(folk_tex, "town shows the spun crowd")
	check(world._cam.zoom == Vector2.ONE, "town camera zoom")
	check(not world.sky_open, "sky is not open on the square")
	world.load_map("south_road", "north")
	check(world.get_child_count() > 20, "road drew %d nodes" % world.get_child_count())
	check(world.map_id == "south_road", "road map")
	world.queue_free()


func _road_book() -> void:
	check(str(Content.b("xp_note", "")).find("DRAFT") < 0, "leveling note still says draft")
	var notes: Dictionary = Content.b("FAMILY_NOTES", {})
	check(str(notes.get("wildlife", "")).find("PROPOSAL") >= 0, "wildlife stays a proposal")
	check(str(notes.get("circuit_touched", "")).find("PROPOSAL") >= 0, "circuit_touched stays a proposal")
	check(Content.bi("XP_EXPLORE_NEW_AREA") == 10, "area grant")
	check(Content.bi("XP_EXPLORE_LANDMARK") == 15, "landmark grant")
	check(Content.bi("XP_MISSION_ARRIVAL") == 20, "arrival grant")
	check(bool(Content.b("XP_EXPLORE_DRAFT", false)), "explore grants are draft")
	Game.new_game("hunter", "1", "Book")
	check(Game.level == 1 and Game.xp == 0, "practice starts empty")
	Game.note_explore("brindle", 18, 14)
	check(str(Game.explored_areas.get("brindle", "")) == "visited", "town visited")
	check(str(Game.explored_areas.get("road_north", "")) == "rough", "north stretch sketched")
	check(str(Game.explored_areas.get("road_camp", "")) == "", "camp still black")
	check(str(Game.explored_marks.get("brindle_hollow", "")) == "visited", "town arrival")
	check(str(Game.explored_marks.get("shrine", "")) == "", "shrine hidden")
	check(Game.level == 1 and Game.xp == 0, "first town is %d / %d" % [Game.level, Game.xp])
	var early := Game.paint_map()
	var town_colour := _map_layer("world_map_visited.png")
	check(_map_label_inside(early, "brindle_hollow"), "the town name sits inside its ground")
	check(Game.map_unfitted().is_empty(), "the town name fits without a cut: %s" % str(Game.map_unfitted()))
	check(not Game.map_midword_wrap(), "the town name does not wrap through a word")
	Game.note_explore("brindle", 18, 15)
	check(Game.level == 1 and Game.xp == 0, "town grant repeats")
	Game.note_explore("brindle", 5, 7)
	check(str(Game.explored_marks.get("shrine", "")) == "marked", "shrine found")
	check(Game.xp == Content.bi("XP_EXPLORE_LANDMARK"), "shrine xp %d" % Game.xp)
	Game.note_explore("brindle", 6, 7)
	check(Game.xp == Content.bi("XP_EXPLORE_LANDMARK"), "shrine repeats")
	Game.note_explore("south_road", 7, 2)
	check(str(Game.explored_areas.get("road_north", "")) == "visited", "north stretch walked")
	check(str(Game.explored_areas.get("road_camp", "")) == "rough", "camp sketched")
	var legend := Game.map_legend()
	check(legend.find("Winter camp") >= 0 and legend.find("ahead") >= 0, "camp is ahead")
	check(_legend_lines(legend, "Winter camp") == 1, "Winter camp is listed once")
	check(_legend_lines(legend, "Brindle Hollow") == 1, "Brindle Hollow is listed once")
	check(legend.find("Tree shrine") < 0, "the shrine stays off the legend")
	check(legend.find("slice river") < 0 and legend.find("Ferry crossing") >= 0, "the ferry line drops the slice wording")
	check(legend.find("pale sketch") >= 0 and legend.find("not yet known") >= 0, "the key names the region tones")
	check(legend.find("arrived") < 0 and legend.find(", walked") < 0, "the legend uses one status wording")
	check(Game.quest_ledger_text().find("the gate. She can") >= 0, "ledger separates the place from the note")
	check(legend.find("15") < 0 and legend.find("25") < 0 and legend.find("40") < 0, "the book shows no grant figures")
	check(_mark_keys().has("mission_objective"), "the camp mission pulses before arrival")
	check(legend.find("Tarnvale") >= 0 and legend.find("Sunken tarn") < 0, "an outer name shows and its draft landmark does not")
	check(legend.find("(DRAFT)") < 0 and legend.find("The Unwritten Sea") < 0, "draft landmarks and the Unwritten Sea stay unnamed")
	var held := Game.xp
	Game.note_explore("south_road", 7, 14)
	check(str(Game.explored_marks.get("camp", "")) == "visited", "camp arrived")
	check(str(Game.explored_marks.get("edrun", "")) == "", "meeting hidden")
	check(str(Game.explored_areas.get("road_ghoul", "")) == "", "meeting stretch black")
	check(Game.xp == held + Content.bi("XP_EXPLORE_NEW_AREA") + Content.bi("XP_EXPLORE_LANDMARK") + Content.bi("XP_MISSION_ARRIVAL"), "camp grant %d" % Game.xp)
	Game.map_id = "brindle"
	Game.pos = Vector2(18, 14)
	var img := Game.paint_map()
	check(_map_label_inside(img, "winter_camp"), "the winter camp name sits inside its ground")
	check(Game.map_unfitted().is_empty(), "every baked name fits: %s" % str(Game.map_unfitted()))
	check(not Game.map_midword_wrap(), "no baked name wraps through a word")
	check(img.get_width() == 960 and img.get_height() == 540, "map is 960x540")
	var black := _map_layer("world_map_unexplored.png")
	var colour := _map_layer("world_map_visited.png")
	check(img.get_pixel(160, 316) != black.get_pixel(160, 316), "walked town is no longer black")
	check(img.get_pixel(160, 316) == colour.get_pixel(160, 316), "walked town is full colour")
	check(img.get_pixel(359, 239) == colour.get_pixel(359, 239), "walked camp is full colour")
	check(img.get_pixel(348, 361) == black.get_pixel(348, 361), "unseen ghoul ground stays black")
	check(img.get_pixel(230, 486) == black.get_pixel(230, 486), "the Unwritten Sea stays black")
	var ink := _map_layer("world_map_glimpsed.png")
	check(img.get_pixel(268, 304) == ink.get_pixel(268, 304), "the ferry is ink until it is walked")
	var keys := _mark_keys()
	check(keys.has("brindle_hollow") and keys.has("graveyard") and keys.has("ferry_crossing"), "town, graveyard, and ferry marks are placed")
	check(keys.has("winter_camp") and keys.has("cache_found") and keys.has("cache_unfound"), "camp and cache marks are placed")
	check(keys.has("cairn") and keys.has("arrived"), "cairn and the walker are placed")
	check(not keys.has("mission_objective"), "an arrived camp does not keep pulsing")
	var book := FileAccess.get_file_as_string("res://scripts/road_book.gd")
	check(book.find("aurora") < 0 and book.find("fx_aurora") < 0, "the road book draws no aurora")
	check(book.find("Vector2(-16, 12)") < 0, "walked places do not add a second check")
	Game.map_id = "south_road"
	Game.pos = Vector2(7, 2)
	var stand_a := Game.map_focus()
	Game.pos = Vector2(7, 10)
	var stand_b := Game.map_focus()
	check(stand_a.distance_to(stand_b) > 8.0, "the walker moves along the stretch")
	check(stand_a.distance_to(Vector2(214, 362)) > 20.0, "the walker is not stuck on the first landmark")
	Game.map_id = "brindle"
	Game.pos = Vector2(18, 14)
	var practice := Game.xp
	var rank := Game.level
	check(SaveGame.save_now(), "book save")
	Game.new_game("clergy", "1", "Other")
	check(SaveGame.load_now(), "book load")
	check(str(Game.explored_areas.get("brindle", "")) == "visited", "fog saved")
	check(str(Game.explored_marks.get("shrine", "")) == "marked", "shrine saved")
	check(str(Game.explored_marks.get("camp", "")) == "visited", "camp saved")
	check(Game.xp == practice and Game.level == rank, "practice saved")
	Game.note_explore("brindle", 18, 14)
	check(Game.xp == practice, "loading does not grant the town again")


func _duel() -> void:
	var plain := {"level": 1, "conditions": [], "stance": "strike", "element": ""}
	check(Game.duel_margin(10, 10, plain, plain) == 0, "tie margin")
	check(Game.duel_grade(0) == "graze", "tie is graze")
	check(Game.duel_grade(-1) == "graze", "below zero is graze")
	check(Game.duel_grade(1) == "present" and Game.duel_grade(3) == "present", "1 to 3 is present")
	check(Game.duel_grade(4) == "worse" and Game.duel_grade(6) == "worse", "4 to 6 is worse")
	check(Game.duel_grade(7) == "two", "7 writes two")
	check(Game.condition_resistance(1) == 0 and Game.condition_resistance(5) == 0, "resist before 6")
	check(Game.condition_resistance(6) == 1, "resist at 6")
	check(Game.condition_resistance(11) == 2, "resist at 11")
	check(Game.condition_resistance(16) == 3 and Game.condition_resistance(20) == 3, "resist caps at 3")
	var strained := {"level": 1, "conditions": ["Strain"], "stance": "strike", "element": ""}
	check(Game.duel_margin(10, 10, strained, plain) == -2, "strain penalty")
	var cold := {"level": 1, "conditions": ["Shiver"], "stance": "strike", "element": ""}
	check(Game.duel_margin(10, 10, plain, cold) == 1, "shiver penalty")
	var pressing := {"level": 1, "conditions": [], "stance": "press", "element": ""}
	check(Game.duel_margin(10, 10, pressing, plain) == 1, "press attack")
	check(Game.duel_margin(10, 10, plain, pressing) == 1, "press defence")
	var guarding := {"level": 1, "conditions": [], "stance": "guard", "element": ""}
	check(Game.duel_margin(10, 10, guarding, plain) == -1, "guard attack")
	check(Game.duel_margin(10, 10, plain, guarding) == -2, "guard defence")
	var veteran := {"level": 6, "conditions": [], "stance": "strike", "element": ""}
	check(Game.duel_margin(10, 10, veteran, veteran) == -1, "resist remains when song bonuses match")
	check(Game.duel_matchup("ember", "river") == 0, "empty ring is neutral")
	check(Game.duel_element_shift(0) == 0, "neutral shift")
	check(Game.duel_element_shift(1) == 1 and Game.duel_element_shift(-1) == -1, "element hooks")
	var spec: Dictionary = Content.b("duel", {})
	check(bool(spec.get("draft", false)), "duel block is draft")
	check(bool(spec.get("TIE_IS_GRAZE", false)), "tie rule flagged")
	check(bool(spec.get("RESIST_ON_DEFENCE", false)), "resist on defence flagged")
	check(not bool(spec.get("BOND_TIER_SCALES_ELEMENTS", true)), "bond tier does not scale")
	check(int(spec.get("YIELD_AT", 0)) == 2, "yield at two")
	check((spec.get("ELEMENT_RING", {"x": 1}) as Dictionary).is_empty(), "ring empty")
	check(not spec.has("HP") and not spec.has("RESOLVE"), "no health value in the duel block")
	check(not bool(Content.b("conditions", {}).get("STUNNED_SKIPS_TURN", true)), "stun does not skip")
	check(Content.t("cond_stunned") == "Stunned: you can carry less until it eases. Counts toward three-and-out.", "stun tooltip")
	check(Content.t("cond_shiver") == "Shiver: the damp chill has a hold. A dose can ease it. Counts toward three-and-out.", "shiver tooltip")
	for held_id in ["rogue", "ferryman", "graveyard"]:
		var held_def := {}
		for raw_class in Content.classes:
			if str(raw_class.get("id", "")) == held_id:
				held_def = raw_class
		check(bool(held_def.get("draft", false)), "%s keeps the class lore button" % held_id)

	Game.new_game("hunter", "1", "Walker")
	Game.level = 1
	Game.duel_lock_first = true
	Game.duel_player_first = true
	Game.duel_force_foe_stance = "strike"
	Game.duel_rolls = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	Game.start_duel(true)
	check(str(Game.battle.get("kind", "")) == "duel", "rival kind")
	check(not Game.ghoul_settled, "duel does not settle the ghoul")
	check(not Game.has_thread("thread7"), "duel writes no thread7")
	var shown := Game.duel_status_text()
	check(shown.find("Shows a") >= 0 and not _digits(shown), "status is words only: %s" % shown)
	Game.battle_act("strike", "")
	var foe: Dictionary = Game.battle.get("foe", {})
	var foe_conds: Array = foe.get("conditions", [])
	var you = Game.party[0]
	check(foe_conds.is_empty() and you.conditions.is_empty(), "a live tie grazes, so the empty ring added nothing")
	check(not Game.any_sigil(), "duel strike writes no Sigil")
	var blob := "\n".join(Game.battle.get("log", []))
	check(blob.find("grazes") >= 0 and blob.find("No condition") >= 0, "graze words")
	check(not _digits(blob), "duel log has no digits: %s" % blob)
	check(blob.to_lower().find("hit point") < 0 and blob.to_lower().find("health") < 0, "no health words")

	Game.duel_rolls = [2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	Game.start_duel(true)
	Game.battle_act("strike", "")
	foe = Game.battle.get("foe", {})
	foe_conds = foe.get("conditions", [])
	check(foe_conds.size() == 1 and str(foe_conds[0]) == "Stunned", "present writes Stunned")
	check(not bool(foe.get("stunned_worse", false)), "present is not the worse grade")

	Game.duel_rolls = [3, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	Game.start_duel(true)
	Game.battle_act("strike", "")
	foe = Game.battle.get("foe", {})
	foe_conds = foe.get("conditions", [])
	check(foe_conds.size() == 1 and bool(foe.get("stunned_worse", false)), "worse writes one Stunned, and it sits worse")

	Game.duel_rolls = [6, 6, 6, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	Game.start_duel(true)
	Game.battle_act("strike", "")
	foe = Game.battle.get("foe", {})
	foe_conds = foe.get("conditions", [])
	check(foe_conds.size() == 2 and not bool(foe.get("stunned_worse", false)), "two conditions are not the worse grade")
	check(bool(Game.battle.get("over", false)) and str(Game.battle.get("winner", "")) == "foe_yield", "rival yields at two")
	check(not _digits(str(Game.last_result)), "yield text has no digits")

	Game.duel_rolls = [6, 6, 6, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	Game.start_duel(true)
	foe = Game.battle.get("foe", {})
	foe.conditions = ["Strain"]
	Game.battle_act("strike", "")
	foe = Game.battle.get("foe", {})
	check(bool(foe.get("out", false)) and str(Game.battle.get("winner", "")) == "player", "three conditions take them out, and that is not a yield")

	Game.duel_player_first = false
	Game.duel_rolls = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	Game.start_duel(true)
	Game.battle_act("guard", "")
	foe = Game.battle.get("foe", {})
	you = Game.party[0]
	check((foe.get("conditions", []) as Array).is_empty() and you.conditions.is_empty(), "guard still grazes a tie of ones")
	check(not bool(Game.battle.get("over", false)), "a graze does not end the duel")

	Game.duel_player_first = true
	Game.duel_rolls = [6, 6, 6, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	Game.start_duel(false)
	Game.battle_act("strike", "")
	check(str(Game.battle.get("kind", "")) == "standard", "standard kind")
	check(not bool(Game.battle.get("over", false)), "a standard fight does not yield at two")
	check((Game.battle.get("foe", {}).get("conditions", []) as Array).size() == 2, "standard fight still writes two")

	Game.duel_rolls = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	Game.start_duel(false)
	Game.battle.rounds = int(spec.get("MAX_ROUNDS", 60)) - 1
	Game.battle_act("strike", "")
	check(str(Game.battle.get("winner", "")) == "draw", "a long fight draws")
	check(not _digits(str(Game.last_result)), "draw text hides the round count")

	Game.start_duel(true)
	you = Game.party[0]
	you.conditions = ["Stunned", "Shiver"]
	Game.battle_act("yield", "")
	check(str(Game.battle.get("winner", "")) == "player_yield", "the player can yield at two")

	var conds: Dictionary = Content.b("conditions", {})
	Game.new_game("hunter", "1", "Walker")
	you = Game.party[0]
	you.conditions = ["Stunned"]
	you.stunned_worse = false
	check(Game.carry_penalty(you) == int(conds.get("STUNNED_CARRY_PENALTY", 0)), "one Stunned uses the present carry")
	you.stunned_worse = true
	check(Game.carry_penalty(you) == int(conds.get("STUNNED_CARRY_PENALTY_WORSE", 0)), "worse Stunned uses the worse carry")
	check(SaveGame.save_now(), "worse stun save")
	Game.new_game("clergy", "1", "Other")
	check(SaveGame.load_now(), "worse stun load")
	check(bool(Game.party[0].get("stunned_worse", false)), "worse stun survives a save")
	var cleared := Game.clear_dose_on(Game.party[0])
	check(cleared == "Stunned" and not bool(Game.party[0].get("stunned_worse", false)), "a dose clears the worse stun")

	var ids := {}
	for raw in Content.world_map.get("landmarks", []):
		ids[str(raw.get("id", ""))] = raw
	for id in ["river", "ferry", "graveyard"]:
		check(ids.has(id), "map slot " + id)
		check(not bool((ids[id] as Dictionary).get("ready", true)), id + " is not drawn yet")
	Game.note_explore("south_road", 2, 44)
	check(str(Game.explored_marks.get("river", "")) == "", "standing on the river does not discover it")
	check(str(Game.explored_marks.get("ferry", "")) == "", "ferry stays reserved")
	check(str(Game.explored_marks.get("graveyard", "")) == "", "graveyard stays reserved")
	check(Game.map_legend().find("river") < 0 and Game.map_legend().find("Ferry") < 0 and Game.map_legend().find("Graveyard") < 0, "reserved marks stay off the legend")

	Game.new_game("hunter", "1", "Walker")
	Game.edrun_known = true
	Game.start_battle("hostile")
	check(str(Game.battle.get("kind", "")) == "hostile", "a hostile opening stays a ghoul meeting")
	check(Game.any_sigil(), "a hostile strike still writes a Sigil")
	check(not Game.has_thread("thread7"), "a hostile strike still writes no thread7")

	Game.new_game("hunter", "1", "Walker")
	Game.level = 1
	Game.duel_lock_first = true
	Game.duel_player_first = true
	Game.duel_force_foe_stance = "strike"
	Game.duel_rolls = [1, 1, 1, 1, 1, 1]
	Game.party[0].conditions = ["Sigil", "Sigil"]
	Game.start_duel(true)
	var foe_sigils: Dictionary = Game.battle.get("foe", {})
	foe_sigils.conditions = ["Sigil", "Sigil"]
	check(not bool(Game.battle.get("over", false)), "two Sigils do not make Linnet yield")
	var duel_labels: Array = []
	for c2 in Game.battle_commands():
		duel_labels.append(str(c2.get("label", "")))
	check(duel_labels.has("Clear a Sigil"), "a duel can clear a Sigil")
	Game.battle_act("ease_sigil", "")
	check(Game.sigil_count(Game.party[0]) == 1, "the duel eases one Sigil")
	check(not Game.has_thread("thread7"), "a duel clear does not write Thread 7")
	var duel_log := "\n".join(Game.battle.get("exchange", []))
	check(duel_log.find("A Sigil eases.") >= 0 and not _digits(duel_log), "duel clear is words only: %s" % duel_log)

	Game.duel_lock_first = false
	Game.duel_force_foe_stance = ""
	Game.duel_rolls = []
	Game.level = 1


func _mark_keys() -> Dictionary:
	var keys := {}
	for raw in Game.map_marks():
		keys[str(raw.get("key", ""))] = true
	return keys


func _map_layer(file: String) -> Image:
	var tex := load("res://assets/approved/map/" + file) as Texture2D
	var img := tex.get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _png_size(path: String) -> Vector2i:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return Vector2i(-1, -1)
	var header := f.get_buffer(24)
	if header.size() < 24:
		return Vector2i(-1, -1)
	var w := (header[16] << 24) | (header[17] << 16) | (header[18] << 8) | header[19]
	var h := (header[20] << 24) | (header[21] << 16) | (header[22] << 8) | header[23]
	return Vector2i(w, h)


func _digits(text: String) -> bool:
	for i in text.length():
		var ch := text.substr(i, 1)
		if ch >= "0" and ch <= "9":
			return true
	return false


func _polish() -> void:
	Game.new_game("hunter", "1", "Ada")
	check(Game.hud_line().find("of 10") < 0, "carry is words")
	check(Game.carry_word(Game.party[0]) != "", "a pack has a carry word")
	for m in Game.party:
		m.food = 30
		m.doses = 30
		m.wood = 30
	var state := Game.cache_state
	var trust := Game.trust_of("town")
	var marks := Game.story_marks.size()
	Game.cache_act("strip")
	check(Game.cache_state == state, "a full pack does not scar the cairn")
	check(Game.trust_of("town") == trust, "a full pack does not drop trust")
	check(Game.story_marks.size() == marks, "a full pack writes no story mark")
	check(str(Game.last_result).find("room") >= 0, "a full pack is told there is no room")
	Game.new_game("hunter", "1", "Ada")
	Game.edrun_known = true
	Game.start_battle("window")
	Game.forced_wear = 0
	Game.party[0].conditions = ["Strain"]
	Game.battle.interposer = str(Game.party[0].id)
	Game._enemy_phase()
	var blog := "\n".join(Game.battle.get("log", []))
	check(blog.find("meant for") >= 0, "interpose names who the condition was meant for")
	check(blog.find(str(Game.party[0].name)) >= 0, "the interposer is named")
	Game.battle = {}
	Game.new_game("hunter", "1", "Ada")
	Game.forced_dice = [6, 6, 6]
	Game.resolve_song("help_heal_fix", "carry")
	var summary := str(Game.last_song.get("summary", ""))
	check(summary.find("target") < 0 and summary.find("reaches") < 0, "the song panel hides the target")
	check(summary.find("This song carries.") >= 0 or summary.find("This song falls short.") >= 0, "the song panel says whether it carries")
	Game.page_read()
	check(str(Game.last_result).find("You read the page aloud") >= 0, "reading shows the page")
	check(str(Game.last_result).find("Solace Codex") >= 0, "the page passage is in the result")
	check(Game.result_title == "A page, read aloud", "the page panel is titled")
	_repeat_lines()
	_layout_gap()
	var lore := str(Content.class_def("ferryman").get("draft_lore", ""))
	check(not lore.begins_with("DRAFT"), "ferryman lore drops the draft label")
	check(lore.find("flood and ebb") >= 0, "ferryman lore is the flood text")
	check(lore.find("placeholder") < 0, "class lore hides the placeholder line")
	check(Content.t("title_name").find("unset") < 0, "the title name is not the unset line")


func _repeat_lines() -> void:
	Game.new_game("hunter", "1", "Ada")
	Game.flags["visits_bram"] = 2
	Game.flags["bram_met"] = true
	check(Game.repeat_line("bram") == "Still waiting. The blankets can wait too, if the road can.", "bram waiting")
	Game.flags["visits_bram"] = 3
	check(Game.repeat_line("bram") == "I heard the road go quiet a while back. I'll stay behind you till it isn't.", "bram second")
	Game.bram_safe = true
	check(Game.repeat_line("bram") == "The road's behind me now. Thank you for the window.", "bram resolved")
	Game.flags["visits_tavi"] = 2
	Game.flags["tavi_told"] = true
	check(Game.repeat_line("tavi") == "Still here. Still asking Nim, not anyone smaller.", "tavi")
	Game.flags["visits_bresk"] = 2
	check(Game.repeat_line("bresk") == "Gate's open. Mind the step, it's mud all the way to the square.", "bresk")
	Game.edrun_known = true
	Game.flags["visits_bresk"] = 4
	check(Game.repeat_line("bresk") == "You kept the name. Good. Names are lighter when more than one person carries them.", "bresk name")
	Game.flags["visits_nim"] = 2
	check(Game.repeat_line("nim") == "The leaves dry slow in this damp. Everything does.", "nim")
	Game.medicine = "town"
	Game.flags["visits_nim"] = 4
	check(Game.repeat_line("nim") == "My hands remember the grind. I'll show the next pair when they ask.", "nim taught")
	Game.flags["visits_pell"] = 2
	check(Game.repeat_line("pell") == "Roots came in wet today. They'll dry.", "pell")
	Game.flags["caught"] = true
	Game.flags["visits_pell"] = 4
	check(Game.repeat_line("pell") == "I count my stock twice now. No hard words, just counting.", "pell caught")
	Game.flags["visits_ossa"] = 2
	check(Game.repeat_line("ossa") == "The drum's tuned. It won't stay that way in this weather.", "ossa")
	Game.chorus = true
	Game.flags["visits_ossa"] = 4
	check(Game.repeat_line("ossa") == "Two voices. That's how the line holds.", "ossa chorus")
	Game.flags["visits_linnet_gate"] = 2
	check(Game.repeat_line("linnet_gate") == "Still on this road. So am I.", "linnet")
	Game.flags["visits_linnet_gate"] = 1
	check(Game.repeat_line("linnet_gate") == "", "linnet's first visit stays the opening")
	Game.flags["visits_shrine"] = 4
	check(Game.repeat_line("shrine") == "", "the shrine has no repeat line")
	check(Game.repeat_line("sky") == "" and Game.repeat_line("sign") == "" and Game.repeat_line("pit") == "", "places have no repeat lines")
	Game.medicine = "camp"
	check(Game.repeat_line("camp_elder_after") == "Our healer's hands remember it now. Come back through when the rain lets up.", "elder camp")
	Game.medicine = "kept"
	check(Game.repeat_line("camp_elder_after") == "The sick slept better for tonight. Tomorrow is tomorrow.", "elder kept")
	Game.medicine = "town_pending"
	check(Game.repeat_line("camp_elder_after") == "We'll remember you meant it for someone. Come back through and tell us how the town took it.", "elder pending")
	Game.medicine = "town"
	check(Game.repeat_line("camp_elder_after") == "We'll remember you meant it for someone. Come back through and tell us how the town took it.", "elder town")
	Game.flags["visits_camp4"] = 2
	check(Game.repeat_line("camp4") == "Still grinding. Long, short, I'm learning which is which.", "healer")
	var folk: Dictionary = Game.populace[0]
	var fid := str(folk.get("id", ""))
	folk["quest"] = ""
	Game.flags["visits_" + fid] = 2
	var node := Game.folk_node(fid)
	check(str(node.get("text", "")).find("They nod to the rain and go back to what they were doing.") >= 0, "spun townsfolk")


func _layout_gap() -> void:
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.show_choices("A dose", "Choose who receives the dose.", ["Pell", "Bram", "Nim", "Ossa", "Back"], 0, true)
	check(hud._marked.size() >= 2, "dose picker has rows")
	if hud._marked.size() >= 2:
		var top: Button = hud._marked[0]
		var next: Button = hud._marked[1]
		var step := next.position.y - top.position.y
		var laid := top.custom_minimum_size.y
		check(step + 0.01 >= laid + 2.0, "dose row step %s covers the laid height %s" % [step, laid])
	hud.show_block("Pack", "Line.\n".repeat(30), [{"id": "dose", "label": "Use a dose"}, {"id": "save", "label": "Save"}, {"id": "close", "label": "Close"}], true)
	var body: RichTextLabel = hud._scroll
	var btn: Button = hud._marked[0]
	var body_bottom: float = body.position.y + body.get_parent().position.y + body.size.y
	check(body_bottom + 2.0 <= btn.position.y, "pack text ends above the buttons (%s vs %s)" % [body_bottom, btn.position.y])
	var menu := preload("res://scripts/pause_menu.gd").new()
	add_child(menu)
	menu.open_settings()
	var shown := {"music": false, "sound": false}
	_labels_of(menu, shown)
	check(bool(shown.music), "settings shows Music")
	check(bool(shown.sound), "settings shows Sound")
	menu.open_pause(false, true)
	var save_row := false
	for row in menu._rows:
		if str(row.get("id", "")) == "save":
			save_row = true
	check(not save_row, "the ending hides Save")
	menu.open_pause(false, false)
	save_row = false
	var dimmed := false
	for row in menu._rows:
		if str(row.get("id", "")) == "save":
			save_row = true
	for c in _walk(menu):
		if c is Button and str(c.text).find("Save") >= 0 and bool(c.get_meta("disabled_look", false)):
			dimmed = true
	check(save_row and dimmed, "other scenes quiet Save")
	var closed := {"v": ""}
	menu.picked.connect(func(action: String): closed.v = action)
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	menu._input(start)
	check(str(closed.v) == "resume", "start closes the pause menu")
	var before := menu.index
	var down := InputEventJoypadButton.new()
	down.button_index = JOY_BUTTON_DPAD_DOWN
	down.pressed = true
	menu._input(down)
	check(menu.index != before, "the d-pad moves the pause menu")
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = -0.8
	menu.page = "settings"
	menu._draw_page()
	var music_before := Settings.music
	menu.index = 0
	menu._input(stick)
	check(Settings.music == maxi(0, music_before - 2), "the stick nudges music by one pip")
	Settings.set_value("music", music_before)
	hud.show_choices("Bresk", "The gate.", ["Leave the gate."], 0, true)
	check(_has_menu(hud), "dialogue has a menu button")
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.45, 0.32, 0.18))
	hud.show_map(ImageTexture.create_from_image(img), "Ink is a region only glimpsed.", [], Vector2(480, 270))
	check(_has_menu(hud), "the road book has a menu button")
	check(is_equal_approx(hud._map_scale, 1.0), "the book opens at reading size")
	hud.map_zoom(-1)
	check(is_equal_approx(hud._map_scale, 0.5), "wider fits the whole sheet")
	var wider := hud._map_btns.get("map_out") as Button
	check(wider != null and bool(wider.get_meta("disabled_look", false)), "wider is quiet at the edge")
	hud.show_map(ImageTexture.create_from_image(img), "A pale sketch.", [], Vector2(160, 370))
	var home_x: float = hud._map_cam.x
	hud.map_zoom(-1)
	hud.map_zoom(1)
	var back_x: float = hud._map_cam.x
	check(absf(back_x - home_x) < 80.0, "closer returns toward where you stand")
	hud.show_battle({"party": [], "labels": ["Strike", "Speak", "Sing", "Cure"], "log": "A line.", "status": "Edrun", "duel": false, "selected": 0, "active": -1})
	var btn_top := 1000.0
	for c in hud._root.get_children():
		if c is Button and not c.is_queued_for_deletion() and c.position.y > 160.0 and c.position.y < btn_top:
			btn_top = c.position.y
	check(hud._note_band.position.y >= hud._log_rect.position.y + hud._log_rect.size.y - 0.1, "the note sits below the log")
	check(hud._note_band.position.y + hud._note_band.size.y <= btn_top + 0.1, "the note sits above the commands")
	hud._cond_note = Game.condition_tooltip("Shiver")
	hud._show_cond_note()
	check(hud._cond_label != null and is_equal_approx(hud._cond_label.position.y, hud._note_band.position.y), "the note uses the parchment strip")
	var tip := ""
	if hud._cond_label != null and hud._cond_label.get_child_count() > 0:
		tip = str(hud._cond_label.get_child(0).text)
	check(tip == Game.condition_tooltip("Shiver"), "the strip keeps the Shiver words")
	hud.show_wheel({"ledger": false, "place": "brindle", "person": {"name": "Pell"}, "count": 1, "index": 0, "card": "A stall.", "portraits": []})
	check(_has_menu(hud), "the wheel has a menu button")
	var main = preload("res://scripts/main.gd").new()
	add_child(main)
	main.mode = "map"
	main.hud.show_map(ImageTexture.create_from_image(img), "A pale sketch.", [], Vector2(480, 270))
	var cam_x: float = main.hud._map_cam.x
	var right := InputEventJoypadButton.new()
	right.button_index = JOY_BUTTON_DPAD_RIGHT
	right.pressed = true
	main._unhandled_input(right)
	check(main.hud._map_cam.x > cam_x, "the d-pad pans the book")
	var shoulder := InputEventJoypadButton.new()
	shoulder.button_index = JOY_BUTTON_LEFT_SHOULDER
	shoulder.pressed = true
	main._unhandled_input(shoulder)
	check(is_equal_approx(main.hud._map_scale, 0.5), "a shoulder button zooms the book out")
	var pan := InputEventJoypadMotion.new()
	pan.axis = JOY_AXIS_LEFT_X
	pan.axis_value = 0.2
	main.hud._map_scale = 1.0
	main.hud._clamp_map()
	main._unhandled_input(pan)
	var held_x: float = main.hud._map_cam.x
	pan.axis_value = 0.9
	main._unhandled_input(pan)
	check(main.hud._map_cam.x > held_x, "the stick pans the book")
	Game.season_turned = false
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	back.pressed = true
	main._unhandled_input(back)
	check(main.mode == "explore", "B closes the book")
	main.mode = "map"
	var menu_start := InputEventJoypadButton.new()
	menu_start.button_index = JOY_BUTTON_START
	menu_start.pressed = true
	main._unhandled_input(menu_start)
	check(main.pause_menu.open, "start still opens the pause menu")
	get_tree().paused = false
	main.queue_free()
	hud.queue_free()
	menu.queue_free()


func _legend_lines(legend: String, name: String) -> int:
	var n := 0
	for raw in legend.split("\n"):
		var line := str(raw).strip_edges()
		if line == name or line.begins_with(name + ",") or line.begins_with(name + " —"):
			n += 1
	return n


func _run7() -> void:
	Game.new_game("hunter", "1", "Walker")
	check(Game.page_where() == "The page is with you.", "the page reads as yours")
	Game.page.holder = "cache"
	check(Game.page_where() == "The page is in the cairn.", "the page reads as stored")
	var mate: Dictionary = Game.party[1]
	Game.page.holder = str(mate.get("id", ""))
	check(Game.page_where() == "The page is with %s." % str(mate.get("name", "")), "the page names who carries it")
	check(Game.pack_text().find("Page you") < 0 and Game.pack_text().find("Page cache") < 0, "the pack does not say Page you")
	Game.note_explore("brindle", 18, 14)
	check(Game.map_note.find("Brindle Hollow") >= 0, "arrival is announced")
	for step in 4:
		Game.note_explore("brindle", 18, 15 + step)
	check(Game.map_note == "", "the arrival line fades after a few steps")
	Game.map_note = "You arrive at Brindle Hollow."
	Game.dismiss_place_note()
	check(Game.map_note == "", "talking or a menu clears the arrival line")
	Game.party[0].conditions = ["Shiver", "Shiver"]
	var hudl := Game.hud_line()
	check(hudl.find("Shiver") >= 0 and hudl.find("HP") < 0 and hudl.find("Shiver, Shiver") < 0, "the road shows a condition in words: " + hudl)
	var soft := Game._duel_grade_line("present", "Probe", ["Stunned"], false)
	var hard := Game._duel_grade_line("worse", "Probe", ["Stunned"], true)
	check(soft.begins_with("The blow lands.") and soft.find("present") < 0, "a landed blow is plain: " + soft)
	check(hard.find("worse") < 0 and hard.find("can carry less") >= 0, "a hard blow is plain: " + hard)
	check(not _digits(soft) and not _digits(hard) and not _digits(Game.duel_hint()), "duel words have no digits")
	check(Game.duel_hint().find("Strike") >= 0 and Game.duel_hint().find("Press") >= 0 and Game.duel_hint().find("Guard") >= 0, "the first round names the three blows")
	Game.edrun_known = true
	Game.start_battle("window")
	var first: Dictionary = Game.party[0]
	var second: Dictionary = Game.party[1]
	first.out = true
	Game._advance_turn(str(first.get("id", "")))
	check(str(Game.current_actor().get("id", "")) == str(second.get("id", "")), "an out traveller does not skip the next")
	first.out = false
	Game.refresh_out(first)
	Game.battle.turn = 0
	Game._advance_turn(str(first.get("id", "")))
	check(str(Game.current_actor().get("id", "")) == str(second.get("id", "")), "the turn passes to the next living traveller")


func _run8() -> void:
	Game.new_game("hunter", "1", "Walker")
	var bar := Game.hud_line()
	var trust := str(bar.split("\n")[-1])
	check(trust == Game.trust_line(), "the top bar ends with the relationship line")
	check(not _digits(trust), "the top bar relationship line has no digits: " + trust)
	check(trust.find("Town") < 0 and trust.find(Game.will_do("town")) >= 0, "the top bar uses the town phrase")
	check(trust.find(Game.will_do("camp")) >= 0 and trust.find(Game.will_do("linnet")) >= 0, "the top bar uses the camp and Linnet phrases")
	check(bar.find("Food") >= 0, "food counts stay on the road")
	var pack := Game.pack_text()
	check(pack.find("Town. " + Game.will_do("town")) >= 0, "the pack names the town in words")
	check(pack.find("Camp. " + Game.will_do("camp")) >= 0, "the pack names the camp in words")
	check(pack.find("Linnet. " + Game.will_do("linnet")) >= 0, "the pack names Linnet in words")
	check(pack.find("Practice.") >= 0 and not _digits(pack), "practice stays and the pack has no digits")
	for raw in pack.split("\n"):
		var row := str(raw)
		if row.begins_with("Town.") or row.begins_with("Camp.") or row.begins_with("Linnet.") or row.begins_with("Bresk.") or row.begins_with("Nim."):
			check(not _digits(row), "a pack relationship has no digits: " + row)
	Game.trust["town"] = 2
	Game.trust["camp"] = -1
	Game.trust["linnet"] = -2
	var shifted := str(Game.hud_line().split("\n")[-1])
	check(not _digits(shifted), "moved trust is still words: " + shifted)
	check(Game.will_do("linnet") == "Linnet keeps score, and will still meet a duel.", "the low-trust Linnet line stays")
	check(shifted.find(Game.will_do("linnet")) >= 0, "Linnet's low-trust line is the one the pack uses")
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	var party: Array = []
	for _n in 4:
		party.append({"name": "Ada", "conds": "Stunned,Shiver,Strain,Sigil", "out": false, "tex": null})
	hud.show_battle({
		"party": party,
		"labels": ["Strike", "Speak", "Sing"],
		"log": "A line.",
		"status": "Edrun",
		"duel": false,
		"selected": 0,
		"active": 0,
	})
	var hits: Array = []
	for c in _walk(hud):
		if c is BaseButton and c.get_child_count() > 0 and c.get_child(0) is TextureRect:
			hits.append(c)
	check(hits.size() == 16, "four travellers show four condition targets each")
	var art_ok := true
	var hit_ok := true
	for c in hits:
		var btn := c as BaseButton
		if btn.custom_minimum_size.x < 21.5 or btn.custom_minimum_size.y < 21.5:
			hit_ok = false
		if btn.size.x < 21.5 or btn.size.y < 21.5:
			hit_ok = false
		var icon := btn.get_child(0) as TextureRect
		if absf(icon.size.x - 16.0) > 0.5 or absf(icon.size.y - 16.0) > 0.5:
			art_ok = false
	check(hit_ok, "condition targets are at least 22")
	check(art_ok, "condition art stays 16")
	var overlap := false
	for a in hits.size():
		for b in range(a + 1, hits.size()):
			var ba := hits[a] as Control
			var bb := hits[b] as Control
			var inter := Rect2(ba.position, ba.size).intersection(Rect2(bb.position, bb.size))
			if inter.size.x > 0.5 and inter.size.y > 0.5:
				overlap = true
	check(not overlap, "condition targets do not overlap")
	check(is_equal_approx(hud._note_band.size.y, 26.0), "the note strip is two lines")
	_check_note_gap(hud, "battle")
	var sigil := Game.condition_tooltip("Sigil")
	check(_sigil_fits(hud, sigil), "the Sigil note fits the battle strip")
	hud.show_battle({
		"party": [party[0]],
		"labels": ["Strike", "Press", "Guard"],
		"log": "A line.",
		"status": "Linnet",
		"duel": true,
		"foe_name": "Linnet",
		"foe_conds": "Sigil",
		"selected": 0,
		"active": 0,
	})
	check(is_equal_approx(hud._note_band.size.y, 26.0), "a duel uses the same strip")
	_check_note_gap(hud, "duel")
	check(_sigil_fits(hud, sigil), "the Sigil note fits the duel strip")
	Settings.large_text = true
	hud.show_battle({"party": [], "labels": ["Strike"], "log": "A line.", "status": "Edrun", "duel": true, "selected": 0, "active": -1})
	check(is_equal_approx(hud._note_band.size.y, 30.0), "larger text grows the strip to 30")
	_check_note_gap(hud, "large duel")
	check(_sigil_fits(hud, sigil), "the Sigil note fits the taller strip")
	Settings.large_text = false
	hud._inset_test = Vector4(0, 0, 0, 0)
	hud.show_explore("Brindle Hollow  ·  Dawn\nFood 1   Doses 1   Wood 1\nAda steady\n" + Game.trust_line(), "The camp.", "")
	var speak := _find_button(hud, "Speak")
	var menu := _find_button(hud, "Menu")
	check(speak != null and is_equal_approx(speak.position.x, 520.0) and is_equal_approx(speak.position.y, 300.0), "no inset leaves Speak where it was")
	check(menu != null and is_equal_approx(menu.position.x, 528.0) and is_equal_approx(menu.position.y, 212.0), "no inset leaves Menu where it was")
	check(_panel_ends_at(hud, 84.0, 528.0), "no inset leaves the objective beside the column")
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.4, 0.3, 0.2))
	hud.show_map(ImageTexture.create_from_image(img), "A pale sketch.", [], Vector2(160, 370))
	var close := hud._map_btns.get("map_close") as Button
	var west := hud._map_btns.get("map_w") as Button
	check(west != null and is_equal_approx(west.position.x, 8.0) and is_equal_approx(west.position.y, 286.0), "no inset leaves the road book row")
	check(close != null and is_equal_approx(close.position.x, 536.0) and is_equal_approx(close.size.x, 84.0), "no inset leaves Close")
	check(hud._map_clip != null and is_equal_approx(hud._map_clip.size.x, 480.0) and is_equal_approx(hud._map_clip.size.y, 270.0), "no inset leaves the map frame")
	var book_menu := _find_button(hud, "Menu")
	check(book_menu != null and is_equal_approx(book_menu.position.x, 522.0) and is_equal_approx(book_menu.position.y, 12.0), "no inset leaves the road book menu")
	hud._inset_test = Vector4(12, 0, 36, 28)
	hud.show_explore("Brindle Hollow\nFood 1\nAda steady\n" + Game.trust_line(), "The camp.", "")
	speak = _find_button(hud, "Speak")
	menu = _find_button(hud, "Menu")
	var view := hud.get_viewport().get_visible_rect().size
	check(speak != null and speak.position.x + 104.0 <= view.x - 36.0 + 0.1, "Speak stays inside a right inset")
	check(menu != null and menu.position.x + 100.0 <= view.x - 36.0 + 0.1, "Menu stays inside a right inset")
	check(speak != null and speak.position.y + 36.0 <= view.y - 28.0 + 0.1, "Speak stays above a bottom inset")
	var column := _find_button(hud, "Pack")
	check(column != null and _panel_ends_at(hud, column.position.y - 20.0, column.position.x), "the objective stops before the shifted column")
	check(_panel_ends_at(hud, 4.0, view.x - 36.0), "the top bar stays inside a right inset")
	hud.show_map(ImageTexture.create_from_image(img), "A pale sketch.", [], Vector2(160, 370))
	close = hud._map_btns.get("map_close") as Button
	west = hud._map_btns.get("map_w") as Button
	check(west != null and west.position.x >= 12.0 - 0.1, "the road book row starts inside a left inset")
	check(close != null and close.position.x + close.size.x <= view.x - 36.0 + 0.1, "the road book row ends inside a right inset")
	check(close != null and close.position.y + close.size.y <= view.y - 28.0 + 0.1, "the road book row sits above a bottom inset")
	check(hud._map_clip != null and close != null and hud._map_clip.position.y + hud._map_clip.size.y <= close.position.y + 0.1, "the map stays above the road book row")
	book_menu = _find_button(hud, "Menu")
	check(book_menu != null and book_menu.position.x + book_menu.size.x <= view.x - 36.0 + 0.1, "the road book menu stays inside a right inset")
	hud._inset_test = Vector4(-1, -1, -1, -1)
	hud.queue_free()


func _check_note_gap(hud, where: String) -> void:
	var btn_top := 1000.0
	for c in hud._root.get_children():
		if c is Button and not c.is_queued_for_deletion() and c.position.y > 170.0 and c.custom_minimum_size.x > 40.0 and c.position.y < btn_top:
			btn_top = c.position.y
	check(hud._note_band.position.y >= hud._log_rect.position.y + hud._log_rect.size.y - 0.1, "the note stays under the log in " + where)
	check(hud._note_band.position.y + hud._note_band.size.y <= btn_top + 0.1, "the note stays above the commands in " + where)


func _sigil_fits(hud, sigil: String) -> bool:
	hud._cond_note = sigil
	hud._show_cond_note()
	if hud._cond_label == null or hud._cond_label.get_child_count() < 1:
		check(false, "the Sigil note did not draw")
		return false
	var lab := hud._cond_label.get_child(0) as RichTextLabel
	var shown := str(lab.text)
	check(shown == sigil, "the Sigil note is not shortened")
	var strip := float(hud._note_band.size.y)
	var fills := is_equal_approx(lab.size.y, strip)
	check(fills, "the Sigil note fills the strip")
	var size := 11 + Settings.label_bonus()
	var lines := _wrap_lines(hud.font, shown, lab.size.x, size)
	check(lines >= 1 and lines <= 2, "the Sigil note wraps to two lines (lines=%s width=%s size=%s)" % [lines, lab.size.x, size])
	return shown == sigil and fills and lines <= 2


func _wrap_lines(font: Font, text: String, width: float, size: int) -> int:
	if font == null or text == "":
		return 0
	var lines := 1
	var line := ""
	for word in text.split(" ", false):
		var trial := word if line == "" else line + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
			lines += 1
			line = word
		else:
			line = trial
	return lines


func _run9() -> void:
	Game.new_game("hunter", "1", "Walker")
	var joined := "\n".join(Game.ending_lines())
	for id in ["town", "camp", "linnet", "bresk", "nim"]:
		var sentence: String = id.capitalize() + ". " + Game.will_do(id)
		check(joined.find(sentence) >= 0, "the ending uses the pack sentence for " + id)
	check(joined.find("Trust. Town") < 0, "the ending drops the digit trust list")
	for raw in joined.split("\n"):
		var row := str(raw)
		if row.begins_with("Town.") or row.begins_with("Camp.") or row.begins_with("Linnet.") or row.begins_with("Bresk.") or row.begins_with("Nim."):
			check(not _digits(row), "an ending relationship has no digits: " + row)
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud._inset_test = Vector4(0, 0, 0, 0)
	var plain := "The plague years. Medieval and future at once."
	hud.show_choices("", plain, ["Continue"], 0)
	var quiet := _first_panel(hud)
	check(quiet != null and is_equal_approx(quiet.position.x, 16.0) and is_equal_approx(quiet.position.y, 248.0) and is_equal_approx(quiet.size.x, 608.0) and is_equal_approx(quiet.size.y, 100.0), "a short page keeps its box")
	var intro := plain + "\n\nYour practice deepens."
	hud.show_choices("", intro, ["Continue"], 0)
	var note := _find_label(hud, "Your practice deepens.")
	var cont := _find_button_contains(hud, "Continue")
	var box := _first_panel(hud)
	check(note != null and cont != null and box != null, "the first page shows the level note and Continue")
	if note != null and cont != null and box != null:
		var story_keeps := false
		for c in _walk(hud):
			if c is RichTextLabel and c != note and str(c.text).find(plain) >= 0 and str(c.text).find("Your practice deepens") < 0:
				story_keeps = true
		check(story_keeps, "the intro sentence stays in the page")
		var note_r := note.get_global_rect()
		var cont_r := cont.get_global_rect()
		var box_r := box.get_global_rect()
		check(not note.scroll_active, "the level note does not scroll")
		check(note_r.position.y >= box_r.position.y - 0.5 and note_r.end.y <= box_r.end.y + 0.5, "the level note sits inside its box")
		check(cont_r.end.y <= box_r.position.y + 0.5, "Continue sits above the box")
	hud.show_explore("Brindle Hollow\nFood 1\nAda steady\n" + Game.trust_line(), "The camp.", "")
	var left := _find_button(hud, "<")
	var down := _find_button(hud, "v")
	check(left != null and is_equal_approx(left.position.x, 16.0) and is_equal_approx(left.position.y, 250.0), "no inset leaves the d-pad")
	check(down != null and is_equal_approx(down.position.x, 64.0) and is_equal_approx(down.position.y, 294.0), "no inset leaves the d-pad down")
	hud._inset_test = Vector4(44, 0, 44, 21)
	var frame := hud._content_frame()
	var safe_right := hud._view_size().x - 44.0
	hud.show_map(ImageTexture.create_from_image(_swatch()), "A pale sketch.", [], Vector2(160, 370))
	var ids := ["map_w", "map_e", "map_n", "map_s", "map_in", "map_out", "map_close"]
	var prev_end := -1.0
	var row_ok := true
	var apart := true
	for id in ids:
		var btn := hud._map_btns.get(id) as Button
		if btn == null or btn.position.x < frame.position.x - 0.6 or btn.position.x + btn.size.x > safe_right + 0.6:
			row_ok = false
		if btn != null and prev_end > btn.position.x + 0.5:
			apart = false
		if btn != null:
			prev_end = btn.position.x + btn.size.x
	check(row_ok, "side insets keep the road book row inside the safe edge")
	check(apart, "side insets keep the road book buttons from overlapping")
	var close := hud._map_btns.get("map_close") as Button
	check(close != null and close.position.x + close.size.x <= safe_right + 0.1, "Close stays at or before the safe edge")
	hud.show_explore("Brindle Hollow\nFood 1\nAda steady\n" + Game.trust_line(), "The camp.", "")
	check(_in_frame(_find_button(hud, "<"), frame) and _in_frame(_find_button(hud, "v"), frame), "side insets keep the d-pad inside")
	hud.show_choices("", intro, ["Continue"], 0)
	check(_in_frame(_first_panel(hud), frame) and _in_frame(_find_button_contains(hud, "Continue"), frame), "side insets keep the dialogue inside")
	hud.show_block("Pack", "A pack.", [{"label": "Close", "id": "close"}])
	check(_in_frame(_first_panel(hud), frame) and _in_frame(_find_button_contains(hud, "Close"), frame), "side insets keep the pack inside")
	var party: Array = []
	for _n in 4:
		party.append({"name": "Ada", "conds": "Stunned,Shiver,Strain,Sigil", "out": false, "tex": null})
	hud.show_battle({
		"party": party,
		"labels": ["Strike", "Speak", "Sing"],
		"log": "A line.",
		"status": "Edrun",
		"duel": false,
		"selected": 0,
		"active": 0,
	})
	var strike := _find_button_contains(hud, "Strike")
	var log := _find_label_contains(hud, "A line.")
	check(_in_frame(strike, frame) and _in_frame(log, frame), "side insets keep the battle controls inside")
	var hits_ok := true
	for c in _walk(hud):
		if c is BaseButton and c.get_child_count() > 0 and c.get_child(0) is TextureRect:
			var btn := c as BaseButton
			if btn.custom_minimum_size.x < 21.5 or btn.size.x < 21.5:
				hits_ok = false
	check(hits_ok, "inset battle targets stay at least 22")
	hud.show_battle({
		"party": [party[0]],
		"labels": ["Strike", "Press", "Guard"],
		"log": "A line.",
		"status": "Linnet",
		"duel": true,
		"foe_name": "Linnet",
		"foe_conds": "Sigil",
		"selected": 0,
		"active": 0,
	})
	check(_in_frame(_find_button_contains(hud, "Guard"), frame) and _in_frame(_find_label_contains(hud, "A line."), frame), "side insets keep the duel controls inside")
	hud.show_wheel({"ledger": false, "place": "brindle", "person": {"name": "Ada"}, "count": 1, "index": 0, "card": "A neighbour."})
	check(_in_frame(_find_button(hud, "Prev"), frame) and _in_frame(_find_button(hud, "Close"), frame), "side insets keep the wheel row inside")
	hud._inset_test = Vector4(-1, -1, -1, -1)
	hud.queue_free()


func _run10() -> void:
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	var party: Array = []
	for _n in 4:
		party.append({"name": "Ada", "conds": "Stunned,Shiver,Strain,Sigil", "out": false, "tex": null})
	var battle_labels: Array = ["Strike", "Speak", "Sing the name", "Dose", "Send Bram north", "Sing for the Edrun that was", "Guard", "Press", "Withdraw"]
	var cases := [
		{"name": "right", "inset": Vector4(0, 0, 44, 0)},
		{"name": "left", "inset": Vector4(44, 0, 0, 0)},
		{"name": "mixed", "inset": Vector4(12, 0, 36, 28)},
		{"name": "portrait", "inset": Vector4(0, 47, 0, 34)},
	]
	for raw in cases:
		var spec: Dictionary = raw
		var name: String = str(spec.name)
		hud._inset_test = spec.inset
		var frame: Rect2 = hud._content_frame()
		hud.show_explore("Brindle Hollow\nFood 1\nAda steady\n" + Game.trust_line(), "The camp.", "")
		_assert_safe(hud, frame, name + " explore")
		if name == "portrait":
			var bar := _first_panel(hud)
			check(bar != null and bar.position.y >= 47.0 - 0.5, "portrait explore keeps the top bar under the inset")
		hud.show_choices("", "The plague years. Medieval and future at once.\n\nYour practice deepens. Level 2.", ["Continue"], 0)
		_assert_safe(hud, frame, name + " dialogue")
		var talk := _first_panel(hud)
		check(talk != null and talk.position.x >= frame.position.x - 1.0 and talk.position.x + talk.size.x <= frame.end.x + 1.0, name + " dialogue stays on both edges")
		hud.show_block("Pack", "Pack line one.\nPack line two.\nPack to the title.", [
			{"label": "Use a dose", "id": "dose"},
			{"label": "Close", "id": "close"},
		])
		_assert_safe(hud, frame, name + " pack")
		_assert_text_clears(hud, name + " pack")
		hud.show_block("The season turns", "A neglected cairn is a mark on the stretch.\n\nTown. The square has not decided.", [
			{"label": "Keep this one save", "id": "keep"},
			{"label": "Back to the title", "id": "title"},
		], true)
		_assert_safe(hud, frame, name + " ending")
		_assert_text_clears(hud, name + " ending")
		hud.show_battle({
			"party": party,
			"labels": battle_labels,
			"log": "A line.",
			"status": "Edrun · Written",
			"duel": false,
			"selected": 0,
			"active": 0,
		})
		_assert_safe(hud, frame, name + " battle")
		if name == "portrait":
			_check_aurora(hud, "portrait battle")
		var status := _find_label_contains(hud, "Edrun")
		check(status != null and status.get_global_rect().position.y >= frame.position.y - 1.0, name + " battle status clears the top inset")
		var hits_ok := true
		for c in _walk(hud):
			if c is BaseButton and c.get_child_count() > 0 and c.get_child(0) is TextureRect:
				var hit := c as BaseButton
				if hit.custom_minimum_size.x < 21.5 or hit.size.x < 21.5:
					hits_ok = false
		check(hits_ok, name + " battle targets stay at least 22")
		hud.show_battle({
			"party": [party[0]],
			"labels": ["Strike", "Press", "Guard"],
			"log": "A line.",
			"status": "Linnet stands ready",
			"duel": true,
			"foe_name": "Linnet",
			"foe_conds": "Sigil",
			"selected": 0,
			"active": 0,
		})
		_assert_safe(hud, frame, name + " duel")
		if name == "portrait":
			_check_aurora(hud, "portrait duel")
		var foe_line := _find_label_contains(hud, "stands ready")
		check(foe_line != null and foe_line.get_global_rect().position.y >= frame.position.y - 1.0, name + " duel status clears the top inset")
		hud.show_wheel({"ledger": false, "place": "brindle", "person": {"name": "Ada"}, "count": 1, "index": 0, "card": "A neighbour."})
		_assert_safe(hud, frame, name + " wheel")
		check(_in_frame(_find_button(hud, "Prev"), frame) and _in_frame(_find_button(hud, "Close"), frame), name + " wheel row stays inside")
	await _portrait_bars(hud)
	hud._inset_test = Vector4(-1, -1, -1, -1)
	hud.queue_free()
	_prove_display_overlap()


func _portrait_bars(hud) -> void:
	Settings.large_text = true
	hud._inset_test = Vector4(0, 47, 0, 34)
	var ending := "\n".join(Game.ending_lines())
	hud.show_block("The season turns", ending, [
		{"label": "Keep this one save", "id": "keep"},
		{"label": "Back to the title", "id": "title"},
	], true)
	check(_block_clears(hud), "portrait Larger text keeps the ending above Keep this one save")
	check(hud._scroll != null and hud._scroll.scroll_active, "portrait Larger text lets the ending scroll")
	check(str(hud._scroll.text).find("The dose was never decided.") >= 0, "the ending still carries the Northlight line")
	check(hud._scroll is RichTextLabel and _whole_line_box(hud._scroll), "portrait Larger text ending shows whole lines")
	await get_tree().process_frame
	var end_body := hud._scroll as RichTextLabel
	var end_bar := end_body.get_v_scroll_bar()
	var end_content := end_body.get_content_height()
	end_bar.value = 17
	check(_line_aligned(end_body) and end_bar.value > 1.0, "the ending scroll sits on a whole line")
	end_bar.value = 100000
	check(_scrolled_to_end(end_body), "the ending's last scroll step reaches the scrollbar end")
	if end_content > end_body.size.y + 1.0:
		check(_last_line_visible(end_body), "the ending scrolls to its last line")
	end_bar.value = 0
	hud.scroll_body(40)
	check(_line_aligned(end_body), "a page step on the ending is whole lines")
	hud.show_block("Pack", Game.pack_text(), [
		{"label": "Use a dose", "id": "dose"},
		{"label": "Close", "id": "close"},
	], true)
	check(_block_clears(hud), "portrait Larger text keeps the pack above Use a dose")
	check(hud._scroll != null and hud._scroll.scroll_active, "portrait Larger text lets the pack scroll")
	check(hud._scroll is RichTextLabel and _whole_line_box(hud._scroll), "portrait Larger text pack shows whole lines")
	await get_tree().process_frame
	var pack_body := hud._scroll as RichTextLabel
	var pack_bar := pack_body.get_v_scroll_bar()
	pack_bar.value = 17
	check(_line_aligned(pack_body) or _scrolled_to_end(pack_body), "the pack scroll sits on a whole line")
	pack_bar.value = 100000
	check(_scrolled_to_end(pack_body) and _last_line_visible(pack_body), "the pack scrolls to its last line")
	var insets := [
		{"name": "right", "inset": Vector4(0, 0, 44, 0)},
		{"name": "left", "inset": Vector4(44, 0, 0, 0)},
		{"name": "mixed", "inset": Vector4(12, 0, 36, 28)},
		{"name": "sides", "inset": Vector4(44, 0, 44, 21)},
		{"name": "portrait", "inset": Vector4(0, 47, 0, 34)},
		{"name": "tall", "inset": Vector4(28, 36, 28, 24)},
	]
	for raw in insets:
		var spec: Dictionary = raw
		hud._inset_test = spec.inset
		var where := str(spec.name)
		hud.show_block("The season turns", ending, [
			{"label": "Keep this one save", "id": "keep"},
			{"label": "Back to the title", "id": "title"},
		], true)
		await get_tree().process_frame
		var scrolled := hud._scroll as RichTextLabel
		if scrolled != null:
			scrolled.get_v_scroll_bar().value = 100000
		check(scrolled != null and _last_line_visible(scrolled), "the ending scrolls to its last line (" + where + ")")
		hud.show_block("Pack", Game.pack_text(), [
			{"label": "Use a dose", "id": "dose"},
			{"label": "Close", "id": "close"},
		], true)
		await get_tree().process_frame
		var packed := hud._scroll as RichTextLabel
		check(packed != null and packed.scroll_active and _whole_line_box(packed), "Larger text pack shows whole lines (" + where + ")")
		if packed != null:
			packed.get_v_scroll_bar().value = 100000
		check(packed != null and _scrolled_to_end(packed) and _last_line_visible(packed), "the pack scrolls to its last line (" + where + ")")
		check(_block_clears(hud), "Larger text pack stays above Use a dose (" + where + ")")
	Settings.large_text = false


func _block_clears(hud) -> bool:
	var body := hud._scroll as RichTextLabel
	if body == null:
		return false
	var top_of_body := body.get_global_rect().position.y
	var bottom := top_of_body + float(body.get_meta("laid_h", body.size.y))
	var found := false
	for c in _walk(hud):
		if not (c is Button) or not _alive(c):
			continue
		var btn := c as Button
		if btn.custom_minimum_size.x < 40.0:
			continue
		var top := btn.get_global_rect().position.y
		if top + 1.0 < top_of_body:
			continue
		found = true
		if bottom > top + 0.5:
			return false
	return found


func _check_aurora(hud, where: String) -> void:
	var glow: TextureRect = null
	for c in _walk(hud):
		if c is TextureRect and _alive(c) and c.get_meta("backdrop", false):
			glow = c
			break
	check(glow != null and is_equal_approx(glow.position.y, 51.0), where + " aurora sits at the safe top")


func _run11() -> void:
	_sigil_blots()
	_wheel_lines()
	_camp_choices()


func _sigil_blots() -> void:
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud._inset_test = Vector4(0, 0, 0, 0)
	var party: Array = [
		{"name": "Ada", "conds": "Sigil", "out": false, "tex": null},
		{"name": "Bram", "conds": "Sigil, Sigil, Sigil", "out": false, "tex": null},
		{"name": "Nim", "conds": "Stunned,worse", "out": false, "tex": null},
	]
	hud.show_battle({
		"party": party,
		"labels": ["Strike", "Press", "Guard"],
		"log": "A line.",
		"status": "Edrun",
		"duel": false,
		"selected": 0,
		"active": 0,
	})
	var sigil_rows: Array = []
	var stunned: BaseButton = null
	var seen := {}
	for c in _walk(hud):
		if not (c is BaseButton) or not _alive(c) or c.get_child_count() < 1 or not (c.get_child(0) is TextureRect):
			continue
		var btn := c as BaseButton
		var key := str(btn.position.x) + ":" + str(btn.position.y)
		if seen.has(key):
			continue
		seen[key] = true
		var icon := btn.get_child(0) as TextureRect
		var atlas := icon.texture as AtlasTexture
		if atlas != null and is_equal_approx(atlas.region.position.y, 48.0):
			sigil_rows.append(btn)
		if atlas != null and is_equal_approx(atlas.region.position.y, 0.0) and atlas.region.position.x > 20.0:
			stunned = btn
	check(sigil_rows.size() == 3, "each traveller has a Sigil icon")
	check(_blot_count(sigil_rows[0]) == 1 and _blot_count(sigil_rows[1]) == 3, "Sigil blots show the count up to three")
	check(_condition_strips(hud).size() == 3, "each traveller row has a parchment strip")
	check(_strips_behind_icons(hud), "each strip sits two pixels behind its row")
	check(stunned != null, "a worse Stunned still uses its own mark")
	hud.show_battle({
		"party": [party[0]],
		"labels": ["Strike", "Press", "Guard"],
		"log": "A line.",
		"status": "Linnet",
		"duel": true,
		"foe_name": "Linnet",
		"foe_conds": "Sigil, Sigil",
		"selected": 0,
		"active": 0,
	})
	check(_condition_strips(hud).size() == 2, "a duel keeps a strip for the traveller and the foe")
	check(_strips_behind_icons(hud), "the duel strips stay behind the icons")
	var foe_blots := 0
	for c in _walk(hud):
		if c is ColorRect and _alive(c) and c.get_meta("sigil_blot", false) == true:
			foe_blots += 1
	check(foe_blots == 3, "a duel draws one blot per Sigil on the traveller and the foe")
	hud.queue_free()


func _blot_count(button: BaseButton) -> int:
	if button == null or button.get_child_count() < 1:
		return -1
	var n := 0
	for c in button.get_child(0).get_children():
		if c.get_meta("sigil_blot", false):
			n += 1
	return n


func _wheel_lines() -> void:
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	var face: Texture2D = load("res://assets/approved/sprites/walk/walk_shaman.png")
	var faces: Array = []
	for _i in 6:
		faces.append(face)
	hud._inset_test = Vector4(0, 0, 0, 0)
	hud.show_wheel({"ledger": false, "place": "brindle", "person": {"name": "Ada"}, "count": 6, "index": 0, "card": "A neighbour.", "portraits": faces})
	var title := _find_label_contains(hud, "The wheel")
	var count_line := _find_label_contains(hud, "The crowd is still mostly unturned.")
	if _headless():
		check(title != null and _has_set_size(hud, title), "the wheel title keeps its set size")
		check(count_line != null and str(count_line.text) == "The crowd is still mostly unturned." and not _digits(str(count_line.text)) and _has_set_size(hud, count_line), "the wheel count is words and keeps its set size")
	else:
		check(title != null and _line_fits(title), "the wheel title fits its text")
		check(count_line != null and str(count_line.text) == "The crowd is still mostly unturned." and not _digits(str(count_line.text)) and _line_fits(count_line), "the wheel count is words and fits")
	hud._inset_test = Vector4(0, 47, 0, 34)
	var frame: Rect2 = hud._content_frame()
	hud.show_wheel({"ledger": false, "place": "brindle", "person": {"name": "Ada"}, "count": 6, "index": 0, "card": "A neighbour.", "portraits": faces})
	var faces_in := true
	var face_detail := ""
	for c in _walk(hud):
		if not _alive(c):
			continue
		if c is TextureButton or (c is ColorRect and (c as Control).size.y > 20.0):
			var mark := c as Control
			if _headless():
				if not _origin_inside(mark, frame) or not _has_set_size(hud, mark):
					faces_in = false
					face_detail = "%s anchor %s" % [mark, mark.get_global_rect().position]
					break
			else:
				var face_rect := mark.get_global_rect()
				if not _rect_inside(face_rect, frame):
					faces_in = false
					face_detail = "%s %s" % [mark, face_rect]
					break
	check(faces_in, "portrait insets keep the wheel portraits inside" + ("" if faces_in else ": " + face_detail))
	var ledger := ""
	for _n in 12:
		ledger += "Camp elder and camp healer — The dose. the winter camp. Teach the camp, carry it on, or keep it.\n\n"
	hud.show_wheel({"ledger": true, "place": "brindle", "ledger_text": ledger, "person": {}, "count": 0, "index": 0})
	var quests: RichTextLabel = null
	for c in _walk(hud):
		if c is RichTextLabel and _alive(c) and str(c.text).find("The dose") >= 0:
			quests = c
			break
	if _headless():
		check(quests != null and quests.scroll_active and _has_set_size(hud, quests), "the quest list keeps its set size")
	else:
		check(quests != null and quests.scroll_active and _whole_line_box(quests), "the quest list shows whole lines")
	hud._inset_test = Vector4(-1, -1, -1, -1)
	hud.queue_free()


func _line_fits(label: RichTextLabel) -> bool:
	var fnt: Font = label.get_theme_font("normal_font")
	if fnt == null:
		return false
	var sz := label.get_theme_font_size("normal_font_size")
	var measured := fnt.get_string_size(str(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
	return label.size.y + 0.5 >= measured.y and label.size.x + 0.5 >= measured.x


func _whole_line_box(label: RichTextLabel) -> bool:
	var fnt: Font = label.get_theme_font("normal_font")
	if fnt == null or label.size.y < 8.0:
		return false
	var line_h := fnt.get_height(label.get_theme_font_size("normal_font_size"))
	if label.has_theme_constant("line_separation"):
		line_h += float(label.get_theme_constant("line_separation"))
	if line_h < 1.0:
		return false
	var remainder := fmod(label.size.y, line_h)
	return remainder < 0.6 or absf(remainder - line_h) < 0.6


func _rect_inside(r: Rect2, frame: Rect2) -> bool:
	return r.position.x >= frame.position.x - 1.0 and r.position.y >= frame.position.y - 1.0 and r.end.x <= frame.end.x + 1.0 and r.end.y <= frame.end.y + 1.0


func _camp_choices() -> void:
	Game.new_game("hunter", "1", "Walker")
	Game.medicine = ""
	var id := "camp1"
	var saw := false
	var empty := ""
	for _step in 6:
		if id == "":
			break
		Game.flags["visits_" + id] = int(Game.flags.get("visits_" + id, 0)) + 1
		var view := _dialogue_view(id)
		var text := str(view.get("text", "")).strip_edges()
		if text == "":
			empty = id
			break
		var labels: Array = view.get("labels", [])
		var teach := labels.has("Teach the camp.")
		var carry := labels.has("Carry it on. Teach the town.")
		var keep := labels.has("Keep it within the party.")
		if teach and carry and keep:
			saw = true
			break
		id = str(view.get("next", ""))
	check(empty == "", "camp dialogue has words" + ("" if empty == "" else " (empty at " + empty + ")"))
	check(saw, "the camp offers teach the camp, teach the town, or keep it")


func _dialogue_view(id: String) -> Dictionary:
	var node: Dictionary = Content.dialogue.get(id, {})
	var text := Game.repeat_line(id)
	if text == "":
		if node.has("text_line"):
			text = Content.line(str(node.text_line))
		elif node.has("text_fn"):
			text = Game.dynamic_text(str(node.text_fn))
		else:
			text = str(node.get("text", ""))
	var labels: Array = []
	for c in node.get("choices", []):
		if Game.passes(str(c.get("if", ""))):
			labels.append(str(c.get("label", "")))
	if labels.is_empty():
		labels.append("Continue")
	return {"text": text, "labels": labels, "next": str(node.get("next", ""))}


func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _assert_safe(hud, frame: Rect2, where: String) -> void:
	if _headless():
		_assert_layout(hud, frame, where)
		return
	var nodes := _safe_nodes(hud, true)
	var inside := true
	var detail := ""
	for a in nodes.size():
		var ca := nodes[a] as Control
		var ra := ca.get_global_rect()
		if ra.position.x < frame.position.x - 1.0 or ra.position.y < frame.position.y - 1.0 or ra.end.x > frame.end.x + 1.0 or ra.end.y > frame.end.y + 1.0:
			inside = false
			detail = "%s at %s size %s" % [ca, ra.position, ra.size]
			break
	var overlap := _pixel_overlap(hud)
	check(inside, where + " stays inside the safe rect" + ("" if inside else ": " + detail))
	check(overlap == "", where + " does not overlap" + ("" if overlap == "" else ": " + overlap))


func _assert_layout(hud, frame: Rect2, where: String) -> void:
	var anchor_ok := true
	var size_ok := true
	var detail := ""
	for raw in _safe_nodes(hud, true):
		var node := raw as Control
		if not _origin_inside(node, frame):
			anchor_ok = false
			detail = "%s at %s" % [node, node.get_global_rect().position]
			break
		if not _has_set_size(hud, node):
			size_ok = false
			detail = "%s has no set size" % node
			break
	check(anchor_ok, where + " anchors stay in the safe rect" + ("" if anchor_ok else ": " + detail))
	check(size_ok, where + " keeps the layout sizes" + ("" if size_ok else ": " + detail))
	check(_layout_order(hud), where + " keeps layout order")
	var stack := _button_stack_fault(hud)
	check(stack == "", where + " buttons keep their pitch" + ("" if stack == "" else ": " + stack))


func _assert_text_clears(hud, where: String) -> void:
	if _headless():
		check(_choices_follow_text(hud), where + " keeps button order and set sizes")
		return
	check(_text_clears_buttons(hud), where + " text stays off the buttons")


func _pixel_overlap(root: Node) -> String:
	var front := _safe_nodes(root, false)
	for a in front.size():
		for b in range(a + 1, front.size()):
			var ca: Control = front[a]
			var cb: Control = front[b]
			if ca.is_ancestor_of(cb) or cb.is_ancestor_of(ca):
				continue
			var inter := ca.get_global_rect().intersection(cb.get_global_rect())
			if inter.size.x > 0.5 and inter.size.y > 0.5:
				return "%s '%s' %s overlaps %s '%s' %s" % [ca.get_class(), _ctrl_text(ca), ca.get_global_rect(), cb.get_class(), _ctrl_text(cb), cb.get_global_rect()]
	return ""


func _prove_display_overlap() -> void:
	if _headless():
		return
	var host := Control.new()
	host.position = Vector2.ZERO
	host.size = Vector2(640, 360)
	add_child(host)
	var first := Button.new()
	var second := Button.new()
	first.text = "One"
	second.text = "Two"
	host.add_child(first)
	host.add_child(second)
	first.custom_minimum_size = Vector2(80, 30)
	second.custom_minimum_size = Vector2(80, 30)
	first.position = Vector2(20, 20)
	first.size = Vector2(80, 30)
	second.position = Vector2(400, 200)
	second.size = Vector2(80, 30)
	check(_pixel_overlap(host) == "", "separated buttons do not count as an overlap")
	second.position = Vector2(40, 30)
	second.size = Vector2(80, 30)
	var caught := _pixel_overlap(host)
	check(caught != "", "a display run catches an injected overlap")
	host.queue_free()


func _ctrl_text(node: Control) -> String:
	if node is RichTextLabel:
		return str((node as RichTextLabel).text).substr(0, 40)
	if node is Button:
		return str((node as Button).text)
	return ""


func _alive(node: Node) -> bool:
	var current: Node = node
	while current != null:
		if current.is_queued_for_deletion():
			return false
		current = current.get_parent()
	return true


func _safe_nodes(hud, include_panels: bool) -> Array:
	var out: Array = []
	for c in _walk(hud):
		if not (c is Control) or not _alive(c):
			continue
		var node := c as Control
		if not node.visible or node.get_meta("backdrop", false):
			continue
		if node.size.x < 2.0 or node.size.y < 2.0:
			continue
		if node.size.x >= 630.0 and node.size.y >= 350.0:
			continue
		if node.get_parent() is BaseButton:
			continue
		if node is Panel:
			if include_panels:
				out.append(node)
			continue
		if node is BaseButton or node is RichTextLabel or node is TextureRect or node is TextureButton:
			out.append(node)
	return out


func _text_clears_buttons(hud) -> bool:
	var buttons: Array = []
	var labels: Array = []
	for c in _walk(hud):
		if not _alive(c):
			continue
		if c is Button:
			buttons.append(c)
		elif c is RichTextLabel:
			labels.append(c)
	for raw in labels:
		var lab := raw as RichTextLabel
		var lr := lab.get_global_rect()
		for raw_b in buttons:
			var btn := raw_b as Button
			var br := btn.get_global_rect()
			if br.end.y <= lr.position.y + 1.0:
				continue
			var inter := lr.intersection(br)
			if inter.size.x > 0.5 and inter.size.y > 0.5:
				return false
	return true


func _swatch() -> Image:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.4, 0.3, 0.2))
	return img


func _in_frame(node: Control, frame: Rect2) -> bool:
	if node == null:
		return false
	if _headless():
		return _origin_inside(node, frame) and _has_set_size(null, node)
	var r := node.get_global_rect()
	return r.position.x >= frame.position.x - 1.0 and r.position.y >= frame.position.y - 1.0 and r.end.x <= frame.end.x + 1.0 and r.end.y <= frame.end.y + 1.0


func _origin_inside(node: Control, frame: Rect2) -> bool:
	var at := node.get_global_rect().position
	return at.x >= frame.position.x - 1.0 and at.y >= frame.position.y - 1.0 and at.x <= frame.end.x + 1.0 and at.y <= frame.end.y + 1.0


func _has_set_size(hud, node: Control) -> bool:
	var w := 0.0
	var h := 0.0
	if hud != null:
		var home := _home_record(hud, node)
		if not home.is_empty():
			w = float(home.get("w", 0))
			h = float(home.get("h", 0))
	if node.has_meta("designed_w"):
		w = maxf(w, float(node.get_meta("designed_w")))
		h = maxf(h, float(node.get_meta("designed_h")))
	if w < 8.0:
		w = node.custom_minimum_size.x
	if h < 8.0:
		h = node.custom_minimum_size.y
	if w < 8.0:
		w = node.size.x
	if h < 8.0:
		h = node.size.y
	return w >= 8.0 and h >= 8.0


func _home_record(hud, node: Control) -> Dictionary:
	for raw in hud._safe_homes:
		var home: Dictionary = raw
		if home.get("node") == node:
			return home
	for raw_group in hud._fit_groups:
		for raw in raw_group:
			var home: Dictionary = raw
			if home.get("node") == node:
				return home
	return {}


func _layout_order(hud) -> bool:
	if not _column_order(hud, ["Pack", "Wheel", "Road book", "Menu", "Speak"]):
		return false
	for raw_group in hud._fit_groups:
		var buttons: Array = []
		for raw in raw_group:
			var home: Dictionary = raw
			var node = home.get("node")
			if node is Button and _alive(node):
				buttons.append(node)
		if not _aligned_order(buttons):
			return false
	return true


func _column_order(hud, names: Array) -> bool:
	var prev_y := -10000.0
	var seen := false
	for raw_name in names:
		var btn := _find_button_contains(hud, str(raw_name))
		if btn == null:
			continue
		if seen and btn.position.y + 0.5 < prev_y:
			return false
		prev_y = btn.position.y
		seen = true
	return true


func _aligned_order(buttons: Array) -> bool:
	if _is_dpad(buttons):
		return _dpad_order(buttons)
	for i in buttons.size():
		var a := buttons[i] as Button
		for j in range(i + 1, buttons.size()):
			var b := buttons[j] as Button
			if absf(a.position.x - b.position.x) <= 4.0 and b.position.y + 0.5 < a.position.y:
				return false
			if absf(a.position.y - b.position.y) <= 4.0 and b.position.x + 0.5 < a.position.x:
				return false
	return true


func _is_dpad(buttons: Array) -> bool:
	if buttons.size() != 4:
		return false
	var texts := {}
	for raw in buttons:
		texts[str((raw as Button).text)] = true
	return texts.has("<") and texts.has(">") and texts.has("^") and texts.has("v")


func _dpad_order(buttons: Array) -> bool:
	var left: Button = null
	var right: Button = null
	var up: Button = null
	var down: Button = null
	for raw in buttons:
		var btn := raw as Button
		match str(btn.text):
			"<":
				left = btn
			">":
				right = btn
			"^":
				up = btn
			"v":
				down = btn
	return left != null and right != null and up != null and down != null and left.position.x < right.position.x and up.position.y < down.position.y


func _choices_follow_text(hud) -> bool:
	var body := hud._scroll as RichTextLabel
	if body == null or not _has_set_size(hud, body):
		return false
	var top := body.get_global_rect().position.y
	var found := false
	var prev := Vector2(-1, -1)
	for c in _walk(hud):
		if not (c is Button) or not _alive(c):
			continue
		var btn := c as Button
		if not _has_set_size(hud, btn):
			return false
		var at := btn.get_global_rect().position
		if at.y + 1.0 < top:
			continue
		if found and absf(at.x - prev.x) <= 4.0 and at.y + 0.5 < prev.y:
			return false
		if found and absf(at.y - prev.y) <= 4.0 and at.x + 0.5 < prev.x:
			return false
		prev = at
		found = true
	return found


func _first_panel(hud: Node) -> Panel:
	var root = hud.get("_root")
	if root == null:
		return null
	for c in root.get_children():
		if c is Panel and _alive(c):
			return c
	return null


func _find_label(hud: Node, text: String) -> RichTextLabel:
	for c in _walk(hud):
		if c is RichTextLabel and _alive(c) and str(c.text) == text:
			return c
	return null


func _find_label_contains(hud: Node, text: String) -> RichTextLabel:
	for c in _walk(hud):
		if c is RichTextLabel and _alive(c) and str(c.text).find(text) >= 0:
			return c
	return null


func _find_button_contains(hud: Node, text: String) -> Button:
	for c in _walk(hud):
		if c is Button and _alive(c) and str(c.text).find(text) >= 0:
			return c
	return null


func _panel_ends_at(hud: Node, near_y: float, right: float) -> bool:
	var root = hud.get("_root")
	if root == null:
		return false
	for c in root.get_children():
		if c is Panel and absf(c.position.y - near_y) < 40.0 and c.position.x + c.size.x <= right + 0.6:
			return true
	return false


func _find_button(hud: Node, text: String) -> Button:
	for c in _walk(hud):
		if c is Button and _alive(c) and str(c.text) == text:
			return c
	return null


func _has_menu(hud: Node) -> bool:
	for c in _walk(hud):
		if c is Button and str(c.text) == "Menu":
			return true
	return false


func _labels_of(node: Node, found: Dictionary) -> void:
	for c in _walk(node):
		if c is RichTextLabel:
			var shown: String = c.get_parsed_text()
			if shown.find("Music") >= 0:
				found.music = true
			if shown.find("Sound") >= 0:
				found.sound = true


func _walk(node: Node) -> Array:
	var out: Array = [node]
	for c in node.get_children():
		out.append_array(_walk(c))
	return out


func _run13() -> void:
	check(Game.bar_segments() == 10, "supply bars have ten segments")
	check(Game.segments_for(0, 10) == 0, "an empty bar stays dark")
	check(Game.segments_for(1, 100) == 1, "any remainder lights one segment")
	check(Game.segments_for(5, 10) == 5, "five of ten lights half the bar")
	check(Game.segments_for(10, 10) == 10, "a full supply lights every segment")
	check(Game.segments_for(11, 100) == 2, "eleven of one hundred rounds up to two")
	check(Game.segments_for(100, 100) == 10, "one hundred lights every segment")
	check(Content.bi("LEVEL_MAX") == 20 and Content.bi("CAPACITY") == 10, "level and carry caps stay as tuned")
	check(not bool(Content.b("SUPPLY_BAR_DRAFT", true)), "the supply bars are no longer draft")
	Game.new_game("hunter", "1", "Walker")
	check(Game.count_item("doses") == Content.bi("START_DOSES"), "dose count is unchanged")
	check(Game.count_item("wood") == Content.bi("START_WOOD"), "wood count is unchanged")
	check(Game.meter_state("level").lit == Game.segments_for(Game.xp, Game.xp_to_next(Game.level)), "level fills with practice toward the next level")
	check(not _digits(Game.hud_line()) and Game.hud_line().find(Game.METER_LINE) >= 0, "the trail line has bars and no digits")
	check(not _digits(Game.pack_text()), "the pack text has no digits")
	check(not bool(Content.b("SUPPLY_SEGMENT_MATH_DRAFT", true)), "the fullness math is no longer draft")
	check(bool(Content.b("CARRY_THRESHOLDS_DRAFT", false)), "carry thresholds stay draft")
	check(not bool(Content.b("BARTER_WORDS_DRAFT", true)), "barter words stay approved")
	check(Content.bi("SONG_BONUS_MAX") == 4, "the positive song cap stays at 4")
	check(_carry_rows_fit(false, Vector4(0, 0, 0, 0)), "the carry row fits in landscape")
	check(_carry_rows_fit(true, Vector4(0, 47, 0, 34)), "the carry row fits in portrait with larger text")
	check(_battle_buttons_use_camp(), "battle buttons use the camp slices")
	Game.new_game("hunter", "1", "Walker")
	var ending := "\n".join(Game.ending_lines())
	check(not _digits(ending), "the ending has no digits: %s" % ending)
	check(ending.find("an even stance") >= 0, "body one reads as an even stance")
	check(ending.find("No town has heard the page aloud.") >= 0, "no town has heard the page")
	check(ending.find("No song was finished aloud.") >= 0, "no song was finished")
	check(ending.find("No story marks.") >= 0, "no story marks")
	Game.body = "2"
	check(Game.body_stance() == "a lower stance", "body two reads as a lower stance")
	check(Game.crowd_words(0, 0) == "No one in this crowd.", "an empty crowd")
	check(Game.crowd_words(0, 1) == "Only one face is here.", "a single face")
	check(Game.crowd_words(0, 6) == "The crowd is still mostly unturned.", "the first of a crowd")
	check(Game.crowd_words(1, 6) == "A few faces in the crowd have turned.", "a few faces")
	check(Game.crowd_words(2, 6) == "You are partway through the crowd.", "partway through the crowd")
	check(Game.crowd_words(4, 6) == "Most of the crowd has turned.", "most of the crowd")
	check(Game.crowd_words(5, 6) == "The crowd has turned.", "the crowd has turned")
	check(Game.trade_amount_word(0) == "none" and Game.trade_amount_word(1) == "one left", "barter words for none and one")
	check(Game.trade_amount_word(2) == "running low" and Game.trade_amount_word(4) == "enough" and Game.trade_amount_word(6) == "plenty", "barter words for a pile")
	var trade := "give %s wood, receive %s food" % [Game.trade_amount_word(3), Game.trade_amount_word(8)]
	check(trade == "give enough wood, receive plenty food" and not _digits(trade), "a trade line stays words")
	check(Content.t("cmd_cure") == "Sing for the Edrun that was", "the cure command")
	check(Content.t("cmd_cure_tip") == "A song for who they were. It cannot bring them back. Harder to sing; the opening is brief.", "the cure tooltip")
	check(_json_has(Content.dialogue, "Sing for who they were."), "the cure choice")
	check(not _json_has(Content.dialogue, "Sing to bring them back."), "the old cure choice is gone")
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.show_block("Pack", Game.pack_text(), [{"id": "close", "label": "Close"}])
	check(_meter_count(hud, "food") == 10 and _meter_lit(hud, "food") == int(Game.meter_state("food").lit), "food segments match the pack")
	check(_meter_count(hud, "doses") == 10 and _meter_lit(hud, "doses") == int(Game.meter_state("doses").lit), "dose segments match the pack")
	check(_meter_count(hud, "wood") == 10 and _meter_lit(hud, "wood") == int(Game.meter_state("wood").lit), "wood segments match the pack")
	check(_meter_count(hud, "level") == 10 and _meter_lit(hud, "level") == int(Game.meter_state("level").lit), "level segments match the pack")
	check(_meter_outline(hud), "meter segments keep a dark ink outline")
	hud.show_choices("Camp", "The fire is low.", ["Teach the camp.", "Carry it on. Teach the town.", "Keep it within the party.", "Step back from the fire."], 0)
	var camp_ok := false
	var camp_h := 0.0
	for c in _walk(hud):
		if c is Button and bool(c.get_meta("camp_button", false)):
			camp_ok = c.get_node_or_null("art") is NinePatchRect and c.custom_minimum_size.y >= 44.0
			camp_h = c.size.y
			break
	check(camp_ok and camp_h >= 44.0, "camp choices keep a 44px tap and the camp sheet, height %s" % camp_h)
	check(_meter_count(hud, "food") == 10, "camp shows the supply bars")
	_prove_laid_stack()
	Game.new_game("hunter", "1", "Walker")
	Game.edrun_known = true
	Game.start_battle("window")
	var before := Game.xp
	Game.battle.window = 1
	Game.battle.spoke = false
	Game.forced_wear = 0
	Game._enemy_phase()
	check(Game.ghoul_result == "survived", "a lapsed window is survived, got %s" % Game.ghoul_result)
	check(not Game.ghoul_settled, "a lapsed window is not settled")
	check(not bool(Game.battle.get("recognized", false)), "a lapsed window is not recognized")
	check(Game.xp == before, "a lapsed window grants no recognition xp")
	check(str(Game.last_result).find("The opening closed before the name was finished.") >= 0, "the lapse is told in words")
	Game.new_game("hunter", "1", "Walker")
	Game.edrun_known = true
	Game.start_battle("window")
	Game.battle.turn = 1
	check(str(Game.song_leader().get("id", "")) == str(Game.current_actor().get("id", "")), "the acting traveller sings")
	Game.party[0].out = true
	var opener := int(Game.battle.window)
	Game._handoff_singer()
	var hand := "\n".join(Game.battle.get("log", []))
	check(hand.find("The lead voice fails.") >= 0 and not _digits(hand), "the handoff is words only: %s" % hand)
	check(str(Game.battle.get("singer", "")) == str(Game.party[3].get("id", "")), "the highest song bonus takes the line")
	check(Game.party[3].conditions.has("Strain"), "the backup takes Strain")
	check(not Game.party[1].conditions.has("Strain"), "an earlier traveller with a lower song bonus waits")
	check(int(Game.battle.window) == opener - 1, "the handoff shortens the opening by one")
	Game.battle.spoke = true
	Game._speak()
	var capped := "\n".join(Game.battle.get("log", []))
	check(capped.find("The name has already been spoken this round.") >= 0, "a second sentence waits for the next round")
	check(int(Game.battle.window) == opener - 1, "a refused sentence does not thin the window")
	var offered := false
	for cmd in Game.battle_commands():
		if str(cmd.get("id", "")) == "speak":
			offered = true
	check(not offered, "a used sentence hides Speak")
	var turn_before := int(Game.battle.get("turn", 0))
	Game.battle_act("speak", "")
	check(int(Game.battle.get("turn", 0)) == turn_before, "a refused Speak does not spend the turn")
	for _i in 5:
		Game.inflict(Game.party[1], "Sigil")
	check(Game.sigil_count(Game.party[1]) == 3, "combat Sigils cap at three")
	Game.new_game("hunter", "1", "Walker")
	Game.edrun_known = true
	Game.start_battle("window")
	Game.battle.spoke = true
	Game.battle.window = 4
	Game.party[0].conditions = ["Stunned", "Shiver"]
	Game.refresh_out(Game.party[0])
	Game.forced_wear = 0
	Game._enemy_phase()
	check(not bool(Game.battle.get("over", false)), "a phase that drops the singer still continues")
	check(str(Game.battle.get("singer", "")) == str(Game.party[3].get("id", "")), "a singer who falls during the phase hands off before the next round")
	check(int(Game.battle.window) == 3, "the handoff trims one sentence immediately, got %s" % str(Game.battle.window))
	check(Game.party[3].conditions.has("Strain"), "the backup takes Strain during the phase")
	Game.battle.window = 0
	Game.party[3].out = true
	Game._handoff_singer()
	check(int(Game.battle.window) == 0, "a handoff cannot thin an empty opening")
	Game.new_game("clergy", "1", "Walker")
	Game.chorus = true
	Game.map_id = "brindle"
	Game.page.comment = "open"
	Game.level = 1
	Game.forced_dice = [1, 1, 1]
	Game.resolve_song("help_heal_fix", "carry")
	check(int(Game.last_song.get("total", 0)) == 7, "stacked song bonus stops at four, got %s" % str(Game.last_song.get("total", 0)))
	Game.level = 13
	Game.forced_dice = [1, 1, 1]
	Game.resolve_song("help_heal_fix", "cure")
	check(int(Game.last_song.get("total", 0)) == 5, "six positive bonuses cap at four before cure, got %s" % str(Game.last_song.get("total", 0)))
	Game.new_game("hunter", "1", "Walker")
	var lead: Dictionary = Game.party.pop_front()
	Game.party.append(lead)
	Game.start_battle("window")
	check(str(Game.battle.get("singer", "")) == "you", "the battle singer is the traveller who chose to sing")
	check(Content.bi("SENTENCE_CAP_PER_ROUND") == 1, "the sentence cap is read from the balance file")
	Game.new_game("hunter", "1", "Walker")
	Game.edrun_known = true
	Game.start_battle("window")
	Game.battle.spoke = true
	Game.battle.window = 3
	Game.battle.phases = 5
	Game.forced_wear = 0
	var xp_before := Game.xp
	Game._enemy_phase()
	check(Game.ghoul_result == "endured", "six phases still endure, got %s" % Game.ghoul_result)
	check(not Game.ghoul_settled, "an endured retreat is not settled")
	check(Game.xp == xp_before, "an endured retreat grants no xp")
	var retreat := str(Game.last_result)
	check(retreat.find("The retreat lays a Strain on") >= 0 and not _digits(retreat), "the retreat cost is words only: %s" % retreat)
	check(Game.party[0].conditions.has("Strain") or retreat.find("The retreat lays a Strain on") >= 0, "the retreat lays Strain on the lead")
	hud.queue_free()


func _run20() -> void:
	check(Content.classes.size() == 13, "classes.json has 13 classes")
	var tree_classes := {}
	for sk in Content.skill_trees.get("skills", []):
		tree_classes[str(sk.get("class_id", ""))] = true
	check(tree_classes.size() == Content.classes.size(), "skill trees cover every class in classes.json")
	check(Content.skill_trees.get("skills", []).size() == 156, "thirteen classes have twelve skills")
	check(int(Content.b("conditions", {}).get("STUNNED_CARRY_PENALTY_WORSE", 0)) == 4, "worse stunned carry is 4")
	check(bool(Content.b("conditions", {}).get("STUNNED_CARRY_PENALTY_WORSE_DRAFT", false)), "worse stunned carry stays draft")
	check(int(Content.b("conditions", {}).get("STUNNED_CARRY_PENALTY", 0)) == 2, "normal stunned carry stays 2")
	check(not bool(Content.b("conditions", {}).get("STUNNED_SKIPS_TURN", true)), "stunned still does not skip a turn")
	check(str(Content.ui.get("carry_words_note", "")).find("PLACEHOLDER") < 0, "carry words note is no longer a placeholder")
	check(bool(Content.b("CARRY_THRESHOLDS_DRAFT", false)), "carry thresholds stay draft")
	Game.new_game("hunter", "1", "Walker")
	check(int(Game.party[0].get("max_hp", 0)) == 30 and int(Game.party[0].get("hp", 0)) == 30, "hunter starts at the approved health")
	check(Game.member_atk(Game.party[0]) == 10, "hunter starts at the approved attack")
	Game.level = 20
	Game.xp = 0
	check(Game.meter_state("level").lit == 10, "the level bar is full at level 20")
	Game.new_game("bard", "1", "Walker")
	Game.acting_id = str(Game.party[1].get("id", ""))
	check(str(Game.song_leader().get("id", "")) == Game.acting_id, "a song before battle uses the acting traveller")
	Game.forced_dice = [6, 6, 6]
	Game.resolve_song("a_name", "carry")
	Game.edrun_known = true
	Game.start_battle("from_song")
	check(str(Game.battle.get("singer", "")) == Game.acting_id, "the song leader opens the battle")
	Game.new_game("hunter", "1", "Walker")
	Game.edrun_known = true
	Game.start_battle("window")
	Game.forced_wear = 1
	Game.battle.spoke = true
	Game.battle.window = 2
	Game._enemy_phase()
	check(Game.ghoul_result == "survived" or int(Game.battle.get("window", 0)) == 1, "a spoken window can wear down")
	check(Game.sigil_count(Game.party[0]) >= 1 or Game.party[0].conditions.has("Sigil"), "edrun marks the lead singer")
	Game.new_game("hunter", "1", "Walker")
	Game.map_id = "northlight"
	Game.edrun_known = true
	Game.start_battle("window")
	Game.forced_wear = 1
	Game.battle.spoke = true
	Game.battle.window = 2
	var north_sigils := Game.sigil_count(Game.party[0])
	Game._enemy_phase()
	check(int(Game.battle.get("window", 2)) == 2 or bool(Game.battle.get("over", false)), "northlight does not use the ember wear")
	check(Game.sigil_count(Game.party[0]) == north_sigils or bool(Game.battle.get("over", false)), "northlight does not add the ember sigil mark")
	Game.new_game("hunter", "1", "Walker")
	Game.edrun_known = true
	Game.start_battle("window")
	Game.party[0].out = true
	Game.battle.singer = "you"
	var strain_line := Game._lay_retreat_strain()
	check(strain_line.find(str(Game.party[0].name)) < 0, "an out lead does not take the retreat strain")
	check(strain_line.find("The retreat lays a Strain on") >= 0, "the retreat strain moves to someone still standing")
	Game.new_game("hunter", "1", "Walker")
	Game.party[0].sp = 1
	check(Game.learn_skill(Game.party[0], "hun_a1"), "a hunter can learn the first spear skill")
	check(Game.member_atk(Game.party[0]) == 11, "the learned skill raises attack")
	var kept_hp := int(Game.party[0].hp) - 3
	Game.party[0].hp = kept_hp
	check(SaveGame.save_now(), "save after a learned skill")
	Game.new_game("clergy", "1", "Other")
	check(SaveGame.load_now(), "load after a learned skill")
	check(Game.party[0].skills.has("hun_a1"), "learned skills survive a save")
	check(int(Game.party[0].hp) == kept_hp, "health survives a save")
	check(Game.foes_met.size() == 0, "a fresh road has met no foe")
	Game.start_battle("window")
	check(Game.foes_met.has("edrun_ghoul"), "the meeting records Edrun")
	Game.battle = {}
	check(Game.bench_member(str(Game.party[1].id)), "a companion can wait on the bench")
	check(Game.party.size() == 3 and Game.bench.size() == 1, "the bench holds the swapped companion")
	check(not Game.bench_member("you"), "the traveller stays with the party")
	check(Game.unbench_member(str(Game.bench[0].id)), "a benched companion can return")
	var src := FileAccess.get_file_as_string("res://scripts/game.gd")
	check(src.find("_handoff_singer()") >= 0, "the singer handoff remains")
	var phase_at := src.find("func _enemy_phase")
	var phase_src := src.substr(phase_at, 700)
	check(phase_src.find("_handoff_singer()") < 0, "the enemy phase does not hand off before pressure")
	check(src.find("three marks") < 0 and src.find("Three marks") < 0, "duel text says conditions")


func _json_has(node, text: String) -> bool:
	var kind := typeof(node)
	if kind == TYPE_STRING:
		return str(node) == text
	if kind == TYPE_DICTIONARY:
		for key in node.keys():
			if _json_has(node[key], text):
				return true
	elif kind == TYPE_ARRAY:
		for item in node:
			if _json_has(item, text):
				return true
	return false


func _meter_count(hud, kind: String) -> int:
	var n := 0
	for c in _walk(hud):
		if (c is ColorRect or c is TextureRect) and _alive(c) and bool(c.get_meta("meter_segment", false)) and str(c.get_meta("meter_kind", "")) == kind:
			n += 1
	return n


func _meter_lit(hud, kind: String) -> int:
	var n := 0
	for c in _walk(hud):
		if (c is ColorRect or c is TextureRect) and _alive(c) and bool(c.get_meta("meter_segment", false)) and str(c.get_meta("meter_kind", "")) == kind and bool(c.get_meta("meter_lit", false)):
			n += 1
	return n


func _meter_outline(hud) -> bool:
	for c in _walk(hud):
		if _alive(c) and c is TextureRect and str(c.get_meta("meter_frame", "")) != "":
			return true
	return false


func _condition_strips(hud) -> Array:
	var out: Array = []
	for c in _walk(hud):
		if c is NinePatchRect and _alive(c) and bool(c.get_meta("condition_strip", false)):
			out.append(c)
	return out


func _strips_behind_icons(hud) -> bool:
	var strips := _condition_strips(hud)
	if strips.is_empty():
		return false
	for raw in strips:
		var strip := raw as NinePatchRect
		if absf(strip.size.x - 92.0) > 0.5 or absf(strip.size.y - 26.0) > 0.5:
			return false
		var origin := strip.position + Vector2(2, 2)
		var hit := false
		for c in _walk(hud):
			if c is BaseButton and _alive(c) and c.position.distance_to(origin) < 0.6:
				hit = true
				break
		if not hit:
			return false
	return true


func _button_stack_fault(root: Node) -> String:
	var nodes: Array = []
	for c in _walk(root):
		if c is BaseButton and _alive(c) and c.has_meta("laid_h"):
			nodes.append(c)
	return _stack_fault(nodes)


func _stack_fault(nodes: Array) -> String:
	var cols := {}
	for raw in nodes:
		var node := raw as Control
		var parent_id := 0
		if node.get_parent() != null:
			parent_id = node.get_parent().get_instance_id()
		var key := "%d:%d" % [parent_id, int(round(node.position.x / 4.0))]
		if not cols.has(key):
			cols[key] = []
		(cols[key] as Array).append(node)
	for key in cols.keys():
		var col: Array = cols[key]
		col.sort_custom(func(a, b): return (a as Control).position.y < (b as Control).position.y)
		for i in range(col.size() - 1):
			var above := col[i] as Control
			var below := col[i + 1] as Control
			var bottom := above.position.y + float(above.get_meta("laid_h"))
			if below.position.y < bottom - 0.5:
				return "%s y %.0f h %.0f meets %s y %.0f" % [above, above.position.y, float(above.get_meta("laid_h")), below, below.position.y]
	return ""


func _prove_laid_stack() -> void:
	var above := Button.new()
	var below := Button.new()
	above.position = Vector2(10, 100)
	above.size = Vector2(40, 31)
	above.set_meta("laid_h", 31.0)
	below.position = Vector2(10, 111)
	below.size = Vector2(40, 31)
	below.set_meta("laid_h", 31.0)
	add_child(above)
	add_child(below)
	var overlapped := _stack_fault([above, below])
	check(overlapped != "", "a 20px stack overlap is caught")
	below.position.y = 133
	check(_stack_fault([above, below]) == "", "buttons 33 apart with height 31 still pass")
	above.queue_free()
	below.queue_free()


func _map_label_inside(img: Image, slug: String) -> bool:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/map/world_map_regions.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var bb: Array = []
	for raw in parsed.get("regions", []):
		if str(raw.get("slug", "")) == slug:
			bb = raw.get("bbox", [])
	if bb.size() < 4:
		return false
	var masks := {}
	for raw in parsed.get("regions", []):
		var other := str(raw.get("slug", ""))
		var other_tex: Texture2D = load("res://assets/approved/map/regions/region_%s.png" % other)
		if other_tex != null:
			masks[other] = other_tex.get_image()
	if not masks.has(slug):
		return false
	var mask: Image = masks[slug]
	var x0 := maxi(0, int(bb[0]) - 16)
	var y0 := maxi(0, int(bb[1]) - 16)
	var x1 := mini(img.get_width(), int(bb[0]) + int(bb[2]) + 16)
	var y1 := mini(img.get_height(), int(bb[1]) + int(bb[3]) + 16)
	var found := false
	for y in range(y0, y1):
		for x in range(x0, x1):
			if not _gold_label(img.get_pixel(x, y)):
				continue
			if mask.get_pixel(x, y).a > 0.5:
				found = true
				continue
			var owned := false
			for other in masks.keys():
				if other == slug:
					continue
				var other_mask: Image = masks[other]
				if other_mask.get_pixel(x, y).a > 0.5:
					owned = true
					break
			if not owned:
				return false
	return found


func _gold_label(c: Color) -> bool:
	return absf(c.r * 255.0 - 226.0) < 2.0 and absf(c.g * 255.0 - 201.0) < 2.0 and absf(c.b * 255.0 - 146.0) < 2.0


func _run14() -> void:
	var markup = preload("res://scripts/markup.gd")
	check(markup.to_bbcode("The [name]Walker[/name] rests.") == "The [font=res://assets/fonts/Alkhemikal.ttf][color=#8a3a1a]Walker[/color][/font] rests.", "a name keeps the ember colour")
	check(markup.to_bbcode("See [place]Brindle[/place].") == "See [color=#27415d]Brindle[/color].", "a place keeps its colour")
	check(markup.to_bbcode("A [note] left.") == "A [lb]note] left.", "an unknown bracket is escaped")
	_scan_copy(markup, Content.dialogue, "dialogue")
	_scan_copy(markup, Content.ui, "ui")
	_scan_copy(markup, Content.lines, "lines")
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.show_choices("", "The plague years. Medieval and future at once.", ["Continue"], 0)
	check(hud.line_pending(), "a spoken line types out")
	check(not hud.hold_stops(["Continue"]), "a lone Continue can be hurried")
	hud.finish_line()
	check(not hud.line_pending(), "a tap finishes the line")
	check(hud.debounce_active(), "a finished line waits out a second tap")
	check(hud.hold_stops(["Teach the camp."]), "hold stops at the camp choice")
	check(hud.hold_stops(["Leave the gate."]), "hold stops at a choice")
	check(hud.hold_stops(["Teach the camp.", "Step back from the fire."]), "hold stops while the camp choice is offered")
	var one := {"party": [{"name": "Ada", "conds": "Sigil", "out": false, "tex": null}], "labels": ["Strike"], "log": "A line.", "status": "Edrun", "duel": false, "selected": 0, "active": 0}
	hud.show_battle(one)
	check(not hud.line_pending(), "a battle log does not type")
	check(hud.hold_stops(["Continue"]), "hold stops in a battle")
	check(_ring_hosts(hud) == 0, "the first paint does not ring conditions already there")
	var two := {"party": [{"name": "Ada", "conds": "Sigil, Sigil", "out": false, "tex": null}], "labels": ["Strike"], "log": "A line.", "status": "Edrun", "duel": false, "selected": 0, "active": 0}
	hud.show_battle(two)
	check(_ring_hosts(hud) == 1, "a new Sigil draws one ring")
	var fresh = preload("res://scripts/hud.gd").new()
	add_child(fresh)
	fresh._ring_opening = true
	fresh.show_battle({"party": [{"name": "Ada", "conds": "Strain, Sigil", "out": false, "tex": null}], "labels": ["Strike"], "log": "A line.", "status": "Edrun", "duel": false, "selected": 0, "active": 0})
	check(_ring_hosts(fresh) == 1, "an opening Sigil rings without ringing the other conditions")
	hud.queue_free()
	fresh.queue_free()
	Jukebox.play_song("a_name", "clean")
	var stream = Jukebox.jingle.stream
	var playing: bool = Jukebox.jingle.playing
	Jukebox.blip(1.0)
	check(stream != null and Jukebox.jingle.stream == stream, "a blip leaves the song stream")
	check(playing and Jukebox.jingle.playing, "a blip leaves the song playing")
	check(str(Jukebox.bed.bus) == "Music" and str(Jukebox.jingle.bus) == "SFX", "music and effects use their own buses")
	check(str(Jukebox.ui_player.bus) == "UI" and str(Jukebox.blip_player.bus) == "Blip", "ui cues and blips use their own buses")
	check(AudioServer.get_bus_index("UI") >= 0 and AudioServer.get_bus_index("Blip") >= 0, "the ui and blip buses exist")
	var rain := Settings.still_rain
	var shake := Settings.screen_shake
	var motion := Settings.less_motion
	var speed := Settings.text_speed
	check(Settings.text_speed_word() == "Normal" and Settings.text_cps() == 40.0, "text starts at a normal pace")
	Settings.set_value("text_speed", "fast")
	check(Settings.text_cps() == 70.0 and is_equal_approx(Settings.pause_scale(), 0.5), "fast text is seventy a second")
	Settings.set_value("text_speed", "instant")
	check(Settings.text_cps() == 0.0 and Settings.pause_scale() == 0.0, "instant text does not pause")
	check(Settings.volume_word(0) == "Off" and Settings.volume_word(2) == "Faint" and Settings.volume_word(10) == "Full", "volume is words")
	check(Settings.volume_pips(6) == 3, "three pips is the middle of the row")
	Settings.set_value("less_motion", true)
	check(not Settings.screen_shake and Settings.still_rain and not Settings.allows_shake(), "less motion stills the shake and the rain")
	Settings.set_value("screen_shake", true)
	check(not Settings.allows_shake(), "less motion keeps the shake from playing")
	Settings.set_value("less_motion", false)
	Settings.set_value("screen_shake", shake)
	Settings.set_value("still_rain", rain)
	Settings.set_value("text_speed", speed)
	Settings.set_value("less_motion", motion)


func _scan_copy(markup, node, path: String) -> void:
	if typeof(node) == TYPE_STRING:
		if markup.unknown_brackets(str(node)):
			check(false, "stray bracket in " + path + ": " + str(node).substr(0, 80))
	elif typeof(node) == TYPE_DICTIONARY:
		for k in node:
			_scan_copy(markup, node[k], path + "." + str(k))
	elif typeof(node) == TYPE_ARRAY:
		for i in node.size():
			_scan_copy(markup, node[i], path)


func _ring_hosts(hud) -> int:
	var n := 0
	for c in _walk(hud):
		if c is Control and _alive(c) and c.get_parent() is BaseButton and c.get_meta("condition_ring", false) == true:
			n += 1
	return n


func _run15() -> void:
	var speed := Settings.text_speed
	Settings.text_speed = "normal"
	Game.season_turned = false
	var main = preload("res://scripts/main.gd").new()
	add_child(main)
	main.mode = "talk"
	main.dlg = ""
	main.dlg_i = 0
	main.hud.show_choices("", "The line is still being written.", ["Continue", "Wait"], 0)
	check(main.hud.line_pending(), "a choice is still typing")
	main.hud._marked[0].pressed.emit()
	check(not main.hud.line_pending(), "the first Continue tap finishes the line")
	check(main.mode == "talk" and main.dlg_i == 0, "the first Continue tap does not advance")
	main.hud._marked[0].pressed.emit()
	check(main.mode == "talk", "a second tap during the wait does not advance")
	main.hud._type_debounce = 0.0
	main.hud._marked[0].pressed.emit()
	check(main.mode == "explore", "the next Continue tap advances")
	main.mode = "talk"
	main.dlg = ""
	main.hud.show_choices("", "The line is still being written.", ["Continue"], 0)
	_tap_body(main.hud, Vector2(12, 12), Vector2(12, 12))
	check(not main.hud.line_pending() and main.mode == "talk", "a tap on the text finishes the line")
	_tap_body(main.hud, Vector2(12, 12), Vector2(12, 12))
	check(main.mode == "talk", "a second text tap during the wait does not advance")
	main.hud._type_debounce = 0.0
	_tap_body(main.hud, Vector2(12, 12), Vector2(12, 12))
	check(main.mode == "explore", "the next text tap advances")
	main.mode = "talk"
	main.dlg = ""
	main.hud.show_choices("", "The line is still being written.", ["Continue"], 0)
	_tap_body(main.hud, Vector2(8, 8), Vector2(8, 48))
	check(main.hud.line_pending(), "a drag on the text does not finish the line")
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.pressed = true
	main._unhandled_input(accept)
	check(not main.hud.line_pending() and main.mode == "talk", "A finishes the line")
	main.hud._type_debounce = 0.0
	main._unhandled_input(accept)
	check(main.mode == "explore", "the next A advances")
	main.mode = "dose"
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	back.pressed = true
	main._unhandled_input(back)
	check(main.mode == "pack", "B backs out of a dose")
	main._unhandled_input(back)
	check(main.mode == "explore", "B closes the pack")
	main.mode = "pack"
	main.hud.show_block("Pack", "A spare line.", [{"id": "close", "label": "Close"}], false)
	_tap_body(main.hud, Vector2(12, 12), Vector2(12, 12))
	check(main.mode == "pack", "a tap on the pack does not advance")
	main.queue_free()
	var menu := preload("res://scripts/pause_menu.gd").new()
	add_child(menu)
	menu.open_pause(true, false)
	for i in menu._rows.size():
		if str(menu._rows[i].get("id", "")) == "settings":
			menu.index = i
	menu._input(accept)
	check(menu.page == "settings" and menu.open, "A opens pause settings")
	menu._input(back)
	check(menu.page == "root" and menu.open, "B backs out of pause settings")
	menu.queue_free()
	Settings.text_speed = speed


func _tap_body(hud, from: Vector2, to: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from
	hud._scroll.gui_input.emit(down)
	if from.distance_to(to) > 8.0:
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = to
		motion.relative = to - from
		hud._scroll.gui_input.emit(motion)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = to
	hud._scroll.gui_input.emit(up)


func _run16() -> void:
	var speed := Settings.text_speed
	Settings.text_speed = "normal"
	Game.season_turned = false
	var main = preload("res://scripts/main.gd").new()
	add_child(main)
	Game.new_game("hunter", "1", "Walker")
	Game.chorus = true
	main._open("ossa")
	check(main.hud.line_pending(), "Ossa is still speaking")
	var sung := _song_choice(main)
	check(sung != null, "Ossa offers Help Heal Fix")
	sung.pressed.emit()
	check(main.mode == "song" and str(Game.last_song.get("song_id", "")) == "help_heal_fix", "a click on Help Heal Fix starts the song while the line is typing")
	main.queue_free()
	main = preload("res://scripts/main.gd").new()
	add_child(main)
	Game.new_game("hunter", "1", "Walker")
	Game.chorus = true
	main._open("ossa")
	main.hud.finish_line()
	check(main.hud.debounce_active(), "finishing Ossa's line starts the short wait")
	_song_choice(main).pressed.emit()
	check(main.mode == "song", "a click after the line finishes starts the song")
	main.queue_free()
	main = preload("res://scripts/main.gd").new()
	add_child(main)
	Game.new_game("hunter", "1", "Walker")
	Game.chorus = true
	main._open("ossa")
	var key := InputEventKey.new()
	key.keycode = KEY_Z
	key.pressed = true
	main._unhandled_input(key)
	check(main.mode == "talk" and not main.hud.line_pending(), "Z finishes Ossa's line")
	check(str(Game.last_song.get("song_id", "")) != "help_heal_fix", "Z does not sing before the line is done")
	main.hud._type_debounce = 0.0
	main._unhandled_input(key)
	check(main.mode == "song" and str(Game.last_song.get("song_id", "")) == "help_heal_fix", "the next Z sings the highlighted Help Heal Fix")
	main.queue_free()
	main = preload("res://scripts/main.gd").new()
	add_child(main)
	Game.new_game("hunter", "1", "Walker")
	Game.chorus = true
	main._open("ossa")
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	accept.pressed = true
	main._unhandled_input(accept)
	check(main.mode == "talk" and not main.hud.line_pending(), "A finishes Ossa's line")
	main.hud._type_debounce = 0.0
	main._unhandled_input(accept)
	check(main.mode == "song", "the next A sings the highlighted Help Heal Fix")
	main.queue_free()
	Settings.text_speed = speed


func _song_choice(main) -> Button:
	for raw in main.hud._marked:
		var btn := raw as Button
		if str(btn.get_meta("plain", btn.text)).find("Sing Help Heal Fix. Carry") >= 0:
			return btn
	return null


func _carry_rows_fit(large: bool, inset: Vector4) -> bool:
	var was := Settings.large_text
	Settings.large_text = large
	Game.new_game("hunter", "1", "Walker")
	for m in Game.party:
		m.food = 0
		m.doses = 0
		m.wood = 0
		m.conditions = ["Stunned", "Shiver", "Strain", "Sigil"]
	var line := Game.hud_line()
	var ok := line.find("You can carry less.") >= 0 and line.find("Can carry less") < 0 and line.find("Oren Light") >= 0
	ok = ok and Game.pack_text().find("You can carry less.") >= 0 and not _digits(line)
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud._inset_test = inset
	hud.show_explore(line, "The camp.", "")
	var panel := _first_panel(hud)
	if panel == null:
		ok = false
	else:
		var box := panel.get_global_rect()
		var chips := 0
		for c in panel.get_children():
			if not (c is RichTextLabel) or not bool(c.get_meta("carry_chip", false)):
				continue
			chips += 1
			var lab := c as RichTextLabel
			var rect := lab.get_global_rect()
			if rect.position.x < box.position.x - 0.5 or rect.end.x > box.end.x + 0.5 or rect.end.y > box.end.y + 0.5:
				ok = false
			var fnt: Font = lab.get_theme_font("normal_font")
			var px := lab.get_theme_font_size("normal_font_size")
			if fnt == null:
				ok = false
			else:
				for word in lab.text.split(" ", false):
					if fnt.get_string_size(str(word), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > rect.size.x + 1.0:
						ok = false
		if chips < 2:
			ok = false
	hud.queue_free()
	Settings.large_text = was
	return ok


func _battle_buttons_use_camp() -> bool:
	var hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.show_battle({
		"party": [{"name": "Ada", "conds": "", "out": false, "tex": null}],
		"labels": ["Strike", "Press", "Guard"],
		"log": "A line.",
		"status": "Edrun",
		"duel": false,
		"selected": 0,
		"active": 0,
	})
	var found := false
	var ok := true
	for c in _walk(hud):
		if not (c is Button) or not _alive(c):
			continue
		if str(c.text).find("Strike") < 0 and str(c.text).find("Press") < 0 and str(c.text).find("Guard") < 0:
			continue
		found = true
		var style := (c as Button).get_theme_stylebox("normal")
		if not (style is StyleBoxTexture):
			ok = false
			continue
		var tex: Texture2D = (style as StyleBoxTexture).texture
		var path := ""
		if tex is AtlasTexture and (tex as AtlasTexture).atlas != null:
			path = (tex as AtlasTexture).atlas.resource_path
		elif tex != null:
			path = tex.resource_path
		if path.find("ui_camp_buttons") < 0 or path.find("ui_small_9slice") >= 0:
			ok = false
	hud.queue_free()
	return found and ok


func _scrolled_to_end(label: RichTextLabel) -> bool:
	var bar := label.get_v_scroll_bar()
	var page := bar.page if bar.page >= 1.0 else label.size.y
	var limit := maxf(0.0, bar.max_value - page)
	if limit <= 0.5:
		return bar.value <= 0.5
	return bar.value + 0.5 >= limit


func _last_line_visible(label: RichTextLabel) -> bool:
	var bar := label.get_v_scroll_bar()
	var page := bar.page if bar.page >= 1.0 else label.size.y
	var line_h := 16.0
	var fnt: Font = label.get_theme_font("normal_font")
	if fnt != null:
		line_h = fnt.get_height(label.get_theme_font_size("normal_font_size"))
		if label.has_theme_constant("line_separation"):
			line_h += float(label.get_theme_constant("line_separation"))
	if line_h < 1.0:
		line_h = 1.0
	var content_bottom := bar.max_value
	var last := Rect2(0.0, maxf(0.0, content_bottom - line_h), label.size.x, line_h)
	var visible := Rect2(0.0, bar.value, label.size.x, page)
	if last.position.y >= visible.position.y - 0.5 and last.end.y <= visible.end.y + 0.5:
		return true
	var limit := maxf(0.0, content_bottom - page)
	return bar.value + 0.5 >= limit


func _line_aligned(label: RichTextLabel) -> bool:
	var fnt: Font = label.get_theme_font("normal_font")
	if fnt == null:
		return false
	var line_h := fnt.get_height(label.get_theme_font_size("normal_font_size"))
	if label.has_theme_constant("line_separation"):
		line_h += float(label.get_theme_constant("line_separation"))
	if line_h < 1.0:
		return false
	var remainder := fmod(label.get_v_scroll_bar().value, line_h)
	return remainder < 0.6 or absf(remainder - line_h) < 0.6


func _odds() -> void:
	Game.map_id = "brindle"
	var ways := {3: 1, 4: 3, 5: 6, 6: 10, 7: 15, 8: 21, 9: 25, 10: 27, 11: 27, 12: 25, 13: 21, 14: 15, 15: 10, 16: 6, 17: 3, 18: 1}
	var total_ways := 216
	var stacks := [
		{"name": "+0", "mod": 0, "worse": 0},
		{"name": "+2 bard support and anchor", "mod": 2, "worse": 0},
		{"name": "+4 clergy, bard, chorus, anchor, open margin", "mod": 4, "worse": 0},
		{"name": "penalties after the cap, bard alone and cure -3, then one grade worse", "mod": -3, "worse": 1},
		{"name": "+6 capped at +4 then cure -2", "mod": 2, "worse": 1},
	]
	print("GRADE_ODDS target-relative. Ember 10, Northlight 14. Clean is the target or above, partial is down to four under, and the rest is failure. Positive bonuses cap at +4 before cure, a bard alone, and a sealed margin. Condition penalties follow. Thin and rewrite come from a worse step. Success is the total, before that step.")
	for stack in stacks:
		var counts := {"clean": 0, "partial": 0, "thin": 0, "failure": 0, "rewrite": 0}
		var meet10 := 0
		var meet14 := 0
		for face in range(3, 19):
			var n: int = ways[face]
			var bonus := int(stack.mod)
			if bonus > Content.bi("SONG_BONUS_MAX"):
				bonus = Content.bi("SONG_BONUS_MAX")
			var total: int = face + bonus
			if total >= 10:
				meet10 += n
			if total >= 14:
				meet14 += n
			var grade := Game.grade_for(total)
			for _i in int(stack.worse):
				grade = Game.worse(grade)
			counts[grade] = int(counts[grade]) + n
		var bits := ""
		for g in ["clean", "partial", "thin", "failure", "rewrite"]:
			bits += "%s %d/%d (%.1f%%)  " % [g, counts[g], total_ways, 100.0 * float(counts[g]) / float(total_ways)]
		print("STACK %s" % stack.name)
		print("  %s" % bits)
		print("  P(total>=10)=%d/%d (%.1f%%)  P(total>=14)=%d/%d (%.1f%%)" % [meet10, total_ways, 100.0 * meet10 / total_ways, meet14, total_ways, 100.0 * meet14 / total_ways])
