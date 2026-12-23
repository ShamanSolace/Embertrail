# Encounters

This file describes the slice as the scripts actually run it. The numbers come from `data/balance.json`. The fight is `scripts/game.gd`. Nothing here is a second copy of the rules: if a number changes, change the balance file and the code reads it.

The headless check is `res://scenes/sim.tscn`. It prints `SIM_OK` when the assertions below hold, including the Thread 7 check.

## What this slice fights

The ghoul meeting is Edrun, on the South Road, at the old cache. Edrun is a tough Ember Trail ghoul, Stage 3, Written. That meeting still ends only by recognition or by survival. It does not use the duel.

A duel is a separate exchange. Linnet Cairn can be asked for a rival duel at the gate, in town, or on the road. A standard fight uses the same exchange and is not offered by anyone in this slice. A duel does not settle Edrun, does not write Thread 7, and a duel blow does not write a Sigil.

Lost Ones are not an encounter. They are named only in the Northlight ending, as people who walked through the ruins and did not read the stone.

Route, in walk order:

1. Brindle Hollow. People: Auntie Bresk, Linnet Cairn, Nim, Pell, Ossa, Tavi, the tree shrine, the hearth, and a spot where the player can choose to look at the sky. The south gate leaves for the road. Linnet can be asked for a duel. That duel is not the ghoul meeting.
2. The South Road, north to south. A drowned pit (a spoon, and tracks if a Hunter is in the party). The winter camp: elder, healer, camp fire, and the rain tarp over that fire. Linnet again, and a duel can be asked there too. The Mid-road Cairn. A sign that can give the name Edrun. Night, if the party has not already eaten it. Bram. Then Edrun.

Winter on the route, in town, and at the camp is wet and grey. Rain and mist are overlays on those maps. Puddle ripples sit on mud. There is no snow particle and no snow weather. The aurora stays in battle and in the village sky view. It is not drawn on the road, and it is not drawn on the road book. `fx_frost_vines` is gone. The sheet that replaced it is `fx_wet_brambles`.

The camp is a conversation, not a fight. The cairn is Kept, Used, Neglected, or Scarred. That state changes Edrun's pressure and the recognition window. It is not its own combat. Emptying or stripping it does nothing if nobody has room to carry what comes out: the state, the story mark, and town trust stay as they were, and the player is told in words.

## The party

Four travellers. The player picks one of the thirteen classes. The other three are filled from the roster in `data/roster.json`: Gatherer, Bard, and Hunter, skipping the class the player took, and if the player took one of those three, the first unused class from Clergy, Wanderer, Prophet, Prince, Coder, Shaman, Woven, Rogue, Ferryman, Graveyard Keeper.

Nobody starts with a combat condition. Trust starts at 0. Each person carries at most `CAPACITY` (10), minus a Stunned penalty that is never printed as a number. Food, doses, wood, the page, and the cord are stocked in `Game._stock()`.

Class verbs exist only when that class is actually in the four. Shaman, Woven, Rogue, Ferryman, and Graveyard Keeper are in the party only when the player chose them, or when the fill list reaches them. With the current fill order, a player who is not one of those five will not have them.

## Story marks do not touch combat

`add_story_mark()` appends a story record. In the ghoul meeting, `inflict()` writes Stunned, Shiver, Strain, and Sigil. A duel writes Stunned, Shiver, and Strain through the duel exchange, and a duel blow does not write Sigil. A failed song still can.

Keeping the dose calls `set_medicine("kept")`. That writes a story mark whose thread is `thread7`. It does not call `inflict()`. The sim then calls `start_battle("window")`. The Sigil count stays 0, and the thread7 mark is still there.

A hostile opening calls `_strike()` on the lead, which does write a Sigil. That path does not write thread7. The two are different variables. The sim asserts both.

## Turn order

Living travellers act in party order. "Living" means not out. A traveller is out at `out_at` (3) distinct conditions. There are no hit points.

