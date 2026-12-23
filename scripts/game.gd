extends Node

signal changed
signal presentation(kind: String)

var fx_offset := Vector2.ZERO

const METER_LINE := "Food   Doses   Wood   Level"

var player_name := ""
var player_class := ""
var body := "1"
var map_id := "brindle"
var _road_book = null
var pos := Vector2(-1, -1)
var watch := "dawn"
var medicine := ""
var camp_taught := false
var town_taught := false
var cache_state := "neglected"
var edrun_known := false
var ghoul_stage := 3
var ghoul_settled := false
var ghoul_result := ""
var bram_safe := false
var chorus := false
var night_done := false
var night_meal_done := false
var fire_burned := false
var prepared_song_bonus := 0
var season_turned := false
var woven_memory_spent := false
var anchor := ""
var level := 1
var xp := 0
var bench: Array = []
var foes_met: Array = []
var forced_wear := -1
var acting_id := "you"
var last_level_note := ""
var last_result := ""
var result_title := ""
var result_goto := "@choice"
var last_song := {}
var last_meal_note := ""
var song_log: Array = []
var story_marks: Array = []
var flags := {}
var _quiet_spawn := false
var trust := {}
var page := {}
var party: Array = []
var populace: Array = []
var explored_areas := {}
var explored_marks := {}
var map_note := ""
var _place_note_age := 0
var _place_note_at := Vector2i(-1000, -1000)
var _place_note_map := ""
var map_labels: Array = []
var battle := {}
var forced_dice: Array = []
var duel_rolls: Array = []
var duel_lock_first := false
var duel_player_first := true
var duel_force_foe_stance := ""
var rng := RandomNumberGenerator.new()

const GRADES := ["clean", "partial", "thin", "failure", "rewrite"]


func _ready() -> void:
	rng.seed = 1


func new_game(klass: String, body_type: String, pname: String) -> void:
	player_class = klass
	body = body_type
	player_name = pname
	map_id = "brindle"
	pos = Vector2(-1, -1)
	watch = "dawn"
	medicine = ""
	camp_taught = false
	town_taught = false
	cache_state = "neglected"
	edrun_known = false
	ghoul_stage = 3
	ghoul_settled = false
	ghoul_result = ""
	bram_safe = false
	chorus = false
	night_done = false
	night_meal_done = false
	fire_burned = false
	prepared_song_bonus = 0
	season_turned = false
	woven_memory_spent = false
	anchor = ""
	level = 1
	xp = 0
	bench = []
	foes_met = []
	forced_wear = -1
	acting_id = "you"
	last_level_note = ""
	last_result = ""
	result_title = ""
	result_goto = "@choice"
	last_song = {}
	last_meal_note = ""
	song_log = []
	story_marks = []
	flags = {}
	explored_areas = {}
	explored_marks = {}
	map_note = ""
	_place_note_age = 0
	_place_note_at = Vector2i(-1000, -1000)
	_place_note_map = ""
	battle = {}
	trust = {"town": 0, "camp": 0, "linnet": 0, "bresk": 0, "nim": 0, "pell": 0, "ossa": 0, "tavi": 0, "bram": 0}
	page = {
		"id": Content.page.get("id", "page"),
		"towns_read": [],
		"holder": "you",
		"comment": "",
		"archive_leaning": false,
	}
	party = []
	party.append(_blank("you", pname, klass))
	for c in companions_for(klass):
		var def := Content.class_def(c)
		party.append(_blank(c, str(def.get("companion", c)), c))
	_stock()
	_ready_vitals()
	roll_populace()
	changed.emit()


func companions_for(klass: String) -> Array:
	var core: Array = Content.roster.get("core", [])
	var fill: Array = Content.roster.get("fill", [])
	var out: Array = []
	for c in core:
		if str(c) != klass:
			out.append(str(c))
	if klass in core:
		for c in fill:
			if str(c) != klass:
				out.append(str(c))
				break
	return out


func _blank(id: String, pname: String, klass: String) -> Dictionary:
	return {
		"id": id, "name": pname, "class": klass,
		"food": 0, "doses": 0, "wood": 0, "page": false, "cord": false,
		"conditions": [], "stunned_worse": false, "sigil_clear_progress": 0, "out": false, "flicker_ticks": 0, "stage": 0,
		"skills": [], "sp": 0, "hp": 1, "max_hp": 1,
	}


func _stock() -> void:
	for m in party:
		m.food = Content.bi("FOOD_EACH")
		m.doses = 0
		m.wood = 0
		m.page = false
		m.cord = false
	for i in mini(3, party.size()):
		party[i].wood = 1
	var g = find_class("gatherer")
	if g == null:
		g = party[0]
	g.doses = Content.bi("START_DOSES")
	var carrier = find_class("hunter")
	if carrier == null:
		carrier = find_class("wanderer")
	if carrier == null:
		carrier = party[0]
	carrier.cord = true
	party[0].page = true
	page.holder = "you"


func find_class(klass: String):
	for m in party:
		if str(m["class"]) == klass:
			return m
	return null


func party_has(klass: String) -> bool:
	return find_class(klass) != null


func member_by_id(id: String):
	for m in party:
		if str(m.id) == id:
			return m
	return null


func weight_of(m: Dictionary) -> int:
	var w := Content.bi("IMPLEMENT_WEIGHT")
	w += int(m.food)
	w += int(ceil(float(m.doses) / float(maxi(1, Content.bi("DOSE_PER_WEIGHT")))))
	w += int(m.wood)
	if m.page:
		w += Content.bi("PAGE_WEIGHT")
	if m.cord:
		w += Content.bi("CORD_WEIGHT")
	return w


func carry_penalty(m: Dictionary) -> int:
	var conds: Array = m.conditions
	if not conds.has("Stunned"):
		return 0
	var spec: Dictionary = Content.b("conditions", {})
	if bool(m.get("stunned_worse", false)) or distinct_condition_count(m) >= int(spec.get("STUNNED_WORSE_AT_CONDITIONS", 2)):
		return int(spec.get("STUNNED_CARRY_PENALTY_WORSE", 4))
	return int(spec.get("STUNNED_CARRY_PENALTY", 2))


func capacity_of(m: Dictionary) -> int:
	return maxi(1, Content.bi("CAPACITY") - carry_penalty(m))


func carry_band(m: Dictionary) -> String:
	# DRAFT until the owner sets the numbers. CARRY_THRESHOLDS_DRAFT stays true.
	# Light is a third of capacity or less, Steady is three fifths or less,
	# then Heavy, Full at capacity, and Overloaded over capacity.
	var cap := capacity_of(m)
	var w := weight_of(m)
	if w > cap:
		return "overloaded"
	if w >= cap:
		return "full"
	var share := float(w) / float(maxi(1, cap))
	if share <= 0.3:
		return "light"
	if share <= 0.6:
		return "steady"
	return "heavy"


func carry_word(m: Dictionary) -> String:
	return Content.t("carry_" + carry_band(m))


func count_item(kind: String) -> int:
	var n := 0
	for m in party:
		n += int(m[kind])
	return n


func consume(kind: String, n: int) -> bool:
	if count_item(kind) < n:
		return false
	var left := n
	for m in party:
		if left <= 0:
			break
		var take: int = mini(int(m[kind]), left)
		m[kind] = int(m[kind]) - take
		left -= take
	return true


func _clone_party() -> Array:
	var out: Array = []
	for m in party:
		out.append(m.duplicate(true))
	return out


func _place(group: Array, kind: String, n: int) -> bool:
	var left := n
	for m in group:
		if left <= 0:
			break
		var fit := 0
		while fit < left:
			var trial: int = weight_of(m) - _kind_weight(m, kind) + _kind_weight_n(m, kind, int(m[kind]) + fit + 1)
			if trial > capacity_of(m):
				break
			fit += 1
		m[kind] = int(m[kind]) + fit
		left -= fit
	return left == 0


func _kind_weight(m: Dictionary, kind: String) -> int:
	return _kind_weight_n(m, kind, int(m[kind]))


func _kind_weight_n(m: Dictionary, kind: String, n: int) -> int:
	if kind == "doses":
		return int(ceil(float(n) / float(maxi(1, Content.bi("DOSE_PER_WEIGHT")))))
	if kind == "food" or kind == "wood":
		return n
	return 0


func add_item(kind: String, n: int) -> bool:
	var sim := _clone_party()
	if not _place(sim, kind, n):
		return false
	party = sim
	return true


func _apply_gain(gains: Dictionary) -> String:
	var sim := _clone_party()
	var took := {}
	var any := false
	var all := true
	for kind in gains.keys():
		var n := int(gains[kind])
		if n <= 0:
			continue
		var before := 0
		for m in sim:
			before += int(m[kind])
		if not _place(sim, str(kind), n):
			all = false
		var after := 0
		for m in sim:
			after += int(m[kind])
		var got := after - before
		if got > 0:
			any = true
			took[str(kind)] = got
	if not any:
		return ""
	party = sim
	if all:
		return "all"
	var bits: Array = []
	if int(took.get("food", 0)) > 0:
		bits.append("food")
	if int(took.get("wood", 0)) > 0:
		bits.append("firewood")
	if int(took.get("doses", 0)) > 0:
		bits.append("doses")
	if bits.is_empty():
		return "You take what the packs can hold."
	return "You take " + " and ".join(bits) + ". The rest stays. No one had room for all of it."


func add_trust(id: String, delta: int) -> void:
	if not trust.has(id):
		trust[id] = 0
	trust[id] = clampi(int(trust[id]) + delta, Content.bi("TRUST_MIN"), Content.bi("TRUST_MAX"))


func trust_of(id: String) -> int:
	return int(trust.get(id, 0))


func add_story_mark(text: String, northlight: bool, thread: String, anchor_id: String) -> void:
	story_marks.append({
		"text": text,
		"northlight": northlight,
		"thread": thread,
		"anchor": anchor_id,
	})


func has_thread(thread: String) -> bool:
	for mk in story_marks:
		if str(mk.get("thread", "")) == thread:
			return true
	return false


func _drop_thread(thread: String) -> void:
	var kept: Array = []
	for mk in story_marks:
		if str(mk.get("thread", "")) == thread:
			continue
		kept.append(mk)
	story_marks = kept


func story_marks_on(anchor_id: String, who: String) -> int:
	var n := 0
	for mk in story_marks:
		if str(mk.get("anchor", "")) != anchor_id:
			continue
		if who != "" and str(mk.get("who", "")) != who and str(mk.get("who", "")) != "":
			continue
		n += 1
	return n


func any_sigil() -> bool:
	for m in party:
		if m.conditions.has("Sigil"):
			return true
	return false


func sigil_count(m: Dictionary) -> int:
	var n := 0
	for c in m.get("conditions", []):
		if str(c) == "Sigil":
			n += 1
	return n


func distinct_condition_count(m: Dictionary) -> int:
	var conds: Array = m.get("conditions", [])
	if not bool(Content.b("CONDITIONS_COUNT_DISTINCT", true)):
		return conds.size()
	var seen := {}
	var n := 0
	for c in conds:
		var name := str(c)
		if seen.has(name):
			continue
		seen[name] = true
		n += 1
	return n


func refresh_out(m: Dictionary) -> void:
	var was := bool(m.get("out", false))
	var out_at := int(Content.b("conditions", {}).get("out_at", 3))
	var spent := int(m.get("hp", 1)) <= 0
	m.out = spent or distinct_condition_count(m) >= out_at
	if m.out and not was:
		presentation.emit("out")


func song_condition_penalty(m: Dictionary) -> int:
	var pen := 0
	var conds: Array = m.get("conditions", [])
	if conds.has("Shiver"):
		pen += Content.bi("SONG_PENALTY_SHIVER")
	if conds.has("Strain"):
		pen += Content.bi("SONG_PENALTY_STRAIN")
	pen += sigil_count(m) * Content.bi("SONG_PENALTY_SIGIL")
	var floor := Content.bi("SONG_PENALTY_FLOOR")
	if pen < floor:
		pen = floor
	return pen


func ease_sigil(m: Dictionary) -> String:
	if not bool(Content.b("SIGIL_CLEAR_MID_FIGHT", false)):
		return ""
	if sigil_count(m) < 1:
		return ""
	var cost := maxi(1, Content.bi("SIGIL_CLEAR_COST_ACTIONS"))
	var progress := int(m.get("sigil_clear_progress", 0)) + 1
	if progress < cost:
		m.sigil_clear_progress = progress
		return "hold"
	m.sigil_clear_progress = 0
	m.conditions.erase("Sigil")
	refresh_out(m)
	return "eased"


func ease_sigil_for(helper: Dictionary, target: Dictionary, pay: String) -> String:
	if not bool(Content.b("SIGIL_CLEAR_MID_FIGHT", false)):
		return ""
	if helper.is_empty() or target.is_empty():
		return ""
	if str(helper.get("id", "")) == str(target.get("id", "")):
		return ""
	if sigil_count(target) < 1:
		return ""
	var doses_needed := maxi(1, Content.bi("SIGIL_TEAMMATE_CLEAR_MEDICINE_DOSES"))
	var allow_strain := bool(Content.b("SIGIL_TEAMMATE_CLEAR_ALT_HELPER_STRAIN", false))
	if pay == "dose":
		if count_item("doses") < doses_needed:
			return "no_dose"
	elif pay == "strain":
		if not allow_strain:
			return ""
		if helper.conditions.has("Strain"):
			return "has_strain"
	else:
		return ""
	var cost := maxi(1, Content.bi("SIGIL_TEAMMATE_CLEAR_COST_ACTIONS"))
	var progress := int(helper.get("sigil_help_progress", 0)) + 1
	if progress < cost:
		helper.sigil_help_progress = progress
		return "hold"
	helper.sigil_help_progress = 0
	if pay == "dose":
		if not consume("doses", doses_needed):
			return "no_dose"
		while target.conditions.has("Sigil"):
			target.conditions.erase("Sigil")
		_heal_percent(target, int(Content.combat.get("purge_percent", 20)))
	else:
		inflict(helper, "Strain")
		target.conditions.erase("Sigil")
	refresh_out(target)
	return "eased"


func sigil_help_pays() -> Array:
	var pays: Array = []
	var doses_needed := maxi(1, Content.bi("SIGIL_TEAMMATE_CLEAR_MEDICINE_DOSES"))
	if count_item("doses") >= doses_needed:
		pays.append("dose")
	var actor = current_actor()
	var already := false
	if typeof(actor) == TYPE_DICTIONARY and not (actor as Dictionary).is_empty():
		already = (actor as Dictionary).conditions.has("Strain")
	if bool(Content.b("SIGIL_TEAMMATE_CLEAR_ALT_HELPER_STRAIN", false)) and not already:
		pays.append("strain")
	if pays.is_empty():
		return pays
	if not pays.has("dose"):
		return ["strain"]
	return pays


func _other_has_sigil(actor: Dictionary) -> bool:
	if not bool(Content.b("SIGIL_CLEAR_MID_FIGHT", false)):
		return false
	for m in party:
		if str(m.get("id", "")) == str(actor.get("id", "")):
			continue
		if sigil_count(m) > 0:
			return true
	return false


func inflict(m: Dictionary, cond: String) -> void:
	if m == null or m.out:
		return
	if cond == "Sigil":
		var cap := Content.bi("SIGIL_MAX_STACKS")
		if cap > 0 and sigil_count(m) >= cap:
			refresh_out(m)
			return
		m.conditions.append("Sigil")
		_cue("condition_gained")
		presentation.emit("sigil")
		refresh_out(m)
		return
	var order: Array = Content.b("conditions", {}).get("order", [])
	var landing := cond
	if m.conditions.has(landing):
		var spilled := false
		for c in order:
			if not m.conditions.has(str(c)):
				landing = str(c)
				spilled = true
				break
		if not spilled:
			landing = str(order.back()) if order.size() else cond
	if not m.conditions.has(landing):
		m.conditions.append(landing)
		_cue("condition_gained")
	refresh_out(m)


func _cue(which: String) -> void:
	if has_node("/root/Jukebox"):
		get_node("/root/Jukebox").ui(which)


func add_flicker(m: Dictionary, n: int) -> void:
	m.flicker_ticks = int(m.flicker_ticks) + n
	if str(m["class"]) == "shaman":
		return
	var spec: Dictionary = Content.b("conditions", {})
	var per := int(spec.get("flicker_ticks_per_stage", 3))
	var cap := int(spec.get("stage_cap", 2))
	while int(m.flicker_ticks) >= per and int(m.stage) < cap:
		m.flicker_ticks = int(m.flicker_ticks) - per
		m.stage = int(m.stage) + 1
		var stage_name := str(spec.get("stage1_name", "Flicker")) if int(m.stage) == 1 else "a deeper hold"
		add_story_mark("%s carries %s. The party does not take the last hold." % [m.name, stage_name], false, "static", str(m.id))


func clear_dose_on(m: Dictionary) -> String:
	if count_item("doses") < 1:
		return ""
	for c in Content.b("conditions", {}).get("dose_clears", []):
		if m.conditions.has(str(c)):
			m.conditions.erase(str(c))
			if str(c) == "Stunned":
				m.stunned_worse = false
			consume("doses", 1)
			_heal_percent(m, int(Content.combat.get("mend_percent", 40)))
			refresh_out(m)
			return str(c)
	return ""


func song_level_bonus() -> int:
	return song_bonus_at(level)


