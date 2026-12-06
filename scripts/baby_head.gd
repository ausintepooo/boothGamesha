extends CharacterBody2D

@export var player_id: int = 1
@export var speed: float = 380.0
@export var jump_velocity: float = -650.0
@export var attack_damage: int = 15

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var max_hp: int = 100
var current_hp: int = 100
var is_attacking: bool = false
var is_hurt: bool = false

signal hp_changed(player_id, new_hp)
signal fighter_died(player_id)

@onready var sprite = $AnimatedSprite2D
@onready var hitbox = $Hitbox

func _ready():
	hitbox.monitoring = false
	# Harap sa kanan si P1, harap sa kaliwa si P2 sa simula
	set_facing(player_id == 1)

func _physics_process(delta):
	if not is_on_floor():
		velocity.y += gravity * delta

	if is_hurt:
		move_and_slide()
		return

	var prefix = "p1_" if player_id == 1 else "p2_"

	# Talon
	if Input.is_action_just_pressed(prefix + "jump") and is_on_floor():
		velocity.y = jump_velocity

	# Attack
	if Input.is_action_just_pressed(prefix + "attack") and not is_attacking:
		attack()

	# Lakad
	var direction = Input.get_axis(prefix + "left", prefix + "right")
	if direction != 0 and not is_attacking:
		velocity.x = direction * speed
		set_facing(direction > 0)
		if is_on_floor():
			sprite.play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		if not is_attacking and is_on_floor():
			sprite.play("idle")

	move_and_slide()

func set_facing(facing_right: bool):
	sprite.flip_h = not facing_right
	hitbox.scale.x = 1 if facing_right else -1

func attack():
	is_attacking = true
	sprite.play("attack")
	hitbox.monitoring = true
	await get_tree().create_timer(0.25).timeout
	hitbox.monitoring = false
	is_attacking = false

func take_damage(amount: int):
	if current_hp <= 0:
		return
	current_hp = max(0, current_hp - amount)
	emit_signal("hp_changed", player_id, current_hp)
	
	if current_hp == 0:
		emit_signal("fighter_died", player_id)
		queue_free()
	else:
		is_hurt = true
		if sprite.sprite_frames.has_animation("hurt"):
			sprite.play("hurt")
		await get_tree().create_timer(0.2).timeout
		is_hurt = false

func _on_hitbox_body_entered(body):
	# Siguraduhing kalaban ang tinamaan, hindi ang sarili
	if body != self and body.has_method("take_damage"):
		body.take_damage(attack_damage)
