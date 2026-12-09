extends Node2D

@onready var p1_spawn = $P1Spawn
@onready var p2_spawn = $P2Spawn

@onready var p1_hp_bar: ProgressBar = $UI/P1HealthBar
@onready var p2_hp_bar: ProgressBar = $UI/P2HealthBar
@onready var timer_label: Label = $UI/TimerLabel
@onready var banner_label: Label = $UI/BannerLabel
@onready var rematch_button: Button = get_node_or_null("UI/RematchButton")

var p1_damage_bar: ProgressBar
var p2_damage_bar: ProgressBar
var p1_damage_delay: float = 0.0
var p2_damage_delay: float = 0.0

var p1_name_label: Label
var p2_name_label: Label
var p1_portrait_rect: TextureRect
var p2_portrait_rect: TextureRect
var p1_win_circles: Array[Panel] = []
var p2_win_circles: Array[Panel] = []

var fighter_scenes = {
	"Baby Head": preload("res://scenes/baby_head.tscn"),
	"Bumble Bee": preload("res://scenes/bumb_bee.tscn"),
	"Barbarian": preload("res://scenes/barbarian.tscn"),
	"Allen": preload("res://scenes/allen.tscn"),
	"Rick": preload("res://scenes/rick.tscn"),
	"Samurai": preload("res://scenes/samurai.tscn"),
	"Ninja": preload("res://scenes/ninja.tscn"),
	"Raider": preload("res://scenes/raider.tscn")
}

var fighter_icons = {
	"Baby Head": preload("res://assets/pix clash/pixclash icons/baby-head.png"),
	"Bumble Bee": preload("res://assets/pix clash/pixclash icons/bumblebee.png"),
	"Barbarian": preload("res://assets/pix clash/pixclash icons/barbarian.png"),
	"Allen": preload("res://assets//pix clash/pixclash icons/allen.png"),
	"Rick": preload("res://assets/pix clash/pixclash icons/rick.png"),
	"Samurai": preload("res://assets/pix clash/pixclash icons/samurai.png"),
	"Ninja": preload("res://assets/pix clash/pixclash icons/ninja.png"),
	"Raider": preload("res://assets/pix clash/pixclash icons/Raider.png")
}

var arena_scales = {
	"Baby Head": Vector2(0.50, 0.50),
	"Bumble Bee": Vector2(1.15, 1.15),
	"Barbarian": Vector2(0.95, 0.95),
	"Rick": Vector2(0.38, 0.38),
	"Allen": Vector2(0.35, 0.35),
	"Samurai": Vector2(2.6, 2.6),
	"Ninja": Vector2(2.6, 2.6),
	"Raider": Vector2(2.6, 2.6)
}

var p1_fighter: CharacterBody2D
var p2_fighter: CharacterBody2D
var round_time: float = 99.0
var round_over: bool = false
var waiting_for_start: bool = false

var p1_wins: int = 0
var p2_wins: int = 0
var current_round: int = 1
const WINS_NEEDED: int = 2

func _ready():
	Global.stop_menu_bgm()
	setup_arcade_ui()
	if rematch_button:
		rematch_button.visible = false
		rematch_button.pressed.connect(_on_rematch_pressed)
	
	spawn_fighters()
	start_round_intro()

func _input(event):
	if waiting_for_start and event.is_action_pressed("return_to_select"):
		waiting_for_start = false
		return_to_character_select()

func _process(delta):
	if p1_damage_delay > 0:
		p1_damage_delay -= delta
	elif p1_damage_bar and p1_damage_bar.value > p1_hp_bar.value:
		p1_damage_bar.value = move_toward(p1_damage_bar.value, p1_hp_bar.value, 65.0 * delta)

	if p2_damage_delay > 0:
		p2_damage_delay -= delta
	elif p2_damage_bar and p2_damage_bar.value > p2_hp_bar.value:
		p2_damage_bar.value = move_toward(p2_damage_bar.value, p2_hp_bar.value, 65.0 * delta)

	if round_over:
		return
		
	round_time -= delta
	timer_label.text = str(max(0, int(ceil(round_time))))
	
	if round_time <= 0:
		handle_time_over()

