# Layered townsfolk parts v1: wiring notes for EmberBot

Approved by Shaman Solace, 7:52 AM MST, Dec 17, 2026 ("I accept all these changes"). This covers the layered townsfolk parts, including the rev 2 redraws of the 5 smallest items and the new draw order.

**v1.1 change (Dec 17 2026):** `carried_item_song_drum.png` is dropped per the no-drums canon rule (no drums or ceremonial sounds anywhere). **71 drawable parts total.** Do not load or reference `song_drum`; if appearance data still names it, treat it as none (no carried item) or pick another carried item.

Palette: v2.1, 32 colours (`palette/ember-palette.json`). Every PNG is RGBA with binary alpha (0 or 255). Townsfolk parts use **zero aurora colours**.

Paths below are relative to `assets/approved/` in this bundle.

## Files

| File | What |
|---|---|
| `sprites/npc_parts/*.png` | 71 part sheets, each 128x192 |
| `sprites/npc_parts/parts_meta.json` | Per-part layer, z, fit rule, `behind_body_rows`, `hides_hair`, `avoid_with`, `intended_bodies`; plus `body_fit_ops`, `carry_offset_px`, `z`, `draw_order_render` |
| `manifest.json` | All 71 `npc_parts` entries are `status: "approved"`, `build_ready: true`; summary in top-level `townsfolk_parts_v1` and `npc_parts` |

Counts by layer: body 8, hair 12, headwear 9, outer_garment 12, accessory 11, carried_item 19 = 71. There is no separate "none" sheet; leave a layer out to mean none.

## Sheet layout (same as the class walk sheets)

- Sheet 128x192, frame 32x48, 4 columns x 4 rows.
- Rows: 0 down, 1 left, 2 right, 3 up.
- Columns: 0 stand, 1 step_left, 2 stand, 3 step_right. Walk = 4 frames at 7 fps, loop. Idle = column 0.
- Pivot [16, 46] (feet). Use the same row and column for every layer of one NPC on one frame, so layers stay in sync.
- In Godot: `AtlasTexture` regions `Rect2(col * 32, row * 48, 32, 48)`, or a `Sprite2D` with `hframes = 4`, `vframes = 4`.

## Texture import

- Filter **Nearest**, **mipmaps off**, fix alpha border on, **integer scaling only**. Set `texture_filter = TEXTURE_FILTER_NEAREST` on the NPC nodes.
- Do not rescale parts at runtime with non-integer factors; body fitting is done in source pixels (below).

## Draw order (approved)

Back to front:

1. `carried_item`, only for rows listed in that part's `behind_body_rows`: **z = -10**
2. `body` (with skin remap): **z = 0**
3. `outer_garment`: **z = 10**
4. `hair`: **z = 20**
5. `headwear`: **z = 30**
6. `accessory`: **z = 40**
7. `carried_item`, every other row: **z = +50**

This puts hair and braids over collars and cloaks, and hoods and caps over garment collars. Use one node per layer under the NPC, with `z_index` as above and `z_as_relative = true`. For a carried item, switch the carried node's `z_index` between -10 and 50 when the facing row changes.

Carried items leave the hand pixels transparent, so the body hand (or mittens / mended_gloves) shows through as the grip.

### Behind-body facings (`behind_body_rows` in parts_meta.json)

| Carried item | Behind body (z -10) on |
|---|---|
| `staff` | up |
| `ferry_pole` | up |
| `bread_board` | up |
| `kindling` | up |
| `bow` | down, left, right |
| `firewood_bundle` | down, left, right |
| `net` | left, right |

All other carried items are in front on every row.

## Hair rules

- `wool_hood`, `fur_lined_hood`, `clergy_coif` **hide hair**: do not draw the hair layer when one of these is worn (`hide_hair_when_headwear`).
- `grey_bun` is **never paired** with `knit_cap`, `child_knit`, `leather_cap`, or `wide_brim_hat` (`avoid_pairs`). Pick another hair or headwear instead.
- Long hair and braids (`long_braid`, `shoulder_loose`, `two_braids`, `tied_back`, `grey_bun`) hang down the back in the up row; z 20 keeps them over the outer garment.

