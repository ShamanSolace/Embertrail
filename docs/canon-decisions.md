# Canon used by this slice

The game reads `data/`. This note is the record of decisions already made. It has no open-question section. Draft text stays in the JSON, with `draft: true`, and can still be edited there.

## Frame

A single-player, 2D, turn-based slice of an open-world RPG of survival and shamanic cyberpunk. One winter, one town, one road, one ghoul, a party of four, about one sitting. Campaign 1 is the Ember Trail. Northlight is what this winter leaves behind, shown when the season turns. It is not a second map.

Created by Shaman Solace. That credit is the creator, not a studio. Studio, date, price, and age rating are unset. There is no Loom.

## Place and people

The town is Brindle Hollow. The ghoul is Edrun, also the town's older name, Stage 3, Written. Edrun is never restored, recruited, or banished. After a settled meeting, Edrun turns a frayed cord and walks back toward the old cache.

The rival is Linnet Cairn, present from the first gate. Linnet is an unaffected human. The mirror is the role, not the Circuit. Linnet wants to be the one the route remembers, keeps score, and never fights. The thirteen openings are in `data/rivals.json`. The camp reactions are shared, not per class, in `data/lines.json`:

- Taught at the camp: "Here, where it's needed tonight. They'll remember your hands."
- Saved for the town: "Saving it for the gates. More people will hear of it there. So will I."
- Kept: "Sensible. A full pack gets you further down the route."

## The dose

At the winter camp there are three choices.

- Teach the camp. This winter only. Camp trust rises. It is not hoarding. Nothing about that dose is waiting in Northlight.
- Carry it on and teach the town. Said at the camp, this waits until Nim's hands learn it. Once the town is taught, Northlight inherits the remedy cut into stone under a fallen lintel by the old healer's doorway, and a Kept cache with a jar and dried leaves. The Lost Ones went through the ruins and did not read the stone. Teaching the camp first, and the town later, still leaves that carving.
- Keep it in the party. This is hoarding. Northlight inherits a rumor that one Woven holds it. The record is a story mark on thread 7. It is not a combat Sigil.

A dose lifts Stunned, Shiver, or Strain. It does not lift a Sigil.

## Combat conditions

The four combat conditions are Stunned, Shiver, Strain, and Sigil. Three distinct conditions take a traveller out of the action. There are no hit points.

Stunned is a carry penalty only. It does not cost the next action. `STUNNED_SKIPS_TURN` is false. The screen says "You can carry less." and does not print the penalty. The tooltip does not mention a lost turn.

Stage 1 is still named Flicker. Flicker ticks are not Shiver. Story marks are not Sigils. A shaman's ticks never raise a stage.

## Songs and the window

Songs roll 3d6. The Ember Trail target is 10. The Northlight target is 14. Grades are a separate placeholder band in `data/balance.json`. The recognition window counts sentences and is capped at 6. If the lines run out, the last line repeats. Edrun's six lines are final, in `data/ghoul.json`.

## What the aurora is allowed to do

The aurora is in the battle, on `fx_aurora_ward`, and in Brindle Hollow when the player chooses to look at the sky, on `bg_village_sky_view.png`. It is not on the road, the title, or the ordinary square.

Winter travel is wet and grey. Rain, mist, and puddles are the weather. The camp fire has a rain tarp. `fx_frost_vines` is removed. The sheet in its place is `fx_wet_brambles`. The road book is the approved map. The aurora is not on it. The Unwritten Sea stays black.

The twelve outer regions have approved stories in `docs/lore/regions-story.md` (Shaman Solace, 6:34 PM Dec 16, 2026). Three threads sit with them: `docs/lore/thread-aurora-page-turning.md`, `docs/lore/thread-songs-as-fragments.md`, and `docs/lore/thread-mercy-gap-failed-edit.md`. They are reference. Their side quests are not in this slice. The Unwritten Sea quest is setup only.

## Classes

Thirteen classes, any body type. Shamans are ordinary practitioners. The work is teaching. They do not mutate. The Woven are human, wool and brass seams, and can spend a memory on the Circuit. That cost is not paid by Linnet. Rogue, Ferryman, and Graveyard Keeper are ordinary humans with no native Circuit and no ceremonies. Their longer lore is draft, in `data/classes.json`. Their mechanics are in the scripts and are not waiting on that prose. Their pictures are not approved.

The Graveyard Keeper can make the window longer and can read the name off the sign. They keep the name, not the person.