func setup_arcade_ui():
	p1_hp_bar.show_percentage = false
	p2_hp_bar.show_percentage = false

	p1_hp_bar.position = Vector2(115, 62)
	p1_hp_bar.size = Vector2(460, 34)
	p2_hp_bar.position = Vector2(705, 62)
	p2_hp_bar.size = Vector2(460, 34)

	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color("#1a0505")
	bg_style.border_color = Color("#ffffff")
	bg_style.set_border_width_all(3)
	bg_style.set_corner_radius_all(2)
	bg_style.shadow_color = Color(0, 0, 0, 0.8)
	bg_style.shadow_size = 6

	var transparent_bg = StyleBoxEmpty.new()

	var red_fill = StyleBoxFlat.new()
	red_fill.bg_color = Color("#e61919")
	red_fill.set_corner_radius_all(1)

	var yellow_fill = StyleBoxFlat.new()
	yellow_fill.bg_color = Color("#ffcc00")
	yellow_fill.border_color = Color("#fff5b8")
	yellow_fill.border_width_top = 3
	yellow_fill.set_corner_radius_all(1)

	p1_damage_bar = create_damage_bar(p1_hp_bar, bg_style, red_fill)
	p2_damage_bar = create_damage_bar(p2_hp_bar, bg_style, red_fill)

	for bar in [p1_hp_bar, p2_hp_bar]:
		bar.add_theme_stylebox_override("background", transparent_bg)
		bar.add_theme_stylebox_override("fill", yellow_fill.duplicate())

	timer_label.position = Vector2(580, 42)
	timer_label.size = Vector2(120, 70)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_size_override("font_size", 54)
	timer_label.add_theme_color_override("font_color", Color("#ffea00"))
	timer_label.add_theme_color_override("font_outline_color", Color("#000000"))
	timer_label.add_theme_constant_override("outline_size", 10)

	banner_label.set_anchors_preset(Control.PRESET_CENTER)
	banner_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_label.add_theme_font_size_override("font_size", 68)
	banner_label.add_theme_color_override("font_color", Color("#ff2a2a"))
	banner_label.add_theme_color_override("font_outline_color", Color("#ffffff"))
	banner_label.add_theme_constant_override("outline_size", 12)
	banner_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	banner_label.add_theme_constant_override("shadow_offset_x", 6)
	banner_label.add_theme_constant_override("shadow_offset_y", 6)

	p1_portrait_rect = create_portrait_box(Vector2(38, 28), false)
	p2_portrait_rect = create_portrait_box(Vector2(1174, 28), false)

	var top_y = p1_hp_bar.position.y - 34.0

	p1_name_label = create_name_label(
		Vector2(p1_hp_bar.position.x, top_y),
		Vector2(300, 30),
		HORIZONTAL_ALIGNMENT_LEFT
	)

	p2_name_label = create_name_label(
		Vector2(p2_hp_bar.position.x + p2_hp_bar.size.x - 300.0, top_y),
		Vector2(300, 30),
		HORIZONTAL_ALIGNMENT_RIGHT
	)

	for i in range(WINS_NEEDED):
		var p1_circle_x = (p1_hp_bar.position.x + p1_hp_bar.size.x) - 24.0 - (i * 30.0)
		p1_win_circles.append(create_win_circle(Vector2(p1_circle_x, top_y + 3.0)))

		var p2_circle_x = p2_hp_bar.position.x + (i * 30.0)
		p2_win_circles.append(create_win_circle(Vector2(p2_circle_x, top_y + 3.0)))
func create_portrait_box(pos: Vector2, flip_horizontal: bool) -> TextureRect:
	var frame = Panel.new()
	frame.position = pos
	frame.size = Vector2(68, 68)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#1a0505")
	style.border_color = Color("#ffcc00")
	style.set_border_width_all(3)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0, 0, 0, 0.85)
	style.shadow_size = 5
	frame.add_theme_stylebox_override("panel", style)
	$UI.add_child(frame)

	var tex_rect = TextureRect.new()
	tex_rect.position = Vector2(4, 4)
	tex_rect.size = Vector2(60, 60)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.flip_h = flip_horizontal
	frame.add_child(tex_rect)
	return tex_rect