`STUNNED_SKIPS_TURN` is false, so a Stunned traveller still takes a turn. The only Stunned effect is the carry penalty.

After a spent action, the index moves to the next living traveller. When everyone still in the round has acted, Edrun's phase runs and the index returns to the first living traveller. An action that finds nothing to do (a dose with nothing it can lift, a memory already spent) does not advance the index.

## Actions

The lead of the current turn chooses. Labels are in `data/ui.json`.

- **Strike.** A Hunter hits on `hunter_strike_hit_chance` (1.0). Anyone else hits on `strike_hit_chance` (0.5). A hit adds one hesitate and does not remove Edrun. The first strike of the meeting, hit or miss, sets the window to 0 and writes a Sigil on the striker. That is the cost of the blow. It is not a banishment.
- **Speak the name.** Only if the name is known and the window is above 0. The round allows `SENTENCE_CAP_PER_ROUND` sentences (1). A further speak in the same round is refused and the log says "The name has already been spoken this round." A counted sentence lowers the window by one. The meeting is recognized only when that sentence uses up the window or reaches the window cap, and it then ends as `window_close` (or `window_escort` if Bram was already sent north).
- **Sing the name, and carry it.** Rolls A NAME with intent `carry`, then opens a window from that grade if it is wider than the one already open, then speaks one sentence if any window remains.
- **Sing for the Edrun that was.** Same song with intent `cure`. The roll takes the cure penalty. The window from that song is capped at 1. The line says a carried song does not restore them. Stage stays 3. The button tooltip is the one that says the song cannot undo the hold.
- **Interpose.** Adds one to a protect count. While `INTERPOSE_REDIRECTS` is true (DRAFT), the next incoming condition lands on the character who interposed. The log says they step between Edrun and the others, then names who takes the condition. Three interposes still let a later Withdraw end as `protected`.
- **Dose.** Lifts the first of Stunned, Shiver, Strain on the chosen person and spends one dose. It never lifts Sigil. If it lifts nothing, the turn is not spent.
- **Clear a Sigil.** Offered when the actor is carrying a combat Sigil and `SIGIL_CLEAR_MID_FIGHT` is true. It spends the turn and eases one of their own Sigils. The log says "A Sigil eases." The cost is `SIGIL_CLEAR_COST_ACTIONS` (1), which is a DRAFT placeholder. If that cost is raised above one, the log says "The Sigil does not ease yet." until the actions are spent. No count is printed. It does not clear Thread 7. A duel offers the same words, because a duel has no teammate to call on.
- **Clear a Sigil for another.** Offered when someone else in the party is carrying a combat Sigil. It spends the helper's turn. The player then chooses, in words only, to spend a dose or to let the helper take Strain. A dose clears every combat Sigil on that person. Strain eases one, and it is not offered when the helper already has Strain. The dose amount is `SIGIL_TEAMMATE_CLEAR_MEDICINE_DOSES` (1) and the action cost is `SIGIL_TEAMMATE_CLEAR_COST_ACTIONS` (1). Both are DRAFT, and `SIGIL_TEAMMATE_CLEAR_ALT_HELPER_STRAIN` is true. If no dose is left and the helper is not already strained, Strain is the only choice. The log says "A dose is spent. The Sigils ease." or "Name takes the Strain. A Sigil eases." It does not clear Thread 7. A duel does not offer this. Combat Sigils cap at 3.
- **Tend the name.** Graveyard Keeper only. Adds one hesitate. The note is the keeper line: the name, not the person.
- **Counter-lyric.** Bard only, and only below stage 2. Adds two hesitate.
- **Spend a memory.** Woven only, once. Clears a Shiver if one is there. Writes a story mark, not a Sigil.
- **Send Bram north.** Only while a window is open and Bram is not already safe. Sets Bram safe and gives Bram +1 trust.
- **Withdraw.** If a window is still open and nobody has struck: `window_escort` when Bram is safe, otherwise `window_left`. Else if the protect count is at least 3: `protected`. Otherwise the withdrawer takes Strain, and the result is `struck_and_fled` if anyone struck, or `fled`.

