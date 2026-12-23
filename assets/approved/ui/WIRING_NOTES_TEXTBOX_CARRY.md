# UI text box & carry readout v1: wiring notes for EmberBot

Approved by Shaman Solace, 8:01 AM MST, Dec 17, 2026: items **1 (fonts)**, **2 (pack icon sheet + Stunned strap)**, **3 (bar colours)** and **5 (ink_night/earth_dark swap, no grey modulate)** of UEX's text box & carry readout proposal.

**HELD: item 4, sprite frames A–E (including ghoul defeat D).** Not drawn and not in this bundle. Wait for confirmation before drawing or wiring any of those frames. Ghoul defeat D is logged in the spec as the owner's 8:00 AM MT choice ("Keep the current kneel and fade into parchment flecks"), but this task holds it until it is confirmed, so leave the current defeat visual as it is.

Palette: v2.1, 32 colours (\`palette/ember-palette.json\`). Every PNG is RGBA with binary alpha (0 or 255).

Godot import for every file here: filter **Nearest**, **mipmaps off**, fix alpha border on, **integer scaling only**. Use \`TEXTURE_FILTER_NEAREST\` on every node that draws these.

Paths below are relative to \`assets/approved/\` in this bundle.

## Files

| File | Size | Status |
|---|---|---|
| \`ui/ui_carry_packs.png\` | 96x16 | **new**: six 16x16 pack icons |
| \`ui/ui_textbox_chrome.png\` | 142x75 | **new**: nameplates, portrait frame, advance chevron, volume pips, settings arrows |
| \`ui/ui_bars_10seg.png\` | 208x24 | **new**: 10-segment bar frame, segment fills, full-bar references |
| \`ui/ui_textbox_carry_atlas.json\` | n/a | **new**: standalone atlas for the three sheets above |
| \`ui/ui_atlas.json\` | n/a | existing keys unchanged; added \`carry_packs\`, \`textbox_chrome\`, \`bars_10seg\` (copies of the standalone atlas sections) |
| \`manifest.json\` | n/a | three new asset entries + section \`ui_textbox_carry_v1\`; all earlier entries kept |

Atlas coordinates are pixels on the named sheet, origin top-left. 9-slice margins are \`[left, top, right, bottom]\`.

## 1. Fonts (item 1)

- **Body text:** \`monogram\` by datagoblin, **CC0 1.0** (https://datagoblin.itch.io/monogram). Use \`monogram-extended-italic\` for italic thoughts.
- **Names, nameplates, titles, Settings header:** \`Alkhemikal\` by jeti, **CC BY 4.0** (https://www.dafont.com/alkhemikal.font). Credit it in the game credits.
- **Glyph coverage needed:** Latin, basic punctuation, the em dash (—) and curly quotes (‘ ’ “ ”). No syllabics: the game has no Indigenous-language words (Lore Keeper, Dec 17).
- **Import:** antialiasing None, hinting None, subpixel positioning Disabled, mipmaps off, MSDF off. Size = native pixel size, so 1 font pixel = 1 screen pixel at x1. Add \`window/stretch/scale_mode="integer"\`.
- Larger text = the font at its next crisp size (monogram x2).
- Neither font file is in this bundle. EmberBot adds the font files and the licence texts.

## 2. Carry readout packs: \`ui/ui_carry_packs.png\`

Atlas: \`carry_packs\`. Sheet 96x16, six 16x16 icons in a row.

| Key | x | What it shows |
|---|---|---|
| \`pack_light\` | 0 | small neat pack, slack flap down, no loop |
| \`pack_steady\` | 16 | medium closed pack with carry loop |
| \`pack_heavy\` | 32 | taller pack, bedroll strapped on top |
| \`pack_full\` | 48 | wider brimming pack, bedroll + lashed pale bundle on top |
| \`pack_overloaded\` | 64 | bulging pack, lashed bundle on top, side bundle tied on the right, madder split seam |
| \`pack_stunned_strap\` | 80 | pack bound smaller with the pale vellum/parchment bandage strap (same cloth as the Stunned condition bandage), knot end at the right |

- \`carry_word_map\`: light, steady, heavy, full, overloaded → the matching key.
- Stunned: when \`carry_penalty(m) > 0\`, draw \`pack_stunned_strap\` instead of the state icon and show "Can carry less" under the name. The word next to the icon still comes from \`carry_word()\`.
- Always show the capitalised word next to the icon (Light / Steady / Heavy / Full / Overloaded). No digits. It is an object, not a bar.
- Where: explore top bar, one per member, and the Pack screen header. Not in battle.
- Art: 1px \`ink_night\` outlines, \`timber_brown\` body, \`earth_mid\` flap, \`earth_dark\` base shading, \`parchment\`/\`vellum_light\` bedroll and bundles, \`gilt\` buckle. Reads on both parchment and vellum.
- Weak spot: at 1x the packs are small; the differences are in silhouette (loop, bedroll, top bundle, side bundle, pale strap). Keep the word label.

## 3. Text box chrome: \`ui/ui_textbox_chrome.png\`

Atlas: \`textbox_chrome\`.

| Key | Rect (x, y, w, h) | 9-slice margins | Notes |
|---|---|---|---|
| \`nameplate_npc\` | 0, 0, 40, 15 | [10, 4, 10, 4] | scroll-ended / notched parchment plate, 15 px tall. \`parchment\` #c49a5a fill, 1px \`ink_night\` border, \`vellum_light\` top inner line, \`parchment_shadow\` bottom inner line. Text \`ink_night\` (7.40:1). Content margins [10, 3, 10, 3]. Stretch width only; never below 21 px wide. |
| \`nameplate_party\` | 42, 0, 32, 15 | [4, 4, 4, 4] | square plate, 15 px tall, \`earth_dark\` #352418 fill, 1px \`ink_night\` border, \`gilt\` #c08f32 corner dots at (2,2), (w-3,2), (2,h-3), (w-3,h-3). Text \`vellum_light\` (9.18:1). Content margins [5, 3, 5, 3]. Stretch width only. |
| \`portrait_frame\` | 76, 0, 66, 66 | n/a | 1px \`ink_night\` outer border, 1px \`gilt\` inner border, 64x64 transparent interior. Interior on the sheet: x 78, y 2, 64x64. Draw the portrait (or walk frame 0, 32x48, centred) first, then the frame on top. |
| \`advance_chevron\` | 0, 68, 7, 4 | n/a | \`earth_dark\` down chevron, bottom right of the text area (9.18:1 on vellum_light) |
| \`vol_pip_filled\` | 10, 68, 6, 6 | n/a | solid \`ink_night\` square |
| \`vol_pip_empty\` | 18, 68, 6, 6 | n/a | \`ink_night\` outline, \`vellum_light\` inside |
| \`arrow_left\` | 27, 68, 5, 7 | n/a | \`earth_dark\` ◀ |
| \`arrow_right\` | 34, 68, 5, 7 | n/a | \`earth_dark\` ▶ |

- Nameplate placement (spec §layout): 15 px tall, overlapping the text panel's top border by 7 px. NPC plate on the left, party plate on the right. Narration has no plate.
- Portrait slot 66x66, 12 px in from the panel edge; left for NPC, right for party.
- Volume: 5 pips at 8 px pitch plus a word (Off, Faint, Soft, Medium, Loud, Full). Internal 0–10: pips = round(value / 2). No digits.
- Settings rows use ◀ value ▶ with these arrows. On a pressed row (earth_dark face) the arrows and pips need a light colour: the art is earth_dark arrows and ink pips, so do not draw them on the pressed face; swap the row back or use \`vellum_light\` text only. (If a pressed-row arrow is needed, ask AD for a light variant.)
- Use a \`NinePatchRect\` or \`StyleBoxTexture\` with axis stretch mode STRETCH, not tile, for the plates.

## 4. Ten-segment bars: \`ui/ui_bars_10seg.png\`

Atlas: \`bars_10seg\`.

- \`bar_frame\`: 0, 0, 51, 8. 1px \`ink_night\` frame and 1px \`ink_night\` dividers between 10 equal segments; empty fill \`parchment_shadow\` #946a36.
- \`segment_slots\`: 10 slots of 4x6 at x = 1, 6, 11, 16, 21, 26, 31, 36, 41, 46, y = 1 (sheet coordinates; the frame is at 0,0).
- Segment fills, 4x6 each, y 9: \`bar_seg_empty\` x0 (\`parchment_shadow\`), \`bar_seg_food\` x5 (\`ember_orange\` #c46f24), \`bar_seg_doses\` x10 (\`spruce_mid\` #42502f), \`bar_seg_wood\` x15 (\`timber_brown\` #7a5230), \`bar_seg_level\` x20 (\`slate_blue\` #3b4d6b).
- Reference full bars, y 16, 51x8: \`bar_food_full\` x0, \`bar_doses_full\` x52, \`bar_wood_full\` x104, \`bar_level_full\` x156.
- Draw: frame first, then the fill sprite into the first N slots from the left.
- **Rescale:** keep the internal value (1–100 or the stat max). Filled segments N = round(value / max * 10), clamped 0–10. A value above 0 shows at least 1 segment if you want "some" to read; pick one rule and keep it.
- **No digits on screen. No glow.** Bars are for Food, Doses, Wood and Level only.
- Contrast note: filled vs empty segments is low in luminance (timber_brown/parchment_shadow 1.42:1, ember_orange/parchment_shadow 1.29:1), so the count reads from hue plus the ink dividers and the frame. Fine at 2x/3x on phones; at 1x the dividers carry the count.

## 5. Colour and state rules (item 5)

- Replace the off-palette text colour #29170d with \`ink_night\` #0b0f1a on parchment/vellum (7.40:1 on parchment, 11.85:1 on vellum_light), or \`earth_dark\` #352418 for secondary labels on vellum_light.
- **No grey \`modulate\` dimming** anywhere (disabled buttons, fighters out, map dim). Use palette colours instead: disabled label \`parchment_shadow\` with no pointer and a reason line on focus; an out fighter uses its kneeling frame, no grey tint.
- Transitions: **Bayer dither** (ordered 4x4) instead of alpha fades, so every frame stays on palette. Screen change: 4x4 Bayer dither wipe to ink_night, 200 ms out / 200 ms in. Less motion: hard cut through one ink_night frame. Menu open/close: 2-step dither + 4 px rise, 80 ms / 60 ms.
- **Buttons:** reuse \`ui/ui_camp_buttons.png\` (normal, focused, pressed; approved UI fixes v1) for all menu, settings, choice and dialogue buttons as 9-slices, margins [8, 4, 8, 4], label ink_night, pressed label vellum_light 1 px down. The battle command buttons keep \`ui_buttons.png\`.

## 6. Canon reminders

- No drums or ceremonial sounds/imagery anywhere, menus included.
- aurora_violet only for the Static and aurora effects.
- Condition names: Stunned, Shiver, Strain, Sigil. No HP bars.

## Rebuild

From \`game-assets/src/\`: \`python3 ui_textbox_carry_v1.py\` redraws the three PNGs and \`ui/ui_textbox_carry_atlas.json\`. It does not touch \`ui_atlas.json\` or \`manifest.json\`. \`python3 ui_textbox_carry_v1_preview.py\` redraws the preview. \`python3 validate_palette.py\` checks the palette.