func set_fighter_portrait(char_name: String, fighter: CharacterBody2D, portrait_rect: TextureRect):
	if fighter_icons.has(char_name):
		portrait_rect.texture = fighter_icons[char_name]
	elif fighter and fighter.has_node("AnimatedSprite2D"):
		var anim_sprite: AnimatedSprite2D = fighter.get_node("AnimatedSprite2D")
		if anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("idle"):
			portrait_rect.texture = anim_sprite.sprite_frames.get_frame_texture("idle", 0)

func create_name_label(pos: Vector2, label_size: Vector2, align: HorizontalAlignment) -> Label:
	var lbl = Label.new()
	lbl.position = pos
	lbl.size = label_size
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color("#ffffff"))
	lbl.add_theme_color_override("font_outline_color", Color("#000000"))
	lbl.add_theme_constant_override("outline_size", 7)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 3)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	$UI.add_child(lbl)
	return lbl

func create_win_circle(pos: Vector2) -> Panel:
	var circle = Panel.new()
	circle.position = pos
	circle.size = Vector2(22, 22)
	circle.add_theme_stylebox_override("panel", get_circle_style(false))
	$UI.add_child(circle)
	return circle

func get_circle_style(is_won: bool) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(11)
	style.set_border_width_all(3)
	if is_won:
		style.bg_color = Color("#ffcc00")
		style.border_color = Color("#ffffff")
		style.shadow_color = Color(1.0, 0.8, 0.0, 0.8)
		style.shadow_size = 5
	else:
		style.bg_color = Color("#1f1f1f")
		style.border_color = Color("#888888")
	return style

func update_win_circles():
	for i in range(WINS_NEEDED):
		p1_win_circles[i].add_theme_stylebox_override("panel", get_circle_style(i < p1_wins))
		p2_win_circles[i].add_theme_stylebox_override("panel", get_circle_style(i < p2_wins))

func create_damage_bar(main_bar: ProgressBar, bg_style: StyleBox, red_fill: StyleBox) -> ProgressBar:
	var dmg_bar = ProgressBar.new()
	dmg_bar.show_percentage = false
	dmg_bar.position = main_bar.position
	dmg_bar.size = main_bar.size
	dmg_bar.fill_mode = main_bar.fill_mode
	dmg_bar.max_value = main_bar.max_value
	dmg_bar.value = main_bar.value
	dmg_bar.add_theme_stylebox_override("background", bg_style)
	dmg_bar.add_theme_stylebox_override("fill", red_fill)
	
	main_bar.get_parent().add_child(dmg_bar)
	main_bar.get_parent().move_child(dmg_bar, main_bar.get_index())
	return dmg_bar

func spawn_fighters():
	var p1_choice = Global.p1_team[0] if Global.p1_team.size() > 0 else "Baby Head"
	var p2_choice = Global.p2_team[0] if Global.p2_team.size() > 0 else "Baby Head"
	
	p1_name_label.text = p1_choice.to_upper()
	p2_name_label.text = p2_choice.to_upper()

	if fighter_scenes.has(p1_choice):
		p1_fighter = fighter_scenes[p1_choice].instantiate()
		p1_fighter.global_position = p1_spawn.global_position
		p1_fighter.scale = arena_scales.get(p1_choice, Vector2(0.38, 0.38))
		if "player_id" in p1_fighter:
			p1_fighter.player_id = 1
		add_child(p1_fighter)
		set_fighter_portrait(p1_choice, p1_fighter, p1_portrait_rect)
		
		p1_hp_bar.max_value = p1_fighter.max_hp
		p1_hp_bar.value = p1_fighter.current_hp
		p1_damage_bar.max_value = p1_fighter.max_hp
		p1_damage_bar.value = p1_fighter.current_hp
		p1_fighter.hp_changed.connect(_on_fighter_hp_changed)
		p1_fighter.fighter_died.connect(_on_fighter_died)
		
	if fighter_scenes.has(p2_choice):
		p2_fighter = fighter_scenes[p2_choice].instantiate()
		p2_fighter.global_position = p2_spawn.global_position
		p2_fighter.scale = arena_scales.get(p2_choice, Vector2(0.38, 0.38))
		if "player_id" in p2_fighter:
			p2_fighter.player_id = 2
		add_child(p2_fighter)
		set_fighter_portrait(p2_choice, p2_fighter, p2_portrait_rect)
		
		p2_hp_bar.max_value = p2_fighter.max_hp
		p2_hp_bar.value = p2_fighter.current_hp
		p2_damage_bar.max_value = p2_fighter.max_hp
		p2_damage_bar.value = p2_fighter.current_hp
		p2_fighter.hp_changed.connect(_on_fighter_hp_changed)
		p2_fighter.fighter_died.connect(_on_fighter_died)

	if p1_fighter and p2_fighter:
		p1_fighter.opponent = p2_fighter
		p2_fighter.opponent = p1_fighter

