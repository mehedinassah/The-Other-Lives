# Stage 1 — Vertical Traversal Prototype: Test Log

Date: 2026-12-09. Worker B. Project HEAD `d0ee457` + Stage 1 work (not pushed;
the coordinator owns the push).

How it was run: `xvfb-run -a godot --path . -s
files/verification-vertical-prototype/test_vertical.gd` from
`godot-project/`. The harness loads `scenes/levels/test_vertical.tscn`, drives
REAL inputs as physical `InputEventKey` presses (W/Up/Space are distinguished —
the climb entry reads the physical key), teleports the player between setups,
and logs pass/fail + screenshots. Full machine log:
`files/verification-vertical-prototype/test_vertical_log.txt` (overwritten each
run; the numbers below are from run 11, the final run).

**Final result: 22/22 checks passed**, three consecutive clean runs
(runs 9, 10, 11). Earlier runs failed 7, 5, 2 and 1 checks respectively; every
failure was diagnosed and fixed — see "Bugs found and fixed" below. Two of the
early failures were real prototype defects (platform headroom, jump-off input
edge); the rest were harness measurement/setup bugs.

## What was built

### Reusable climbing system

- `scripts/traversal/climbable.gd` (+ `.uid`) and
  `scenes/traversal/climbable.tscn` — `class_name Climbable`, extends Area2D.
  The node sits at the CENTRE of the climbable; exports define everything:
  `climb_type` (LADDER / CHAIN), `climb_length`, `climb_width`,
  `climb_speed`, `top_dismount_offset`, `bottom_dismount_offset`,
  `sway_amount_deg`, `sway_speed`, colours. Collision shape and visuals are
  built in `_ready()` from the exports, so a level instance only sets numbers.
  `top_y()` / `bottom_y()` / `dismount_top_position()` /
  `dismount_bottom_position()` are the player's interface. The node registers
  the player on body enter/exit (`register_climbable` /
  `unregister_climbable`). It is in group `resettable` with a no-op
  `reset_to_initial()` — no breakable state yet, but a future breakable chain
  resets through the same group the player respawn already iterates.
- Ladder vs chain: a ladder is rigid (two code-drawn rails + a rung every
  16px, Church Pack wood browns, no sway). A chain is a vertical stack of the
  existing `assets/environments/threshold/architecture/haunted_chain.png`
  links (16x16, drawn at 1.5x so they overlap into one continuous run, cold
  steel tint, first link larger as the anchor ring) whose visual container
  sways ±3° around the TOP anchor at 1.2 rad/s. The collision area never
  moves, so the sway is visual only and can never push the player into a
  wall. No new textures were created.
- `scripts/traversal/drop_through_platform.gd` (+ `.uid`) and
  `scenes/traversal/drop_through_platform.tscn` — `class_name
  DropThroughPlatform`, extends StaticBody2D. One-way collision (Godot
  built-in): the player jumps up through it and lands on it. `drop_through()`
  disables the shape until the player's feet are 64px below the platform top
  (the whole 48px player is past the 16px platform), so re-enabling can never
  catch the player inside the shape. `is_player_on_top()` reads a thin
  detector Area2D above the platform. In groups `drop_through_platform` and
  `resettable`; `reset_to_initial()` re-enables the shape.

### Player integration (`scripts/player/player.gd`, minimal, all commented "Stage 1")

Backup: `files/backups/redesign-stage0-2026-12-09/player.gd.pre-climb`.
Diff vs backup: +203/−6 lines; the 6 changed lines are guards that add
`and not is_climbing` (transform, crouch, block, spin, dash-buffer) plus the
`if is_climbing:` branch in the movement chain. No physics values changed.

- State: `is_climbing`, `_climbable`, `_nearby_climbables`,
  `_climb_moving`, `_space_was_pressed`.
- `_process_climbing(delta)`: gravity off (velocity zeroed, position moved
  directly), X snaps to the climbable at 600 px/s, Y clamped to
  `[top_y, bottom_y]`. Releasing Up/Down hangs the player still.
- Entry: W/Up while overlapping a Climbable starts climbing; Space always
  jumps. Down (crouch) while standing at the TOP of a Climbable starts a
  descent instead of crouching. Air-grab: jumping up to a climbable and
  pressing W while below its top grabs it.
