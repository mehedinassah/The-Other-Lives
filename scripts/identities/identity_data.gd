extends Resource
class_name IdentityData

# Phase 2 - generic identity data.
# One IdentityData resource per bound identity (Arash, Bahram, Anahita,
# Simurgh, Jamshid, ...). Adding a new identity means adding one
# resource file and registering it in the Transformation manager -
# the player controller never changes.
#
# Story guardrail (MVP): the player should believe these are previous
# lives. Nothing here reveals their true origins.

@export var id: String = ""
@export var display_name: String = ""
@export var tint: Color = Color(1, 1, 1, 1)
@export var transform_cost: float = 20.0
@export var drain_per_second: float = 8.0
@export var speed: float = 240.0
@export var attack_name: String = "Piercing Strike"
@export var attack_damage: int = 1
@export var attack_cooldown: float = 0.5
@export var projectile_speed: float = 520.0
@export var projectile_range: float = 600.0
@export var projectile_scene: PackedScene = null
@export var idle_texture: Texture2D = null
@export var walk_a_texture: Texture2D = null
@export var walk_b_texture: Texture2D = null
@export var attack_texture: Texture2D = null
# Full frame sets / single states, so a transformed identity never
# flickers back to the base hero mid-animation. Arrays are empty and
# single textures null when an identity does not provide them, and the
# player controller falls back to the hero frames in that case.
@export var idle_frames: Array[Texture2D] = []
@export var walk_frames: Array[Texture2D] = []
@export var run_frames: Array[Texture2D] = []
@export var jump_texture: Texture2D = null
@export var fall_texture: Texture2D = null
@export var hurt_texture: Texture2D = null
@export var dead_texture: Texture2D = null
@export var dodge_texture: Texture2D = null
@export var crouch_texture: Texture2D = null
# Batch 4 item 1 — dash / spin / block sets, so a transformed identity
# never falls back to the navy hero in those states either.
@export var dash_forward_frames: Array[Texture2D] = []
@export var dash_back_frames: Array[Texture2D] = []
@export var spin_frames: Array[Texture2D] = []
@export var block_start_texture: Texture2D = null
@export var block_hold_texture: Texture2D = null
@export var block_parry_texture: Texture2D = null
