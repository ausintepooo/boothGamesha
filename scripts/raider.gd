extends CharacterBody2D

@export var player_id: int = 1
@export var opponent: CharacterBody2D
@export var speed: float = 410.0
@export var jump_velocity: float = -660.0

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var max_hp: int = 105
var current_hp: int = 105

enum State { IDLE, WALK, JUMP, ATTACK, HURT, DEAD }
var current_state: State = State.IDLE

var state_frames: int = 0
var hitstop_frames: int = 0
var has_hit_this_attack: bool = false
var current_move: Dictionary = {}
var facing_dir: int = 1

var moves = {
	"attack": {
		"anim": "attack",
		"damage": 7,
		"startup": 4,
		"active": 4,
		"recovery": 9,
		"hitstun": 17,
		"hitstop": 5,
		"knockback": 140.0,
		"speed_scale": 1.6,
		"hitbox_size": Vector2(120, 180),
		"hitbox_offset": Vector2(35, -25)
	},
	"attack2": {
		"anim": "attack2",
		"damage": 11,
		"startup": 6,
		"active": 5,
		"recovery": 12,
		"hitstun": 21,
		"hitstop": 8,
		"knockback": 250.0,
		"speed_scale": 1.6,
		"hitbox_size": Vector2(140, 200),
		"hitbox_offset": Vector2(80, -30)
	},
	"attack3": {
		"anim": "attack3",
		"damage": 16,
		"startup": 8,
		"active": 6,
		"recovery": 14,
		"hitstun": 25,
		"hitstop": 10,
		"knockback": 400.0,
		"speed_scale": 1.7,
		"hitbox_size": Vector2(170, 220),
		"hitbox_offset": Vector2(48, -35)
	}
}

# Sariling scales at offsets ni Raider para pantay ang idle at attacks
var anim_scales = {
	"idle": Vector2(2.0, 2.0),
	"walk": Vector2(2.0, 2.0),
	"attack": Vector2(2.0, 2.0),
	"attack2": Vector2(2.0, 2.0),
	"attack3": Vector2(2.0, 2.0),
	"hurt": Vector2(2.0, 2.0),
	"ko": Vector2(2.0, 2.0),
}

var anim_offsets = {
	"idle": Vector2(0, -20),
	"walk": Vector2(0, -20),
	"attack": Vector2(0, -20),
	"attack2": Vector2(0, -20),
	"attack3": Vector2(0, -20),
	"hurt": Vector2(0, -20),
	"ko": Vector2(0, -20),
}

signal hp_changed(player_id, new_hp)
signal fighter_died(player_id)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D

func _ready():
	hitbox.monitoring = false
	set_facing(player_id == 1)
	play_anim("idle", true)
func _physics_process(delta):
	if hitstop_frames > 0:
		hitstop_frames -= 1
		if sprite.is_playing():
			sprite.pause()
		return
	elif not sprite.is_playing() and current_state != State.DEAD:
		sprite.play()

	if not is_on_floor():
		velocity.y += gravity * delta

	var prefix = "p1_" if player_id == 1 else "p2_"
	var direction = Input.get_axis(prefix + "left", prefix + "right")

	match current_state:
		State.IDLE, State.WALK:
			if Input.is_action_just_pressed(prefix + "jump") and is_on_floor():
				velocity.y = jump_velocity
				change_state(State.JUMP)
				play_anim("jump" if sprite.sprite_frames.has_animation("jump") else "idle")
			elif Input.is_action_just_pressed(prefix + "attack"):
				start_attack("attack")
			elif Input.is_action_just_pressed(prefix + "attack2"):
				start_attack("attack2")
			elif Input.is_action_just_pressed(prefix + "attack3"):
				start_attack("attack3")
			elif direction != 0:
				velocity.x = direction * speed
				set_facing(direction > 0)
				play_anim("walk")
			else:
				velocity.x = move_toward(velocity.x, 0, speed)
				face_opponent()
				play_anim("idle")

		State.JUMP:
			if Input.is_action_just_pressed(prefix + "attack"):
				start_attack("attack")
			elif Input.is_action_just_pressed(prefix + "attack2"):
				start_attack("attack2")
			elif Input.is_action_just_pressed(prefix + "attack3"):
				start_attack("attack3")
			elif is_on_floor():
				change_state(State.IDLE)

		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0, speed)
			state_frames += 1
			
			var startup = current_move["startup"]
			var active = current_move["active"]
			var total = startup + active + current_move["recovery"]
			
			if state_frames > startup and state_frames <= (startup + active):
				hitbox.monitoring = true
				if not has_hit_this_attack and opponent and opponent.has_method("take_damage"):
					var dx = opponent.global_position.x - global_position.x
					var dy = abs(opponent.global_position.y - global_position.y)
					if sign(dx) == facing_dir and abs(dx) <= (current_move["hitbox_size"].x * abs(scale.x)) and dy <= 160.0:
						_on_hitbox_body_entered(opponent)
			else:
				hitbox.monitoring = false
				
			if has_hit_this_attack:
				if current_move == moves["attack"] and Input.is_action_just_pressed(prefix + "attack2"):
					start_attack("attack2")
					return
				elif current_move == moves["attack2"] and Input.is_action_just_pressed(prefix + "attack3"):
					start_attack("attack3")
					return

			if state_frames >= total:
				change_state(State.IDLE if is_on_floor() else State.JUMP)

		State.HURT:
			velocity.x = move_toward(velocity.x, 0, speed * 0.4)
			state_frames -= 1
			if state_frames <= 0:
				change_state(State.IDLE)

		State.DEAD:
			velocity.x = move_toward(velocity.x, 0, speed * 0.25)

	move_and_slide()