- Jump-off: Space mid-climb exits with a normal jump (`jump_velocity`,
  `_jumps_used = 1`, horizontal velocity = input × 120). Uses the Space key's
  OWN edge (`_space_was_pressed`, updated every frame), NOT
  `is_action_just_pressed("jump")` — see "Bugs found and fixed".
- Dismounts: pressing Up at the top teleports the player to
  `dismount_top_position()` (feet exactly on the upper floor); pressing Down
  at the bottom teleports to `dismount_bottom_position()`. Both clear the
  jump buffer, so the Up press that triggered the dismount cannot cause a hop
  on arrival.
- Disabled while climbing: dash, attack, spin, block, transform, crouch.
  Why: dash would fight the climb snap and could carry the player through
  geometry; attack/spin need the sword hitbox and a grounded/airborne state
  the climb does not have; block needs facing + a floor; transform swaps the
  whole moveset mid-climb; crouch would swap the collision shape while the
  player is clamped to the climbable. Damage, knockback, death and respawn
  still work: `take_hit()` exits the climb BEFORE applying damage/knockback,
  and `_die()` / `_respawn()` clear the climbing state.
- Drop-through hook: Down + Jump while standing on a drop-through platform
  calls `drop_through()` and eats the jump buffer, so no jump follows.

### Controls (as shown in the in-scene instructions, CanvasLayer so always readable)

- Move A/D. Jump: Space (always jumps). W / Up: jump, or CLIMB near a ladder
  or chain. Climb: W/Up to grab, W/Up up, S/Down down, Space = jump off
  mid-climb. Descend: S/Down at the TOP of a ladder/chain to climb down.
  Drop-through: S + Space on the pale platform. Combat / dash / block /
  crouch unchanged.
- **Up/jump conflict resolution:** W, Up and Space share the `jump` action,
  so the PHYSICAL key decides — W or Up while overlapping a Climbable climbs,
  Space always jumps. Tested: T10c (W jumps away from ladders), T1a/T1c
  (W climbs next to a ladder/chain), T2 (Space jumps off mid-climb).

### Prototype scene (`scenes/levels/test_vertical.tscn`, NEW — `threshold.tscn` untouched)

Level 1600px wide, camera `level_width = 1600`, base_zoom 1.5. All Y are feet
positions (floor tops).

| Element | Position |
|---|---|
| Player spawn | (120, 400), ground floor |
| Ground floor | top y=400; A x 0–560, B x 760–1600 (pit gap 560–760) |
| Pit (lower floor) | floor top y=560, x 540–840; walls x 544–560 and 760–776, y 432–592 |
| Upper floor (elevated) | top y=224, x 984–1600 |
| Ladder (Climbable, type LADDER) | (960, 300), length 200, top 200, bottom 400, speed 120, top dismount (1008, 224) |
| Chain (Climbable, type CHAIN) | (740, 468), length 184, top 376, bottom 560, speed 110, sway 3° @ 1.2, top dismount (788, 400) |
| Drop-through platform | (850, 328), width 180, top surface y=320, pale stone |
| Spike trap (existing scene/script) | (400, 400) |
| Checkpoint (existing script + church_column.png) | (220, 344), respawn (220, 328) |
| Enemy above | Basic Swordsman at (1250, 224), patrol 1000–1500 |
| Enemy below | Basic Swordsman at (780, 560), patrol 600–820 |
| Labels | Instructions (CanvasLayer, always on screen); LADDER / CHAIN / PIT / DROP-THROUGH (S+Space) / UPPER FLOOR world labels |

Route notes (verified by the tests): ground → upper floor by ladder, or by
single jump to the platform (400→320, 80px) then double jump right onto the
upper floor (320→224). Ground → pit by falling in (gap 560–760); pit → ground
by the chain, or by double jump out (160px rise vs 187px double jump).
The upper floor is NOT reachable by a double jump from the ground: its 64px
slab blocks the jump from below (64px headroom) and its left edge blocks a
ground double jump — the ladder and the platform are the routes by design.

## Test results (run 11; 22/22)

