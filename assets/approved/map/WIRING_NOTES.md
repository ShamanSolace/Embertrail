# World map v1: Godot 4 wiring notes

Status: approved, build_ready true.
- 960x540 layout, reveal layers, 20 region masks, marks + atlas and world_map_regions.json: approved by Shaman Solace, 6:21 PM MST, Dec 16, 2026.
- All 20 region names approved (draft_name: false): the 8 Ember Trail slice names, plus the 12 outer region names approved 6:23 PM MST, Dec 16, 2026.
- 14 outer landmark names are still DRAFT (draft_name: true). Do not treat them as final.

Paths below are relative to the game-assets root. In the bundle they sit under assets/approved/, the same layout as art-pass-3.tar.gz.

## 1. Canvas and viewport
- Map canvas: 960x540, exactly 2x2 of the 480x270 base viewport.
- Pan inside the map and clamp the camera so the view never goes past the map edges: camera x in [view_w/2, 960 - view_w/2], y in [view_h/2, 540 - view_h/2], in map pixels at the current integer scale.
- Never shrink the map to fit. Show it at integer scale only (1x, 2x, 3x ...) and pan.
- Import: filter Nearest, mipmaps off, fix alpha border on, integer scaling only (manifest godot_import).

## 2. Reveal compositing
Layers (each 960x540):
- map/world_map_unexplored.png: base. Black (ink_night) inside a knotwork frame.
- map/world_map_glimpsed.png: ink sketch on parchment.
- map/world_map_visited.png: full colour, wet grey temperate winter.

Masks: map/regions/region_<slug>.png, 20 files, each 960x540.
- Opaque #d6dbe3 (alpha 255) = inside the region. Transparent = outside.
- The 20 masks never overlap. Together they cover the whole inner map (everything inside the frame). The frame belongs to no region.

Steps:
1. Start from world_map_unexplored.png.
2. For each region whose state is glimpsed or visited, copy that layer's pixels into the output wherever the region's mask is opaque.
3. Optional seam: draw a 1 px edge on unexplored pixels that touch a revealed region (4-connected, inside the map area). The reference compositor in src/world_map.py uses earth_dark (#352418) for this edge. If you prefer ink_night, use the palette value #0b0f1a. Do not use #10121C: it is not in the locked palette.
4. Draw the frame in the style of the most-revealed region on the map (the frame art is already part of each layer).

Default states are in world_map_regions.json: brindle_hollow starts visited, every other region starts unexplored.

## 3. Regions data: map/world_map_regions.json
Top level: map_size [960, 540], viewport [480, 270], pan, status, build_ready, approval, mask_convention, states, frame, climate, shape_base, regions[], landmarks[], sources[].

regions[] (20 entries, array order is stable):
- slug: region id (there is no separate "id" field; the mask file is region_<slug>.png)
- name: display name
- draft_name: false on all 20
- kind: slice | outer | sea
- mask: path to the mask PNG
- bbox: [x, y, w, h]
- pixels: mask pixel count
- default_state: unexplored | glimpsed | visited
- note: outer regions only

landmarks[] (24 entries): id, name, draft_name, region (slug), pos [x, y], mark (atlas key), edge_margin_px.

Indices 0-7 are the Ember Trail slice. Indices 8-19 are the outer regions, now with these approved names:
8 Greywater Levels, 9 Tarnvale, 10 Heron Reach, 11 The Veiled Fells, 12 Cape Quill, 13 Kestrel Heads, 14 The Fogmoors, 15 Hearthlee Shore, 16 The Rubric Strait, 17 Ferryman's Throat, 18 The Grey Gulf, 19 The Unwritten Sea.

Slugs did NOT change when the names were swapped (for example slug rain_flats is now named "Greywater Levels"). Key save data and logic on slug, and read display names from the JSON "name" field.

The 14 outer landmark names still carry draft_name: true and a " (DRAFT)" suffix in name. Keep them out of player-facing text, or strip the suffix, until they are approved. The 10 slice landmark names are final.

## 4. Marks: map/map_marks.png + map/map_marks.atlas.json
Sheet is 176x40. Atlas keys are under "regions" in the atlas. Pivot is the centre; place each mark centred on the landmark pos.

16x16 marks (y = 0):
- brindle_hollow (x 0), winter_camp (x 16), cairn (x 32), ghoul_site (x 48), cache_found (x 64), cache_unfound (x 80)
- mission_objective (x 96), visited (x 112), arrived (x 128), ferry_crossing (x 144), graveyard (x 160)
- pivot [8, 8]

24x24 objective pulse (y = 16), animation mission_objective_pulse, loop:
- mission_objective_pulse_0 (x 0), mission_objective_pulse_1 (x 24), mission_objective_pulse_2 (x 48), mission_objective_pulse_3 (x 72)
- pivot [12, 12]
- Play at 4 FPS (the atlas value).
- Frame 0 is the plain objective. The pulse is an inked ring drawn outward, with no glow.

## 5. Far south edge: The Unwritten Sea
Region southern_open_sea (index 19, "The Unwritten Sea") is the far south edge toward the uninhabitable equator. It stays unexplored (black) by default and unlocks later in the game, when the equator can be crossed in summer. Do not reveal it in the slice.

## 6. Exclusions
- Held classes Rogue, Ferryman and Graveyard Keeper (AD-3) are NOT in this bundle. They stay pending_signoff / build_ready false.
- preview/world_map_preview*.png are preview sheets, not build assets. Their captions still say DRAFT.

## 7. Rebuild warning
src/world_map.py still writes the old DRAFT outer names and pending_signoff status. Do not rerun it without re-applying the approved names and approvals.
