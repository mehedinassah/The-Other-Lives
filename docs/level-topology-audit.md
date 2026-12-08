# Level Topology Audit — Chapter 1: The Threshold (Stage 0)

**Purpose:** complete, precise map of the existing Chapter 1 route, as the input for the
topology-design worker (Stage 0 → redesign proposal). Every coordinate below was read
from the live files, not copied from the audit or from memory.

**Sources (all read 2026-12-09):**
- `scenes/levels/threshold.tscn` — 3,734 lines, 693 `[node]` blocks (parsed in full by
  script and spot-read raw; every position/size below comes from it).
- `scripts/player/player.gd` (1,346 lines), `scripts/levels/camera.gd`,
  `scripts/levels/parallax_vertical.gd`, `scripts/levels/checkpoint.gd`,
  `scripts/levels/boss_arena.gd`, `scripts/enemies/enemy.gd`, `archer.gd`,
  `flyer.gd`, `gate_hound.gd`, `dark_wave.gd`, `scripts/systems/transformation.gd`,
  `scripts/hazards/*.gd`, `scripts/puzzles/rune_puzzle.gd`, `project.godot`,
  `scenes/player/player.tscn`, and the instance scenes in `scenes/hazards/`,
  `scenes/puzzles/`, `scenes/enemies/`, `scenes/pickups/`.
