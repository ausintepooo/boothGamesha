extends CharacterBody2D

@export var player_id: int = 1
@export var opponent: CharacterBody2D
@export var speed: float = 380.0
@export var jump_velocity: float = -650.0
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var max_hp: int = 100
var current_hp: int = 100

enum State { IDLE, WALK, JUMP, ATTACK, HURT, DEAD }
var current_state: State = State.IDLE

var state_frames: int = 0
var hitstop_frames: int = 0
var has_hit_this_attack: bool = false
var current_move: Dictionary = {}
var facing_dir: int = 1

# Frame Data & Stats (60 FPS base)
var moves = {
	"attack": {
		"anim": "attack",
		"damage": 5,
		"startup": 4,
		"active": 4,
		"recovery": 8,
		"hitstun": 15,
		"hitstop": 5,
		"knockback": 120.0,
		"sprite_offset_x": 0.0,
		"hitbox_size": Vector2(500, 60),
		"hitbox_offset": Vector2(90, -50)
	},
	"attack2": {
		"anim": "attack2",
		"damage": 9,
		"startup": 8,
		"active": 5,
		"recovery": 14,
		"hitstun": 20,
		"hitstop": 8,
		"knockback": 240.0,
		"sprite_offset_x": 0.0,
		"hitbox_size": Vector2(700, 70),
		"hitbox_offset": Vector2(110, -50)
	},
	"attack3": {
		"anim": "attack3",
		"damage": 10,
		"startup": 5,
		"active": 4,
		"recovery": 8,
		"hitstun": 20,
		"hitstop": 8,
		"knockback": 380.0,
		"sprite_offset_x": 45.0,
		"hitbox_size": Vector2(720, 90),     # Sobrang haba paharap (620 px)
		"hitbox_offset": Vector2(360.0, -50.0) # Nakatutok hanggang dulo ng kamay
	}
}

var anim_scales = {
	"idle": Vector2(1.5, 1.5),
	"walk": Vector2(2.0, 2.0),
	"attack": Vector2(1.7, 1.7),
	"attack2": Vector2(1.5, 1.5),
	"attack3": Vector2(1.7, 1.7),
	"hurt": Vector2(1.5, 1.5),
	"ko": Vector2(1.9, 1.9)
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
	# 1. Hitstop (Freeze frames sa impact)
	if hitstop_frames > 0:
		hitstop_frames -= 1
		if sprite.is_playing():
			sprite.pause()
		return
	elif not sprite.is_playing() and sprite.frame == 0:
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
			# Air attacks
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
			
			# Active Hitbox Window
			if state_frames > startup and state_frames <= (startup + active):
				hitbox.monitoring = true
			else:
				hitbox.monitoring = false
				
			# 3-Hit Combo Chain: Cross -> Square -> Triangle
			if has_hit_this_attack:
				if current_move == moves["attack"] and Input.is_action_just_pressed(prefix + "attack2"):
					start_attack("attack2")
					return
				elif current_move == moves["attack2"] and Input.is_action_just_pressed(prefix + "attack3"):
					start_attack("attack3")
					return

			# Balik sa Idle/Jump pagkatapos ng recovery frames
			if state_frames >= total:
				change_state(State.IDLE if is_on_floor() else State.JUMP)

		State.HURT:
			velocity.x = move_toward(velocity.x, 0, speed * 0.4)
			state_frames -= 1
			if state_frames <= 0:
				change_state(State.IDLE)

		State.DEAD:
			# Dumudulas sa sahig pagka-KO at hindi na gumagalaw
			velocity.x = move_toward(velocity.x, 0, speed * 0.25)

	move_and_slide()

func change_state(new_state: State):
	current_state = new_state
	state_frames = 0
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
	face_opponent()
	current_move = moves[move_name]
	change_state(State.ATTACK)
	has_hit_this_attack = false
	
	if hitbox_shape and hitbox_shape.shape is RectangleShape2D:
		hitbox_shape.shape.size = current_move["hitbox_size"]
		hitbox_shape.position = current_move["hitbox_offset"]
		
	hitbox.scale.x = facing_dir
	sprite.offset.x = facing_dir * current_move["sprite_offset_x"]
	sprite.speed_scale = 1.8 if move_name == "attack3" else 1.0
	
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