func song_bonus_at(lvl: int) -> int:
	var steps = Content.b("SONG_BONUS_LEVELS", [])
	var n := 0
	if typeof(steps) == TYPE_ARRAY:
		for step in steps:
			if lvl >= int(step):
				n += 1
	return mini(Content.bi("SONG_BONUS_MAX"), maxi(0, n))


func song_target() -> int:
	if map_id == "northlight":
		return Content.bi("SONG_TARGET_NORTHLIGHT")
	return Content.bi("SONG_TARGET_EMBER")


func grade_for(total: int) -> String:
	var target := song_target()
	if total >= target:
		return "clean"
	if total >= target - 4:
		return "partial"
	return "failure"


func worse(g: String) -> String:
	var i := GRADES.find(g)
	if i < 0:
		return g
	return GRADES[mini(i + 1, GRADES.size() - 1)]


func grade_index(g: String) -> int:
	return GRADES.find(g)


func song_leader() -> Dictionary:
	if not battle.is_empty() and not bool(battle.get("over", false)):
		var actor = current_actor()
		if typeof(actor) == TYPE_DICTIONARY and not (actor as Dictionary).is_empty() and not bool((actor as Dictionary).get("out", false)):
			return actor
		var sid := str(battle.get("singer", ""))
		var named: Variant = member_by_id(sid)
		if named is Dictionary and not bool((named as Dictionary).get("out", false)):
			return named as Dictionary
	# Before a battle, the song belongs to the traveller who is acting.
	var acting: Variant = member_by_id(acting_id)
	if acting is Dictionary and not bool((acting as Dictionary).get("out", false)):
		return acting as Dictionary
	return _chooser()


func _chooser() -> Dictionary:
	for m in party:
		if str(m.get("id", "")) == "you" and not bool(m.get("out", false)):
			return m
	for m in party:
		if not bool(m.get("out", false)):
			return m
	return party[0] if party.size() else {}


func sb(key: String) -> int:
	return int(Content.b("song_bonus", {}).get(key, 0))


func _add_song_mod(mods: Array, label: String, amount: int, _into_positive: bool) -> int:
	if amount == 0:
		return 0
	mods.append([label, amount])
	return amount


func resolve_song(song_id: String, intent: String) -> void:
	var leader: Dictionary = song_leader()
	var mods: Array = []
	var positive := 0
	var situational := 0
	var worse_steps := 0
	var place := "brindle" if map_id == "brindle" else "south_road"
	var anchor_place := "brindle" if song_id == "help_heal_fix" else "south_road"
	# DRAFT order: sum the positive bonuses and cap that sum at SONG_BONUS_MAX first.
	# Then subtract cure intent, bard alone, and a sealed margin. Condition penalties follow.
	if str(leader["class"]) == "clergy":
		positive += _add_song_mod(mods, "Clergy leads", sb("clergy_lead"), true)
	var bard_leads := str(leader["class"]) == "bard"
	if bard_leads and not chorus:
		situational += _add_song_mod(mods, "Bard alone", sb("bard_alone"), false)
	elif party_has("bard") and not bard_leads:
		positive += _add_song_mod(mods, "Bard supports", sb("bard_support"), true)
	if chorus:
		positive += _add_song_mod(mods, "Chorus", sb("chorus"), true)
	if place == anchor_place:
		positive += _add_song_mod(mods, "At the anchor", sb("at_anchor_place"), true)
	if song_id == "a_name" and anchor == "name":
		positive += _add_song_mod(mods, "Personal anchor", sb("personal_anchor_name_on_a_name"), true)
	if str(page.get("comment", "")) == "open" and song_id == "help_heal_fix":
		positive += _add_song_mod(mods, "Open margin", sb("open_page_comment_on_help_heal_fix"), true)
	if str(page.get("comment", "")) == "sealed":
		situational += _add_song_mod(mods, "Sealed margin", sb("sealed_page_comment"), false)
	if prepared_song_bonus > 0:
		positive += _add_song_mod(mods, "Flare prepared", sb("flare_prepared"), true)
		prepared_song_bonus = 0
	# DRAFT. Story marks do not penalize a song. The old per-mark penalty stays off
	# unless STORY_MARKS_PENALIZE_SONGS is turned back on.
	if bool(Content.b("STORY_MARKS_PENALIZE_SONGS", false)):
		var anch := "dose" if song_id == "help_heal_fix" else "edrun"
		var mk := mini(abs(sb("story_mark_on_anchor_max")), story_marks_on(anch, str(leader.id)))
		if mk > 0:
			var pen := sb("story_mark_on_anchor_per") * mk
			if pen > 0:
				positive += _add_song_mod(mods, "Story marks on the anchor", pen, true)
			else:
				situational += _add_song_mod(mods, "Story marks on the anchor", pen, false)
	var lb := song_level_bonus()
	if lb > 0:
		positive += _add_song_mod(mods, "Practiced", lb, true)
	var skill_song := skill_mod(leader, "song")
	if skill_song > 0:
		positive += _add_song_mod(mods, "Learned song", skill_song, true)
	var cap := Content.bi("SONG_BONUS_MAX")
	var capped := mini(positive, cap)
	if positive > cap:
		mods.append(["Bonus cap", cap - positive])
	if intent == "cure":
		situational += _add_song_mod(mods, "Sung to cure", sb("cure_intent"), false)
		worse_steps += int(Content.b("song_bonus", {}).get("cure_worse_grades", 1))
	if int(leader.stage) >= 2:
		mods.append(["Stage 2 leader", 0])
		worse_steps += int(Content.b("song_bonus", {}).get("stage2_leader_worse_grades", 1))
	var total_mod := capped + situational
	var cond_pen := song_condition_penalty(leader)
	if cond_pen != 0:
		mods.append(["Conditions", cond_pen])
		total_mod += cond_pen
	var dice: Array = []
	var dice_sum := 0
	var n_dice := Content.bi("SONG_DICE")
	var sides := Content.bi("SONG_DIE_SIZE")
	for i in n_dice:
		var roll := rng.randi_range(1, sides)
		if i < forced_dice.size():
			roll = int(forced_dice[i])
		dice.append(roll)
		dice_sum += roll
	forced_dice = []
	var total: int = dice_sum + total_mod
	var grade := grade_for(total)
	for _i in worse_steps:
		grade = worse(grade)
	var cap_note := ""
	var cap_at := str(Content.b("song_bonus", {}).get("hoard_caps_help_heal_fix_at", "thin"))
	if song_id == "help_heal_fix" and medicine == "kept":
		if grade_index(grade) >= 0 and grade_index(grade) < grade_index(cap_at):
			grade = cap_at
			cap_note = " The song cannot come out cleaner than thin while the making is hoarded."
	var effect := _song_effect(song_id, grade, leader)
	if intent == "cure":
		effect += " You sang to solve it. A carried song does not solve it."
		if song_id == "a_name":
			effect += " The last hold is never restored."
			ghoul_stage = 3
	var target := song_target()
	if not battle.is_empty() and not bool(battle.get("over", false)):
		battle.singer = str(leader.get("id", ""))
	var summary := _song_panel(dice, dice_sum, mods, total_mod, total, target, grade, intent, int(leader.stage), cond_pen)
	last_song = {
		"song_id": song_id, "intent": intent, "dice": dice, "mods": mods,
		"total": total, "grade": grade, "summary": summary,
		"text": _song_blurb(song_id) + effect + cap_note,
		"success": total >= target,
		"leader": str(leader.get("id", "")),
	}
	song_log.append(summary)
	var gain := int(Content.b("XP_GRADE_%s" % grade.to_upper(), 0))
	if total >= target:
		gain += Content.bi("XP_HIGH_GRADE_BONUS")
	add_xp(gain)
	changed.emit()


func _song_panel(_dice: Array, _dice_sum: int, _mods: Array, _total_mod: int, total: int, target: int, grade: String, intent: String, stage: int, cond_pen: int) -> String:
	var bits: Array = []
	if total >= target:
		bits.append("This song carries.")
	else:
		bits.append("This song falls short.")
	var grade_line := {
		"clean": "How the line came out: Clean. The line holds whole.",
		"partial": "How the line came out: Partial. The line holds in part.",
		"thin": "How the line came out: Thin. The line is heard and does not hold.",
		"failure": "How the line came out: Failure. The line fails, and a Sigil is written on the singer.",
		"rewrite": "How the line came out: Rewrite. The archive finishes the line its own way.",
	}
	bits.append(str(grade_line.get(grade, "How the line came out: " + grade.capitalize() + ".")))
	if intent == "cure" and int(Content.b("song_bonus", {}).get("cure_worse_grades", 0)) > 0:
		bits.append("Sung to cure, the line came out worse.")
	if stage >= 2 and int(Content.b("song_bonus", {}).get("stage2_leader_worse_grades", 0)) > 0:
		bits.append("A deeper hold on the singer makes the line come out worse.")
	if cond_pen != 0:
		bits.append("A condition on the singer lowered the grade.")
	return "\n".join(bits)


func _song_blurb(song_id: String) -> String:
	if song_id == "help_heal_fix":
		return "Help Heal Fix carries a dose-line. It is not a cure. "
	return "A NAME carries Edrun's name. It is not a summons. "


func _song_effect(song_id: String, grade: String, leader: Dictionary) -> String:
	if song_id == "help_heal_fix":
		if grade == "clean":
			for m in party:
				if int(m.flicker_ticks) > 0:
					m.flicker_ticks = int(m.flicker_ticks) - 1
			if leader.conditions.has("Shiver"):
				leader.conditions.erase("Shiver")
				refresh_out(leader)
			return "The line carries. A Flicker tick lets go. The plague is not cured."
		if grade == "partial":
			if int(leader.flicker_ticks) > 0:
				leader.flicker_ticks = int(leader.flicker_ticks) - 1
			return "The line carries partway. The camps are not saved."
		if grade == "thin":
			return "The line is thin. It is heard and it does not hold."
		if grade == "failure":
			inflict(leader, "Sigil")
			return "The line fails. A Sigil is written on the singer. That is a combat condition, not a story mark."
		inflict(leader, "Sigil")
		add_story_mark("Help Heal Fix was finished by the archive.", true, "rewrite", "dose")
		add_flicker(leader, 1)
		return "The archive finishes the line. A Sigil is written, and a separate story mark holds past this season."
	if grade == "failure":
		inflict(leader, "Sigil")
		return "The name fails. A Sigil is written. Edrun is not restored."
	if grade == "rewrite":
		inflict(leader, "Sigil")
		add_story_mark("A NAME was rewritten. Edrun stays Written.", true, "rewrite", "edrun")
		add_flicker(leader, 1)
		return "The archive takes the name and writes it back wrong. Edrun stays Written."
	if grade == "thin":
		return "Edrun hears a thin line and does not answer with a human sentence."
	return "A few human sentences may follow. Edrun will still be Written at the end of them."


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	var cap := Content.bi("LEVEL_MAX")
	if level >= cap:
		return
	xp += amount
	while level < cap and xp >= xp_to_next(level):
		xp -= xp_to_next(level)
		level += 1
		_grant_level_point()
		_sync_vitals_after_level()
		last_level_note = "Your practice deepens."
	if level >= cap:
		xp = 0


func xp_to_next(at_level: int) -> int:
	var raw := Content.bf("XP_BASE") * pow(float(at_level), Content.bf("XP_EXPONENT"))
	return int(floor(raw + 0.5))


func enemy_xp(recognized: bool) -> int:
	var spec: Dictionary = Content.b("ghoul", {})
	var family := float(Content.b("FAMILY_MULT", {}).get(str(spec.get("family", "ghoul")), 1.0))
	var tier := float(Content.b("TIER_MULT", {}).get(str(spec.get("tier", "tough")), 1.0))
	var region := float(Content.b("REGION_MULT", {}).get(str(spec.get("region", "ember_trail")), 1.0))
	var raw := Content.bf("ENEMY_XP_BASE") * family * tier * region
	var base := int(floor(raw + 0.5))
	if recognized:
		base = int(floor(float(base) * (1.0 + Content.bf("GHOUL_RECOGNITION_BONUS")) + 0.5))
	return base


func passes(spec: String) -> bool:
	if spec == "":
		return true
	for part in spec.split(","):
		if not _pass_one(part.strip_edges()):
			return false
	return true


func _pass_one(p: String) -> bool:
	if p == "edrun_known":
		return edrun_known
	if p == "not_edrun_known":
		return not edrun_known
	if p == "med_unset":
		return medicine == ""
	if p == "med_set":
		return medicine != ""
	if p == "can_teach_town":
		return medicine in ["camp", "town_pending", "kept"]
	if p == "page_held":
		return str(page.get("holder", "")) == "you" or _someone_holds_page()
	if p == "page_cached":
		return str(page.get("holder", "")) == "cache"
	if p == "not_commented":
		return str(page.get("comment", "")) == ""
	if p == "chorus_off":
		return not chorus
	if p == "cache_not_kept":
		return cache_state != "kept"
	if p == "cache_kept":
		return cache_state == "kept"
	if p == "cache_can_use" or p == "cache_can_strip":
		return cache_state == "neglected" or cache_state == "kept"
	if p == "has_rogue":
		return party_has("rogue")
	if p == "not_rested":
		return not flags.get("rested_" + watch, false)
	if p.begins_with("not_flag_"):
		return not flags.get(p.trim_prefix("not_flag_"), false)
	if p.begins_with("rival_"):
		return player_class == p.trim_prefix("rival_")
	return true


func _someone_holds_page() -> bool:
	if str(page.get("holder", "")) == "cache":
		return false
	for m in party:
		if m.page:
			return true
	return false


func apply_op(spec: String) -> String:
	ghoul_stage = 3
	if spec.begins_with("errand_take:"):
		return _errand_take(spec.trim_prefix("errand_take:"))
	if spec.begins_with("errand_turn:"):
		return _errand_finish(spec.trim_prefix("errand_turn:"), false)
	if spec.begins_with("errand_deliver:"):
		return _errand_finish(spec.trim_prefix("errand_deliver:"), true)
	if spec.begins_with("flag:"):
		flags[spec.trim_prefix("flag:")] = true
		return ""
	if spec.begins_with("trust_once:"):
		var b := spec.split(":")
		var key := b[3] if b.size() > 3 else b[1]
		if not flags.get(key, false):
			flags[key] = true
			add_trust(b[1], int(b[2]))
		return ""
	if spec.begins_with("trust:"):
		var bits := spec.split(":")
		add_trust(bits[1], int(bits[2]))
		return ""
	if spec.begins_with("med:"):
		return set_medicine(spec.trim_prefix("med:"))
	if spec.begins_with("learn_edrun"):
		var who := "sign"
		if spec.find(":") >= 0:
			who = spec.split(":")[1]
		var first := not edrun_known
		edrun_known = true
		if first and who == "bresk":
			add_trust("bresk", 1)
		last_result = "You keep the name Edrun. A few human sentences may follow. It will not restore them, recruit them, or send them away."
		result_goto = "@choice"
		return "result"
	if spec.begins_with("song:"):
		var s := spec.split(":")
		resolve_song(s[1], s[2])
		return "song"
	if spec == "page_read":
		return page_read()
	if spec.begins_with("page_comment:"):
		return page_comment(spec.trim_prefix("page_comment:"))
	if spec == "page_cache":
		return page_to_cache()
	if spec == "page_take":
		return page_from_cache()
	if spec == "cache_restock":
		return cache_act("restock")
	if spec == "cache_use":
		return cache_act("use")
	if spec == "cache_strip":
		return cache_act("strip")
	if spec == "cache_rogue":
		return cache_act("rogue")
	if spec == "barter":
		return "barter"
	if spec == "steal":
		return steal()
	if spec == "battle_window":
		start_battle("window")
		return "battle"
	if spec == "battle_from_song":
		start_battle("from_song")
		return "battle"
	if spec == "battle_hostile":
		start_battle("hostile")
		return "battle"
	if spec == "duel_linnet":
		start_duel(true)
		return "battle"
	if spec == "night_burn":
		return night_burn()
	if spec == "night_hold":
		return night_hold()
	if spec == "rest":
		return rest_watch()
	if spec == "season":
		return turn_season()
	if spec == "chorus":
		chorus = true
		add_trust("ossa", 1)
		last_result = "Ossa will be the second voice. A chorus is two people, not a solo line."
		result_goto = "@choice"
		return "result"
	return ""


func set_medicine(value: String) -> String:
	var camp_delta: Dictionary = Content.b("camp_trust", {})
	var extra := int(camp_delta.get("shaman_extra", 0)) if party_has("shaman") else 0
	if value == "camp":
		camp_taught = true
		if medicine == "":
			medicine = "camp"
		add_trust("camp", int(camp_delta.get("teach_camp", 1)) + extra)
		var left := ""
		if consume("doses", Content.bi("TEACH_CAMP_DOSES")):
			left = " A dose stays with the camp for tonight."
		else:
			left = " There was no dose spare to leave."
		_advance_watch()
		last_result = Content.line("camp_taught_scene") + left + " " + Content.line("northlight_camp_only")
		if party_has("shaman"):
			last_result += " A shaman's practice makes the teaching sit more firmly. Nobody mutates."
	elif value == "town_pending":
		if medicine == "":
			medicine = "town_pending"
		if consume("doses", Content.bi("TEACH_CAMP_DOSES")):
			last_result = Content.line("camp_town_scene") + " You leave a dose for tonight. The town is not taught until someone's hands learn it there."
		else:
			last_result = Content.line("camp_town_scene") + " You had no dose to spare tonight. The teaching still waits in the town."
	elif value == "kept":
		medicine = "kept"
		add_trust("camp", int(camp_delta.get("keep", -1)))
		if not has_thread("thread7"):
			add_story_mark("The dose was kept in the party. Thread 7. This is a story mark, not a combat Sigil.", true, "thread7", "dose")
		last_result = Content.line("camp_keep_scene") + " " + Content.line("northlight_kept")
	elif value == "town":
		var was_kept := medicine == "kept"
		medicine = "town"
		town_taught = true
		if was_kept:
			_drop_thread("thread7")
		add_trust("town", int(camp_delta.get("teach_town", 1)) + extra)
		add_trust("nim", 1)
		last_result = Content.line("town_teach_scene") + " " + Content.line("northlight_town")
		if was_kept:
			last_result += " Hoarding is re-taught. The Thread 7 story mark lifts. No combat Sigil was ever part of it."
	result_goto = "@choice"
	changed.emit()
	return "result"