## What Edrun does

Edrun never has a health value. Each enemy phase:

1. Pressure starts at `conditions_per_turn` (2). A scarred cairn adds `scarred_extra_conditions` (1).
2. If hesitate is stored, one point of it is spent and pressure drops by `hesitate_cancels_conditions` (1). Extra hesitate waits for later phases. A counter-lyric's two points therefore cover two phases.
3. If a window is open and nobody spoke a sentence since the last phase, the window loses `close_per_pressure` (1). At 0 the meeting ends as `survived`. That is not recognized and it grants no recognition XP.
4. The first condition of the phase is written on the lead singer, or on the interposer when someone has stepped between. Each later condition is written on the living member with the fewest distinct conditions, earliest in party order on a tie.
5. On a scarred cairn the condition is Sigil. Otherwise it is Strain or Stunned, each about half the time. A repeat of Stunned, Shiver, or Strain spills to the next missing condition in the order Stunned, Shiver, Strain, Sigil. A Sigil does not spill. Another Sigil is written beside the ones already there. Any number of Sigils still counts as one condition toward three-and-out. `CONDITIONS_COUNT_DISTINCT` is true and is DRAFT.
6. If nobody is left living, the result is `wrecked`. If the phase count reaches `endure_enemy_phases` (6), the result is `endured`. Bram is not marked safe. That ending is not settled and grants no recognition XP. The text calls it a withdrawal, not a victory. The retreat also lays one Strain on the lead, and it grants no recognition XP. The log says "The retreat lays a Strain on" the lead's name. That cost is final.

Interpose spends one protect count during this loop. When someone has interposed and `INTERPOSE_REDIRECTS` is true, that next condition is written on the interposer instead of the preferred target. The count is what makes a later Withdraw come out as `protected`.

If the lead singer goes out during this phase, the handoff happens then, before the next round's turns. It also happens at the start of a phase when the singer is already out. The open window loses one sentence, to a minimum of none, and the backup takes Strain. The backup is the standing member with the highest song bonus. Ties stay in party order.

## The window

The window counts sentences, not rounds. `WINDOW_CAP` is 6. Anything above that is clamped. The sim forces every bonus on at once and checks the result is 6.

`_window_for()`:

- A named opening (`window`) starts at `name_base` (3).
- A song opening (`from_song`) starts at `song_clean` (5), `song_partial` (2), or `song_thin` (0). A cure intent caps that song's window at 1, including after the other bonuses.
- A Kept cairn adds `kept_cache` (1). A scarred cairn adds `scarred_cache` (−1).
- A chorus, if a Bard is in the party, adds `chorus` (1).
- A Graveyard Keeper in the party adds `graveyard_keeper` (1).

There are six lines in `data/ghoul.json`. Sentence 1 reads line 1. If the count ever passes the list, the last line is repeated and the text says it is the same sentence again. The cap makes that unused at the current numbers: six sentences is the cap, and there are six lines.

A strike sets the window to 0 immediately.

## How the meeting ends

`_finish()` sets Stage back to 3. It never restores, recruits, or banishes.

- `wrecked`: the party is not settled. One non-Sigil condition is lifted from each person, `out` is cleared, there is no XP, and the party wakes at the cairn. The meeting can be tried again.
- Anything else settles the meeting. Edrun walks back toward the cache, still Written. XP is granted for the resolution, not for a kill.

XP is `enemy_xp()`. Edrun is family `ghoul` (1.25), tier `tough` (1.75), region `ember_trail` (1.0), base 70. `round(70 × 1.25 × 1.75 × 1.0)` is 153. Recognition multiplies by `1 + GHOUL_RECOGNITION_BONUS` (1.25): 191.