func start_round_intro():
	banner_label.visible = true
	if current_round == 3:
		banner_label.text = "FINAL ROUND!"
	else:
		banner_label.text = "ROUND " + str(current_round)
		
	await get_tree().create_timer(1.2).timeout
	if not round_over:
		banner_label.text = "FIGHT!"
		await get_tree().create_timer(0.8).timeout
		if not round_over:
			banner_label.visible = false

func _on_fighter_hp_changed(player_id: int, new_hp: int):
	var bar = p1_hp_bar if player_id == 1 else p2_hp_bar
	var dmg_bar = p1_damage_bar if player_id == 1 else p2_damage_bar
	
	if new_hp >= bar.value:
		bar.value = new_hp
		dmg_bar.value = new_hp
	else:
		bar.value = new_hp
		if player_id == 1:
			p1_damage_delay = 0.45
		else:
			p2_damage_delay = 0.45

	var fill = bar.get_theme_stylebox("fill")
	if fill is StyleBoxFlat:
		fill.bg_color = Color("#ff5500") if new_hp <= 25 else Color("#ffcc00")

func _on_fighter_died(loser_id: int):
	if round_over:
		return
	round_over = true
	
	var round_winner = 2 if loser_id == 1 else 1
	banner_label.visible = true
	banner_label.text = "K.O.!"
	await get_tree().create_timer(1.5).timeout
	
	process_round_win(round_winner)

func handle_time_over():
	round_over = true
	banner_label.visible = true
	banner_label.text = "TIME OVER!"
	await get_tree().create_timer(1.5).timeout
	
	if p1_fighter.current_hp > p2_fighter.current_hp:
		process_round_win(1)
	elif p2_fighter.current_hp > p1_fighter.current_hp:
		process_round_win(2)
	else:
		banner_label.text = "DRAW!"
		await get_tree().create_timer(1.5).timeout
		reset_next_round()

func process_round_win(winner_id: int):
	if winner_id == 1:
		p1_wins += 1
	else:
		p2_wins += 1

	update_win_circles()

	if p1_wins >= WINS_NEEDED:
		banner_label.text = p1_name_label.text + " WINS!\n\nPRESS START"
		waiting_for_start = true
	elif p2_wins >= WINS_NEEDED:
		banner_label.text = p2_name_label.text + " WINS!\n\nPRESS START"
		waiting_for_start = true
	else:
		banner_label.text = "PLAYER " + str(winner_id) + " TAKES ROUND " + str(current_round) + "!"
		await get_tree().create_timer(1.8).timeout
		current_round += 1
		reset_next_round()

func reset_next_round():
	round_time = 99.0
	timer_label.text = "99"
	
	if p1_fighter:
		p1_fighter.reset_fighter(p1_spawn.global_position, true)
	if p2_fighter:
		p2_fighter.reset_fighter(p2_spawn.global_position, false)
		
	round_over = false
	start_round_intro()

func return_to_character_select():
	if "p1_team" in Global:
		Global.p1_team.clear()
	if "p2_team" in Global:
		Global.p2_team.clear()
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")

func _on_rematch_pressed():
	return_to_character_select()