func _advance_watch() -> void:
	var order := ["dawn", "day", "dusk", "night"]
	var i := order.find(watch)
	if i >= 0 and i < order.size() - 1:
		watch = order[i + 1]


func page_read() -> String:
	result_title = ""
	if map_id != "brindle":
		last_result = "A page is read aloud in a town."
		return "result"
	if str(page.holder) == "cache":
		last_result = "The page is in the cairn. A cache is not a reading."
		return "result"
	edrun_known = edrun_known
	var towns: Array = page.towns_read
	if not towns.has("brindle"):
		towns.append("brindle")
	var best = null
	for m in party:
		if best == null or int(m.flicker_ticks) > int(best.flicker_ticks):
			best = m
	if best and int(best.flicker_ticks) > 0:
		best.flicker_ticks = int(best.flicker_ticks) - 1
	var need := int(Content.page.get("towns_required", 3))
	var nread := int(page.towns_read.size())
	last_result = "You read the page aloud. These are its words:\n\n%s\n\nA page kept shut is only weight.\n%s\nCanopy Volume I has been read in this town. %s\nNorthlight keeps the reading even if the page is gone." % [str(Content.page.get("text", "")), _towns_heard(nread, need), _volume_line(nread, need)]
	if str(page.comment) == "sealed":
		last_result += "\nThe sealed margin fights the voice. The reading still counts."
	result_title = "A page, read aloud"
	result_goto = "@choice"
	return "result"


func page_comment(kind: String) -> String:
	page.comment = kind
	if kind == "open":
		last_result = "You write: read this aloud in a town. An open margin steadies Help Heal Fix."
	else:
		last_result = "You write that the square is not to hear it. A sealed margin fights the song. The page can still be read."
	result_goto = "@choice"
	return "result"


func page_to_cache() -> String:
	for m in party:
		m.page = false
	page.holder = "cache"
	if cache_state == "scarred":
		page.archive_leaning = true
		last_result = "You leave the page in a scarred cairn. It leans toward the archive. Storage is not a reading."
	else:
		last_result = "You leave the page in the cairn. It is not read by being stored."
	result_goto = "@choice"
	return "result"


func page_from_cache() -> String:
	if not _give_page():
		last_result = "No one has room for the page."
		result_goto = "@choice"
		return "result"
	last_result = "You take the page back into a pack."
	result_goto = "@choice"
	return "result"


func _give_page() -> bool:
	for m in party:
		if m.page:
			page.holder = str(m.id)
			return true
		if weight_of(m) + Content.bi("PAGE_WEIGHT") <= capacity_of(m):
			m.page = true
			page.holder = str(m.id)
			return true
	return false


func cache_act(kind: String) -> String:
	var cost: Dictionary = Content.b("CACHE_RESTOCK", {})
	if kind == "restock":
		var need_food := int(cost.get("food", 1))
		var need_wood := int(cost.get("wood", 1))
		if count_item("food") < need_food or count_item("wood") < need_wood:
			last_result = "Restocking takes one ration and one firewood."
			result_goto = "@choice"
			return "result"
		consume("food", need_food)
		consume("wood", need_wood)
		cache_state = "kept"
		last_result = "You restock the cairn and mend the marker. This stretch is Kept."
	elif kind == "use":
		var use_gain := {
			"food": int(Content.b("CACHE_USE_GAIN", {}).get("food", 1)),
			"doses": int(Content.b("CACHE_USE_GAIN", {}).get("doses", 1)),
		}
		var use_note := _apply_gain(use_gain)
		if use_note == "":
			last_result = "No one has room to carry what the cairn holds."
		else:
			cache_state = "used"
			last_result = "You empty what is sound and mark the cairn Used."
			if use_note != "all":
				last_result = use_note + " " + last_result
	elif kind == "strip":
		var gain: Dictionary = Content.b("CACHE_STRIP_GAIN", {})
		var strip_note := _apply_gain({
			"food": int(gain.get("food", 2)),
			"wood": int(gain.get("wood", 1)),
			"doses": int(gain.get("doses", 2)),
		})
		if strip_note == "":
			last_result = "No one has room to carry what the cairn holds."
		else:
			cache_state = "scarred"
			add_story_mark("The Mid-road Cairn was stripped. Scarred ground draws ghouls.", true, "route", "route")
			add_trust("town", -1)
			if str(page.holder) == "cache":
				page.archive_leaning = true
			last_result = "You strip the cairn. It is scarred. That is a story mark on the route, not a combat Sigil."
			if strip_note != "all":
				last_result = strip_note + " " + last_result
	elif kind == "rogue":
		var rogue_note := _apply_gain({
			"food": int(Content.b("CACHE_USE_GAIN", {}).get("food", 1)),
			"doses": int(Content.b("CACHE_USE_GAIN", {}).get("doses", 1)),
		})
		if rogue_note == "":
			last_result = "No one has room to carry what the cairn holds."
		else:
			flags["rogue_cache"] = true
			last_result = "Quiet hands open the Kept cache without breaking the marker. It stays Kept."
			if rogue_note != "all":
				last_result = rogue_note + " " + last_result
	result_goto = "@choice"
	changed.emit()
	return "result"


func steal() -> String:
	flags["caught"] = true
	add_trust("town", Content.bi("TRUST_CAUGHT_THEFT"))
	if add_item("food", 1):
		last_result = "You are seen. The town's trust drops. A ration is in the pack anyway."
	else:
		last_result = "You are seen before the ration leaves the stall. The town's trust drops."
	result_goto = ""
	return "result"


func begin_night() -> void:
	if night_meal_done:
		return
	night_meal_done = true
	watch = "night"
	var cost := Content.bi("NIGHT_MEAL")
	if cache_state == "kept" and party_has("gatherer"):
		cost = Content.bi("NIGHT_MEAL_IF_KEPT_AND_GATHERER")
	var have := count_item("food")
	var short := maxi(0, cost - have)
	consume("food", mini(have, cost))
	last_meal_note = "The night meal takes what food you can spare."
	if short > 0:
		last_meal_note += " You are short. The last of you take the strain."
		var i := 0
		var rev: Array = party.duplicate()
		rev.reverse()
		while i < short and i < rev.size():
			inflict(rev[i], "Strain")
			i += 1
	changed.emit()


func night_burn() -> String:
	if count_item("wood") < 1:
		last_result = "You have no firewood. The road stays dark, or you cross without a fire."
		result_goto = "night"
		return "result"
	consume("wood", 1)
	fire_burned = true
	night_done = true
	_camp_recover(true)
	if party_has("prophet"):
		prepared_song_bonus = 1
		last_result = "You burn one firewood where the crest actually is. The next song carries a small preparation."
	else:
		last_result = "You burn one firewood. The fire is real and small. The aurora stays off this road. You did not look up."
	result_goto = ""
	return "result"


func night_hold() -> String:
	night_done = true
	_camp_recover(false)
	if party_has("ferryman"):
		add_flicker(find_class("ferryman"), 1)
		last_result = "You keep the wood. The ferryman takes the crossing, and the Flicker tick lands on the ferryman."
	elif party_has("wanderer"):
		add_flicker(find_class("wanderer"), 1)
		last_result = "You keep the wood. The guide takes the night, and the Flicker tick lands on the wanderer."
	else:
		for m in party:
			add_flicker(m, 1)
		last_result = "You cross with no fire. A Flicker tick lands on everyone."
	if party_has("prophet"):
		add_flicker(find_class("prophet"), 1)
		last_result += " The prophet knew the interval and refused the fire. Listening costs another Flicker tick."
	result_goto = ""
	return "result"


func rest_watch() -> String:
	var key := "rested_" + watch
	if flags.get(key, false):
		last_result = "You already sat this watch."
		result_goto = "@choice"
		return "result"
	flags[key] = true
	for m in party:
		if int(m.flicker_ticks) > 0:
			m.flicker_ticks = int(m.flicker_ticks) - 1
	_advance_watch()
	last_result = "Under the canopy, one Flicker tick lets go. The fire stays small. Night under the canopy is only dark."
	result_goto = "@choice"
	return "result"


func turn_season() -> String:
	if season_turned:
		last_result = "The season has already turned."
		return "result"
	if page.towns_read.is_empty():
		page.archive_leaning = true
		add_story_mark("The page was never read aloud. An unread page drifts toward the archive.", true, "page", "dose")
	if cache_state == "neglected":
		add_story_mark("The Mid-road Cairn was left neglected.", false, "route", "route")
	if party_has("ferryman"):
		var n := Content.bi("FERRYMAN_SEASON_TICKS_CLEARED")
		for m in party:
			m.flicker_ticks = maxi(0, int(m.flicker_ticks) - n)
		last_level_note = "At the turning of the season, the ferryman reads the crossing."
	season_turned = true
	return "ending"


func dynamic_text(fn: String) -> String:
	if fn == "pit":
		var t := Content.line("pit")
		if party_has("hunter"):
			t += " " + Content.line("pit_hunter")
		return t
	if fn == "cache":
		return "The Mid-road Cairn is %s." % cache_state
	if fn == "sign":
		var t := Content.line("sign")
		if party_has("graveyard"):
			t += " " + Content.line("sign_keeper")
		return t
	if fn == "night":
		var t := "Night on the South Road. You do not see the aurora from here. " + last_meal_note
		if party_has("prophet"):
			t += " The prophet has the interval. The crest is this road."
		else:
			t += " No one here can time the flare."
		return t
	if fn == "edrun":
		var t := Content.line("edrun_before")
		if not edrun_known:
			t += " " + Content.line("edrun_unknown")
		return t
	if fn == "linnet_road":
		var t := str(Content.rival_for(player_class).get("opening", ""))
		if medicine == "camp":
			t += " " + Content.line("linnet_camp_taught")
		elif medicine == "town_pending" or medicine == "town":
			t += " " + Content.line("linnet_town_pending")
		elif medicine == "kept":
			t += " " + Content.line("linnet_kept")
		t += " Linnet does not fight. Linnet is an unaffected human."
		return t
	if fn == "fire":
		var t := "The hearth under the tree. The fire is small. The aurora is not in the square unless you look up on purpose."
		t += " " + medicine_line()
		if ghoul_settled:
			t += " The road has been met. The season can turn."
		else:
			t += " The South Road is still open. You can turn the season anyway."
		return t
	return ""


func medicine_line() -> String:
	if town_taught:
		return "The making was taught in Brindle Hollow."
	if medicine == "town_pending":
		return "The dose is meant for the town, and the town has not been taught yet."
	if medicine == "camp":
		return "The camp can mix the dose this winter. The town has not been taught."
	if medicine == "kept":
		return "The making is kept inside the party."
	return "The dose is still untaught."


func objective() -> String:
	if season_turned:
		return "The season has turned."
	if night_meal_done and not night_done:
		return "Night on the road. Burn wood, or cross in the open."
	if ghoul_settled:
		return "The season can turn at the fire in Brindle Hollow."
	var base := ""
	if medicine == "":
		base = "A winter camp is on the South Road. The dose is still untaught."
	else:
		base = medicine_line() + " Edrun is still on the South Road."
	if map_note != "":
		return base + "\n" + map_note
	return base


func body_stance() -> String:
	if body == "2":
		return "a lower stance"
	return "an even stance"


func _towns_heard(nread: int, need: int) -> String:
	if nread <= 0:
		return "No town has heard the page aloud."
	if need > 0 and nread >= need:
		return "The towns have heard the page."
	if nread == 1:
		return "One town heard you. Most of the road is still unread."
	return "More than one town has heard the page. Most of the road is still unread."


func _volume_line(nread: int, need: int) -> String:
	if need > 0 and nread >= need:
		return "The volume is complete."
	return "A volume is complete only when the towns have heard it."


func _story_mark_line(north: int) -> String:
	var n := story_marks.size()
	if n <= 0:
		return "No story marks. Combat Sigils are not these marks."
	var carry := "Northlight carries none of them yet."
	if north >= n:
		carry = "Northlight will still carry them."
	elif north > 0:
		carry = "Northlight will still carry some of them."
	return "Story marks are on this road. %s Combat Sigils are not these marks." % carry


func crowd_words(index: int, count: int) -> String:
	if count <= 0:
		return "No one in this crowd."
	if count == 1:
		return "Only one face is here."
	if index <= 0:
		return "The crowd is still mostly unturned."
	if index + 1 >= count:
		return "The crowd has turned."
	var seen := index + 1
	if seen * 3 <= count:
		return "A few faces in the crowd have turned."
	if seen * 3 <= count * 2:
		return "You are partway through the crowd."
	return "Most of the crowd has turned."


func trade_amount_word(n: int) -> String:
	if n <= 0:
		return "none"
	if n == 1:
		return "one left"
	if n <= 2:
		return "running low"
	if n <= 4:
		return "enough"
	return "plenty"


func bar_segments() -> int:
	return maxi(1, Content.bi("SUPPLY_BAR_SEGMENTS"))


func segments_for(current: int, cap: int) -> int:
	var n := bar_segments()
	if current <= 0 or cap <= 0:
		return 0
	# Fullness against today's capacity. Amounts are not rescaled.
	var lit := int(ceil(float(n) * float(current) / float(cap)))
	return clampi(lit, 0, n)


func supply_cap(kind: String) -> int:
	var cap := 0
	for m in party:
		cap += _hold_cap(m, kind)
	return maxi(cap, count_item(kind))


func _hold_cap(m: Dictionary, kind: String) -> int:
	var fit := int(m.get(kind, 0))
	var guard := 0
	while guard < 80:
		guard += 1
		var w := weight_of(m) - _kind_weight(m, kind) + _kind_weight_n(m, kind, fit + 1)
		if w > capacity_of(m):
			return fit
		fit += 1
	return fit


func meter_state(kind: String) -> Dictionary:
	var labels := {"food": "Food", "doses": "Doses", "wood": "Wood", "level": "Level"}
	var lit := 0
	if kind == "level":
		if level >= Content.bi("LEVEL_MAX"):
			lit = bar_segments()
		else:
			lit = segments_for(xp, xp_to_next(level))
	else:
		lit = segments_for(count_item(kind), supply_cap(kind))
	return {
		"kind": kind,
		"label": str(labels.get(kind, kind)),
		"lit": lit,
		"segments": bar_segments(),
		"draft": false,
	}


func hud_line() -> String:
	if party.is_empty():
		return ""
	var bits: Array = []
	for m in party:
		var bit := "%s %s" % [m.name, carry_word(m)]
		var held: Array = []
		for c in m.conditions:
			var cname := str(c)
			if cname != "" and not held.has(cname):
				held.append(cname)
		if not held.is_empty():
			bit += " · " + ", ".join(held)
		if carry_penalty(m) > 0:
			bit += " · " + Content.t("carry_less")
		bits.append(bit)
	return "%s  ·  %s\n%s\n%s\n%s" % [
		place_title(), watch.capitalize(),
		METER_LINE,
		"   ".join(bits),
		trust_line(),
	]


func place_title() -> String:
	return str(Content.actors.get(map_id, {}).get("title", map_id))


func trust_line() -> String:
	return "%s · %s · %s" % [will_do("town"), will_do("camp"), will_do("linnet")]


func condition_tooltip(cond: String) -> String:
	if cond == "Stunned":
		var skips := bool(Content.b("conditions", {}).get("STUNNED_SKIPS_TURN", false))
		if skips:
			return Content.t("cond_stunned_skip")
		return Content.t("cond_stunned")
	if cond == "Shiver":
		return Content.t("cond_shiver")
	if cond == "Strain":
		return Content.t("cond_strain")
	if cond == "Sigil":
		return Content.t("cond_sigil")
	return cond


func will_do(id: String) -> String:
	var v := trust_of(id)
	if id == "town":
		if v >= 1:
			return "The square will hear a song."
		if v <= -1:
			return "The square is polite and closed."
		return "The square has not decided."
	if id == "camp":
		if v >= 1:
			return "The camp will remember your hands this winter."
		if v <= -1:
			return "The camp will trade, and not much more."
		return "The camp is waiting on the dose."
	if id == "linnet":
		if v >= 1:
			return "Linnet will still argue, and will still talk."
		if v <= -1:
			return "Linnet keeps score, and will still meet a duel."
		return "Linnet is keeping score."
	return "They will still talk."


func battle_open() -> bool:
	return not battle.is_empty() and not battle.get("over", false)


func _battle_is_duel() -> bool:
	var k := str(battle.get("kind", ""))
	return k == "duel" or k == "standard"