| # | Test | Result | Evidence |
|---|---|---|---|
| 1a | Climb ladder up | PASS | 400→224 in 108 frames, dismounted at (1008, 224). Shot `01-ladder-top.png` |
| 1b | Climb ladder down | PASS | 224→400, dismounted at (966, 400). Shot `02-ladder-bottom.png` |
| 1c | Climb chain up | PASS | 560→400 in 110 frames, dismounted at (788, 400). Shot `03-chain-top.png` |
| 1d | Climb chain down | PASS | 400→560, dismounted at (740, 560). Shot `04-chain-bottom.png` |
| 2 | Dismount top/bottom + jump off mid-climb | PASS | Top dismounts land on the upper/ground floor (1a/1c); bottom dismounts land on the ground/pit floor (1b/1d). Jump-off: Space at (960, 327) mid-ladder, vel (0, −420), landed back on ground at (960, 400). Shot `05-jumpoff.png` |
| 3 | Stop mid-climb (release Up/Down) | PASS | Held y=320.0 for 30 frames with no input, drift 0.0px, still climbing. Shot `06-hang-still.png` |
| 4a | Single jump onto drop-through platform | PASS | Landed on platform y=320, apex rise 94.3px (single jump). |
| 4b | Double jump onto elevated floor | PASS | Double-jumped from the platform (320) right onto the upper floor (224), apex rise 186.5px. Shot `08-upper-floor.png` |
| 5a | Drop through platform (S+Space) | PASS | Dropped through, landed on ground at (850, 400). Shot `09-drop-through.png` |
| 5b | Deliberate drop into pit + get back up | PASS | Fell in at (660, 560), walked to the chain, climbed out to (788, 400). No softlock. Shot `10-pit-escape.png` |
| 6 | Combat near ladder, climb after | PASS | Enemy hp 4→1 in 6 swings next to the ladder; player then descended the ladder and climbed back up, ending on the upper floor at (1008, 224). Shot `11-combat-ladder.png` |
| 7a | Damage while climbing (scripted) | PASS | `take_damage(1)` mid-ladder: hp 5→4, `climbing_off=true`, knockback vel (220, 0); player landed and climbed again immediately. Shot `12-hit-climbing.png` |
| 7b | Damage while climbing (organic) | PASS | Pit enemy's strike landed mid-climb (hp 5→3, overhead dmg 2) and knocked the player off the chain. Shot `13-organic-climb-hit.png` |
| 8 | Death + respawn at checkpoint | PASS | Checkpoint activated (spawn (220, 328)); died on spikes with hp 1; respawned at (220, 328) with hp 5; climbed the ladder again. Shot `14-respawn.png` |
| 9 | Camera while climbing | PASS | Mid-climb (player y=258): camera y=258.1, zoom 1.50, view 18.1–498.1 — shows both the upper floor (224) and the ground (400). Shot `15-camera-climb.png` |
| 10a | Regression: single jump | PASS | Apex rise 93.6px (expected ~93.5) |
| 10b | Regression: double jump | PASS | Apex rise 186.9px (expected ~187) |
| 10c | Regression: W still jumps away from ladders | PASS | W at x=300 (no climbable): left the ground, vel.y=−289 |
| 10d | Regression: dash | PASS | Dash seen, x moved +106px in 34 frames (holding D) |
| 10e | Regression: crouch | PASS | `is_crouching=true` while holding S |
| 10f | Regression: block | PASS | `is_blocking=true` while holding L |
| 10g | Regression: attack | PASS | `is_attacking=true` 10 frames after J |

Screenshots (all in `files/verification-vertical-prototype/`):
`00-overview.png`, `01-ladder-top.png`, `02-ladder-bottom.png`,
`03-chain-top.png`, `04-chain-bottom.png`, `05-jumpoff.png`,
`06-hang-still.png`, `08-upper-floor.png`, `09-drop-through.png`,
`10-pit-escape.png`, `11-combat-ladder.png`, `12-hit-climbing.png`,
`13-organic-climb-hit.png`, `14-respawn.png`, `15-camera-climb.png`.
(`13-organic-no-hit.png` is from run 3, when the enemy's strike missed; kept
for the record.)

## Bugs found and fixed