- Live GitHub HEAD verified via API 2026-12-09: **`d0ee457`** (`d0ee4571fe6aac13eb6e0175d2dee8541f41b947`,
  2026-12-08T18:07:25Z, "Fix batch 2 (2026-12-08): boss head framing, background vertical
  tracking, taller gates (226 textures)").
- Reconciliation target: `files/the-other-lives-audit.md` (HEAD `f5135db`, 224 .ctex).
  The audit is stale in the ways listed in §12 below; this file supersedes it for
  level geometry.

**Addendum — concurrent Stage 1 work (observed during this Stage 0 run).**
At 2026-12-08 18:27 UTC (~6 minutes into this Stage 0 run), a concurrent Stage 1
worker modified the live `godot-project/scripts/player/player.gd` (54,016 → 60,316
bytes, +200 lines: climbing state, `register/unregister_climbable`, climb/dismount
helpers; its header states physics values are untouched) and added new files
(`scenes/levels/test_vertical.tscn`, `scenes/traversal/climbable.tscn`,
`scripts/traversal/climbable.gd`, `scripts/traversal/drop_through_platform.gd`).
`threshold.tscn` was **not** touched. `repo/` still holds the pre-Stage-1 player.gd
(md5 `70bdb7a0…`, identical to this backup). That worker also wrote
`player.gd.pre-climb` (the pre-change player.gd, md5 `70bdb7a0…`) into this backup
folder at 18:25 — that file is **not** part of this Stage 0 backup. Consequence:
this audit and backup describe the **`d0ee457` baseline (player.gd as of 18:21 UTC,
1,346 lines)**; the `player.gd` line citations above refer to that version, and the
live `player.gd` now has ~200 additional lines. The topology map itself
(`threshold.tscn`) is unaffected.

**Conventions:** Godot y grows downward. "Top" = the y of the surface the player stands on
(centre y − height/2). Floor/platform extents are centre ± size/2, computed from the
`RectangleShape2D` sub-resources. All x/y are world pixels. Zones: A 0–12,000,
B 12,000–30,000, C 30,000–45,000, boss arena 45,000–51,200.

## 1. State verification (Stage 0, task 1)

- Live GitHub HEAD (API, branch `main`): `d0ee457`, 2026-12-08T18:07:25Z. Its parent is
  `03f1675` (merge PR #4); `23a9bda` (8-issue fix batch) is an ancestor. Repo tree at
  `d0ee457`: 625 entries, **226 PNGs**, 0 `.ctex` (import cache is correctly not in git).
- Local `godot-project/` vs push source `repo/`: **identical at backup time (18:21
  UTC)** — `diff -rq` reported only `godot-project/.godot` (the local import cache,
  462 files, 226 `.ctex`). No file differed in content; no local edits unpushed.
  **This changed during the run** (see the addendum at the top of this file): a
  concurrent Stage 1 worker edited live `player.gd` and added traversal files to
  `godot-project/` only, so by the end of this run `godot-project/` vs `repo/`
  differ in `player.gd` plus 4 new traversal/test files. `threshold.tscn` is
  unaffected and still matches `repo/` byte-for-byte.
- `repo/` contains **no `.git` directory at all** (the "stale repo/.git" note in older
  memory is outdated — there is nothing to trust or distrust there; git history is
  only on GitHub). `repo/.godot` does **not** exist (correct for pushing).
- No uncommitted or staged work exists locally (there is no local git repo to stage in;
  the only working copies are `godot-project/` and `repo/`, and they match).
- Stale-file check (GitHub tree at `d0ee457`): the only stale-looking paths are
  `assets/make_gatekeeper_sprites.py` and `scripts/levels/test_dummy.gd` — both
  deliberately kept. The "15 stale files remain at HEAD" note from the reset era is
  resolved: the orphan cleanup at `f5135db` removed them (121 files).

## 2. Safety backup (Stage 0, task 2)

- Location: `~/workspace/goals/build-the-other-lives-mvp/files/backups/redesign-stage0-2026-12-09/`
- Contents: full copy of `godot-project/` excluding `.godot` (`godot-project/`, 589 files),
  plus `quick-rollback/threshold.tscn` (117,028 bytes) and `quick-rollback/player.gd`
  (54,016 bytes) separately.
- Totals: **591 files, 1,781,490 bytes**. md5 of backed-up `threshold.tscn` matches the
  live file (`bf938f54259a9b3324609ba7f672c657`). Nothing was deleted, overwritten, or
  reset. The backup sits **outside** the Godot project (a backup inside the project
  would be imported as textures and inflate the .ctex count).
- Texture count at backup time: **226 `.ctex`** in `godot-project/.godot/imported/`
  (227 `.import` files; `play.ps1` `$ExpectedCtex = 226` and `hud.gd` warning text
  both read 226 — consistent).

## 3. Verified movement / physics values (read from code, not the audit)

From `scripts/player/player.gd` `@export` defaults (lines 60–85) and `project.godot`:

| Value | Live value | Source |
|---|---|---|
| Walk speed | 90 px/s | `player.gd:60` `walk_speed` |
| Run speed | 190 px/s (after holding a direction 0.25 s) | `player.gd:61–62` |
| Acceleration / friction | 1400 / 1800 px/s² | `player.gd:65–66` |
| Turn acceleration (input opposes velocity) | 4200 px/s² | `player.gd:82` |
| Jump velocity | −420 px/s | `player.gd:63` |
| Gravity | 980 px/s² (Godot default; **no override in `project.godot`**) | `player.gd` uses `get_gravity().y` |
| Single jump height | ~93.5 px (analytic, discrete 60 fps integration; continuous theory v²/2g = 90.0 px) | derived from −420 / 980; matches audit §3.1 derivation |
| Double jump height | ~187.1 px (2 × 93.5) | same; second jump same −420, `_jumps_used < 2` |
| Dash | 420 px/s, 0.18 s, cooldown 0.45 s, i-frames first 0.12 s, air dash allowed | `player.gd:73–76` |
| Dash distance | ~60 px during the 0.18 s (speed decays to 40%: `velocity.x = dir × 420 × (1 − t²·0.6)`), plus a short slide after (`velocity.x ×= 0.3` on exit) | `player.gd` dash branch |
| Jump buffer / coyote / dash buffer | 0.12 s / 0.10 s / 0.12 s | `player.gd:83–85` |
| Combo window | **0.5 s hardcoded** (`_combo_timer = 0.5`, `player.gd:1038`); the `@export combo_window = 0.45` is dead data, never read | audit discrepancy 1, re-verified |
| Combo | attack_1 → attack_2 → attack_3 (heavy, dmg 2, lunge 60/70/140) | `player.gd` `COMBO_DATA` |
| Block | hold, 30% walk speed, max 1.0 s hold, 1.0 s cooldown after forced expiry; parry window 0.18 s; normal block = 80% reduction (fractional, 5 blocked dmg-1 hits = 1 HP) | `player.gd` |
| Spin | Shift+click, 0.3 s, cooldown 0.8 s, dmg 1, re-hit every 0.15 s, hitbox ×2.2; **sword visual hidden during spin** (`player.gd:1115`) | `player.gd` `_start_spin()` |
| Player collision | standing 32×48 at (0,−24); crouching 32×28 at (0,−14) | `scenes/player/player.tscn` |
| Max HP | 5 (6 after the high-route heart) | `player.gd:85` |
| Fall / respawn line | player y > 900 → `_respawn()` | `player.gd` `_physics_process` |
| Viewport | 1280×720, stretch `canvas_items`, aspect `expand` | `project.godot` |
| Run horizontal reach (for gap design) | run 190 px/s × ~0.86 s single-jump airtime ≈ 163 px; double jump ≈ 1.7 s ≈ 320 px; + air dash ≈ +60 px | derived from the values above; treat as approximate, not measured |

**Design-critical jump facts:** the 108 px rise from the Zone A floor (656) to the
tutorial platforms (top 548) is **not clearable with a single jump (93.5 px)** — it
requires a double jump. The 90 px rises inside the tutorial chain (548 → 458) clear a
single jump by only **~3.5 px** — the tightest jumps in the chapter. All other
staircase steps are 70–76 px (17–23 px margin).

## 4. Camera and parallax constraints (redesign must respect these)

- `scripts/levels/camera.gd` (`FightCamera`): `base_zoom = 1.5` (`camera.gd:29`),
  `level_width = 51200.0` (set on the Camera2D node in `threshold.tscn`).
  **Visible area at zoom 1.5: 853 × 480 px** (1280/1.5 × 720/1.5).
- X clamp: `half_w .. level_width − half_w` (half_w = 640/zoom; at 1.5: 427..50,773).
  Y clamp: `target.y + boss_frame_y_offset` clamped to `−420 + half_h .. 720 − half_h`
  (half_h = 360/zoom; at 1.5: **−180..480**). The audit's "−60..360" Y clamp is the
  zoom-1.0 special case and is **stale** — the live clamp is zoom-relative
  (`camera.gd:77`).
- Follow: smooth lerp (`delta × 3.0`); if an enemy in group `"enemy"` is within 400 px
  (x-distance), the target is the player/enemy midpoint. The Gate Hound is group
  `"boss"` only, so **no midpoint framing during the boss fight**.
- Boss fight: phase zooms are **base-relative** — 1.5 / 1.35 / 1.2
  (`gate_hound.gd:1042–1049`: `z = base × (1.0 − 0.1 × phase_idx)`), restored to
  `base_zoom` on death/reset. The audit's absolute 1.0 / 0.9 / 0.8 zooms are **stale**.
- Boss framing offsets: `PHASE_CAM_Y_OFFSET = [-84.0, -147.0, -230.0]` world px
  (`gate_hound.gd:113`), applied via `camera.boss_frame_y_offset` (`gate_hound.gd:1221`).
  During the fight the player sits low on screen (feet ~486 px Phase I, ~556 px Phase II,
  ~636 px Phase III of 720).
- Moon: child of Camera2D at **(260, −160)**, scale 2× → 192 px on screen
  (`threshold.tscn`; audit's (380, −230) is **stale** — moved in the `d0ee457` batch so
  the moon is not clipped at zoom 1.5).
- Parallax: 8 layers, all `motion_scale.y = 0` (Sky 0, Clouds2 0.08, Clouds 0.15,
  Mountains 0.3, Mist 0.4, Town 0.5, FarBuildings 0.6, Fog 0.85 — x-only).
  `scripts/levels/parallax_vertical.gd` (NEW in `d0ee457`, attached to the
  ParallaxBackground node) drives `motion_offset.y` on the 5 landscape layers
  (Mountains, Mist, Town, FarBuildings, Fog) from the player's **grounded height**
  (smoothed 5/s, only while on the floor), so the town's bottom edge
  (`REFERENCE_BOTTOM = 655.0`) lands on the live floor line at every height. Sky and
  Clouds never shift. **Consequence for the redesign:** any new vertical structure
  changes where the floor line sits on screen; the script adapts automatically because
  it reads the live camera + grounded player height — but a new route whose floor is
  *above* the current highest walkable surface (top y 56) or *below* 656 would push the
  town offset beyond the range the script's header comment claims was verified
  (6 grounded spots: screen-space floor lines 624/624 Zone A/B, 360/360 high route /
  Zone C mid / top / arena — those are screen-space values, not world y, and I did
  not re-verify them in-game). New ladder/vertical-shaft tops must keep the player on a
  *grounded* surface for the background to track; long climbs where the player is
  airborne or on a wall will hold the last ground height (by design, not a bug).

## 5. Geometry — complete floor / platform inventory

93 top-level `StaticBody2D` geometry nodes (plus 4 gate instances whose collision lives
in their own scenes — see §5.5). Extents are centre ± size/2; "top" is the walkable
surface. Platforms are 200×24 unless noted; floors are 64 tall (top = centre − 32).

### 5.1 Zone A — The Broken Causeway (x 0–12,000), floor top 656

| Node | x-range | Top | Notes |
|---|---|---|---|
| FloorLeft | 0–1,280 | 656 | Start. Player spawns (160, 500) |
| PlatformA | 350–550 | 548 | Tutorial chain; 108 px above floor — **double jump only** |
| PlatformB | 750–950 | 458 | 90 px above A (3.5 px single-jump margin) |
| FloorRight | 1,280–2,560 | 656 | |
| PlatformC | 1,350–1,550 | 548 | 90 px drop from B |
| PlatformD | 1,800–2,000 | 458 | 90 px above C (3.5 px margin) |
| PlatformE | 2,150–2,350 | 548 | 90 px drop from D |
| FloorZ0 | 2,560–3,400 | 656 | |
| PlatformFS1 | 2,800–3,000 | 576 | 80 px above floor |
| PlatformFS2 | 2,920–3,120 | 516 | 60 px above FS1; overlaps FS1 by 80 px |
| PlatformFS3 | 3,020–3,220 | 516 | Same height as FS2; overlaps by 100 px |
| FloorZ1 | 3,520–5,200 | 656 | |
| FloorZ2 | 5,340–7,600 | 656 | |
| FloorZ3 | 7,720–10,120 | 656 | |
| PlatformAA1 | 9,300–9,500 | 580 | 76 px above floor; archer perch chain |
| PlatformAA2 | 9,430–9,630 | 504 | 76 px above AA1; 70 px horizontal overlap |
| PlatformAA3 | 9,560–9,760 | 428 | 76 px above AA2; 70 px overlap |
| LedgeA | 9,690–9,890 | 352 | 76 px above AA3; 70 px overlap; archer perch |
| FloorZ4 | 10,120–12,000 | 656 | Zone A ends exactly 12,000 |

Zone A floor gaps (top 656): **3,400–3,520 (120 px, jump)**; **5,200–5,340 (140 px,
jump)**; **7,600–7,720 (120 px, jump)**. All single-jumpable at run speed.
Tutorial chain crossings: A→B 200 px gap, +90 px; B→C 400 px gap, −90 px; C→D 250 px
gap, +90 px; D→E 150 px gap, −90 px; E→floor 108 px drop. FS chain exit: FS3 (ends
3,220) → FloorZ1 (starts 3,520): 300 px gap, 140 px drop. AA chain exit: from LedgeA
drop back to FloorZ3 (directly below); FloorZ4 starts 10,120 (230 px right, 304 px
down — a jump from LedgeA with run momentum just reaches it; walking off lands on
FloorZ3, no death).

### 5.2 Zone B — The Sunken Chapel (x 12,000–30,000), floor top 656, high route top 432

| Node | x-range | Top | Notes |
|---|---|---|---|
| FloorZ5 | 12,000–13,000 | 656 | |
| FloorZ7 | 13,400–14,300 | 656 | No FloorZ6 (deleted for the BridgeLong void) |
| FloorZ8 | 14,420–14,800 | 656 | |
| FloorZ9 | 15,000–16,200 | 656 | |
| StalactiteBeam | 15,400–15,800 | 438 | 400×24 beam, 194 px above floor; stalactite hangs here |
| PlatformCC1 | 16,200–16,400 | 580 | Chapel Crossing; 76 px above floor, adjacent to FloorZ9 |
| PlatformCC2 | 16,520–16,720 | 504 | 120 px gap, +76 px |
| PlatformCC3 | 16,840–17,040 | 580 | 120 px gap, −76 px |
| PlatformCC4 | 17,160–17,360 | 504 | 120 px gap, +76 px |
| PlatformCC5 | 17,480–17,680 | 580 | 120 px gap, −76 px; overlaps FloorZ10 in x |
| PlatformCC6 | 17,800–18,000 | 504 | 120 px gap, +76 px; drop 152 px to FloorZ10 |
| FloorZ10 | 17,400–19,800 | 656 | |
| ShortcutBlock | 18,200–18,800 | 528 | 600×64 solid block, 128 px above floor (single jump cannot reach it from the floor) |
| LedgeB1 | 19,100–19,300 | 580 | 76 px above floor |
| PlatformAB1 | 19,300–19,500 | 580 | Same height as LedgeB1, adjacent |
| PlatformAB2 | 19,430–19,630 | 504 | 76 px above AB1; 70 px overlap |
| PlatformAB3 | 19,560–19,760 | 428 | 76 px above AB2; 70 px overlap |
| LedgeB2 | 19,690–19,890 | 352 | 76 px above AB3; 70 px overlap; archer perch |
| FloorZ11 | 19,800–22,200 | 656 | |
| PlatformH1 | 20,300–20,500 | 580 | High-route staircase; 76 px above floor |
| PlatformH2 | 20,460–20,660 | 504 | 76 px above H1; 40 px overlap |
| PlatformH3 | 20,620–20,820 | 428 | 76 px above H2; 40 px overlap |
| Walkway0 | 20,880–23,200 | 432 | **High route.** 60 px gap from H3 at ~same height — step across |
| FloorZ12 | 22,200–24,600 | 656 | Under Walkway0/1 |
| SecretWallL | 22,568–22,632 | 368 | 64×64 wall on Walkway0 (64 px tall — jumpable) |
| SecretWallR | 22,968–23,032 | 368 | Same; room interior 22,632–22,968 (336 px) holds the HP heart |
| Walkway1 | 23,200–25,600 | 432 | Contiguous with Walkway0 (no gap) |
| FloorZ13 | 24,600–27,000 | 656 | Under Walkway1/2 |
| StalactiteBeamHigh | 24,800–25,200 | 244 | 400×24 beam, 188 px above Walkway1 |
| Walkway2 | 25,600–28,000 | 432 | Contiguous with Walkway1; high route total 20,880–28,000 |
| FloorZ14 | 27,000–27,600 | 656 | Under Walkway2 |
| FloorZ15 | 27,720–28,200 | 656 | |
| PlatformP0 | 27,900–28,100 | 576 | 80 px above FloorZ15 |
| PlatformD1 | 28,050–28,250 | 500 | 76 px above P0; 50 px overlap |
| PlatformD2 | 28,200–28,400 | 568 | 68 px drop from D1; 50 px overlap; adjacent to FloorZ16 |
| FloorZ16 | 28,400–30,000 | 656 | Zone B ends exactly 30,000 |

Zone B floor gaps (top 656): **13,000–13,400 (400 px, BridgeLong, 9 planks)**;
**14,300–14,420 (120 px, jump)**; **14,800–15,000 (200 px, BridgeShort, 5 planks)**;
**16,200–17,400 (1,200 px, Chapel Crossing CC1–CC6)**; **27,600–27,720 (120 px,
jump)**; **28,200–28,400 (200 px, P0/D1/D2 stepping platforms)**.
High-route access (only route onto the walkways): floor → H1 → H2 → H3 → Walkway0.
The AB chain (LedgeB1→LedgeB2) is an archer perch / detour: from LedgeB2 you drop to
FloorZ11 directly below; the 410 px gap LedgeB2→H1 (228 px drop) is at the edge of
double-jump + dash reach and is NOT the intended connection.
The walkways rejoin the low route only by dropping off: Walkway2 ends 28,000, FloorZ15
is directly below (27,720–28,200).

### 5.3 Zone C — The Shattered Stair (x 30,000–45,000), floor rises 656 → 130

Low road (top 656, under the climb):

| Node | x-range | Top | Notes |
|---|---|---|---|
| FloorC0 | 30,000–30,800 | 656 | |
| PlatPitC1 | 30,800–31,000 | 580 | 200×24 stepping platform over the 200 px pit (76 px above floor) |
| FloorC1 | 31,000–33,400 | 656 | |
| FloorC2 | 33,400–35,800 | 656 | Under FloorC6/RampC1/FloorC7; one-way-down side area, see §5.3.1 |
| FloorC3 | 35,800–36,000 | 656 | **Low road dead-ends here (x 36,000)** — walking off falls to y > 900 → respawn |

The climb (main route). Steps are 70 px unless noted:

| Node | x-range | Top | Notes |
|---|---|---|---|
| FloorC4 | 31,800–32,150 | 586 | 70 px above FloorC1; sits on FloorC1 |
| FloorC5 | 32,150–32,500 | 516 | 70 px above C4; adjacent |
| PlatC1 | 32,550–32,750 | 446 | 70 px above C5; 50 px gap |
| FloorC6 | 32,760–34,100 | 376 | 70 px above PlatC1; 10 px gap |
| RampC1 | 34,076–35,036 | ~379→~195 | 960×64, **rotation −0.1931 rad (−11°)**; surface rises ~176 px left→right; overlaps C6 by 24 px, FloorC7 by 36 px |
| FloorC7 | 35,000–36,400 | 200 | |
| PlatCa | 35,150–35,350 | 130 | 70 px above FloorC7 |
| PlatCb | 35,350–35,550 | 60 | 70 px above PlatCa; adjacent |
| FloorC8 | 35,600–36,200 | 56 | **Summit — highest walkable surface in the chapter.** 50 px gap from PlatCb at ~same height |
| FloorC9 | 36,400–36,600 | 130 | 200 px gap from C8, 74 px drop |
| FloorC10 | 36,550–36,750 | 210 | Lore alcove floor, 80 px below the path; see §5.3.1 |
| HiddenWallL | 36,550–36,600 | 130 | 50×80 wall, y 130–210 (alcove left wall; top flush with path) |
| HiddenWallR | 36,700–36,750 | 130 | 50×80 wall, y 130–210 (alcove right wall; its top is a step out) |
| FloorC11 | 36,700–38,400 | 130 | |
| CollapsedStair | 37,900–38,600 | −60 | 700×126 **overhead ceiling slab**, bottom y 66 — only **64 px above the floor (16 px head clearance)**; no jumping under it |
| BridgePuzzle | 38,400–38,600 | 130 | 200×24, **hidden until SwitchPuzzle reveals it**; under the CollapsedStair ceiling |
| FloorC12 | 38,600–39,200 | 130 | |
| FloorC13 | 39,200–39,600 | 200 | 70 px drop from C12 |
| FloorC14 | 39,600–40,000 | 270 | 70 px drop from C13 |
| RampC2 | 39,975–40,935 | ~273→~126 | 960×64, **rotation −0.1543 rad (−8.8°)**; rises ~140 px; overlaps C14/C15 |
| FloorC15 | 40,900–41,800 | 130 | |
| FloorC16 | 41,800–42,100 | 200 | 70 px drop |
| FloorC17 | 42,100–42,400 | 270 | 70 px drop |
| RampC3 | 42,375–43,335 | ~273→~126 | 960×64, rotation −0.1543 rad; rises ~140 px; overlaps C17/C18 |
| FloorC18 | 43,300–43,400 | 130 | |
| FloorC19 | 43,580–45,000 | 130 | Zone C ends exactly 45,000 |

Zone C gaps on the climb: **30,800–31,000 (200 px, PlatPitC1 step)**;
**38,400–38,600 (200 px, BridgePuzzle — hidden until revealed)**;
**43,400–43,580 (180 px, BridgeFinal, 3 planks — the "Final Leap")**.
The C12→C15 and C15→C18 "gaps" (1,700 / 1,500 px at top 130) are **not voids** —
they are filled by the descending steps C13/C14 + RampC2 and C16/C17 + RampC3.

#### 5.3.1 Zone C route logic (read this before designing)

- The climb is entered from FloorC1 via the C4/C5/PlatC1/C6 staircase (70 px steps).
  There is **no other way up** from the low road.
- The low road (FloorC2/C3, 33,400–36,000) is reached by **dropping from FloorC6**
  (overlap x 33,400–34,076, 280 px below). It is a one-way-down side area (enemies
  SwordsmanC2, FlyerC5) that loops back left along FloorC2→FloorC1 and re-climbs; its
  far end (36,000) is a **death pit** — nothing is there. PlatCa/PlatCb (tops 130/60)
  are 526 px above the low road and unreachable from it; they belong to the high route.
- FloorC7 fork: walk along FloorC7 (top 200) past WallCut (35,600) — requires blowing
  it with TNTCut — **or** climb PlatCa → PlatCb → FloorC8 (summit, top 56) and drop
  to FloorC9. The wall shortcut and the platform climb are the two verified ways past.
- Lore alcove: from FloorC9 (ends 36,600) walk right and drop 80 px into FloorC10
  (top 210). Exit by jumping 80 px up onto HiddenWallR's top (130, 13.5 px single-jump
  margin) and stepping right onto FloorC11. The lore hilt + label sit here (36,650).
- CollapsedStair ceiling (37,900–38,600): 64 px clearance, 16 px headroom — the
  BridgePuzzle crossing happens under a ceiling where the player cannot jump.
  Any vertical structure added in x 37,900–38,600 must not assume jump headroom.

### 5.4 Boss arena (x 45,000–51,200), floor top 130

| Node | x-range | Top | Notes |
|---|---|---|---|
| FloorArena1 | 45,000–47,000 | 130 | |
| ArenaPlat1 | 46,400–46,600 | 54 | 200×24 side platform, 76 px above arena floor |
| FloorArena2 | 47,000–49,200 | 130 | |
| ArenaPlat2 | 49,400–49,600 | 54 | Same |
| FloorArena3 | 49,200–51,200 | 130 | |
| ArenaGateWall | 45,368–45,432 | −166 | 64×200 wall, y −166–34 (seals above the arena portcullis) |
| ArenaEndWall | 51,118–51,182 | −70 | 64×200 wall, y −70–130 (seals the right end) |
| Gate (sprite) | 50,452–50,548 | — | `gate.png` 96×128 at (50,500, 66); spans y 2–130 |

Arena bounds (from `gate_hound.gd` instance overrides in `threshold.tscn`):
`arena_left = 45440`, `arena_right = 51080`; boss at (49,000, 130); BossTrigger at
(45,600, 80), 64×200; GateTrigger at (50,500, 80), 96×200. The arena floor is
continuous 45,000–51,200 (no gaps). The two side platforms (tops 54) are the only
elevated surfaces; the boss leap is clamped clear of them and can whiff if the player
camps underneath (audit §6.9, still true).

### 5.5 Walls / doors / gates (all blocking volumes)

| Node | Position (origin) | Blocking volume | Opens by |
|---|---|---|---|
| DestructibleWallB | (18,200, 656) | 64×368, spans y 288–656 (tall override; was 64×64) | TNT2 (18,100) — 102.8 px, inside 160 px wall-break radius |
| PortcullisB | (26,100, 656) | 64×222, spans y 434–656 (tall override) | SwitchB (25,800) → open 3.0 s |
| DestructibleWallHigh | (21,600, 432) | 64×240, spans y 192–432 (tall override) | TNTHigh (21,500) — 102.8 px |
| PortcullisHigh | (26,500, 432) | 64×252, spans y 180–432 (tall override) | SwitchHigh (26,200) → open 3.0 s |
| RunePuzzle door | (24,000, 656) | 64×128, spans y 528–656 | Rune order [2,0,3,1] (see §7) |
| WallCut | (35,600, 200) | 64×64, spans y 136–200 | TNTCut (35,530) — 74 px |
| WallPuzzle | (38,150, 130) | 64×64, spans y 66–130 | TNTPuzzle (38,040) — 112.6 px |
| PortcullisArena | (45,400, 130) | 64×96 at (0,−48) → spans y 34–130 when closed; starts open (`start_open = true`) | BossTrigger closes it; victory / fight-reset opens permanently |
| ArenaGateWall | (45,400, −66) | 64×200, y −166–34 | Never moves; with PortcullisArena seals x 45,400 fully |

The 4 tall gates are the `d0ee457` change: per-instance overrides in `threshold.tscn`
(new sub-resources `RectangleShape2D_portB_tall` 64×222, `portH_tall` 64×252,
`dwallH_tall` 64×240, `dwallB_tall` 64×368; new textures `portcullis_tall.png`
64×252 and `cracked_wall_tall.png` 64×368 in `assets/sprites/hazards/`). The shared
`portcullis.tscn` / `destructible_wall.tscn` are untouched. All 4 gates block
single/double/dash jumps and still open via their real mechanics; the old stacked
header blocks are gone. The high-route walk **over** the rune door / PortcullisB is
the intended alternate route and is preserved (walkway top 432 passes above both).
The DwallB CC-chain route is sealed (double jump from CC6 top toward DwallB is
blocked: apex feet 316.9 vs wall top 288).

### 5.6 Vertical range

- Highest walkable surface: **FloorC8 top y 56** (x 35,600–36,200). Highest *node*:
  CollapsedStair top −60 (not walkable — ceiling). ArenaGateWall top −166 (not walkable).
- Lowest walkable surface: **floor top y 656** (Zones A/B, Zone C low road).
- Total walkable vertical span: **600 px** (56–656). At base_zoom 1.5 the viewport
  shows 480 px vertically, so the full span never fits on screen at once — the camera
  follows the player vertically (clamp −180..480, §4).
- The Zone C climb rises 656 → 56 (600 px) over x 31,800–35,600, then descends in
  70 px steps / 140 px ramps back to 130 for the arena.

## 6. Elevation diagram (main route, floor tops)

One column ≈ 1,000 px of x. `=` floor, `-` platform/ramp, `|` wall/gate, `o` checkpoint,
`B` bridge, `~` pit/void (fall = respawn). y labels are world tops.

```
y 56  .......................#####......................   FloorC8 summit
y 130 ..............(C9-C19 high route, 130, steps 200/270 + ramps)....[ARENA 130]
y 200 ............C7(200)...............................
y 270 ................................C14/C17(270)..
y 376 ..........C6(376)................................
y 432 ..........[HIGH ROUTE 432: Walkway0-1-2, 20880-28000]....
y 516 ....FS2/3..C5(516)...............................
y 548 .A...C...E........................................
y 580 .AA1.CC1/3/5...AB1/H1..P0..........................
y 656 ===================656 floor===================  (Zones A/B + C low road)
      0    5k   10k   15k   20k   25k   30k   35k   40k   45k   50k  x
      ^spawn  ^CP0  ^CP1      ^bridge  ^rune ^CP2   ^climb  ^CP3 ^boss ^Gate
           (1320) (11500)  (13200) (24000)(29450) (31800) (43800)(45600)(50500)
```

Gaps on the 656 line (fall = respawn unless bridged): 3,400–3,520 (120);
5,200–5,340 (140); 7,600–7,720 (120); 13,000–13,400 (400, BridgeLong);
14,300–14,420 (120); 14,800–15,000 (200, BridgeShort); 16,200–17,400 (1,200, CC chain);
27,600–27,720 (120); 28,200–28,400 (200, P0/D1/D2); 30,800–31,000 (200, PlatPitC1).
Gaps on the climb: 38,400–38,600 (200, BridgePuzzle, hidden); 43,400–43,580 (180,
BridgeFinal). Pit visuals (`Pit*Dark`, 13 nodes) sit under every 656-line gap plus
C0 (30,900) and C1 (43,490).

## 7. Enemy placement — all 53 ordinary enemies + boss

Counts verified from `threshold.tscn` instance ids (match audit §5.6 exactly):
Swordsman (`enemy.tscn`) 24, Archer 12, Flyer 12, Shieldbearer 2, Duelist 3 = **53**;
Gate Hound 1. HP: swordsman 4, archer 2, flyer 3, shieldbearer 6, duelist 3
(`enemy.gd:20`, `archer.gd:26`, `flyer.gd:35`, `shieldbearer.tscn`/`duelist.tscn`
overrides). No swordsmen in the boss arena. All ordinary enemies are in group
`"enemy"` and reset to spawn on respawn; the boss is group `"boss"` only.

### Zone A (8 swordsmen, 4 archers, 2 flyers)

| Enemy | Pos (x, y) | Standing on |
|---|---|---|
| Enemy (generic swordsman) | (1,550, 560) | PlatformC (top 548; feet 12 px below top — spawns slightly inside the platform edge; patrol 1,300–1,800) |
| SwordsmanA3 | (2,300, 656) | Floor |
| SwordsmanA1 | (4,000, 656) | Floor |
| SwordsmanA4 | (4,800, 656) | Floor |
| SwordsmanA2 | (6,000, 656) | Floor |
| SwordsmanA5 | (7,000, 656) | Floor |
| SwordsmanA6 | (8,500, 656) | Floor |
| SwordsmanA7 | (10,800, 656) | Floor |
| ArcherA3 | (850, 458) | PlatformB |
| ArcherA4 | (3,120, 516) | PlatformFS2/FS3 |
| ArcherA2 | (9,660, 428) | PlatformAA3 |
| ArcherA | (9,790, 352) | LedgeA (ledge 9,690–9,890) |
| FlyerA1 | (4,500, 506) | Airborne (patrol) |
| FlyerA2 | (9,000, 506) | Airborne |

### Zone B (12 swordsmen, 7 archers, 2 flyers)

| Enemy | Pos (x, y) | Standing on |
|---|---|---|
| SwordsmanB6 | (12,500, 656) | Floor |
| SwordsmanB1 | (13,900, 656) | Floor |
| SwordsmanB7 | (16,000, 656) | Floor |
| SwordsmanB8 | (17,800, 656) | Floor |
| SwordsmanB2 | (18,500, 592) | **Placement quirk — see note below** |
| SwordsmanB9 | (19,500, 656) | Floor |
| SwordsmanB3 | (20,500, 656) | Floor |
| SwordsmanB4 | (21,900, 656) | Floor |
| SwordsmanB10 | (22,800, 656) | Floor |
| SwordsmanB11 | (25,200, 656) | Floor |
| SwordsmanB5 | (27,100, 656) | Floor |
| SwordsmanB12 | (23,800, 432) | Walkway1 (high route) |
| ArcherB5 | (16,940, 580) | PlatformCC3 |
| ArcherB1 | (19,200, 580) | LedgeB1 |
| ArcherB2 | (19,790, 352) | LedgeB2 |
| ArcherB4 | (20,560, 504) | PlatformH2 |
| ArcherB3 | (23,200, 432) | Walkway0/1 junction (high route) |
| ArcherB7 | (27,000, 432) | Walkway2 (high route) |
| ArcherB6 | (28,000, 576) | PlatformP0 |
| FlyerB1 | (19,000, 506) | Airborne |
| FlyerB2 | (28,700, 506) | Airborne |

**SwordsmanB2 placement quirk (flagged, not verified in-game):** spawn (18,500, 592)
sits 64 px *below* ShortcutBlock's top (528) and 64 px above the floor (656) — i.e.
his 48 px body (544–592) overlaps the block's vertical span (528–592) exactly at its
bottom edge, with patrol 18,300–18,700 inside the block's x-range (18,200–18,800).
Physics will resolve him either onto the block or onto the floor on spawn; either is
playable, but the intended perch is ambiguous. Do not build a vertical structure that
assumes he is on the block.

### Zone C (4 swordsmen, 1 archer, 8 flyers, 2 shieldbearers, 3 duelists)

| Enemy | Pos (x, y) | Standing on |
|---|---|---|
| SwordsmanC1 | (31,500, 656) | FloorC1 |
| SwordsmanC2 | (34,500, 656) | FloorC2 (low road) |
| SwordsmanC3 | (37,200, 130) | FloorC11 |
| SwordsmanC4 | (41,000, 130) | FloorC15 |
| ArcherC1 | (35,250, 130) | PlatCa |
| ShieldC1 | (33,500, 376) | FloorC6 |
| ShieldC2 | (41,600, 130) | FloorC15 |
| DuelistC1 | (35,900, 56) | FloorC8 (summit) |
| DuelistC2 | (39,800, 270) | FloorC14 |
| DuelistC3 | (42,250, 270) | FloorC17 |
| FlyerC1 | (30,550, 506) | Airborne (over the C0 pit) |
| FlyerC5 | (33,000, 506) | Airborne (over FloorC1) |
| FlyerC2 | (33,450, 226) | Airborne (over FloorC6) |
| FlyerC6 | (37,000, −20) | Airborne (high, over FloorC11/lore area) |
| FlyerC7 | (38,900, −20) | Airborne (high, over FloorC12) |
| FlyerC3 | (40,150, 120) | Airborne (over RampC2) |
| FlyerC8 | (41,500, −20) | Airborne (high, over FloorC15) |
| FlyerC4 | (42,550, 120) | Airborne (over RampC3) |

Elevated (not on the 656 floor): Zone A — ArcherA3/A4/A2/A + Enemy (platforms);
Zone B — ArcherB5/B1/B2/B4/B3/B7/B6, SwordsmanB12 (high route), SwordsmanB2 (?);
Zone C — all except C1/C2 + flyers. The densest elevated fighting is the Zone C
climb (ShieldC1 on C6, DuelistC1 on the summit, Archers on PlatCa).

### Boss

Gate Hound at (49,000, 130), child of BossArena, `arena_left = 45440`,
`arena_right = 51080`, `gold_reward = 100`, `auto_start = false`. HP 67 (see §12).
Phase sizes 1.0×/1.35×/1.75× → ~230 / ~310 / ~400 px tall. DORMANT until BossTrigger.

## 8. Hazards and puzzles — placement and mechanics

All hazard scripts add themselves to group `"resettable"` and implement
`reset_to_initial()`; see §11 for the reset list. Damage to the player always routes
through `player.take_hit()`, so dash i-frames, block and parry apply to every hazard.

| Type | Node | Pos (x, y) | Zone / route | Key numbers |
|---|---|---|---|---|
| TNT | TNT1 | (14,600, 656) | B low | Teaching barrel; no wall/enemy in range |
| TNT | TNT2 | (18,100, 656) | B low | Breaks DestructibleWallB (102.8 px ≤ 160) |
| TNT | TNT3 | (26,900, 656) | B low | Blast 120 px; SwordsmanB5 only in range at his left patrol edge (26,800 → 102.8 px) |
| TNT | TNTHigh | (21,500, 432) | B high | Breaks DestructibleWallHigh (102.8 px) |
| TNT | TNTCut | (35,530, 200) | C FloorC7 | Breaks WallCut (74 px) |
| TNT | TNTPuzzle | (38,040, 130) | C FloorC11 | Breaks WallPuzzle (112.6 px) |
| Destructible wall | DestructibleWallB | (18,200, 656) | B low | 64×368 tall; TNT only |
| Destructible wall | DestructibleWallHigh | (21,600, 432) | B high | 64×240 tall; TNT only |
| Destructible wall | WallCut | (35,600, 200) | C FloorC7 | 64×64; blocks the low walk along FloorC7 |
| Destructible wall | WallPuzzle | (38,150, 130) | C FloorC11 | 64×64; blocks the switch-puzzle room |
| Collapsing bridge | BridgeLong | (13,200, 656) | B | 9 planks × 55 px, spans the 400 px void; 0.8 s warning (crack 0.3 + shake 0.5) per plank, only when stood on |
| Collapsing bridge | BridgeShort | (14,900, 656) | B | 5 planks × 55 px, spans 200 px |
| Collapsing bridge | BridgeFinal | (43,490, 130) | C | 3 planks × 55 px, spans the 180 px Final Leap |
| Boulder | BoulderC1 | (34,900, 200) | C RampC1 | Rolls **left** (`roll_direction = -1.0`), start 80 → max 520 px/s; dmg 1 player / 2 enemy; trigger zone 100×140 at offset (−120, −40) — fires when the player approaches from the left; rolls left down RampC1 onto FloorC6. **Correction to the audit:** the audit says it rolls "toward SwordsmanC2 (34,500, 656)" — that is not supported by the geometry: C2 stands on FloorC2, ~280 px *below* the boulder's path (RampC1/FloorC6, tops ~195–376). The boulder's path leads toward the C4/C5/PlatC1 staircase and FloorC1 (SwordsmanC1's area), not C2. |
| Boulder | BoulderC2 | (40,800, 126) | C RampC2 | Same; rolls left down RampC2 |
| Boulder | BoulderC3 | (43,200, 126) | C RampC3 | Same; rolls left down RampC3 |
| Spike trap | SpikeTrapB | (21,200, 656) | B low | Plate 32×16; 0.4 s delay, dmg 1, up 1.0 s, rearm 0.5 s (repeating) |
| Spike trap | SpikeTrapHigh | (24,600, 432) | B high | Same |
| Spike trap | SpikeC | (41,200, 130) | C FloorC15 | Same |
| Stalactite | StalactiteB | (15,600, 462) | B | Hangs from StalactiteBeam (15,400–15,800, top 438); crack 0.5 s, falls with g 980, `floor_y = 656`, dmg 1 (player only) |
| Stalactite | StalactiteHigh | (25,000, 268) | B high | Hangs from StalactiteBeamHigh (24,800–25,200, top 244); `floor_y = 432` |
| Switch | SwitchB | (25,800, 656) | B low | → PortcullisB (26,100), open 3.0 s; 300 px run ≈ 1.6 s at run speed |
| Switch | SwitchHigh | (26,200, 432) | B high | → PortcullisHigh (26,500), open 3.0 s |
| Switch | SwitchPuzzle | (38,300, 130) | C | **No `portcullis_path`** — `hit` signal wired in `threshold.tscn` to `BridgePuzzle.show` + enable collision |
| Portcullis | PortcullisB | (26,100, 656) | B low | 64×222 tall; timed 3.0 s; cannot close on the player (ClearArea re-check 0.5 s) |
| Portcullis | PortcullisHigh | (26,500, 432) | B high | 64×252 tall; timed 3.0 s |
| Portcullis | PortcullisArena | (45,400, 130) | Arena | Starts open; closes on BossTrigger; opens permanently on victory/reset |
| Rune puzzle | RunePuzzle | (24,000, 656) | B low | Door 64×128 at origin; runes at x 23,740 / 23,820 / 23,900 / 23,960 (y 632); mural above door at (24,000, 480); **correct_order = [2, 0, 3, 1], torch_count = 3** (worn slot 2; missing rune index 3); 3 lit torches at x 23,480 / 23,580 / 23,660 (y 608). Wrong hit resets all runes; solve opens the door (slides +128 px, 0.8 s). |
| HP upgrade | HealthUpgrade | (22,700, 400) | B high, secret room | Golden heart; max HP 5 → 6 + refill; permanent; room between SecretWallL/R on Walkway0 |
| Lore item | LoreHilt + LoreLabel | (36,650, 200) | C lore alcove | Broken sword hilt (reuses sword texture); label always visible (no trigger): "A broken sword hilt. The blade is snapped clean. / Someone carried this a long time." No health refill in the passage (design-doc gap, still true). |
| Gold | — | — | — | +1 per enemy kill (53 max = 53 gold); +100 from the boss chest only (spawns at boss x + 70, clamped 45,540–50,980, on boss death). No gold pickups placed in the level. Max obtainable 153. Gold persists across deaths. |

## 9. Checkpoints — all 4

| Node | Position | Respawn point (= pos + (0,−16)) | Zone | Notes |
|---|---|---|---|---|
| Checkpoint (unnamed) | (1,320, 600) | (1,320, 584) | A start | Floor top 656; portal centre 584 |
| Checkpoint1 | (11,500, 600) | (11,500, 584) | A end | |
| Checkpoint2 | (29,450, 600) | (29,450, 584) | B end | |
| Checkpoint3 | (43,800, 74) | (43,800, 58) | C end / arena approach | On FloorC19 (top 130); respawn 58 |

All use `checkpoint.gd`; 32×96 trigger shape; portal 64×128 (code-generated texture,
scale 2×). Activation is one-shot and **never resets**. Respawn safety: Checkpoint 3
respawn (43,800, 58) is 800 px before BossTrigger (45,600) and 600 px before the arena
gate (45,400) — the player respawns outside the arena, which is what lets
`boss_arena.gd` detect a mid-fight respawn (alive + x < 45,400) and reset the fight.
**Known defect (still true, §12):** `_respawn()` flares the *first* checkpoint in the
group (the start one at 1,320), not the respawn checkpoint.

## 10. Collision overview

- Player: standing 32×48, crouching 32×28 (`player.tscn`). Enemies: swordsman/archer
  32×48, flyer 32×32, boss body 200×110 at (0,−55) + hurtbox 435×240.
- Platform height: **24 px** (`RectangleShape2D_platform` 200×24) — the standard
  platform; floors are 64 px tall. The **108 px platform** is the Zone A tutorial
  step (floor 656 → PlatformA top 548); the audit's §3.14 test-level 108 px platform
  is the same height class.
- **Head-clearance pinch points (measured):**
  1. AA/AB/H chains: consecutive platforms overlap 40–70 px horizontally with 76 px
     vertical steps → upper platform bottom to lower platform top = **52 px** against
     a 48 px player = **4 px headroom** while standing under the overlap. Jumping
     straight up from under an overlap bonks the head (audit §7.7, still true —
     geometry unchanged). The CC chain does NOT have this problem (120–160 px gaps,
     no overlap).
  2. CollapsedStair ceiling (37,900–38,600): 64 px clearance, **16 px headroom**;
     no jumping possible in that stretch (see §5.3.1).
  3. Secret room walls (22,568–22,632 / 22,968–23,032, 64 px tall on Walkway0):
     jumpable (93.5 px jump > 64 px), not a block.
  4. SecretWallL/R and HiddenWallL/R tops are flush with their path tops — they
     never block walking at path level; they are walls *below* the path edge
     (alcove/room sides).
  5. World-space labels (HP/Vessel/parry) clip through platforms when the player
     jumps under them (audit §12 #6, still true).
- **Tight jumps (single-jump margin < 10 px):** floor → PlatformA (+108 px, *needs*
  double jump); A→B, C→D (+90 px, 3.5 px margin); LedgeA → FloorZ4 (230 px gap +
  304 px drop — needs run momentum; walk-off lands on FloorZ3, safe); LedgeB2 → H1
  (410 px gap, 228 px drop — edge of double-jump + dash reach, not intended);
  FloorC10 → FloorC11 exit (+80 px, 13.5 px margin, via HiddenWallR top).
- **Stuck risks:** none found in geometry — every platform chain has a drop-back to
  a floor below; the only dead ends are the Zone C low road (36,000, death pit) and
  the arena (sealed by design). The rune door, portcullises and destructible walls
  all have their real open/break mechanics and reset on respawn.
- **Fall line:** y > 900 → respawn. Pit bottoms: pit visuals sit at y ~704–888; the
  kill line is below all walkable surfaces, so any fall into a pit respawns.

## 11. Reset system (what the redesign must not break)

Central reset in `player.gd` `_respawn()` (lines ~1290–1360 in the live file; audit
cites ~1136–1205 for the older file — line numbers shifted, function identical in
structure). On death (0.8 s timer) or fall (y > 900):

1. Health = max_health; state cleared; position = last checkpoint; 1.0 s i-frames;
   transformation reverted.
2. Enemies: group `"enemy"` → `reset_to_spawn()` (boss skipped — has `reset_fight`).
3. Level: group `"resettable"` → `reset_to_initial()` — **32 nodes**: TNT 6,
   destructible walls 4, collapsing bridges 3, boulders 3, spike traps 3, stalactites 2,
   switches 3, portcullises 3, rune puzzle 1, runes 4. (Count re-verified from the
   live scene: 28 instances + 4 runes = 32.)
4. Leftovers: group `"hazard_leftover"` → freed (eggs, puddles, projectiles, waves).
5. Boss/arena: `boss_arena.gd` polls — alive + x < 45,400 mid-fight → `reset_fight()`
   + portcullis opens permanently. Victory latches (`boss_defeated`) and is never reset.

**NOT reset (verified):** activated checkpoints, gold, HP upgrade (max 6), Gate glow,
opened chest, boss victory.
**Known exception — BridgePuzzle (confirmed still true):** `BridgePuzzle` (38,500, 142)
is a plain `StaticBody2D` with **no script, no group** (`threshold.tscn:3481–3490`),
`visible = false`, collision disabled. Revealed only by the two scene connections
from `SwitchPuzzle`'s `hit` signal (`threshold.tscn:3733–3734`). On respawn,
`SwitchPuzzle` resets but **nothing re-hides BridgePuzzle or re-disables its
collision** — once revealed it stays revealed forever. This is the only
resettable-adjacent object with no reset path, and it contradicts the "every puzzle
resets" principle. Any redesign that moves/replaces the TNT+Switch puzzle must
decide explicitly whether the bridge stays permanently revealed or gains a reset.
**Related:** rune door re-closes on respawn (reset), so "permanent" in the design doc
is only true within one life; the egg-burst-on-respawn-frame race (puddle added after
the leftover sweep) is still present in code (`egg.gd` deferred add_child).

## 12. Live-repo-vs-audit reconciliation (every difference that matters)

Audit baseline: HEAD `f5135db`, 224 .ctex, `threshold.tscn` 3,682 lines / 685 nodes.
Live: HEAD `d0ee457` (two commits later: `23a9bda` + `d0ee457`), 226 .ctex,
`threshold.tscn` 3,734 lines / 693 nodes. Verified by diffing the live file against
the `f5135db` file fetched from the GitHub API (8 hunks, all attributable to the two
fix batches) and by reading the live scripts.

### 12.1 Changes from the 8-issue fix batch (`23a9bda`) — all confirmed in live code

| # | Audit said (f5135db) | Live (d0ee457) | Evidence |
|---|---|---|---|
| 1 | Boss HP 200 | **HP 67** | `gate_hound.gd:64` `@export var max_health := 67  # was 200; user fix 2026-12-08: 1/3 HP (200/3 ~= 66.67)` |
| 2 | Boss damage: bite/claw/howl/tail 2, slam 3, slam-wave 2 | **All 1** | `gate_hound.gd:83–88` `BITE/CLAW/HOWL/TAIL/SLAM/SLAM_WAVE_DAMAGE := 1`; `dark_wave.gd:28` `damage := 1` (informational; boss routes real damage) |
| 3 | Phase floors 132 / 66 HP | **44 / 22 HP** (ratios unchanged [0.66, 0.33]) | `gate_hound.gd:117` `PHASE_FLOORS = [0.66, 0.33, 0.0]`; `gate_hound.gd:998` `floor_hp = int(max_health × PHASE_FLOORS[phase_idx])` → 44/22 |
| 4 | Camera zoom 1.0 / 0.9 / 0.8 absolute; Y clamp −60..360; Moon (380, −230) | **Base zoom 1.5; phase zooms 1.5 / 1.35 / 1.2 base-relative; Y clamp zoom-relative (−180..480 at 1.5); Moon (260, −160)** | `camera.gd:29` `base_zoom = 1.5`; `camera.gd:77` clamp; `gate_hound.gd:1042–1049` base-relative zoom; `threshold.tscn` Moon node |
| 5 | No jump/coyote/dash buffering; reversal slides 11 px | **Jump buffer 0.12 s, coyote 0.10 s, dash buffer 0.12 s; turn_acceleration 4200** | `player.gd:82–85`; `_try_jump()` called from normal movement, dash end and spin end |
| 6 | Spin shows giant straight sword (sword_area ×2.2 stretches the 40 px katana to 88 px) | **Sword visual hidden during spin** | `player.gd:1115` `sword_visual.visible = false` in `_start_spin()` (+ explanatory comment); spin hitbox/timing/damage unchanged |
| 7 | Enemy GUARD triggers on player swings (enemies crouch) | **GUARD dormant** — the `is_attacking()` guard branch was removed; `guard_chance` export kept only so variant scenes load | `enemy.gd:31–35` (header comment), `enemy.gd:355–360` (removal note); thrust/in-range attacks now require player grounded + vertical ≤ 80 px (`enemy.gd:371, 384`) |
| 8 | HUD says "Dodge Shift" / "Transform F: Arash" | **Still says both** (unchanged) | `threshold.tscn:1603` ControlsLabel text (verbatim) — audit §12 #3/#4 still open |

### 12.2 Changes from the 3-issue fix batch (`d0ee457`) — all confirmed

| # | Audit said (f5135db) | Live (d0ee457) | Evidence |
|---|---|---|---|
| 9 | Boss head clips viewport / health bar in Phase 3 | **Per-phase camera Y offsets** `[-84, -147, -230]` frame the boss below the bar | `gate_hound.gd:113` `PHASE_CAM_Y_OFFSET`; `camera.gd:38` `boss_frame_y_offset`; `gate_hound.gd:1221` applies it |
| 10 | Background glued to screen (all `motion_scale.y = 0`); road floats above town on elevated paths | **`parallax_vertical.gd` exists and tracks grounded height** | `scripts/levels/parallax_vertical.gd` (103 lines), attached to ParallaxBackground; shifts 5 landscape layers by `motion_offset.y`; Sky/Clouds never shift; see §4 |
| 11 | 4 gates jump-over-able (headers were the fix) | **Headers removed; gates themselves taller** (per-instance overrides; shared scenes untouched) | `threshold.tscn` diff vs f5135db: 4 new collision sub-resources + 4 Visual overrides (see §5.5); new textures `assets/sprites/hazards/portcullis_tall.png` (64×252) and `cracked_wall_tall.png` (64×368) |
| 12 | 224 .ctex / 224 PNGs | **226 .ctex / 226 PNGs** (+2 gate textures) | `.godot/imported/` count 226; GitHub tree at `d0ee457` counts 226 PNGs; `play.ps1:18` `$ExpectedCtex = 226`; `hud.gd:29` warning text reads 226 |

### 12.3 Audit claims re-verified as STILL TRUE (spot-checked, not assumed)

- Enemy counts/positions by zone (24/12/12/2/3 = 53) — re-counted from the live
  scene; identical to audit §5.6, including SwordsmanB2 at (18,500, 592).
- Rune puzzle order [2,0,3,1], torch_count 3 — `threshold.tscn` RunePuzzle overrides
  (`correct_order = Array[int]([2, 0, 3, 1])`, `torch_count = 3`).
- Wrong-portal-flare defect — **still true**: `player.gd:1441`
  `get_tree().get_first_node_in_group("checkpoint")` flares the start checkpoint.
- BridgePuzzle reset exception — **still true** (see §11).
- Movement values walk 90 / run 190 / jump −420 / gravity 980 / dash 420 px/s 0.18 s /
  single ~93.5 px / double ~187 px — re-read from `player.gd` + `project.godot` (§3).
- Combo-window export dead (0.45 never read; real 0.5 hardcoded) — `player.gd:1038`.
- Heavy knockback 2× (320 vs 160), spin knockback 160 — header comments still wrong.
- `player.gd:43` header comment still says "boss 24" (stale; live boss HP 67).
- Boulder "crush outright" claim still false (dmg 2 vs swordsman HP 4).
- Arash **not gated** in Chapter 1 — **still true**: `transformation.gd:34`
  unconditionally appends Arash in `_ready()`; `player.gd:548–549` F handler hardcodes
  `get_identity("arash")` → `transform_to(arash)`. No `unlock_identity()` exists.
  Do not change (pending user decision).
- Lore label always visible; no health refill in the hidden passage; Night Town
  licence gap (no licence file for the background layers) — unchanged, not re-checked
  beyond the audit's file listing.
- `threshold.tscn` node count: audit's 685 was the f5135db count; live is **693** —
  the +8 are exactly the 4 tall-gate CollisionShape2D + 4 Visual override blocks
  (diff-verified against the f5135db file from GitHub). No node was added, removed,
  or renamed; the 489 unique node names are identical between f5135db and live.
- Pit*Dark count is **13** (audit §11.4 resolved this; live file confirms 13).
- Resettable count is **32** (28 instances + 4 runes) — re-counted from the live scene.

### 12.4 Audit items that are now OUTDATED for reasons outside the code

- Audit §12 #1 (game does not launch on the user's PC): MEMORY.md now records the
  launch issue as **appears resolved — user playtested 2026-12-08** (two fix batches
  landed after the audit). Not independently verified by this worker (no PC access);
  treat as user-reported, not code-verified.
- Audit §6.10 fight durations (bot 169 s / 230 s at HP 200) are **stale by scaling**:
  at HP 67 the fight is ~1/3 as long by the same bot's DPS; no new bot run exists.
  Do not quote 169/230 s as current.
- The audit's "verified HEAD f5135db" is stale; live HEAD is `d0ee457`.

## 13. Risks and dependencies for the redesign

1. **Do not touch `threshold.tscn` until the topology proposal is approved** (brief
   gate). This file is the map, not the build.
2. **Camera vertical range:** the camera follows ±600 px of vertical travel with a
   480 px-tall view at zoom 1.5. New vertical structures (ladders, shafts, rooftop
   routes) must keep the player's *grounded* height within the range
   `parallax_vertical.gd` has been verified against, or the background tracking must
   be re-verified at the new heights. The camera Y clamp (−180..480 at zoom 1.5)
   means a climb higher than FloorC8 (top 56) will pin the camera at its top clamp
   while the player keeps rising — the top of any new shaft needs a clamp check.
3. **Parallax floor tracking:** `parallax_vertical.gd` keys off the player's grounded
   height. Ladders/chains/ropes where the player is *not* on a floor for long
   stretches will freeze the background at the last ground height (by design). If a
   shaft is tall, the town horizon will sit noticeably wrong for its duration unless
   the script is extended — flag any shaft taller than ~200 px for a re-check.
4. **Reset system:** every new hazard/puzzle/bridge must join group `"resettable"`
   and implement `reset_to_initial()`, or it becomes a second BridgePuzzle exception.
   The BridgePuzzle exception itself must be decided explicitly (keep permanent vs
   add a reset) before the Zone C puzzle area is redesigned.
5. **Rune puzzle order [2,0,3,1]** and the 3-torch clue are load-bearing: the mural,
   the worn slot, and the torch count must stay consistent if the rune room moves.
   The door's high-route bypass (walkway over the door) must be preserved or
   deliberately replaced.
6. **High route over the rune door / PortcullisB** is the intended alternate route:
   any vertical rework in x 20,000–28,000 must keep a way over (or through) the
   rune door and PortcullisB, and must keep the secret room + HP heart reachable
   (the heart is the chapter's only max-HP upgrade; it is permanent and survives
   respawn).
7. **DwallB CC-chain route is sealed** (tall wall, top 288). Do not re-open it
   accidentally with a new platform near x 18,200 at y ~300–500.
8. **Tight jumps are load-bearing:** the 108 px tutorial step needs double jump; the
   90 px chain steps have 3.5 px margin. New platforms that copy the 76 px staircase
   rhythm (AA/AB/H/CC chains) are safe; new rises of 90+ px need double jump by
   design, and rises above 93.5 px with no double-jump access strand the player.
9. **Headroom:** the AA/AB/H 4 px headroom overlaps and the CollapsedStair 16 px
   ceiling are existing pinch points. New stacked platforms must not copy the
   overlap pattern without checking the 48 px player height (upper bottom − lower
   top ≥ 52 px is the current worst case — do not go below it).
10. **Boss arena is sacrosanct in scope:** arena bounds 45,440–51,080, trigger at
    45,600, gate at 45,400, side platforms at 46,400–46,600 / 49,400–49,600 (tops 54).
    The fight's camera framing offsets (−84/−147/−230) and phase zooms assume the
    arena floor stays at top 130 and the boss stays ~230–400 px tall. Do not move
    the arena floor or the side platforms without re-verifying boss framing.
11. **Zone C low-road dead end (36,000):** if the redesign gives the low road a
    purpose, it needs either an exit or a clear telegraph that it ends; today it is
    a death pit with no warning. Conversely, do not assume the low road is the main
    route — the climb is the only way up.
12. **Boulders roll left down ramps** (trigger on the player's approach from the
    left). Any new ramp with a boulder must keep the trigger on the approach side
    and the roll direction toward the player; boulders do not break walls.
13. **Enemy placement density:** Zone C's climb is the densest elevated fighting
    (shield/duelist/archer on C6/summit/PlatCa). Moving platforms moves their perches;
    archers are placed on specific ledges (ledge_left/right bounds) and flyers patrol
    fixed bands — re-place deliberately, don't let them float.
14. **SwordsmanB2 spawn quirk** (18,500, 592 — overlapping ShortcutBlock): verify
    in-game which surface he ends up on before building anything that assumes it.
15. **No TileMap:** the level was never built on a grid (35 of 36 platforms off-grid,
    24 px platform height not tile-representable). The redesign stays with
    StaticBody2D nodes, per the audit recommendation.
16. **Arash gating:** pending user decision. The redesign must not assume the
    transformation is gated or ungated — Arash's bolt (520 px/s, range 600) and
    speed 240 change reachable distances if the player transforms mid-level. Note
    it as an open variable for route validation, not as a design input.
17. **Texture budget:** 226 .ctex. New art adds to it; `play.ps1` / `hud.gd` counts
    must be updated with any addition (they currently read 226).
18. **Dressing is visual-only:** ~290 Sprite2D dressing nodes + 74 torch flames +
    23 banners + 5 drift nodes carry no collision. New dressing must likewise not
    become collision; conversely, do not delete dressing nodes when moving geometry
    unless the design calls for it (Batch 5 density: Zone B 1/318 px, Zone C 1/271 px
    by the roadmap's prop count).

## 14. Method note

- `threshold.tscn` was parsed in full by script (693 `[node]` blocks; every
  StaticBody2D extent computed from its CollisionShape2D sub-resource; every instance
  position/override tabulated) and spot-read raw (Zone C climb lines 3200–3340,
  gate overrides, connections). Ramp surface heights are computed from rotation
  (RampC1 −0.1931 rad over 960 px ≈ 184 px rise; RampC2/C3 −0.1543 rad ≈ 148 px rise)
  and cross-checked against the adjoining floor tops (±5 px).
- Jump heights are analytic (discrete 60 fps integration), not re-measured in-game;
  the audit's derivation reproduces the previously reported 93.5/187.1 px.
- Fight durations, feel judgements (archer aim readability, feint readability,
  dash_back_1 cape coverage), and the PC launch state were **not** re-verified by
  this worker — they need the user's playtest or a live run.
- No gameplay file was modified. No Godot run was performed. Backup is at
  `files/backups/redesign-stage0-2026-12-09/` (591 files, 1,781,490 bytes).