The meeting counts as recognized only when a spoken sentence uses up the window or reaches the window cap. Opening the window, or speaking a sentence that does not finish it, is not enough. A window that times out ends as `survived` and is not recognized. A hostile opening is not recognized unless the name is finished.

## Duels (Option A)

The numbers live in `data/balance.json` under `duel`, and the block is DRAFT. There is no health value. The screen shows words and condition icons. It does not show the margin, the dice, or a count of rounds.

Both sides roll `DICE` d `DIE_SIDES` (3d6). The attack roll adds the song level bonus and the stance, and loses `STRAIN_ATTACK_PENALTY` when the attacker has Strain. The defence roll adds the song level bonus, condition resistance when `RESIST_ON_DEFENCE` is true, and the stance, and loses `SHIVER_DEFENCE_PENALTY` when the defender has Shiver. Press adds `PRESS_ATTACK_BONUS` to the attack and subtracts `PRESS_DEFENCE_PENALTY` from the defence. Guard adds `GUARD_DEFENCE_BONUS` to the defence and subtracts `GUARD_ATTACK_PENALTY` from the attack. Margin is attack minus defence, plus the element shift.

Grades, from `duel_grade()`:

- Margin below `A_GRAZE_BELOW` (1), and a margin of 0 while `TIE_IS_GRAZE` is true: graze. No condition.
- Margin 1, 2, or 3 (`A_PRESENT_BELOW` is 4): present. One condition.
- Margin 4, 5, or 6 (`A_WORSE_BELOW` is 7): worse. One condition, and Stunned is the worse grade. That uses the worse carry amount even when Stunned is the only condition. The amount is not printed.
- Margin 7 or more: two conditions. That grade does not itself mark Stunned worse.

`TIE_IS_GRAZE` is the draft tie rule. Condition resistance is `min(RESIST_MAX, (level − 1) // RESIST_EVERY_N_LEVELS)`, so +1 at 6, 11, and 16, and it is a draft defence bonus. `ELEMENT_RING` is empty, so every matchup is neutral. The advantage and disadvantage hooks still exist (`A_ELEMENT_ADV` +1, `A_ELEMENT_DIS` −1) for a ring that is not written yet. `BOND_TIER_SCALES_ELEMENTS` is false, so bond tier does not scale that shift. `YIELD_AT` is 2. In a rival duel, Linnet yields on reaching that many conditions without being out, and the player may choose Yield at the same count. A standard fight does not yield. Three conditions (`CONDITIONS_TO_OUT`) take a side out. The order written by a blow is Stunned, Shiver, Strain. A repeat spills to the next missing of those three. Sigil is not among them. Out, yield, and targeting count distinct conditions, so a stack of Sigils is one. The player can still spend the turn to clear one Sigil if a failed song left one.

The higher level acts first. Equal levels flip a coin once for the duel. Each round, Linnet's stance is shown before the player chooses Strike, Press, or Guard. `STUNNED_SKIPS_TURN` is false, so Stunned does not skip the action. After `MAX_ROUNDS` with nobody out, the duel is a draw. The round count is not shown. No experience is granted.

Linnet's level follows `DUEL_RIVAL_LEVEL`, which is `match_player`. The rival sheet is the player's class.

## Songs, because the fight calls them

Songs roll `SONG_DICE` d `SONG_DIE_SIZE` (3d6). The Ember Trail target is 10. The Northlight target is 14 and is not rolled in this season; the panel shows the Ember target. Success is the total against that target. Grades are target-relative: full (clean) at or above T, partial from T−1 to T−4, and failure at or below T−5. Thin and rewrite stay on the worse-grade ladder and the hoard cap. Leveling adds a song bonus only at `SONG_BONUS_LEVELS` (5 and 13), two in all. DRAFT order: the positive bonuses (class, chorus, anchor, open page, flare, and level) are summed and capped at `SONG_BONUS_MAX` (+4) first. Then the situational penalties are subtracted: cure intent −2, a bard alone −1, and a sealed margin −1. For example, +6 positive with cure intent is +4 − 2 = +2. The level part of the same bonus is added to a duel roll.