1. **Drop-through platform under the upper floor (REAL level defect, run 1).**
   The platform first sat at (1190, 312), directly under the upper floor
   (slab 224–288) — only 24px of headroom, so a standing player clipped the
   slab and a jump bonked at 64px rise; T4a/T4b failed. Fixed by moving the
   platform to (850, 328) — top surface y=320, clear of the floor above it,
   80px above the ground (single jump) and 96px below the upper floor
   (double jump). Also found in the same pass: the platform node's Y is its
   CENTRE, so the top surface is 8px above the node (thickness 16); the
   first placement put the player inside the slab.
2. **Jump-off silently failed when W was held (REAL input defect, run 3).**
   W, Up and Space share the `jump` action. A player HOLDING W to climb gets
   no `is_action_just_pressed("jump")` when they press Space (the action
   never transitions), so the Space jump-off did nothing. Fixed in
   `player.gd`: the jump-off now uses the Space key's own edge
   (`_space_was_pressed`, tracked every frame at the end of
   `_physics_process`, reset on death/respawn). Verified by the diagnostic
   harness `diag_jumpoff.gd` (jump-off fires, vel (0, −420)) and by T2
   passing in runs 6, 7, 9, 10, 11.
3. **Dismount hop (REAL, found while fixing 2).** The Up press that triggers
   a top dismount also sets the jump buffer, so the player hopped on arrival.
   Fixed: `_dismount_top()` / `_dismount_bottom()` clear the jump buffer.
4. **Harness: min_y sampled before the teleport (runs 1–2).** `min_y` was
   reset at phase start but the player's old position (e.g. mid-ladder y=322)
   was recorded before the teleport ran, inflating/deflating apex rises
   (T10a read 144px, T4a 78px). Fixed: reset `min_y` at the jump tap.
5. **Harness: T3 sampled y0 while still moving (runs 1–2).** The W release
   takes 2–3 frames to reach the player, so sampling y0 immediately counted
   the last 2px climb step as drift. Fixed: sample y0 10 frames after the
   release; drift is then 0.0px over 30 frames.
6. **Harness: T6 had no success check on the upper-floor branch (run 1).**
   A player who climbed up, descended and climbed again looped forever.
   Restructured into two stages (get to the ground, then climb up and end on
   the upper floor) with W tapped fresh every 30 frames. Also: the combat
   loop now swings until the enemy has taken real damage (hp ≤ 1) instead of
   a fixed 3 taps (run 1: only 1 of 3 swings connected); and the enemy is
   reset with `reset_to_spawn()` at the start of T6 because it chases the
   player during earlier phases and can end up off its post (even off the
   upper floor after a thrust lunge).
7. **Harness: T7b entered with hp=3 left over from T7a (run 1).** `hp < 5`
   was true before any new hit. Fixed: `_teleport` now resets hp to 5 by
   default. Also restructured: the player waits for the enemy's PREPARE
   (windup) state, climbs ~11px and HANGS in the strike zone instead of
   climbing the whole chain during the windup (run 3: the overhead's 0.7s
   windup outlasted the climb out of its area, so the strike missed — the
   enemy missing, not the knock-off failing). Up to 3 PREPARE cycles tried.
8. **Harness: 2-frame taps can vanish (run 8).** A tap held for 2 frames can
   be pressed AND released inside one input flush, so the player never sees
   the key down at all (T2 failed even with a 30-frame poll). Fixed: taps
   hold the key for 6 frames (~100ms, like a real key press). All taps in
   the harness are just_pressed-gated, so the longer hold cannot double-fire
   an action.
9. **Harness: T10d dashed backwards (run 1).** The dash follows facing when
   no direction is held, and facing was left from earlier leftward movement.
   Fixed: hold D during the dash check.

## Known limitations

- **No dedicated climbing animation frames.** The player cycles the idle
  frames slowly while climbing and holds idle frame 1 while hanging still.
  It reads acceptably at 1.5x zoom (see `15-camera-climb.png`), but a real
  climb set (hands gripping, legs stepping, one for the ladder and one for
  the chain) is needed for the full chapter. No new art was invented for the
  prototype; this is flagged, not built.
