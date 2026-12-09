extends CharacterBody2D

@export var player_id: int = 1
@export var opponent: CharacterBody2D
@export var speed: float = 430.0
@export var jump_velocity: float = -680.0

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var max_hp: int = 100
var current_hp: int = 100

enum State { IDLE, WALK, JUMP, ATTACK, HURT, DEAD }
var current_state: State = State.IDLE

var state_frames: int = 0
var hitstop_frames: int = 0
var has_hit_this_attack: bool = false
var current_hit_index: int = -1 # Para sa multi-hit tracking sa attack3!
var current_move: Dictionary = {}
var facing_dir: int = 1

var moves = {
	"attack": { # 24 frames @ 20 FPS (2.0x speed = 36 physics frames)
		"anim": "attack",
		"damage": 5,
		"startup": 10,
		"active": 10,
		"recovery": 16,
		"hitstun": 24,
		"hitstop": 5,
		"knockback": 120.0,
		"hitbox_scale_x": 1.1,
		"sprite_offset_x": 0.0,
		"speed_scale": 2.0
	},
	"attack2": { # 24 frames @ 20 FPS (2.0x speed = 36 physics frames)
		"anim": "attack2",
		"damage": 9,
		"startup": 10,
		"active": 10,
		"recovery": 16,
		"hitstun": 26,
		"hitstop": 8,
		"knockback": 240.0,
		"hitbox_scale_x": 1.3,
		"sprite_offset_x": 0.0,
		"speed_scale": 2.0
	},
	"attack3": { # 51 frames -> Sakto sa 72 physics frames (walang ulit!)
		"anim": "attack3",
		"total_frames": 72,
		"hitbox_scale_x": 1.4,
		"sprite_offset_x": 0.0,
		"speed_scale": 3.5,
		"multi_hits": [
			{"start": 10, "end": 18, "damage": 5,  "hitstun": 24, "hitstop": 3, "knockback": 40.0},
			{"start": 32, "end": 40, "damage": 5,  "hitstun": 24, "hitstop": 3, "knockback": 40.0},
			{"start": 54, "end": 64, "damage": 10, "hitstun": 30, "hitstop": 8, "knockback": 380.0}
		]
	}
}

var anim_scales = {
	"idle": Vector2(1.5, 1.5),
	"walk": Vector2(1.5, 1.5),
	"attack": Vector2(1.75, 1.75),
	"attack2": Vector2(1.75, 1.75),
	"attack3": Vector2(1.75, 1.75),
	"hurt": Vector2(1.75, 1.75),
	"ko": Vector2(1.5, 1.5)
}

signal hp_changed(player_id, new_hp)
signal fighter_died(player_id)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox

func _ready():
	hitbox.monitoring = false
	set_facing(player_id == 1)
	play_anim("idle", true)
func _physics_process(delta):
	# 1. Hitstop
	if hitstop_frames > 0:
		hitstop_frames -= 1
		if sprite.is_playing():
			sprite.pause()
		return
	elif not sprite.is_playing() and current_state != State.DEAD:
		sprite.play()
		
	

	# 2. Gravity
	if not is_on_floor():
		velocity.y += gravity * delta

	var prefix = "p1_" if player_id == 1 else "p2_"
	var direction = Input.get_axis(prefix + "left", prefix + "right")

	# 3. State Machine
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
				set_facing(direction > 0) # Haharap sa kung saan tumatakbo (forward o backward)!
				play_anim("walk")
			else:
				velocity.x = move_toward(velocity.x, 0, speed)
				face_opponent() # Pag huminto sa idle, automatic haharap ulit sa kalaban!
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
			
			# CHECK KUNG MULTI-HIT MOVE (gaya ng 3-hit attack3 ni Bumble Bee!)
			if current_move.has("multi_hits"):
				var active_window_index = -1
				var hits = current_move["multi_hits"]
				
				for i in range(hits.size()):
					if state_frames >= hits[i]["start"] and state_frames <= hits[i]["end"]:
						active_window_index = i
						break
						
				if active_window_index != -1:
					# Bagong hit window -> i-reset ang has_hit_this_attack para tumama ulit!
					if current_hit_index != active_window_index:
						current_hit_index = active_window_index
						has_hit_this_attack = false
					hitbox.monitoring = true
				else:
					hitbox.monitoring = false
					
				if state_frames >= current_move["total_frames"]:
					change_state(State.IDLE if is_on_floor() else State.JUMP)
					
			# SINGLE-HIT NORMAL ATTACKS (attack at attack2)
			else:
				var startup = current_move["startup"]
				var active = current_move["active"]
				var total = startup + active + current_move["recovery"]
				
				if state_frames > startup and state_frames <= (startup + active):
					hitbox.monitoring = true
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
	current_hit_index = -1
	if new_state != State.ATTACK:
		hitbox.monitoring = false
		hitbox.scale.x = facing_dir
		sprite.offset.x = 0.0
		sprite.speed_scale = 1.0

func face_opponent():
	if opponent:
		set_facing(opponent.global_position.x > global_position.x)

func set_facing(facing_right: bool):
	facing_dir = 1 if facing_right else -1
	sprite.flip_h = not facing_right
	hitbox.scale.x = facing_dir

func start_attack(move_name: String):
	face_opponent() # Automatic haharap sa kalaban pag umatake!
	current_move = moves[move_name]
	change_state(State.ATTACK)
	has_hit_this_attack = false
	current_move = moves[move_name]
	change_state(State.ATTACK)
	has_hit_this_attack = false
	current_hit_index = -1
	
	hitbox.scale.x = facing_dir * current_move["hitbox_scale_x"]
	sprite.offset.x = facing_dir * current_move["sprite_offset_x"]
	sprite.speed_scale = current_move.get("speed_scale", 1.0)
	
	play_anim(current_move["anim"], true)

func play_anim(anim_name: String, force_restart: bool = false):
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(anim_name):
		if force_restart or sprite.animation != anim_name:
			sprite.play(anim_name)
			if anim_scales.has(anim_name):
				sprite.scale = anim_scales[anim_name]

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
		sprite.speed_scale = 1.8
		play_anim("ko", true)
	else:
		change_state(State.HURT)
		state_frames = stun
		sprite.speed_scale = 2.0
		play_anim("hurt", true)
		sprite.frame = 0
		hitstop_frames = hitstop

func _on_hitbox_body_entered(body):
	if body != self and not has_hit_this_attack and body.has_method("take_damage"):
		has_hit_this_attack = true
		
		# Kunin ang tamang damage/stun/knockback kung multi-hit move o normal move
		var hit_data = current_move
		if current_move.has("multi_hits") and current_hit_index >= 0:
			hit_data = current_move["multi_hits"][current_hit_index]
			
		hitstop_frames = hit_data["hitstop"]
		body.take_damage(
			hit_data["damage"],
			hit_data["hitstun"],
			hit_data["hitstop"],
			hit_data["knockback"],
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