func change_state(new_state: State):
	current_state = new_state
	state_frames = 0
	if new_state != State.ATTACK:
		hitbox.monitoring = false
		hitbox.scale.x = facing_dir
		sprite.speed_scale = 1.0

func face_opponent():
	if opponent:
		set_facing(opponent.global_position.x > global_position.x)

func set_facing(facing_right: bool):
	facing_dir = 1 if facing_right else -1
	sprite.flip_h = not facing_right
	hitbox.scale.x = facing_dir
	if sprite.animation and anim_offsets.has(sprite.animation):
		sprite.offset = Vector2(facing_dir * anim_offsets[sprite.animation].x, anim_offsets[sprite.animation].y)

func start_attack(move_name: String):
	face_opponent()
	current_move = moves[move_name]
	change_state(State.ATTACK)
	has_hit_this_attack = false
	
	if hitbox_shape and hitbox_shape.shape is RectangleShape2D:
		hitbox_shape.shape.size = current_move["hitbox_size"]
		hitbox_shape.position = current_move["hitbox_offset"]
		
	hitbox.scale.x = facing_dir
	sprite.speed_scale = current_move.get("speed_scale", 1.0)
	
	var anim_to_play = current_move["anim"]
	if not sprite.sprite_frames.has_animation(anim_to_play):
		anim_to_play = "attack2" if sprite.sprite_frames.has_animation("attack2") else "attack"
		
	play_anim(anim_to_play, true)

func play_anim(anim_name: String, force_restart: bool = false):
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(anim_name):
		if force_restart or sprite.animation != anim_name:
			sprite.play(anim_name)
			if anim_scales.has(anim_name):
				sprite.scale = anim_scales[anim_name]
			if anim_offsets.has(anim_name):
				sprite.offset = Vector2(facing_dir * anim_offsets[anim_name].x, anim_offsets[anim_name].y)

func take_damage(amount: int, stun: int, hitstop: int, knockback_force: float, attacker_x: float):
	if current_hp <= 0:
		return
		
	current_hp = max(0, current_hp - amount)
	emit_signal("hp_changed", player_id, current_hp)
	
	var push_dir = sign(global_position.x - attacker_x)
	if push_dir == 0:
		push_dir = 1
	velocity.x = push_dir * knockback_force
	
	if current_hp == 0:
		emit_signal("fighter_died", player_id)
		change_state(State.DEAD)
		velocity.x = push_dir * (knockback_force * 1.5)
		velocity.y = -250.0
		hitstop_frames = 0
		sprite.speed_scale = 1.4
		play_anim("ko", true)
	else:
		change_state(State.HURT)
		state_frames = stun
		play_anim("hurt", true)
		sprite.frame = 0
		hitstop_frames = hitstop

func _on_hitbox_body_entered(body):
	if body != self and not has_hit_this_attack and body.has_method("take_damage"):
		has_hit_this_attack = true
		hitstop_frames = current_move["hitstop"]
		body.take_damage(
			current_move["damage"],
			current_move["hitstun"],
			current_move["hitstop"],
			current_move["knockback"],
			global_position.x
		)

func reset_fighter(spawn_pos: Vector2, is_p1: bool):
	global_position = spawn_pos
	velocity = Vector2.ZERO
	current_hp = max_hp
	emit_signal("hp_changed", player_id, current_hp)
	change_state(State.IDLE)
	set_facing(is_p1)
	play_anim("idle", true)