- **The chain's top anchor is a drawn ring, not a mount.** The chain hangs
  from an enlarged top link in mid-air above the pit opening. A proper anchor
  (beam, bracket, or wall mount) is needed per placement in the full chapter.
- **Enemies do not attack a climbing player.** The swordsman's attacks
  require the player grounded (2026-12-08 fix), so an enemy only ever hits a
  climber if its windup started while the player was grounded (T7b). A
  climbing player is otherwise safe from melee — a design fact for Stages
  2–5, not a bug: if climbers should be vulnerable, the enemy AI needs a
  climbing-aware attack (or ranged enemies/archers covering ladders).
- **The upper floor is not double-jumpable from the ground.** Its 64px slab
  blocks jumps from below and its left edge blocks a ground double jump.
  The ladder and the platform are the routes. If a chapter layout wants a
  jumpable upper floor, the slab must be thinner or the approach kept clear
  of the slab edge.
- **Grab areas are generous by design.** The ladder's area is 32px wide and
  the chain's 48px — wider than their visuals — so the player can grab them
  while standing on the adjacent floor edge. The first layout (chain area
  16px at the pit edge) was un-grabbable from the ground: the player's
  32px body could not overlap the area while standing on the floor.
- **Harness input lag.** Synthetic input via `parse_input_event` from a
  SceneTree script reaches the player's physics with a variable 2–3 frame
  lag. All timing-sensitive checks poll over a window instead of a single
  frame. This is a harness artifact, not a game defect — a real player's
  input goes through the engine's own flush.
- **Climbing while transformed (Arash) is untested.** The transform is
  blocked while climbing, but climbing while already transformed was not
  exercised (Arash's speed/frames would apply to the climb speed only via
  the Climbable's own `climb_speed`, which is not identity-aware). Worth a
  check in Stage 5 if transformed climbing is allowed.

## Files created / changed

Created:
- `godot-project/scripts/traversal/climbable.gd` (+ `.uid`)
- `godot-project/scenes/traversal/climbable.tscn`
- `godot-project/scripts/traversal/drop_through_platform.gd` (+ `.uid`)
- `godot-project/scenes/traversal/drop_through_platform.tscn`
- `godot-project/scenes/levels/test_vertical.tscn`
- `files/verification-vertical-prototype/test_vertical.gd` (harness),
  `diag_jumpoff.gd` (Space-edge diagnostic), `smoke.gd`, screenshots,
  `test_vertical_log.txt`

Changed:
- `godot-project/scripts/player/player.gd` only (backup at
  `files/backups/redesign-stage0-2026-12-09/player.gd.pre-climb`).
  No physics values changed.

NOT changed: `scenes/levels/threshold.tscn` (md5-verified identical to the
repo copy), `test_level.tscn`, any other scene, any asset. No textures added.

## Clean-import count

Scratch copy (`/tmp/tol-vert-scratch`, `.godot` deleted, `--headless --import`):
**226 `.ctex`**, 0 errors — unchanged from HEAD `d0ee457`, as designed (no new
textures). The coordinator should keep `play.ps1` / `hud.gd` at 226; nothing
to reconcile from this stage.

## Blockers / notes for Stages 2–5

- Nothing in this system blocks the full-chapter redesign. The Climbable is
  placement-only (position + exports) and the player changes are additive.
- Decisions the user/coordinator still needs before Stages 2–5: (1) a
  dedicated climb animation set (see limitations); (2) whether enemies should
  be able to attack climbers (currently they cannot start an attack on one);
  (3) chain anchor props per placement; (4) whether the upper floors in the
  redesign should be jump-reachable or ladder/platform-only (the prototype
  proves the slab blocks ground double jumps).
- The `resettable` + `reset_to_initial()` contract is honoured by both new
  components, so a level reset on respawn covers them (verified implicitly:
  T8's respawn re-ran the reset group with the spike trap and enemies).
- T2's flake history (failed runs 3, 4, 5, 8; passed 1, 2, 6, 7, 9, 10, 11)
  is fully explained by harness input timing, not by the game: the diagnostic
  `diag_jumpoff.gd` shows the jump-off firing deterministically (vel
  (0, −420)) once the input is visible, and the final harness polls over 30
  frames with 6-frame taps. Three consecutive clean runs (9, 10, 11) at
  22/22.