After the capped positives and the situational penalties, Shiver is −1, Strain is −2, and each Sigil is −1. That combined condition penalty is floored at `SONG_PENALTY_FLOOR` (−3). Stunned does not. Thread 7 does not. The per-condition amounts stay DRAFT.

A failed or rewritten song writes a Sigil on the singer. A rewrite also writes a story mark. Those are two writes. Hoarding caps Help Heal Fix at thin only when `medicine` is `kept`. Teaching the camp does not cap it. The sim rolls 18 both ways.

## Placeholder values

Tunables live in `data/balance.json`. Leveling and enemy XP are approved tunables there. What is still a placeholder is marked below:

- Grade edges `clean_min` 14, `partial_min` 9, `thin_min` 6, `failure_min` 3.
- Song bonuses other than the level list. The level list is DRAFT: `SONG_BONUS_LEVELS` is 5 and 13, two from leveling, and `SONG_BONUS_MAX` stays 4.
- `WINDOW_CAP` 6 and every window bonus, including close-under-pressure.
- Ghoul pressure, hesitate, endure length, and both strike chances.
- Stunned carry amounts 2 and 3, and the worse tier at 2 conditions. A duel can also mark Stunned worse on the worse grade, which uses the worse carry amount even when it is the only condition. The amounts are never printed. `STUNNED_SKIPS_TURN` is false and is not a placeholder rule.
- Outside a duel, Shiver and Strain have no effect beyond counting toward three-and-out and being dose-clearable. In a duel they apply the draft penalties in the duel block.
- The whole duel block, including the tie at margin 0, condition resistance on defence, the empty element ring, bond tier not scaling elements, and the yield at two conditions.
- Camp trust deltas, night meal, cache prices, and barter tables.
- Exploration placeholders, each granted once: `XP_EXPLORE_NEW_AREA` 10, `XP_EXPLORE_LANDMARK` 15, `XP_MISSION_ARRIVAL` 20.
- `wildlife` (0.6) and `circuit_touched` (1.4) stay draft proposal families. This fight does not use them. The other family, tier, and region multipliers are approved tunables.

No song target in the balance file is 5, 6, or 7. Ember is 10. Northlight is 14. On 3d6, 14 is reachable with no bonus (35 of 216). A two-dice total could not reach 14, and that older limit is not the roll this slice uses.

The personal-anchor bonus is in the file. Character creation has no anchor step, so `anchor` stays empty and that bonus does not fire.

## Road book

The book is the approved 960×540 map in `assets/approved/map`. The view is 480×270, panned and clamped, drawn with nearest filtering and no mipmaps. It opens at the walker's place. Wider steps out to half size, so the whole sheet fits, then back through one, two, and three times. Unexplored ground is the black layer. A glimpsed region is the parchment ink layer. A walked region is the full colour layer. The twenty region masks choose the pixels. The Unwritten Sea stays on the black layer for this slice.

Brindle Hollow starts black until the party arrives, then it is colour, and the regions that touch it are ink. Walking a stretch of the south road colours the matching slice region and inks its neighbours. Outer region names from `world_map_regions.json` appear only once that region is ink or colour. The fourteen outer landmark names with `draft_name` true are not shown. The ferry crossing and the graveyard are marks on that map once their regions are ink or colour. A mission that is known and not yet arrived pulses through four frames at 4 FPS, with no glow. There is no aurora on the book.

The old rows named river, ferry, and graveyard in `data/world_map.json` stay `ready` false. Standing on the bottom of the south road does not discover them. The picture of the ferry and the graveyard comes from the approved map, not from those cells.