func _duel_spec() -> Dictionary:
	var raw = Content.b("duel", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	return raw


func start_duel(rival: bool) -> void:
	var foe_level := _duel_foe_level()
	var foe_name := "Linnet Cairn" if rival else "The other traveller"
	var foe := {
		"name": foe_name,
		"class": player_class,
		"level": foe_level,
		"conditions": [],
		"stunned_worse": false,
		"out": false,
		"stance": "strike",
		"element": "",
		"yielded": false,
		"hp": 1,
		"max_hp": 1,
	}
	_sync_foe_vitals(foe)
	var first := true
	if duel_lock_first:
		first = duel_player_first
	elif level > foe_level:
		first = true
	elif level < foe_level:
		first = false
	else:
		first = rng.randf() < 0.5
	battle = {
		"kind": "duel" if rival else "standard",
		"rival": rival,
		"over": false,
		"turn": 0,
		"rounds": 0,
		"log": [],
		"exchange": [],
		"foe": foe,
		"player_first": first,
		"player_stance": "strike",
		"foe_stance": "strike",
		"winner": "",
	}
	_duel_open_round()
	changed.emit()


func _duel_foe_level() -> int:
	var mode = _duel_spec().get("DUEL_RIVAL_LEVEL", "match_player")
	if str(mode) == "match_player":
		return level
	return int(mode)


func duel_status_text() -> String:
	if not _battle_is_duel():
		return ""
	var foe: Dictionary = battle.get("foe", {})
	var who := ""
	if not party.is_empty():
		who = str((party[0] as Dictionary).get("name", ""))
	return "%s\nShows a %s\n%s's action" % [str(foe.get("name", "")), _stance_word(str(battle.get("foe_stance", "strike"))), who]


func duel_hint() -> String:
	return "Strike meets them. Press commits and leaves you open. Guard covers and gives ground."


func _duel_commands() -> Array:
	var cmds: Array = [
		{"id": "strike", "label": Content.t("cmd_strike")},
		{"id": "press", "label": Content.t("cmd_press")},
		{"id": "guard", "label": Content.t("cmd_guard")},
	]
	if bool(battle.get("rival", false)) and not party.is_empty():
		var leader: Dictionary = party[0]
		if distinct_condition_count(leader) >= int(_duel_spec().get("YIELD_AT", 2)) and not bool(leader.get("out", false)):
			cmds.append({"id": "yield", "label": Content.t("cmd_yield")})
	if not party.is_empty() and sigil_count(party[0]) > 0 and bool(Content.b("SIGIL_CLEAR_MID_FIGHT", false)):
		cmds.append({"id": "ease_sigil", "label": Content.t("cmd_ease_sigil")})
	return cmds


func _duel_act(cmd: String, _target_id: String) -> String:
	if battle.get("over", false):
		return "over"
	if party.is_empty() or bool((party[0] as Dictionary).get("out", false)):
		_duel_end("foe")
		changed.emit()
		return "over"
	if cmd == "ease_sigil":
		var actor: Dictionary = party[0]
		var word := ease_sigil(actor)
		battle.exchange = []
		if word == "":
			_duel_note("There is no Sigil to ease.")
			changed.emit()
			return "log"
		if word == "hold":
			_duel_note("The Sigil does not ease yet.")
		else:
			_duel_note("A Sigil eases.")
		var foe_now: Dictionary = battle.get("foe", {})
		if not bool(actor.get("out", false)) and not bool(foe_now.get("out", false)):
			_duel_swing(foe_now, actor)
		_duel_resolve_round()
		changed.emit()
		return "over" if battle.get("over", false) else "log"
	if cmd == "yield":
		var at := int(_duel_spec().get("YIELD_AT", 2))
		var leader: Dictionary = party[0]
		if bool(battle.get("rival", false)) and distinct_condition_count(leader) >= at:
			battle.winner = "player_yield"
			battle.over = true
			last_result = "You yield. The duel stops short of three conditions."
			_duel_note("You yield.")
		else:
			_duel_note("A yield is not open.")
		changed.emit()
		return "over" if battle.get("over", false) else "log"
	if cmd != "strike" and cmd != "press" and cmd != "guard":
		_duel_note("That has no place in this duel.")
		changed.emit()
		return "log"
	battle.player_stance = cmd
	_duel_exchange()
	changed.emit()
	return "over" if battle.get("over", false) else "log"


func _duel_open_round() -> void:
	if battle.get("over", false):
		return
	if _duel_rival_yields():
		return
	var stance := _duel_choose_intent()
	battle.foe_stance = stance
	var foe: Dictionary = battle.get("foe", {})
	foe.stance = stance
	_blog("%s shows a %s." % [str(foe.get("name", "They")), _stance_word(stance)])


func _duel_choose_intent() -> String:
	if duel_force_foe_stance != "":
		return duel_force_foe_stance
	var d := _duel_spec()
	var foe: Dictionary = battle.get("foe", {})
	var foe_n := distinct_condition_count(foe)
	var opp_n := 0
	if not party.is_empty():
		opp_n = distinct_condition_count(party[0])
	var opp := str(battle.get("player_stance", "strike"))
	var best := "strike"
	if opp == "press":
		best = "press"
	elif foe_n >= int(d.get("YIELD_AT", 2)) and foe_n > opp_n:
		best = "guard"
	elif opp == "guard":
		best = "guard"
	if rng.randf() < float(d.get("TACTIC_SKILL", 0.6)):
		return best
	var options := ["strike", "press", "guard"]
	return str(options[rng.randi_range(0, options.size() - 1)])


func _stance_word(stance: String) -> String:
	if stance == "press":
		return "Press"
	if stance == "guard":
		return "Guard"
	return "Strike"


func _duel_exchange() -> void:
	battle.exchange = []
	var foe: Dictionary = battle.get("foe", {})
	var actor: Dictionary = party[0] as Dictionary
	var first := bool(battle.get("player_first", true))
	if first:
		_duel_swing(actor, foe)
		if not battle.get("over", false) and not bool(foe.get("out", false)) and not bool(actor.get("out", false)):
			_duel_swing(foe, actor)
	else:
		_duel_swing(foe, actor)
		if not battle.get("over", false) and not bool(actor.get("out", false)) and not bool(foe.get("out", false)):
			_duel_swing(actor, foe)
	if battle.get("over", false):
		return
	_duel_resolve_round()


func _duel_resolve_round() -> void:
	if battle.get("over", false):
		return
	var foe: Dictionary = battle.get("foe", {})
	var actor: Dictionary = party[0]
	if bool(actor.get("out", false)):
		_duel_end("foe")
		return
	if bool(foe.get("out", false)):
		_duel_end("player")
		return
	if _duel_rival_yields():
		return
	battle.rounds = int(battle.get("rounds", 0)) + 1
	if int(battle.rounds) >= int(_duel_spec().get("MAX_ROUNDS", 60)):
		_duel_end("draw")
		return
	_duel_open_round()


func _duel_swing(att: Dictionary, dfn: Dictionary) -> void:
	if bool(att.get("out", false)) or bool(dfn.get("out", false)):
		return
	if _stunned_holds_action(att):
		_duel_note("%s holds. The stun takes the action." % str(att.get("name", "")))
		return
	var margin := _duel_live_margin(att, dfn)
	var grade := duel_grade(margin)
	var landed: Array = _duel_apply_grade(dfn, grade)
	var worse_stun := grade == "worse" and bool(dfn.get("stunned_worse", false))
	_duel_note(_duel_grade_line(grade, str(dfn.get("name", "")), landed, worse_stun))
	var dealt := _deal_damage(att, dfn, grade == "graze")
	battle.last_hit = dealt
	if int(dfn.get("hp", 1)) <= 0:
		dfn.out = true
		_duel_note("%s is out of the duel." % str(dfn.get("name", "")))
	elif distinct_condition_count(dfn) >= int(_duel_spec().get("CONDITIONS_TO_OUT", 3)):
		dfn.out = true
		_duel_note("Three conditions take %s out of the duel." % str(dfn.get("name", "")))


func _stunned_holds_action(who: Dictionary) -> bool:
	var spec: Dictionary = Content.b("conditions", {})
	if not bool(spec.get("STUNNED_SKIPS_TURN", false)):
		return false
	var conds: Array = who.get("conditions", [])
	return conds.has("Stunned")


func _duel_live_margin(att: Dictionary, dfn: Dictionary) -> int:
	var atk := _duel_view(att, _stance_of(att))
	var defence := _duel_view(dfn, _stance_of(dfn))
	return duel_margin(_duel_pool(), _duel_pool(), atk, defence)


func _stance_of(who: Dictionary) -> String:
	if who.has("id"):
		return str(battle.get("player_stance", "strike"))
	return str(battle.get("foe_stance", who.get("stance", "strike")))


func _duel_view(who: Dictionary, stance: String) -> Dictionary:
	var lvl := level
	if not who.has("id"):
		lvl = int(who.get("level", level))
	return {
		"level": lvl,
		"conditions": who.get("conditions", []),
		"stance": stance,
		"element": str(who.get("element", "")),
	}


func _duel_pool() -> int:
	var d := _duel_spec()
	var n := int(d.get("DICE", 3))
	var sides := int(d.get("DIE_SIDES", 6))
	var total := 0
	for _i in n:
		total += _duel_die(sides)
	return total


func _duel_die(sides: int) -> int:
	if duel_rolls.size() > 0:
		return int(duel_rolls.pop_front())
	return rng.randi_range(1, maxi(1, sides))


func duel_margin(attack_faces: int, defence_faces: int, att: Dictionary, dfn: Dictionary) -> int:
	var d := _duel_spec()
	var atk := attack_faces + song_bonus_at(int(att.get("level", 1)))
	var aconds: Array = att.get("conditions", [])
	if aconds.has("Strain"):
		atk -= int(d.get("STRAIN_ATTACK_PENALTY", 2))
	var astance := str(att.get("stance", "strike"))
	if astance == "press":
		atk += int(d.get("PRESS_ATTACK_BONUS", 1))
	elif astance == "guard":
		atk -= int(d.get("GUARD_ATTACK_PENALTY", 1))
	var defence := defence_faces + song_bonus_at(int(dfn.get("level", 1)))
	if bool(d.get("RESIST_ON_DEFENCE", true)):
		defence += condition_resistance(int(dfn.get("level", 1)))
	var dconds: Array = dfn.get("conditions", [])
	if dconds.has("Shiver"):
		defence -= int(d.get("SHIVER_DEFENCE_PENALTY", 1))
	var dstance := str(dfn.get("stance", "strike"))
	if dstance == "press":
		defence -= int(d.get("PRESS_DEFENCE_PENALTY", 1))
	elif dstance == "guard":
		defence += int(d.get("GUARD_DEFENCE_BONUS", 2))
	var shift := duel_element_shift(duel_matchup(str(att.get("element", "")), str(dfn.get("element", ""))))
	return atk - defence + shift


func duel_grade(margin: int) -> String:
	var d := _duel_spec()
	if margin == 0:
		if bool(d.get("TIE_IS_GRAZE", true)):
			return "graze"
		return "present"
	if margin < int(d.get("A_GRAZE_BELOW", 1)):
		return "graze"
	if margin < int(d.get("A_PRESENT_BELOW", 4)):
		return "present"
	if margin < int(d.get("A_WORSE_BELOW", 7)):
		return "worse"
	return "two"


func condition_resistance(lvl: int) -> int:
	var d := _duel_spec()
	if not bool(d.get("RESIST_ON_DEFENCE", true)):
		return 0
	var every := maxi(1, int(d.get("RESIST_EVERY_N_LEVELS", 5)))
	var n := int((lvl - 1) / every)
	return mini(int(d.get("RESIST_MAX", 3)), maxi(0, n))


func duel_matchup(att_elem: String, def_elem: String) -> int:
	var ring = _duel_spec().get("ELEMENT_RING", {})
	if typeof(ring) != TYPE_DICTIONARY or (ring as Dictionary).is_empty():
		return 0
	return int((ring as Dictionary).get("%s>%s" % [att_elem, def_elem], 0))


func duel_element_shift(matchup: int) -> int:
	if matchup == 0:
		return 0
	var d := _duel_spec()
	var step := 1
	if bool(d.get("BOND_TIER_SCALES_ELEMENTS", false)):
		step = maxi(1, int(d.get("BOND_TIER", 1)))
	var per := int(d.get("ELEMENT_SHIFT_PER_STEP", 1))
	var base := int(d.get("A_ELEMENT_ADV", 1)) if matchup > 0 else int(d.get("A_ELEMENT_DIS", -1))
	return base * per * step


func _duel_apply_grade(who: Dictionary, grade: String) -> Array:
	var landed: Array = []
	if grade == "graze":
		return landed
	if grade == "two":
		var first := _duel_add_condition(who, false)
		if first != "":
			landed.append(first)
		var second := _duel_add_condition(who, false)
		if second != "":
			landed.append(second)
		return landed
	var one := _duel_add_condition(who, grade == "worse")
	if one != "":
		landed.append(one)
	return landed


func _duel_add_condition(who: Dictionary, worse: bool) -> String:
	var order: Array = []
	var spec: Dictionary = Content.b("conditions", {})
	for c in spec.get("order", []):
		if str(c) == "Sigil":
			continue
		order.append(str(c))
	var conds: Array = who.get("conditions", [])
	if worse and conds.has("Stunned"):
		who["stunned_worse"] = true
	var landing := ""
	for c2 in order:
		if not conds.has(str(c2)):
			landing = str(c2)
			break
	if landing == "":
		return ""
	conds.append(landing)
	who.conditions = conds
	if landing == "Stunned" and worse:
		who["stunned_worse"] = true
	return landing


func _duel_grade_line(grade: String, who_name: String, landed: Array, worse_stun: bool) -> String:
	if grade == "graze":
		return "The blow grazes %s. No condition." % who_name
	if landed.is_empty():
		return "The blow finds no open condition on %s." % who_name
	if grade == "present":
		return "The blow lands. %s is written on %s." % [str(landed[0]), who_name]
	if grade == "worse":
		var line := "The blow lands hard. %s is written on %s." % [str(landed[0]), who_name]
		if worse_stun:
			line += " %s can carry less." % who_name
		return line
	if landed.size() >= 2:
		return "The blow lands twice. %s and %s are written on %s." % [str(landed[0]), str(landed[1]), who_name]
	return "The blow lands. %s is written on %s." % [str(landed[0]), who_name]


func _duel_rival_yields() -> bool:
	if not bool(battle.get("rival", false)):
		return false
	var foe: Dictionary = battle.get("foe", {})
	if foe.is_empty() or bool(foe.get("out", false)):
		return false
	if distinct_condition_count(foe) < int(_duel_spec().get("YIELD_AT", 2)):
		return false
	battle.over = true
	battle.winner = "foe_yield"
	last_result = "Linnet yields. The duel stops short of three conditions. Nobody is sent away."
	_duel_note("Linnet yields.")
	return true


func _duel_end(winner: String) -> void:
	battle.over = true
	battle.winner = winner
	var foe: Dictionary = battle.get("foe", {})
	var foe_name := str(foe.get("name", "They"))
	if winner == "player":
		last_result = "You have the round. %s stays on the road. Nobody is sent away." % foe_name
	elif winner == "foe":
		last_result = "%s has the round. Nobody is sent away." % foe_name
	else:
		last_result = "The duel runs long. Neither side is out."
	_duel_note(last_result)


func _duel_note(text: String) -> void:
	_blog(text)
	var ex: Array = battle.get("exchange", [])
	ex.append(text)
	battle.exchange = ex


func start_battle(kind: String) -> void:
	ghoul_stage = 3
	var window := _window_for(kind)
	battle = {
		"over": false,
		"kind": kind,
		"window": window,
		"sentences": 0,
		"hesitate": 1 if cache_state == "kept" else 0,
		"phases": 0,
		"turn": 0,
		"struck": false,
		"protected": 0,
		"interposer": "",
		"spoke": false,
		"log": [],
		"recognized": false,
		"singer": str(_chooser().get("id", "")),
		"wear_spoke": false,
	}
	if kind == "from_song":
		var led := str(last_song.get("leader", ""))
		var who: Variant = member_by_id(led)
		if who is Dictionary and not bool((who as Dictionary).get("out", false)):
			battle.singer = led
	_mark_foe("edrun_ghoul")
	if kind == "hostile":
		_strike(party[0])
	presentation.emit("ghoul")
	changed.emit()


func _window_for(kind: String) -> int:
	var w: Dictionary = Content.b("window", {})
	var n := 0
	if kind == "window":
		n = int(w.get("name_base", 3))
	elif kind == "from_song":
		var g := str(last_song.get("grade", "thin"))
		if g == "clean":
			n = int(w.get("song_clean", 5))
		elif g == "partial":
			n = int(w.get("song_partial", 2))
		else:
			n = int(w.get("song_thin", 0))
		if str(last_song.get("intent", "")) == "cure":
			n = mini(n, 1)
	if cache_state == "kept":
		n += int(w.get("kept_cache", 0))
	if cache_state == "scarred":
		n += int(w.get("scarred_cache", 0))
	if chorus and party_has("bard"):
		n += int(w.get("chorus", 0))
	if party_has("graveyard"):
		n += int(w.get("graveyard_keeper", 0))
	if kind == "from_song" and str(last_song.get("intent", "")) == "cure":
		n = mini(n, 1)
	return clampi(n, 0, Content.bi("WINDOW_CAP"))


func living() -> Array:
	var spec: Dictionary = Content.b("conditions", {})
	var skips := bool(spec.get("STUNNED_SKIPS_TURN", false))
	var out: Array = []
	for m in party:
		if m.out:
			continue
		if skips and m.conditions.has("Stunned"):
			continue
		out.append(m)
	return out


func current_actor():
	if _battle_is_duel():
		if party.is_empty() or bool((party[0] as Dictionary).get("out", false)):
			return null
		return party[0]
	var live := living()
	if live.is_empty():
		return null
	var i := clampi(int(battle.get("turn", 0)), 0, live.size() - 1)
	return live[i]


func battle_commands() -> Array:
	if _battle_is_duel():
		return _duel_commands()
	var actor = current_actor()
	var cmds: Array = []
	if actor == null:
		return cmds
	cmds.append({"id": "strike", "label": Content.t("cmd_strike")})
	if edrun_known and int(battle.get("window", 0)) > 0 and not _sentence_used():
		cmds.append({"id": "speak", "label": Content.t("cmd_speak")})
	if edrun_known:
		cmds.append({"id": "sing", "label": Content.t("cmd_sing")})
		cmds.append({"id": "cure", "label": Content.t("cmd_cure")})
	cmds.append({"id": "interpose", "label": Content.t("cmd_interpose")})
	cmds.append({"id": "dose", "label": Content.t("cmd_dose")})
	if sigil_count(actor) > 0 and bool(Content.b("SIGIL_CLEAR_MID_FIGHT", false)):
		cmds.append({"id": "ease_sigil", "label": Content.t("cmd_ease_sigil")})
	if _other_has_sigil(actor) and not sigil_help_pays().is_empty():
		cmds.append({"id": "ease_other", "label": Content.t("cmd_ease_other")})
	if str(actor["class"]) == "graveyard":
		cmds.append({"id": "tend", "label": Content.t("cmd_tend")})
	if str(actor["class"]) == "bard" and int(actor.stage) < 2:
		cmds.append({"id": "counter", "label": Content.t("cmd_counter")})
	if str(actor["class"]) == "woven" and not woven_memory_spent:
		cmds.append({"id": "memory", "label": Content.t("cmd_memory")})
	if int(battle.get("window", 0)) > 0 and not bram_safe:
		cmds.append({"id": "bram", "label": Content.t("cmd_bram")})
	cmds.append({"id": "withdraw", "label": Content.t("cmd_withdraw")})
	return cmds


func battle_act(cmd: String, target_id: String) -> String:
	if battle.get("over", false):
		return "over"
	if _battle_is_duel():
		return _duel_act(cmd, target_id)
	var actor = current_actor()
	if actor == null:
		_finish("wrecked")
		return "over"
	var acted_id := str(actor.get("id", ""))
	var spent := true
	match cmd:
		"strike":
			_strike(actor)
		"speak":
			spent = _speak()
		"sing":
			_battle_song("carry")
		"cure":
			_battle_song("cure")
		"interpose":
			battle.protected = int(battle.protected) + 1
			if bool(Content.b("INTERPOSE_REDIRECTS", true)):
				battle.interposer = str(actor.get("id", ""))
			_blog("%s steps between Edrun and the others." % actor.name)
		"dose":
			var who = member_by_id(target_id)
			if who == null:
				who = actor
			var cleared := clear_dose_on(who)
			if cleared == "":
				_blog("A dose does not lift a Sigil, and there may be nothing else to lift, or no dose.")
				spent = false
			else:
				_blog("A dose lifts %s from %s." % [cleared, who.name])
		"ease_sigil":
			var eased := ease_sigil(actor)
			if eased == "":
				_blog("There is no Sigil to ease.")
				spent = false
			elif eased == "hold":
				_blog("The Sigil does not ease yet.")
			else:
				_blog("A Sigil eases.")
		"ease_other":
			var bits := target_id.split("|")
			var who = member_by_id(str(bits[0])) if bits.size() > 0 else null
			var pay := str(bits[1]) if bits.size() > 1 else ""
			if who == null:
				_blog("There is no Sigil to ease.")
				spent = false
			else:
				var helped := ease_sigil_for(actor, who, pay)
				if helped == "":
					_blog("There is no Sigil to ease.")
					spent = false
				elif helped == "no_dose":
					_blog("No dose is left.")
					spent = false
				elif helped == "has_strain":
					_blog("You already carry Strain. It cannot ease another.")
					spent = false
				elif helped == "hold":
					_blog("The Sigil does not ease yet.")
				elif pay == "dose":
					_blog("A dose is spent. The Sigils ease.")
				else:
					_blog("%s takes the Strain. A Sigil eases." % str(actor.get("name", "")))
		"tend":
			battle.hesitate = int(battle.hesitate) + 1
			_blog(Content.t("tend_note"))
		"counter":
			battle.hesitate = int(battle.hesitate) + 2
			_blog("A counter-lyric holds the next pressure. It does not restore Edrun.")
		"memory":
			spent = _spend_memory(actor)
		"bram":
			if int(battle.window) > 0 and not bram_safe:
				bram_safe = true
				add_trust("bram", 1)
				_blog("Bram goes north with the blankets while the sentences hold. Edrun does not follow.")
			else:
				_blog("There is no window to send Bram through.")
				spent = false
		"withdraw":
			_withdraw(actor)
			spent = false
	if battle.get("over", false):
		return "over"
	if spent:
		_advance_turn(acted_id)
	changed.emit()
	return "over" if battle.get("over", false) else "log"


func _advance_turn(acted_id: String) -> void:
	if battle.get("over", false):
		return
	var next_id := ""
	var seen := false
	for m in party:
		var mid := str(m.get("id", ""))
		if mid == acted_id:
			seen = true
			continue
		if not seen or bool(m.get("out", false)):
			continue
		next_id = mid
		break
	if next_id == "":
		battle.turn = 0
		_enemy_phase()
		return
	var live: Array = living()
	for i in live.size():
		if str(live[i].get("id", "")) == next_id:
			battle.turn = i
			return
	battle.turn = 0
	_enemy_phase()


func _blog(text: String) -> void:
	if not battle.has("kind"):
		return
	var log: Array = battle.get("log", [])
	log.append(text)
	battle.log = log
	if log.size() > 8:
		battle.log = log.slice(log.size() - 8)


func _strike(actor: Dictionary) -> void:
	var foe := _enemy_def("edrun_ghoul")
	var roll := _combat_roll()
	var variance := int(floor(float(roll - int(Content.combat.get("damage", {}).get("variance_center", 10))) / float(maxi(1, int(Content.combat.get("damage", {}).get("variance_div", 2))))))
	var margin := int(Content.combat.get("ghoul_hesitate_margin", 6))
	var hit := member_atk(actor) + variance >= int(foe.get("def", 2)) + margin
	if hit:
		battle.hesitate = int(battle.hesitate) + 1
		_blog("%s's blow makes Edrun hesitate. It does not end them." % actor.name)
	else:
		_blog("%s's blow does not land cleanly." % actor.name)
	if not battle.struck:
		battle.struck = true
		battle.window = 0
		inflict(actor, "Sigil")
		_blog("The window closes. The blow writes a Sigil on %s. Edrun is not banished." % actor.name)


func _sentence_used() -> bool:
	var used := int(battle.get("round_sentences", 0))
	if bool(battle.get("spoke", false)):
		used = maxi(used, 1)
	return used >= maxi(0, Content.bi("SENTENCE_CAP_PER_ROUND"))


func _speak() -> bool:
	if int(battle.window) <= 0:
		_blog("There is no window. The name does not open a second one.")
		return false
	if _sentence_used():
		_blog("The name has already been spoken this round.")
		return false
	var used := int(battle.get("round_sentences", 0))
	battle.window = int(battle.window) - 1
	battle.sentences = int(battle.sentences) + 1
	battle.round_sentences = used + 1
	battle.spoke = true
	var lines: Array = Content.ghoul_lines()
	var idx := int(battle.sentences) - 1
	var spoken := ""
	if idx < lines.size():
		spoken = str(lines[idx])
	elif lines.size() > 0:
		spoken = str(lines.back()) + " The same sentence again. There is no new one yet."
	_blog("Edrun: " + spoken)
	if int(battle.sentences) >= Content.bi("WINDOW_CAP") or int(battle.window) <= 0:
		battle.recognized = true
		_finish("window_close")
	return true


func _battle_song(intent: String) -> void:
	resolve_song("a_name", intent)
	_blog(str(last_song.get("summary", "")))
	var extra := _window_for("from_song")
	battle.window = mini(Content.bi("WINDOW_CAP"), maxi(int(battle.window), extra))
	if intent == "carry" and int(battle.window) > 0 and not battle.get("over", false):
		_speak()


func _spend_memory(actor: Dictionary) -> bool:
	if woven_memory_spent:
		_blog("That memory is already spent.")
		return false
	woven_memory_spent = true
	if actor.conditions.has("Shiver"):
		actor.conditions.erase("Shiver")
		refresh_out(actor)
	add_story_mark("A memory was spent on the Circuit. The cost is memory, not a Sigil.", false, "memory", "")
	_blog("The Circuit is negotiated inside. A Shiver eases, if there was one. A memory is gone. Linnet does not pay this cost.")
	return true


func _withdraw(actor: Dictionary) -> void:
	if int(battle.window) > 0 and not battle.struck:
		if bram_safe:
			_finish("window_escort")
		else:
			_finish("window_left")
		return
	if int(battle.protected) >= 3:
		_finish("protected")
		return
	inflict(actor, "Strain")
	if battle.struck:
		_finish("struck_and_fled")
	else:
		_finish("fled")


func _enemy_phase() -> void:
	if battle.get("over", false):
		return
	battle.phases = int(battle.phases) + 1
	var spoke_round := bool(battle.get("spoke", false))
	var spec: Dictionary = Content.b("ghoul", {})
	var pressure := int(spec.get("conditions_per_turn", 1))
	if cache_state == "scarred":
		pressure += int(spec.get("scarred_extra_conditions", 0))
	if int(battle.hesitate) > 0:
		battle.hesitate = int(battle.hesitate) - 1
		pressure -= int(spec.get("hesitate_cancels_conditions", 1))
	if int(battle.window) > 0 and not battle.spoke:
		var wspec: Dictionary = Content.b("window", {})
		battle.window = int(battle.window) - int(wspec.get("close_per_pressure", 1))
		_blog("Pressure thins the window.")
		if int(battle.window) <= 0:
			battle.recognized = false
			_finish("survived")
			return
	battle.spoke = false
	battle.round_sentences = 0
	pressure = maxi(0, pressure)
	var first_hit := true
	for _i in pressure:
		if living().is_empty():
			break
		var cond := "Strain" if rng.randf() < 0.5 else "Stunned"
		if cache_state == "scarred":
			cond = "Sigil"
		var victim = _prefer_target()
		var redirected := false
		if first_hit:
			first_hit = false
			victim = _pressure_lead()
			var guard = member_by_id(str(battle.get("interposer", "")))
			if guard != null and not guard.out and bool(Content.b("INTERPOSE_REDIRECTS", true)):
				var original = victim
				victim = guard
				battle.interposer = ""
				redirected = true
				if int(battle.protected) > 0:
					battle.protected = int(battle.protected) - 1
				var aimed := str(original.get("name", "")) if original != null else "the others"
				_blog("%s steps between Edrun and %s." % [guard.name, aimed])
				_blog("%s takes the %s meant for %s." % [guard.name, cond, aimed])
		if victim == null:
			break
		if not redirected and int(battle.protected) > 0:
			battle.protected = int(battle.protected) - 1
			_blog("%s takes the step meant for someone else." % victim.name)
		inflict(victim, cond)
		_blog("Edrun's presence writes %s on %s." % [cond, victim.name])
		_ghoul_chip(victim)
		if not battle.get("over", false):
			_handoff_singer()
		if battle.get("over", false):
			return
	_edrun_wear_and_mark(spoke_round)
	if battle.get("over", false):
		return
	if living().is_empty():
		_finish("wrecked")
	elif int(battle.phases) >= int(spec.get("endure_enemy_phases", 6)):
		_finish("endured")
	elif _singer_is_out():
		_handoff_singer()


func _pressure_lead():
	var sid := str(battle.get("singer", ""))
	var named: Variant = member_by_id(sid)
	if named is Dictionary and not bool((named as Dictionary).get("out", false)):
		return named
	return song_leader()


func _handoff_singer() -> void:
	var sid := str(battle.get("singer", ""))
	if sid == "":
		var lead = _pressure_lead()
		if typeof(lead) == TYPE_DICTIONARY:
			battle.singer = str(lead.get("id", ""))
		return
	var singer: Variant = member_by_id(sid)
	if not (singer is Dictionary) or not bool((singer as Dictionary).get("out", false)):
		return
	var backup: Variant = _backup_singer(sid)
	if not (backup is Dictionary):
		return
	var who := backup as Dictionary
	battle.singer = str(who.get("id", ""))
	if int(battle.get("window", 0)) > 0:
		battle.window = maxi(0, int(battle.window) - 1)
	inflict(who, "Strain")
	_blog("The lead voice fails. %s takes the line, and the opening shortens." % str(who.get("name", "")))
	if int(battle.get("window", 0)) <= 0 and not battle.get("over", false):
		battle.recognized = false
		_finish("survived")


func member_song_bonus(m: Dictionary) -> int:
	var n := song_level_bonus()
	if str(m.get("class", "")) == "clergy":
		n += sb("clergy_lead")
	var bard_leads := str(m.get("class", "")) == "bard"
	if bard_leads and not chorus:
		n += sb("bard_alone")
	elif party_has("bard") and not bard_leads:
		n += sb("bard_support")
	if chorus:
		n += sb("chorus")
	return n


func _backup_singer(sid: String):
	var best: Variant = null
	var best_bonus := -999999
	for m in party:
		if bool(m.get("out", false)):
			continue
		if str(m.get("id", "")) == sid:
			continue
		var bonus := member_song_bonus(m)
		if best == null or bonus > best_bonus:
			best = m
			best_bonus = bonus
	return best


func _lay_retreat_strain() -> String:
	var lead: Dictionary = {}
	var named: Variant = _pressure_lead()
	if named is Dictionary and not (named as Dictionary).is_empty():
		lead = named as Dictionary
	elif not party.is_empty():
		lead = party[0]
	if lead.is_empty() or bool(lead.get("out", false)):
		lead = {}
		for m in party:
			if not bool(m.get("out", false)):
				lead = m
				break
	if lead.is_empty():
		return ""
	inflict(lead, "Strain")
	var line := "The retreat lays a Strain on %s." % str(lead.get("name", "the lead"))
	_blog(line)
	return line


func _prefer_target():
	var best = null
	for m in party:
		if m.out:
			continue
		if best == null or distinct_condition_count(m) < distinct_condition_count(best):
			best = m
	return best


func _finish(result: String) -> void:
	if battle.get("over", false):
		return
	battle.over = true
	ghoul_stage = 3
	var recognized := bool(battle.get("recognized", false))
	ghoul_result = result
	if result == "window_close" and bram_safe:
		ghoul_result = "window_escort"
	if result == "wrecked":
		ghoul_settled = false
		add_story_mark("The party went down on the South Road. The season keeps the story. Edrun was not banished.", false, "road", "edrun")
		for m in party:
			m.out = false
			for c in ["Stunned", "Shiver", "Strain"]:
				if m.conditions.has(c):
					m.conditions.erase(c)
					break
		last_result = "The party goes down. You wake at the cairn. Edrun is still Written, still on the road. This was not a kill and not a banishment. The meeting is not settled."
	elif result == "endured" or result == "survived":
		ghoul_settled = false
		var retreat := ""
		if result == "endured":
			retreat = _lay_retreat_strain()
		last_result = _result_sentence(ghoul_result)
		last_result += " Edrun was not restored, recruited, or banished."
		last_result += " The name was not the way the meeting ended."
		if retreat != "":
			last_result += " " + retreat
	else:
		ghoul_settled = true
		var gained := enemy_xp(recognized)
		add_xp(gained)
		last_result = _result_sentence(ghoul_result)
		last_result += " Edrun was not restored, recruited, or banished."
		if recognized:
			last_result += " The name was spoken, so the meeting is remembered more clearly."
		else:
			last_result += " The name was not the way the meeting ended."
	_revive_after_fight()
	battle.log = battle.get("log", [])
	changed.emit()


func _result_sentence(result: String) -> String:
	match result:
		"window_escort":
			return "You spoke, sent Bram north, and withdrew while the sentences held. Edrun walks back toward the cache."
		"window_close":
			return "The sentences run out. Edrun turns the cord and walks back toward the old cache. Still Written."
		"window_left":
			return "You heard Edrun and left. Bram did not get a window."
		"endured":
			return "The party withdraws. The meeting is not settled. Edrun is still Written."
		"survived":
			return "The opening closed before the name was finished. You are still on the road. Edrun is still Written."
		"protected":
			return "You spent the meeting protecting the others."
		"fled":
			return "You left the road. Edrun remains."
		"struck_and_fled":
			return "You struck, and then you left. The blow did not banish Edrun."
		_:
			return "The meeting ends."


func barter_offers() -> Array:
	var tier := 0
	var t := trust_of("town")
	if party_has("rogue"):
		t += 1
	if t >= 1:
		tier = 1
	elif t <= -1:
		tier = -1
	var key := "barter_trust_0"
	if tier == 1:
		key = "barter_kinder"
	elif tier == -1:
		key = "barter_harder"
	var table: Dictionary = Content.b(key, {})
	var labels := {
		"wood_for_food": "Firewood for food",
		"food_for_wood": "Food for firewood",
		"doses_for_supplies": "Doses for supplies",
		"supplies_for_doses": "Supplies for doses",
	}
	var out: Array = []
	for id in table.keys():
		var row: Dictionary = table[id]
		out.append({"id": str(id), "label": _trade_label(str(labels.get(id, id)), row), "give": row.get("give", {}), "get": row.get("get", {})})
	return out


func _trade_label(name: String, row: Dictionary) -> String:
	return name


func do_barter(id: String) -> void:
	var offer = null
	for o in barter_offers():
		if str(o.id) == id:
			offer = o
	if offer == null:
		last_result = "That trade is gone."
		return
	var sim := _clone_party()
	for kind in offer.give.keys():
		var left := int(offer.give[kind])
		for m in sim:
			if left <= 0:
				break
			var take: int = mini(int(m[kind]), left)
			m[kind] = int(m[kind]) - take
			left -= take
		if left > 0:
			last_result = "You are not carrying enough for that."
			return
	for kind in offer.get.keys():
		if not _place(sim, str(kind), int(offer.get[kind])):
			last_result = "No one has the room."
			for m in party:
				if carry_penalty(m) > 0:
					last_result = "No one has the room. Stunned means you can carry less."
					break
			return
	party = sim
	if not flags.get("bartered", false):
		flags["bartered"] = true
		add_trust("pell", 1)
	last_result = "Traded. Need set the price. Trust can move it a step."
	changed.emit()


func ending_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("The first plague winter turns at Brindle Hollow.")
	lines.append("%s led as %s, with %s. The party was %s." % [player_name, _class_name(player_class), body_stance(), _party_names()])
	lines.append(medicine_inheritance())
	lines.append("The Mid-road Cairn was %s." % cache_state)
	if cache_state == "kept":
		lines.append("A kept cairn protects that stretch later.")
	elif cache_state == "scarred":
		lines.append("A scarred cairn draws ghouls. The stretch stays dangerous.")
	elif cache_state == "used":
		lines.append("The cairn was used honestly and marked.")
	else:
		lines.append("A neglected cairn is a mark on the stretch.")
	var towns_read: Array = page.get("towns_read", [])
	var nread := towns_read.size()
	var need := int(Content.page.get("towns_required", 3))
	lines.append("%s Northlight keeps the readings even if the page is gone." % _towns_heard(nread, need))
	lines.append("Edrun, whose name the town once carried, remains Written. Not restored, not recruited, not banished.")
	lines.append("The meeting ended: %s." % (_result_sentence(ghoul_result) if ghoul_result != "" else "You did not meet Edrun."))
	if bram_safe:
		lines.append("Bram got the blankets north.")
	else:
		lines.append("Bram was still on the road when you left the meeting.")
	var north := 0
	for mk in story_marks:
		if mk.get("northlight", false):
			north += 1
	lines.append(_story_mark_line(north))
	for mk in story_marks:
		var tag := "Northlight" if mk.get("northlight", false) else "this season"
		lines.append("— %s (%s)" % [mk.text, tag])
	var trust_bits: PackedStringArray = PackedStringArray()
	for id in ["town", "camp", "linnet", "bresk", "nim"]:
		trust_bits.append("%s. %s" % [id.capitalize(), will_do(id)])
	lines.append("\n".join(trust_bits))
	lines.append("Linnet Cairn, %s: %s" % [_class_name(player_class), str(Content.rival_for(player_class).get("opening", ""))])
	lines.append(_linnet_end())
	if song_log.is_empty():
		lines.append("No song was finished aloud.")
	else:
		if song_log.size() == 1:
			lines.append("A song was carried. It did not solve the winter.")
		else:
			lines.append("Songs were carried. They did not solve the winter.")
	if flags.get("spoon", false):
		lines.append("You found a carved spoon in a drowned pit. It was not a quest.")
	if fire_burned:
		lines.append("You burned wood on the South Road. The aurora was not part of that road.")
	elif night_done:
		lines.append("You crossed the night without a fire.")
	if chorus:
		lines.append("Ossa was a second voice.")
	if party_has("ferryman"):
		lines.append("A ferryman read the season's crossing. That work leads, much later, toward a boat of refugees and a voyage south.")
	lines.append("Lost Ones are not on this road. In Northlight they overrun the ruins. They are not ghouls.")
	lines.append("One save. This season is the one the browser will remember, until you begin again.")
	return lines


func medicine_inheritance() -> String:
	if town_taught:
		return Content.line("northlight_town")
	if medicine == "camp":
		return Content.line("northlight_camp_only")
	if medicine == "kept":
		return Content.line("northlight_kept")
	if medicine == "town_pending":
		return Content.line("northlight_pending")
	return Content.line("northlight_unset")


func _linnet_end() -> String:
	if town_taught:
		return "Linnet heard the town learn it. The route may remember you both. Linnet still does not fight."
	if medicine == "camp":
		return "Linnet saw the camp learn the dose for this winter."
	if medicine == "kept":
		return "Linnet is content the pack stayed full."
	return "Linnet is still inside the argument."


func take_level_note() -> String:
	var note := last_level_note
	last_level_note = ""
	return note


func repeat_line(id: String) -> String:
	if id == "camp_elder_after" and medicine != "":
		if medicine == "camp":
			return "Our healer's hands remember it now. Come back through when the rain lets up."
		if medicine == "kept":
			return "The sick slept better for tonight. Tomorrow is tomorrow."
		return "We'll remember you meant it for someone. Come back through and tell us how the town took it."
	if (id == "camp4" or id == "camp_healer_after") and medicine != "":
		var healer := [
			"Still grinding. Long, short, I'm learning which is which.",
			"The mortar's clean. That's half the work.",
		]
		var hn := int(flags.get("visits_" + id, 0))
		var hi := 0 if hn < 2 else (hn - 2) % 2
		return healer[hi]
	var n := int(flags.get("visits_" + id, 0))
	if id == "tavi" and bool(flags.get("tavi_told", false)) and n >= 2:
		var tavi := [
			"Still here. Still asking Nim, not anyone smaller.",
			"Nim showed me the leaves drying, and that was all. That was enough.",
		]
		return tavi[(n - 2) % 2]
	if id == "bram" and (bool(flags.get("bram_met", false)) or bram_safe) and n >= 2:
		if bram_safe:
			return "The road's behind me now. Thank you for the window."
		var bram_lines := [
			"Still waiting. The blankets can wait too, if the road can.",
			"I heard the road go quiet a while back. I'll stay behind you till it isn't.",
		]
		return bram_lines[(n - 2) % 2]
	if n < 2:
		return ""
	if id == "linnet_gate" or id == "linnet_town" or id == "linnet_road":
		var linnet := [
			"Still on this road. So am I.",
			"Don't mind me. I'm only counting who leaves food out for whom.",
		]
		return linnet[(n - 2) % 2]
	if id == "bresk" or id == "bresk_name":
		var bresk := [
			"Gate's open. Mind the step, it's mud all the way to the square.",
			"Back again. The kettle's on if you're stopping.",
		]
		if edrun_known:
			bresk.append("You kept the name. Good. Names are lighter when more than one person carries them.")
		return bresk[(n - 2) % bresk.size()]
	if id == "nim":
		var nim := [
			"The leaves dry slow in this damp. Everything does.",
			"If you're trading, Pell's stall is the one for cloth.",
		]
		if medicine == "town":
			nim.append("My hands remember the grind. I'll show the next pair when they ask.")
		return nim[(n - 2) % nim.size()]
	if id == "pell":
		var pell := [
			"Roots came in wet today. They'll dry.",
			"Firewood's still what we need most. Need sets the price, same as before.",
		]
		if bool(flags.get("caught", false)):
			pell.append("I count my stock twice now. No hard words, just counting.")
		return pell[(n - 2) % pell.size()]
	if id == "ossa":
		var ossa := [
			"The drum's tuned. It won't stay that way in this weather.",
			"Sit a while. A song sounds different when someone else is listening.",
		]
		if chorus:
			ossa.append("Two voices. That's how the line holds.")
		return ossa[(n - 2) % ossa.size()]
	return ""


func _class_name(id: String) -> String:
	var d := Content.class_def(id)
	return str(d.get("name", id))


func _party_names() -> String:
	var names: Array = []
	for m in party:
		names.append("%s (%s)" % [m.name, _class_name(str(m["class"]))])
	return ", ".join(names)


func pack_text() -> String:
	var lines: Array = []
	lines.append("Practice.")
	if last_level_note != "":
		lines.append(last_level_note)
	for m in party:
		var cond := ", ".join(m.conditions) if m.conditions.size() else "well"
		var extra := ""
		if carry_penalty(m) > 0:
			extra = " " + Content.t("carry_less")
		var stage_word := " Flicker." if int(m.stage) == 1 else ""
		lines.append("%s, %s. Pack: %s.%s Conditions: %s.%s" % [
			m.name, _class_name(str(m["class"])), carry_word(m), extra, cond, stage_word,
		])
		if m.conditions.has("Stunned"):
			lines.append(condition_tooltip("Stunned"))
	lines.append(METER_LINE)
	lines.append(page_where())
	lines.append(medicine_line())
	lines.append("Cairn: %s." % cache_state)
	for id in ["town", "camp", "linnet", "bresk", "nim"]:
		lines.append("%s. %s" % [id.capitalize(), will_do(id)])
	if story_marks.is_empty():
		lines.append("No story marks.")
	else:
		lines.append("Story marks, separate from combat Sigils:")
		for mk in story_marks:
			lines.append("— " + str(mk.text))
	return "\n".join(lines)


func roll_populace() -> void:
	populace.clear()
	var spec: Dictionary = Content.wheels
	var names: Array = (spec.get("names", []) as Array).duplicate()
	if names.is_empty():
		return
	var roll := RandomNumberGenerator.new()
	roll.seed = _name_seed(player_name + "|wheel")
	_shuffle(names, roll)
	var places: Dictionary = spec.get("places", {})
	var trades: Array = spec.get("trades", [])
	var frames: Array = spec.get("stories", [])
	var bodies: Array = spec.get("bodies", [])
	var hairs: Array = spec.get("hairs", [])
	var hoods: Array = spec.get("hoods", [])
	var garments: Array = spec.get("garments", [])
	var ni := 0
	var used := {}
	for place_id in ["brindle", "south_road"]:
		var place: Dictionary = places.get(place_id, {})
		var slots: Array = place.get("slots", [])
		var where := "Brindle Hollow" if place_id == "brindle" else "the South Road"
		var group: Array = []
		for i in slots.size():
			var slot: Array = slots[i]
			var person := _roll_one(place_id, i, int(slot[0]), int(slot[1]), names, ni, where, roll, used, trades, frames, bodies, hairs, hoods, garments, spec)
			ni += 1
			group.append(person)
			populace.append(person)
		_bind_errands(group, spec.get("quests", {}))


func _folk_pools(bodies: Array, hairs: Array, hoods: Array, garments: Array) -> Dictionary:
	var pools := {
		"bodies": bodies.duplicate(),
		"hairs": hairs.duplicate(),
		"hoods": hoods.duplicate(),
		"garments": garments.duplicate(),
		"accessories": [],
		"carried": [],
	}
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/approved/sprites/npc_parts/parts_meta.json"))
	if typeof(data) != TYPE_DICTIONARY:
		return pools
	var parts: Dictionary = data.get("parts", {})
	for key in parts.keys():
		var id := str(key)
		if id.find("song_drum") >= 0:
			continue
		var part: Dictionary = parts[key]
		var layer := str(part.get("layer", ""))
		var bare := id
		for prefix in ["hair_", "headwear_", "outer_garment_", "accessory_", "carried_item_", "body_"]:
			if bare.begins_with(prefix):
				bare = bare.substr(prefix.length())
		if layer == "hair" and not pools["hairs"].has(bare):
			pools["hairs"].append(bare)
		elif layer == "headwear" and not pools["hoods"].has(bare):
			pools["hoods"].append(bare)
		elif layer == "outer_garment" and not pools["garments"].has(bare):
			pools["garments"].append(bare)
		elif layer == "accessory":
			pools["accessories"].append(bare)
		elif layer == "carried_item":
			pools["carried"].append(bare)
		elif layer == "body" and not pools["bodies"].has(bare):
			pools["bodies"].append(bare)
	return pools


func _pick_hood(body: String, roll: RandomNumberGenerator, hoods: Array) -> String:
	var choices: Array = []
	for raw in hoods:
		var id := str(raw)
		if body != "small" and id == "child_knit":
			continue
		choices.append(id)
	if choices.is_empty():
		return ""
	return str(choices[roll.randi_range(0, choices.size() - 1)])


func _pick_carried(body: String, roll: RandomNumberGenerator, carried: Array) -> String:
	var choices: Array = []
	for raw in carried:
		var id := str(raw)
		if id == "song_drum":
			continue
		if body != "small" and id == "toy_carving":
			continue
		choices.append(id)
	if choices.is_empty():
		return ""
	return str(choices[roll.randi_range(0, choices.size() - 1)])


func _adult_part(garment: String, garments: Array, roll: RandomNumberGenerator) -> String:
	if garment != "child_tunic":
		return garment
	var choices: Array = []
	for raw in garments:
		if str(raw) != "child_tunic":
			choices.append(str(raw))
	if choices.is_empty():
		return ""
	return str(choices[roll.randi_range(0, choices.size() - 1)])


func _roll_one(place_id: String, index: int, x: int, y: int, names: Array, ni: int, where: String, roll: RandomNumberGenerator, used: Dictionary, trades: Array, frames: Array, bodies: Array, hairs: Array, hoods: Array, garments: Array, spec: Dictionary) -> Dictionary:
	var pname := str(names[ni % names.size()])
	if ni >= names.size():
		pname = pname + " of " + where
	var pools := _folk_pools(bodies, hairs, hoods, garments)
	var body := str(pools["bodies"][roll.randi_range(0, pools["bodies"].size() - 1)])
	var hair := ""
	var hood := ""
	var garment := str(pools["garments"][roll.randi_range(0, pools["garments"].size() - 1)])
	var accessory := ""
	var carried := ""
	if roll.randi_range(0, 2) == 0 and not pools["hoods"].is_empty():
		hood = _pick_hood(body, roll, pools["hoods"])
	elif not pools["hairs"].is_empty():
		hair = str(pools["hairs"][roll.randi_range(0, pools["hairs"].size() - 1)])
	if roll.randi_range(0, 1) == 0 and not pools["accessories"].is_empty():
		accessory = str(pools["accessories"][roll.randi_range(0, pools["accessories"].size() - 1)])
	if roll.randi_range(0, 1) == 0 and not pools["carried"].is_empty():
		carried = _pick_carried(body, roll, pools["carried"])
	if body != "small":
		garment = _adult_part(garment, pools["garments"], roll)
	var look_key := "%s|%s|%s|%s|%s|%s" % [body, hair, hood, garment, accessory, carried]
	var tries := 0
	while used.has(look_key) and tries < 12:
		body = str(pools["bodies"][roll.randi_range(0, pools["bodies"].size() - 1)])
		garment = str(pools["garments"][roll.randi_range(0, pools["garments"].size() - 1)])
		if roll.randi_range(0, 2) == 0 and not pools["hoods"].is_empty():
			hood = _pick_hood(body, roll, pools["hoods"])
			hair = ""
		elif not pools["hairs"].is_empty():
			hood = ""
			hair = str(pools["hairs"][roll.randi_range(0, pools["hairs"].size() - 1)])
		accessory = ""
		carried = ""
		if roll.randi_range(0, 1) == 0 and not pools["accessories"].is_empty():
			accessory = str(pools["accessories"][roll.randi_range(0, pools["accessories"].size() - 1)])
		if roll.randi_range(0, 1) == 0 and not pools["carried"].is_empty():
			carried = _pick_carried(body, roll, pools["carried"])
		if body != "small":
			garment = _adult_part(garment, pools["garments"], roll)
		look_key = "%s|%s|%s|%s|%s|%s" % [body, hair, hood, garment, accessory, carried]
		tries += 1
	if hair == "grey_bun" and ["knit_cap", "child_knit", "leather_cap", "wide_brim_hat"].has(hood):
		hood = ""
	used[look_key] = true
	var trade: Dictionary = trades[roll.randi_range(0, trades.size() - 1)]
	var frame := str(frames[roll.randi_range(0, frames.size() - 1)])
	var does := str(trade.get("does", "keeps to the fire"))
	var story := frame.replace("{name}", pname).replace("{does}", does).replace("{where}", where)
	return {
		"id": "folk_%s_%d" % [place_id, index],
		"place": place_id,
		"name": pname,
		"x": x,
		"y": y,
		"body": body,
		"hair": hair,
		"hood": hood,
		"garment": garment,
		"accessory": accessory,
		"carried": carried,
		"look": _look_line(body, hair, hood, garment, spec),
		"story": story,
		"quest": str(trade.get("quest", "")),
		"quest_title": "",
		"quest_ask": "",
		"quest_done": "",
		"deliver_to": "",
		"deliver_name": "",
		"state": "",
	}


func _look_line(body: String, hair: String, hood: String, garment: String, spec: Dictionary) -> String:
	var bodies: Dictionary = spec.get("body_words", {})
	var hairs: Dictionary = spec.get("hair_words", {})
	var hoods: Dictionary = spec.get("hood_words", {})
	var garments: Dictionary = spec.get("garment_words", {})
	var head := str(hoods.get(hood, "")) if hood != "" else str(hairs.get(hair, "bareheaded"))
	return "They have %s, %s, and %s." % [str(bodies.get(body, "a frame")), head, str(garments.get(garment, "a coat"))]


func _bind_errands(group: Array, quests: Dictionary) -> void:
	for i in group.size():
		var p: Dictionary = group[i]
		var quest := str(p.get("quest", ""))
		if quest == "":
			continue
		var other: Dictionary = {}
		if quest == "word":
			other = group[(i + 1) % group.size()]
			if str(other.get("id", "")) == str(p.get("id", "")):
				p["quest"] = ""
				continue
		var def: Dictionary = quests.get(quest, {})
		var other_name := str(other.get("name", "someone"))
		p["deliver_to"] = str(other.get("id", "")) if quest == "word" else ""
		p["deliver_name"] = other_name if quest == "word" else ""
		p["quest_title"] = str(def.get("title", quest))
		p["quest_ask"] = str(def.get("ask", "")).replace("{name}", str(p.get("name", ""))).replace("{other}", other_name)
		p["quest_done"] = str(def.get("done", "")).replace("{name}", str(p.get("name", ""))).replace("{other}", other_name)
		p["state"] = "open"


func _name_seed(s: String) -> int:
	var h := 2166136261
	for i in s.length():
		h = (h ^ s.unicode_at(i)) * 16777619
		h = h & 0x7fffffff
	if h == 0:
		h = 1
	return h


func _shuffle(arr: Array, roll: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := roll.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func folk_in(place: String) -> Array:
	var out: Array = []
	for p in populace:
		if str(p.get("place", "")) == place:
			out.append(p)
	return out


func folk_by_id(id: String) -> Dictionary:
	for p in populace:
		if str(p.get("id", "")) == id:
			return p
	return {}


func has_held_errand() -> bool:
	for p in populace:
		if str(p.get("state", "")) == "held":
			return true
	return false


func wheel_card(p: Dictionary) -> String:
	if p.is_empty():
		return "This crowd has not been spun."
	var quest := "No errand."
	if str(p.get("quest", "")) != "":
		var status := "unspoken"
		if str(p.get("state", "")) == "held":
			status = "in hand"
		elif str(p.get("state", "")) == "done":
			status = "done"
		quest = "Gives: %s (%s)." % [str(p.get("quest_title", "")), status]
		if str(p.get("quest", "")) == "word" and str(p.get("state", "")) != "done":
			quest += " Carry it to %s." % str(p.get("deliver_name", "someone"))
	return "%s\n\n%s\n\n%s" % [str(p.get("look", "")), str(p.get("story", "")), quest]


func quest_ledger_text() -> String:
	var spec: Dictionary = Content.wheels
	var lines: Array = [str(spec.get("ledger_intro", ""))]
	for row in spec.get("story_quests", []):
		lines.append("%s — %s. %s. %s" % [str(row.get("who", "")), str(row.get("quest", "")), str(row.get("where", "")), str(row.get("note", ""))])
	lines.append("Spun errands this season:")
	var any := false
	for p in populace:
		if str(p.get("quest", "")) == "":
			continue
		any = true
		var where := "Brindle Hollow" if str(p.get("place", "")) == "brindle" else "the South Road"
		var status := "unspoken"
		if str(p.get("state", "")) == "held":
			status = "in hand"
		elif str(p.get("state", "")) == "done":
			status = "done"
		var extra := ""
		if str(p.get("quest", "")) == "word":
			extra = " Carry it to %s." % str(p.get("deliver_name", "someone"))
		lines.append("%s, %s — %s (%s).%s" % [str(p.get("name", "")), where, str(p.get("quest_title", "")), status, extra])
	if not any:
		lines.append("None of the spun crowd has an errand.")
	return "\n\n".join(lines) + "\n\n"


func _folk_extra(id: String, kind: String) -> String:
	var n := int(flags.get("visits_" + id, 0))
	var i := 0 if n < 2 else (n - 2) % 2
	if kind == "none":
		var none := [
			"They nod to the rain and go back to what they were doing.",
			"They have nothing to ask today. Tomorrow, maybe.",
		]
		return none[i]
	if kind == "held":
		var held := [
			"The errand still stands, whenever you can.",
			"No hurry. The road isn't going anywhere.",
		]
		return held[i]
	var done := [
		"They remember the favour. It shows, a little.",
		"Done is done. They won't ask again.",
	]
	return done[i]


func folk_node(id: String) -> Dictionary:
	var p := folk_by_id(id)
	if p.is_empty():
		return {"speaker": "", "text": "No one is standing there.", "choices": [{"label": "Leave.", "do": [], "goto": ""}]}
	var lines: Array = [str(p.get("look", "")), str(p.get("story", ""))]
	var choices: Array = []
	var quest := str(p.get("quest", ""))
	var state := str(p.get("state", ""))
	var seen := int(flags.get("visits_" + id, 0)) >= 2
	if quest == "":
		if seen:
			lines.append(_folk_extra(id, "none"))
		else:
			lines.append("They have no errand for you.")
	elif state == "done":
		lines.append(str(p.get("quest_done", "The errand is done.")))
		if seen:
			lines.append(_folk_extra(id, "done"))
	elif state == "held":
		lines.append(str(p.get("quest_ask", "")))
		if seen:
			lines.append(_folk_extra(id, "held"))
		if quest == "word":
			lines.append("The sentence still needs %s." % str(p.get("deliver_name", "someone")))
		elif _errand_ready(p):
			choices.append({"label": _give_label(quest), "do": ["errand_turn:%s" % id], "goto": id})
		else:
			lines.append(_errand_block(p))
	else:
		lines.append(str(p.get("quest_ask", "")))
		choices.append({"label": "Take the errand.", "do": ["errand_take:%s" % id], "goto": id})
	var incoming := _delivery_for(id)
	if not incoming.is_empty():
		choices.append({
			"label": "Pass on a sentence from %s." % str(incoming.get("name", "")),
			"do": ["errand_deliver:%s" % str(incoming.get("id", ""))],
			"goto": id,
		})
	choices.append({"label": "Leave them.", "do": [], "goto": ""})
	return {"speaker": str(p.get("name", "")), "text": " ".join(lines), "choices": choices}


func _give_label(quest: String) -> String:
	if quest == "sky":
		return "Tell them what you saw."
	if quest == "heel":
		return "Leave a heel of food."
	if quest == "wood":
		return "Leave a piece of firewood."
	return "Give what they asked."


func _errand_block(p: Dictionary) -> String:
	var quest := str(p.get("quest", ""))
	if quest == "heel":
		return "You have no food to spare."
	if quest == "wood":
		return "You have no firewood to spare."
	if quest == "sky":
		return "You have not looked at the sky in Brindle Hollow yet."
	return "Not yet."


func _errand_ready(p: Dictionary) -> bool:
	var quest := str(p.get("quest", ""))
	if str(p.get("state", "")) != "held":
		return false
	if quest == "heel":
		return count_item("food") >= 1
	if quest == "wood":
		return count_item("wood") >= 1
	if quest == "sky":
		return bool(flags.get("sky_seen", false))
	return false


func _delivery_for(id: String) -> Dictionary:
	for p in populace:
		if str(p.get("quest", "")) == "word" and str(p.get("state", "")) == "held" and str(p.get("deliver_to", "")) == id:
			return p
	return {}


func _errand_take(id: String) -> String:
	var p := folk_by_id(id)
	result_goto = "@choice"
	if p.is_empty() or str(p.get("quest", "")) == "":
		last_result = "They have nothing to ask."
	elif str(p.get("state", "")) == "done":
		last_result = "That errand is already done."
	elif str(p.get("state", "")) == "held":
		last_result = "You already carry that errand."
	else:
		p["state"] = "held"
		last_result = "You take the errand. The wheel keeps the name %s." % str(p.get("name", ""))
	changed.emit()
	return "result"


func _errand_finish(id: String, from_target: bool) -> String:
	var p := folk_by_id(id)
	result_goto = "@choice"
	if p.is_empty() or str(p.get("state", "")) != "held":
		last_result = "There is no errand in hand from them."
		return "result"
	var quest := str(p.get("quest", ""))
	if quest == "word" and not from_target:
		last_result = "The sentence is still yours to carry to %s." % str(p.get("deliver_name", "someone"))
		return "result"
	if quest == "heel" and not consume("food", 1):
		last_result = "You have no food to spare."
		return "result"
	if quest == "wood" and not consume("wood", 1):
		last_result = "You have no firewood to spare."
		return "result"
	if quest == "sky" and not bool(flags.get("sky_seen", false)):
		last_result = "Look at the sky in Brindle Hollow first. The light is only there when you choose it."
		return "result"
	p["state"] = "done"
	add_trust("town" if str(p.get("place", "")) == "brindle" else "camp", 1)
	last_result = str(p.get("quest_done", "The errand is done."))
	changed.emit()
	return "result"


func _mark_ready(mark: Dictionary) -> bool:
	return bool(mark.get("ready", true))


func page_where() -> String:
	var holder := str(page.get("holder", "you"))
	if holder == "cache":
		return "The page is in the cairn."
	if holder == "you" or holder == "":
		return "The page is with you."
	var who = member_by_id(holder)
	if who != null:
		return "The page is with %s." % str(who.get("name", "you"))
	return "The page is with you."


func dismiss_place_note() -> void:
	map_note = ""
	_place_note_age = 0


func note_explore(map_id: String, x: int, y: int) -> void:
	var where := Vector2i(x, y)
	var quiet := map_id == "brindle" and str(explored_areas.get("brindle", "")) == ""
	_quiet_spawn = quiet
	var moved := where != _place_note_at or map_id != _place_note_map
	var before := map_note
	var here := _area_at(map_id, y)
	if here != "":
		_visit_area(here)
	var marks: Array = Content.world_map.get("landmarks", [])
	for raw in marks:
		var mark: Dictionary = raw
		if not _mark_ready(mark):
			continue
		if str(mark.get("map", "")) != map_id:
			continue
		if str(mark.get("with_area", "")) != "":
			continue
		var dx := x - int(mark.get("x", 0))
		var dy := y - int(mark.get("y", 0))
		var radius := int(mark.get("radius", 2))
		if dx * dx + dy * dy > radius * radius:
			continue
		_discover_mark(mark)
	if map_note != before:
		_place_note_age = 0
	elif moved and map_note != "":
		_place_note_age += 1
		if _place_note_age >= 4:
			map_note = ""
			_place_note_age = 0
	_place_note_at = where
	_place_note_map = map_id
	_quiet_spawn = false


func _area_at(map_id: String, y: int) -> String:
	var areas: Array = Content.world_map.get("areas", [])
	for raw in areas:
		var area: Dictionary = raw
		if str(area.get("map", "")) != map_id:
			continue
		if y >= int(area.get("y0", 0)) and y <= int(area.get("y1", 0)):
			return str(area.get("id", ""))
	return ""


func _area_def(id: String) -> Dictionary:
	var areas: Array = Content.world_map.get("areas", [])
	for raw in areas:
		var area: Dictionary = raw
		if str(area.get("id", "")) == id:
			return area
	return {}


func _visit_area(id: String) -> void:
	var prev := str(explored_areas.get(id, ""))
	if prev != "visited":
		explored_areas[id] = "visited"
		_grant_explore("area:" + id, Content.bi("XP_EXPLORE_NEW_AREA"))
		var area := _area_def(id)
		map_note = "The book takes in %s." % str(area.get("name", "this stretch"))
		var marks: Array = Content.world_map.get("landmarks", [])
		for raw in marks:
			var mark: Dictionary = raw
			if str(mark.get("with_area", "")) == id and _mark_ready(mark):
				_arrive_mark(mark)
	_sketch_neighbors(id)


func _sketch_neighbors(id: String) -> void:
	var area := _area_def(id)
	var neighbors: Array = area.get("neighbors", [])
	for n in neighbors:
		var nid := str(n)
		if str(explored_areas.get(nid, "")) == "":
			explored_areas[nid] = "rough"


func _discover_mark(mark: Dictionary) -> void:
	var id := str(mark.get("id", ""))
	if str(explored_marks.get(id, "")) != "":
		return
	explored_marks[id] = "marked"
	_grant_explore("mark:" + id, Content.bi("XP_EXPLORE_LANDMARK"))
	map_note = "You mark %s." % str(mark.get("name", "a place"))


func _arrive_mark(mark: Dictionary) -> void:
	var id := str(mark.get("id", ""))
	var prev := str(explored_marks.get(id, ""))
	if prev == "":
		_grant_explore("mark:" + id, Content.bi("XP_EXPLORE_LANDMARK"))
	if prev != "visited":
		explored_marks[id] = "visited"
		if bool(mark.get("mission", false)):
			_grant_explore("mission:" + id, Content.bi("XP_MISSION_ARRIVAL"))
		map_note = "You arrive at %s." % str(mark.get("name", "the place"))


func _grant_explore(key: String, amount: int) -> void:
	var flag := "xp_" + key
	if flags.get(flag, false):
		return
	flags[flag] = true
	if _quiet_spawn:
		return
	add_xp(amount)


func map_legend() -> String:
	var lines: Array = []
	if map_note != "":
		lines.append(map_note)
	lines.append("A pale sketch is a region only glimpsed. Black is not yet known. Colour is ground you have visited. A pulsing knot is a mission. A walker is where you stand. A chest is a cache. A stacked stone is a cairn. A small boat is the ferry. A stone row is the graveyard.")
	var covered := {}
	var marks: Array = Content.world_map.get("landmarks", [])
	for raw in marks:
		var mark: Dictionary = raw
		if not _mark_ready(mark):
			continue
		var id := str(mark.get("id", ""))
		if id == "shrine":
			continue
		var state := str(explored_marks.get(id, ""))
		var area_id := str(mark.get("with_area", ""))
		var area_state := str(explored_areas.get(area_id, "")) if area_id != "" else ""
		var word := ""
		if state == "visited":
			word = "visited"
		elif state == "marked":
			word = "found"
		elif area_state == "rough" and bool(mark.get("mission", false)):
			word = "ahead"
		else:
			continue
		var slug := ""
		if id == "brindle_hollow":
			slug = "brindle_hollow"
		elif id == "camp":
			slug = "winter_camp"
		elif id == "edrun":
			slug = "ghoul_site"
		if slug != "":
			covered[slug] = true
		lines.append("%s, %s" % [_mark_label(mark), word])
	for extra in _book().known_lines(self):
		var row := extra as Dictionary
		if covered.has(str(row.get("slug", ""))):
			continue
		lines.append(str(row.get("line", "")))
	return "\n\n".join(lines)


func _mark_label(mark: Dictionary) -> String:
	var id := str(mark.get("id", ""))
	if id == "cairn":
		if cache_state == "kept":
			return "Cairn, kept"
		if cache_state == "scarred":
			return "Cairn, scarred"
		if cache_state == "used":
			return "Cairn, used"
		return "Cairn"
	if id == "edrun" and str(explored_marks.get(id, "")) != "visited":
		return "The meeting"
	return str(mark.get("name", "A place"))


func _book():
	if _road_book == null:
		_road_book = load("res://scripts/road_book.gd").new()
	return _road_book


func paint_map() -> Image:
	return _book().compose(self)


func map_unfitted() -> Array:
	return _book().unfitted_labels


func map_midword_wrap() -> bool:
	return _book().midword_wrap()


func map_marks() -> Array:
	return _book().marks(self)


func map_focus() -> Vector2:
	return _book().focus(self)


func _ready_vitals() -> void:
	for m in party:
		_sync_member_vitals(m, true)


func _class_row(klass: String) -> Dictionary:
	var rows: Dictionary = Content.combat.get("classes", {})
	var row = rows.get(klass, {})
	if typeof(row) != TYPE_DICTIONARY:
		return {}
	return row


func skill_mod(m: Dictionary, key: String) -> int:
	var total := 0
	var known: Array = m.get("skills", [])
	for sk in Content.skill_trees.get("skills", []):
		if typeof(sk) != TYPE_DICTIONARY:
			continue
		if not known.has(str(sk.get("id", ""))):
			continue
		var mods: Dictionary = sk.get("stat_mods", {})
		total += int(mods.get(key, 0))
	return total


func member_max_hp(m: Dictionary) -> int:
	var row := _class_row(str(m.get("class", "")))
	var lvl := level
	if m.has("level") and not m.has("id"):
		lvl = int(m.get("level", level))
	var base := int(row.get("hp", 24)) + (lvl - 1) * int(row.get("hp_per", 4))
	return maxi(1, base + skill_mod(m, "hp"))


func member_atk(m: Dictionary) -> int:
	var row := _class_row(str(m.get("class", "")))
	var lvl := level
	if not m.has("id"):
		lvl = int(m.get("level", level))
	var step_n := int(Content.combat.get("atk_step_num", 3))
	var step_d := maxi(1, int(Content.combat.get("atk_step_den", 2)))
	var atk := int(row.get("atk", 8)) + int(floor(float((lvl - 1) * step_n) / float(step_d)))
	atk += skill_mod(m, "atk")
	var conds: Array = m.get("conditions", [])
	var cspec: Dictionary = Content.combat.get("conditions", {})
	if conds.has("Stunned"):
		if bool(m.get("stunned_worse", false)):
			atk += int(cspec.get("stunned_heavy_atk", -3))
		else:
			atk += int(cspec.get("stunned_atk", -2))
	if conds.has("Strain"):
		atk += int(cspec.get("strain_atk", -2))
	var stance := ""
	if not battle.is_empty() and _battle_is_duel():
		stance = _stance_of(m)
	if stance == "press" and not conds.has("Stunned"):
		atk += int(Content.combat.get("stances", {}).get("press_atk", 2))
	elif stance == "guard":
		atk += int(Content.combat.get("stances", {}).get("guard_atk", -2))
	return atk


func member_def(m: Dictionary) -> int:
	var row := _class_row(str(m.get("class", "")))
	var lvl := level
	if not m.has("id"):
		lvl = int(m.get("level", level))
	var every := maxi(1, int(row.get("def_every", 5)))
	var defence := int(row.get("def", 1)) + int((lvl - 1) / every) + skill_mod(m, "def")
	var conds: Array = m.get("conditions", [])
	if conds.has("Shiver"):
		defence += int(Content.combat.get("conditions", {}).get("shiver_def", -2))
	var stance := ""
	if not battle.is_empty() and _battle_is_duel():
		stance = _stance_of(m)
	if stance == "press":
		defence += int(Content.combat.get("stances", {}).get("press_def", -2))
	elif stance == "guard":
		defence += int(Content.combat.get("stances", {}).get("guard_def", 3))
	return maxi(0, defence)


func _sync_member_vitals(m: Dictionary, fill: bool) -> void:
	var old_max := int(m.get("max_hp", 0))
	m.max_hp = member_max_hp(m)
	if fill or old_max <= 0 or not m.has("hp"):
		m.hp = int(m.max_hp)
	else:
		m.hp = clampi(int(m.get("hp", m.max_hp)), 0, int(m.max_hp))


func _sync_foe_vitals(foe: Dictionary) -> void:
	foe.max_hp = member_max_hp(foe)
	foe.hp = int(foe.max_hp)


func _sync_vitals_after_level() -> void:
	for m in party:
		var before := int(m.get("max_hp", 0))
		_sync_member_vitals(m, false)
		var gained := int(m.max_hp) - before
		if gained > 0:
			m.hp = mini(int(m.max_hp), int(m.get("hp", 0)) + gained)
	for m in bench:
		var before_b := int(m.get("max_hp", 0))
		_sync_member_vitals(m, false)
		var gained_b := int(m.max_hp) - before_b
		if gained_b > 0:
			m.hp = mini(int(m.max_hp), int(m.get("hp", 0)) + gained_b)


func _grant_level_point() -> void:
	var start := int(Content.skill_trees.get("sp_from_level", 2))
	var stop := int(Content.skill_trees.get("sp_through_level", 20))
	if level < start or level > stop:
		return
	for m in party:
		m.sp = int(m.get("sp", 0)) + 1
	for m in bench:
		m.sp = int(m.get("sp", 0)) + 1


func _heal_percent(m: Dictionary, percent: int) -> void:
	if m == null or m.is_empty():
		return
	var top := int(m.get("max_hp", member_max_hp(m)))
	var gain := int(ceil(float(top) * float(percent) / 100.0))
	m.hp = mini(top, int(m.get("hp", 0)) + gain)
	if m.has("id"):
		refresh_out(m)


func _camp_recover(with_fire: bool) -> void:
	var full := with_fire and night_meal_done
	var percent := int(Content.combat.get("camp_full_percent", 100)) if full else int(Content.combat.get("camp_partial_percent", 50))
	for m in party:
		_sync_member_vitals(m, false)
		_heal_percent(m, percent)
		if full:
			for c in ["Stunned", "Shiver", "Strain"]:
				m.conditions.erase(c)
			m.stunned_worse = false
		elif m.conditions.has("Strain"):
			m.conditions.erase("Strain")
		refresh_out(m)


func _combat_roll() -> int:
	var total := 0
	for _i in 3:
		if forced_dice.size() > 0:
			total += int(forced_dice.pop_front())
		else:
			total += rng.randi_range(1, 6)
	return total


func _deal_damage(att: Dictionary, dfn: Dictionary, glance: bool) -> int:
	var spec: Dictionary = Content.combat.get("damage", {})
	var roll := _combat_roll()
	var variance := int(floor(float(roll - int(spec.get("variance_center", 10))) / float(maxi(1, int(spec.get("variance_div", 2))))))
	var raw := member_atk(att) - member_def(dfn) + variance
	var sigils := 0
	var conds: Array = dfn.get("conditions", [])
	for c in conds:
		if str(c) == "Sigil":
			sigils += 1
	if not _battle_is_duel():
		raw += mini(3, sigils) * int(Content.combat.get("conditions", {}).get("sigil_dmg", 1))
	var dmg := maxi(int(spec.get("minimum", 1)), raw)
	if roll >= int(spec.get("crit_at", 16)):
		var pct := int(ceil(float(dmg) * float(spec.get("crit_percent_num", 1)) / float(maxi(1, int(spec.get("crit_percent_den", 4))))))
		dmg += maxi(int(spec.get("crit_flat", 3)), pct)
	elif glance or roll <= int(spec.get("glance_at", 5)):
		dmg = maxi(int(spec.get("minimum", 1)), dmg - int(spec.get("glance_penalty", 2)))
	if not dfn.has("max_hp"):
		_sync_foe_vitals(dfn)
	dfn.hp = maxi(0, int(dfn.get("hp", dfn.get("max_hp", 1))) - dmg)
	if dfn.has("id"):
		refresh_out(dfn)
	return dmg


func _enemy_def(id: String) -> Dictionary:
	for row in Content.enemies:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == id:
			return row
	return {}


func enemy_xp_for(row: Dictionary, recognized: bool) -> int:
	var family := float(Content.b("FAMILY_MULT", {}).get(str(row.get("family", "")), 1.0))
	var tier := float(Content.b("TIER_MULT", {}).get(str(row.get("tier", "standard")), 1.0))
	var region := float(Content.b("REGION_MULT", {}).get(str(row.get("region", "ember_trail")), 1.0))
	var raw := Content.bf("ENEMY_XP_BASE") * family * tier * region
	var base := int(floor(raw + 0.5))
	if bool(row.get("recognition_only", false)):
		if not recognized:
			return 0
		base = int(floor(float(base) * (1.0 + Content.bf("GHOUL_RECOGNITION_BONUS")) + 0.5))
	return base


func _mark_foe(id: String) -> void:
	if id != "" and not foes_met.has(id):
		foes_met.append(id)


func _ghoul_chip(victim) -> void:
	if not bool(Content.combat.get("GHOUL_CHIP_HP", false)):
		return
	if victim == null or not (victim is Dictionary):
		return
	var who := victim as Dictionary
	if bool(who.get("out", false)):
		return
	var band: Dictionary = Content.combat.get("ghoul_chip", {}).get("northlight" if map_id == "northlight" else "ember_trail", {})
	var lo := int(band.get("min", 2))
	var hi := int(band.get("max", 4))
	var dmg := rng.randi_range(lo, maxi(lo, hi))
	who.hp = maxi(0, int(who.get("hp", 1)) - dmg)
	refresh_out(who)
	battle.last_hit = dmg
	_blog("Edrun's presence wears on %s." % str(who.get("name", "")))


func _wear_region_ok() -> bool:
	if not bool(Content.b("GHOUL_WINDOW_WEAR", false)):
		return false
	return map_id != "northlight"


func _singer_is_out() -> bool:
	var sid := str(battle.get("singer", ""))
	var named: Variant = member_by_id(sid)
	return named is Dictionary and bool((named as Dictionary).get("out", false))


func _edrun_wear_and_mark(spoke_round: bool) -> void:
	if battle.get("over", false) or not _wear_region_ok():
		return
	if _singer_is_out():
		_handoff_singer()
	if battle.get("over", false):
		return
	var lead = _pressure_lead()
	if lead is Dictionary and not bool((lead as Dictionary).get("out", false)):
		inflict(lead, "Sigil")
		_blog("Edrun writes a Sigil on %s." % str((lead as Dictionary).get("name", "")))
	if not spoke_round or int(battle.get("window", 0)) <= 0:
		return
	var wear: Dictionary = Content.b("ghoul_window_wear", {})
	var chance := float(wear.get("ember_base_chance", 0.0))
	if lead is Dictionary and (lead as Dictionary).conditions.has("Sigil"):
		chance += float(wear.get("ember_sigil_bonus_chance", 0.0))
	var worn := false
	if forced_wear == 0:
		worn = false
	elif forced_wear > 0:
		worn = true
	else:
		worn = rng.randf() < chance
	if not worn:
		return
	battle.window = maxi(0, int(battle.window) - 1)
	_blog("The spoken opening wears thin.")
	if int(battle.window) <= 0 and not battle.get("over", false):
		battle.recognized = false
		_finish("survived")


func _revive_after_fight() -> void:
	var out_at := int(Content.b("conditions", {}).get("out_at", 3))
	for m in party:
		_sync_member_vitals(m, false)
		if int(m.get("hp", 0)) <= 0:
			m.hp = 1
		while distinct_condition_count(m) >= out_at:
			if m.conditions.has("Strain"):
				m.conditions.erase("Strain")
			elif m.conditions.has("Shiver"):
				m.conditions.erase("Shiver")
			elif m.conditions.has("Stunned"):
				m.conditions.erase("Stunned")
				m.stunned_worse = false
			else:
				break
		m.out = false
		refresh_out(m)


func skill_for(id: String) -> Dictionary:
	for sk in Content.skill_trees.get("skills", []):
		if typeof(sk) == TYPE_DICTIONARY and str(sk.get("id", "")) == id:
			return sk
	return {}


func skills_for_class(klass: String) -> Array:
	var out: Array = []
	for sk in Content.skill_trees.get("skills", []):
		if typeof(sk) == TYPE_DICTIONARY and str(sk.get("class_id", "")) == klass:
			out.append(sk)
	return out


func can_learn(m: Dictionary, skill_id: String) -> bool:
	var sk := skill_for(skill_id)
	if sk.is_empty() or str(sk.get("class_id", "")) != str(m.get("class", "")):
		return false
	var known: Array = m.get("skills", [])
	if known.has(skill_id):
		return false
	if level < int(sk.get("min_level", 1)):
		return false
	if int(m.get("sp", 0)) < int(sk.get("sp_cost", 1)):
		return false
	var need = sk.get("prereq", null)
	if need != null and str(need) != "" and not known.has(str(need)):
		return false
	return true


func learn_skill(m: Dictionary, skill_id: String) -> bool:
	if not can_learn(m, skill_id):
		return false
	var sk := skill_for(skill_id)
	m.sp = int(m.get("sp", 0)) - int(sk.get("sp_cost", 1))
	var known: Array = m.get("skills", [])
	known.append(skill_id)
	m.skills = known
	var before := int(m.get("max_hp", 0))
	_sync_member_vitals(m, false)
	var gained := int(m.max_hp) - before
	if gained > 0:
		m.hp = mini(int(m.max_hp), int(m.get("hp", 0)) + gained)
	changed.emit()
	return true


func bench_member(id: String) -> bool:
	if not battle.is_empty() and not bool(battle.get("over", true)):
		return false
	if id == "you" or party.size() <= 1:
		return false
	for i in party.size():
		if str(party[i].get("id", "")) == id:
			bench.append(party[i])
			party.remove_at(i)
			changed.emit()
			return true
	return false


func unbench_member(id: String) -> bool:
	if not battle.is_empty() and not bool(battle.get("over", true)):
		return false
	var cap := int(Content.combat.get("active_party_max", 4))
	if party.size() >= cap:
		return false
	for i in bench.size():
		if str(bench[i].get("id", "")) == id:
			party.append(bench[i])
			bench.remove_at(i)
			changed.emit()
			return true
	return false


func to_dict() -> Dictionary:
	return {
		"player_name": player_name, "player_class": player_class, "body": body,
		"map_id": map_id, "pos": [pos.x, pos.y], "watch": watch,
		"medicine": medicine, "camp_taught": camp_taught, "town_taught": town_taught,
		"cache_state": cache_state, "edrun_known": edrun_known,
		"ghoul_stage": ghoul_stage, "ghoul_settled": ghoul_settled, "ghoul_result": ghoul_result,
		"bram_safe": bram_safe, "chorus": chorus, "night_done": night_done,
		"night_meal_done": night_meal_done, "fire_burned": fire_burned,
		"prepared_song_bonus": prepared_song_bonus, "season_turned": season_turned,
		"woven_memory_spent": woven_memory_spent, "anchor": anchor,
		"level": level, "xp": xp, "last_meal_note": last_meal_note,
		"bench": bench, "foes_met": foes_met, "acting_id": acting_id,
		"song_log": song_log, "story_marks": story_marks, "flags": flags,
		"trust": trust, "page": page, "party": party, "populace": populace,
		"explored_areas": explored_areas, "explored_marks": explored_marks, "map_note": map_note,
	}


func from_dict(d: Dictionary) -> void:
	new_game(str(d.get("player_class", "hunter")), str(d.get("body", "1")), str(d.get("player_name", "Walker")))
	map_id = str(d.get("map_id", "brindle"))
	var p = d.get("pos", [-1, -1])
	pos = Vector2(float(p[0]), float(p[1]))
	watch = str(d.get("watch", "dawn"))
	medicine = str(d.get("medicine", ""))
	camp_taught = bool(d.get("camp_taught", false))
	town_taught = bool(d.get("town_taught", false))
	cache_state = str(d.get("cache_state", "neglected"))
	edrun_known = bool(d.get("edrun_known", false))
	ghoul_stage = 3
	ghoul_settled = bool(d.get("ghoul_settled", false))
	ghoul_result = str(d.get("ghoul_result", ""))
	bram_safe = bool(d.get("bram_safe", false))
	chorus = bool(d.get("chorus", false))
	night_done = bool(d.get("night_done", false))
	night_meal_done = bool(d.get("night_meal_done", false))
	fire_burned = bool(d.get("fire_burned", false))
	prepared_song_bonus = int(d.get("prepared_song_bonus", 0))
	season_turned = bool(d.get("season_turned", false))
	woven_memory_spent = bool(d.get("woven_memory_spent", false))
	anchor = str(d.get("anchor", ""))
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	acting_id = str(d.get("acting_id", "you"))
	foes_met = []
	for fid in d.get("foes_met", []):
		foes_met.append(str(fid))
	last_meal_note = str(d.get("last_meal_note", ""))
	song_log = d.get("song_log", [])
	story_marks = d.get("story_marks", [])
	flags = d.get("flags", {})
	trust = d.get("trust", trust)
	for k in trust.keys():
		trust[k] = int(trust[k])
	page = d.get("page", page)
	party.clear()
	for raw in d.get("party", []):
		var m := _blank(str(raw.get("id", "")), str(raw.get("name", "")), str(raw.get("class", "")))
		m.food = int(raw.get("food", 0))
		m.doses = int(raw.get("doses", 0))
		m.wood = int(raw.get("wood", 0))
		m.page = bool(raw.get("page", false))
		m.cord = bool(raw.get("cord", false))
		m.flicker_ticks = int(raw.get("flicker_ticks", 0))
		m.stage = int(raw.get("stage", 0))
		var conds: Array = []
		for c in raw.get("conditions", []):
			conds.append(str(c))
		m.conditions = conds
		m.stunned_worse = bool(raw.get("stunned_worse", false))
		m.sigil_clear_progress = int(raw.get("sigil_clear_progress", 0))
		m.skills = []
		for sk in raw.get("skills", []):
			m.skills.append(str(sk))
		m.sp = int(raw.get("sp", 0))
		_sync_member_vitals(m, false)
		if raw.has("hp"):
			m.hp = clampi(int(raw.get("hp", m.max_hp)), 0, int(m.max_hp))
		refresh_out(m)
		party.append(m)
	bench = []
	for raw_b in d.get("bench", []):
		if typeof(raw_b) != TYPE_DICTIONARY:
			continue
		var bm := _blank(str(raw_b.get("id", "")), str(raw_b.get("name", "")), str(raw_b.get("class", "")))
		bm.food = int(raw_b.get("food", 0))
		bm.doses = int(raw_b.get("doses", 0))
		bm.wood = int(raw_b.get("wood", 0))
		bm.page = bool(raw_b.get("page", false))
		bm.cord = bool(raw_b.get("cord", false))
		bm.flicker_ticks = int(raw_b.get("flicker_ticks", 0))
		bm.stage = int(raw_b.get("stage", 0))
		var bconds: Array = []
		for c in raw_b.get("conditions", []):
			bconds.append(str(c))
		bm.conditions = bconds
		bm.stunned_worse = bool(raw_b.get("stunned_worse", false))
		bm.sigil_clear_progress = int(raw_b.get("sigil_clear_progress", 0))
		bm.skills = []
		for sk2 in raw_b.get("skills", []):
			bm.skills.append(str(sk2))
		bm.sp = int(raw_b.get("sp", 0))
		_sync_member_vitals(bm, false)
		if raw_b.has("hp"):
			bm.hp = clampi(int(raw_b.get("hp", bm.max_hp)), 0, int(bm.max_hp))
		refresh_out(bm)
		bench.append(bm)
	if d.has("populace"):
		populace.clear()
		for raw in d.get("populace", []):
			if typeof(raw) == TYPE_DICTIONARY:
				populace.append((raw as Dictionary).duplicate(true))
	explored_areas = {}
	if typeof(d.get("explored_areas", {})) == TYPE_DICTIONARY:
		for k in (d.get("explored_areas", {}) as Dictionary).keys():
			explored_areas[str(k)] = str((d.get("explored_areas", {}) as Dictionary)[k])
	explored_marks = {}
	if typeof(d.get("explored_marks", {})) == TYPE_DICTIONARY:
		for k2 in (d.get("explored_marks", {}) as Dictionary).keys():
			explored_marks[str(k2)] = str((d.get("explored_marks", {}) as Dictionary)[k2])
	map_note = str(d.get("map_note", ""))
	_place_note_age = 0
	changed.emit()