## Fitting all 8 bodies

Bodies: `slight`, `lean`, `average`, `broad`, `sturdy`, `stooped`, `small`, `tall`. Hair, headwear, outer_garment and accessory sheets are drawn on `body_average`. Fit them by applying, per 32x48 cell, the same pixel op that made that body sheet (`body_fit_ops` in parts_meta.json; reference code `src/npc_parts.py` body_transform and `src/npc_parts_more.py` `fit_part()`). Pre-bake the fitted sheets at import time, or ship fitted copies; do not stretch with scaling.

| Body | Op on hair / headwear / outer_garment / accessory |
|---|---|
| average | none |
| stooped | insert 2 empty rows at the top, delete rows 34-35 |
| broad | duplicate cols 15-16 (left half shifts 1 px left, right half 1 px right) |
| sturdy | broad widen, then insert 1 empty row at the top, delete row 38 |
| slight | delete col 16, pad right |
| lean | slight narrow, then delete row 0, duplicate row 37 |
| tall | delete row 0 and duplicate row 26, then delete row 0 and duplicate row 36 |
| small | insert 8 empty rows at the top, delete rows 24-27 and 37-40, then slight narrow |

Head offset per body (px, positive = down): average 0, broad 0, sturdy 1, slight 0, lean -1, tall -3, stooped 2, small 8.

**Carried items are moved, never squashed.** Apply `carry_offset_px[body][facing]` as a whole-pixel shift [dx, dy] of the carried sheet, and clip anything pushed below row 47.

| Body | down | left | right | up |
|---|---|---|---|---|
| slight | [-1, 0] | [-1, 0] | [0, 0] | [0, 0] |
| lean | [-1, -1] | [-1, -1] | [0, -1] | [0, -1] |
| average | [0, 0] | [0, 0] | [0, 0] | [0, 0] |
| broad | [1, 0] | [1, 0] | [-1, 0] | [-1, 0] |
| sturdy | [1, 1] | [1, 1] | [-1, 1] | [-1, 1] |
| stooped | [0, 2] | [0, 2] | [0, 2] | [0, 2] |
| small | [-1, 4] | [-1, 4] | [0, 4] | [0, 4] |
| tall | [0, -2] | [0, -2] | [0, -2] | [0, -2] |

Body sheets themselves need no transform.

**Child-only parts:** `child_knit` (headwear), `child_tunic` (outer_garment) and `toy_carving` (carried_item) are restricted to the `small` body (`intended_bodies: ["small"]`).

## Recolouring

- Skin: body sheets use skin_tan / skin_brown / skin_deep; remap to the skin ramps in `src/characters.py` (skin_fair, skin_tan, skin_brown, skin_deep).
- Hair: hair parts are drawn in hair_brown (timber_brown / earth_mid / earth_dark); remap with the hair_* ramps in `src/characters.py`.
- Garments: each outer garment is drawn in one ramp; recolour per `appearance.json` palettes by ramp swap.
- **Skin pixels in older parts:** 8 of the 17 earlier (Pass 3) non-body sheets contain skin-coloured pixels: `hair_cropped`, `hair_long_braid`, `hair_tousled`, `hair_shoulder_loose`, `headwear_wool_hood`, `headwear_fur_lined_hood`, `outer_garment_patched_cloak`, `outer_garment_plain_robe`. If you remap skin on the body, those pixels in these sheets will not follow unless you remap them the same way, and a hair remap could catch them if the ramps overlap. The 55 new parts contain **0 skin pixels**. The 8 body sheets carry skin by design.

## Exclusions

- **Held classes (AD-3): Rogue, Ferryman, Graveyard Keeper** (walk, battle, and rival sheets; 12 manifest entries) remain `pending_signoff` / `build_ready: false` and are **not** in this bundle.
- Preview sheets (`preview/townsfolk_parts_preview.png`, `preview/townsfolk_parts_preview_1x.png`, `preview/townsfolk_5items_rev2_preview.png`) are review images, not build assets, and are not in this bundle.
