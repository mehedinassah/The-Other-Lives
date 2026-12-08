extends Area2D
class_name DarkWave
## The Howler's dark-energy wave (Gate Hound, Step 4). A horizontal
## wave that travels across the arena at ground level. Modelled on
## scripts/combat/projectile.gd (straight flight, configurable
## speed/damage/range) but built for this attack:
##
##  * Wide, tall visual (~70px tall, dark violet with a glowing edge)
##    so it reads as a wave to jump over, not a small projectile.
##  * Tall hitbox (28x70) anchored to the ground: a grounded player
##    is hit, a jumping or dashing player clears it, a crouching
##    player is still hit (28px crouch < 70px wave).
##  * Damage is routed by the boss via the hit_player signal (same
##    pattern as fireball.gd / shockwave.gd), so the boss's
##    damage_scale applies and the wave is NOT parryable (the boss
##    passes parryable=false; a parry-window block still negates the
##    damage player-side, exactly like the old laser, but the boss
##    never staggers).
##  * Group "boss_hazard": phase transitions and death clear it.
##    Group "hazard_leftover": the level reset clears it too.
##  * Frees itself at range end or on hitting the player. It ignores
##    the world (both player and world are layer 1 here, so the
##    body_entered handler only reacts to the player group).

signal hit_player(player)

@export var speed := 520.0
@export var damage := 1  # informational; the boss routes the real damage
@export var range := 6200.0

var direction := 1.0  # set by the boss before add_child (its facing)

var _travelled := 0.0
var _hit := false

# Hitbox: 28 wide, 70 tall, anchored to the ground (origin at the
# floor). A standing player (48px) overlaps it; a jumping player
# (feet above -70) clears it; a crouching player (28px) does not.
const WAVE_SIZE := Vector2(28, 70)

func _ready() -> void:
	add_to_group("boss_hazard")
	add_to_group("hazard_leftover")
	collision_layer = 0
	collision_mask = 1  # player is layer 1 (world is too; filtered below)
	monitoring = true
	monitorable = false
	z_index = 4
	# Flip the drawn wave to face the travel direction.
	scale.x = 1.0 if direction >= 0.0 else -1.0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = WAVE_SIZE
	shape.position = Vector2(0, -WAVE_SIZE.y * 0.5)
	shape.shape = rect
	add_child(shape)
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	position.x += direction * step
	_travelled += step
	if _travelled >= range:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if _hit:
		return
	if not body.is_in_group("player"):
		return  # world geometry shares layer 1; the wave passes over it
	_hit = true
	hit_player.emit(body)
	queue_free()

func _draw() -> void:
	# A tall dark-violet wave with a glowing leading edge and a
	# bright inner core. Drawn pointing +x (travel direction); the
	# node scale.x flips it when travelling left.
	var body_col := Color(0.25, 0.05, 0.45, 0.92)
	var edge_col := Color(0.78, 0.42, 1.0, 1.0)
	var core_col := Color(0.55, 0.2, 0.95, 0.85)
	# Main body: a wavy column, ~70px tall, leaning into the travel.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-14, 0), Vector2(-11, -40), Vector2(-6, -62),
		Vector2(2, -72), Vector2(9, -62), Vector2(13, -30),
		Vector2(14, 0)]), body_col)
	# Inner bright core.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6, 0), Vector2(-5, -34), Vector2(0, -56),
		Vector2(5, -34), Vector2(6, 0)]), core_col)
	# Glowing leading edge (front face + crest).
	draw_line(Vector2(12, -4), Vector2(13, -30), edge_col, 3.0)
	draw_line(Vector2(13, -30), Vector2(9, -62), edge_col, 3.0)
	draw_line(Vector2(9, -62), Vector2(2, -72), edge_col, 3.0)
	# Trailing wisps.
	draw_line(Vector2(-11, -8), Vector2(-14, -40), Color(0.5, 0.2, 0.8, 0.7), 2.0)
	draw_line(Vector2(-8, -4), Vector2(-11, -28), Color(0.5, 0.2, 0.8, 0.5), 2.0)
