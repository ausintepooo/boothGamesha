extends Control

@onready var status_label = $StatusLabel
@onready var fight_button = $FightButton

# P1 at P2 Showcase nodes
@onready var p1_anim = $P1Showcase/AnimatedShowcase
@onready var p1_name_label = $P1Showcase/NameLabel

@onready var p2_anim = $P2Showcase/AnimatedShowcase
@onready var p2_name_label = $P2Showcase/NameLabel

var char_buttons: Array[BaseButton] = []
var button_char_names: Array[String] = []
var cursor_index: int = 0
var p1_locked_index: int = -1
var p2_locked_index: int = -1

var p1_border: Panel
var p2_border: Panel

var showcase_scales = {
	"Baby Head": Vector2(1.0, 1.0),
	"Bumble Bee": Vector2(3.0, 3.0),
	"Barbarian": Vector2(2.5, 2.5),
	"Rick": Vector2(1.0, 1.0),
	"Allen": Vector2(0.9, 0.9),
	"Samurai": Vector2(6.8, 6.8),
	"Ninja": Vector2(6.8, 6.8),
	"Raider": Vector2(6.8, 6.8)
}

var showcase_offsets = {
	"Baby Head": Vector2(0, 0),
	"Bumble Bee": Vector2(0, 0),
	"Barbarian": Vector2(0, 0),
	"Rick": Vector2(0, 0),
	"Allen": Vector2(0, 0),
	"Samurai": Vector2(25, -27),
	"Ninja": Vector2(0, -15),
	"Raider": Vector2(0, -30)
}

func _ready():
	Global.p1_team.clear()
	Global.p2_team.clear()
	
	fight_button.disabled = true
	fight_button.focus_mode = Control.FOCUS_NONE
	
	for anim in [p1_anim, p2_anim]:
		anim.visible = false
		anim.modulate = Color.WHITE
		
	for lbl in [p1_name_label, p2_name_label]:
		if lbl:
			lbl.text = ""
			
	collect_character_buttons(self)
	sort_buttons_grid_order()
	
	# Gumawa ng P1 (Blue) at P2 (Red) Selection Borders
	p1_border = create_cursor_border(Color("#00b4ff"), 5)
	p2_border = create_cursor_border(Color("#ff2a2a"), 5)
	
	# Hintayin ang 1 frame para sigurado ang final layout positions ng GridContainer
	await get_tree().process_frame
	update_cursor_visuals()
	update_ui()
func create_cursor_border(border_col: Color, thickness: int) -> Panel:
	var box = Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.z_index = 20
	
	var style = StyleBoxFlat.new()
	style.draw_center = false # 100% HOLLOW / TRANSPARENT CENTER (Border lines lang!)
	style.border_color = border_col
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(4)
	box.add_theme_stylebox_override("panel", style)
	
	add_child(box)
	box.visible = false
	return box

func place_border_on_button(border: Panel, btn: BaseButton, inset: float = 0.0):
	if not border or not btn:
		return
	border.visible = true
	border.global_position = btn.global_position + Vector2(inset, inset)
	border.size = btn.size - Vector2(inset * 2.0, inset * 2.0)

func collect_character_buttons(node: Node):
	for child in node.get_children():
		if child is BaseButton and child != fight_button:
			child.focus_mode = Control.FOCUS_NONE
			child.modulate = Color.WHITE
			char_buttons.append(child)
		collect_character_buttons(child)

func sort_buttons_grid_order():
	char_buttons.sort_custom(func(a: BaseButton, b: BaseButton):
		if abs(a.global_position.y - b.global_position.y) > 25.0:
			return a.global_position.y < b.global_position.y
		return a.global_position.x < b.global_position.x
	)
	button_char_names.clear()
	for btn in char_buttons:
		button_char_names.append(detect_char_name(btn.name))

func detect_char_name(node_name: String) -> String:
	var n = node_name.to_lower()
	if "baby" in n: return "Baby Head"
	if "bumble" in n: return "Bumble Bee"
	if "barbarian2" in n or "barbarian_2" in n or "rick" in n: return "Rick"
	if "barbarian" in n: return "Barbarian"
	if "allen" in n: return "Allen"
	if "samurai" in n: return "Samurai"
	if "ninja" in n: return "Ninja"
	if "raider" in n: return "Raider"
	return "Baby Head"

func _input(event):
	if char_buttons.is_empty():
		return

	# TURN 1: PLAYER 1 NAVIGATION & PICK
	if Global.p1_team.size() < 1:
		if event.is_action_pressed("p1_leftt"):
			move_spatial(Vector2.LEFT)
		elif event.is_action_pressed("p1_rightt"):
			move_spatial(Vector2.RIGHT)
		elif event.is_action_pressed("p1_up"):
			move_spatial(Vector2.UP)
		elif event.is_action_pressed("p1_down"):
			move_spatial(Vector2.DOWN)
		elif event.is_action_pressed("p1_attack"):
			p1_locked_index = cursor_index
			char_buttons[cursor_index].emit_signal("pressed")
			cursor_index = 0
			update_cursor_visuals()

	# TURN 2: PLAYER 2 NAVIGATION & PICK
	elif Global.p2_team.size() < 1:
		if event.is_action_pressed("p2_leftt"):
			move_spatial(Vector2.LEFT)
		elif event.is_action_pressed("p2_rightt"):
			move_spatial(Vector2.RIGHT)
		elif event.is_action_pressed("p2_up"):
			move_spatial(Vector2.UP)
		elif event.is_action_pressed("p2_down"):
			move_spatial(Vector2.DOWN)
		elif event.is_action_pressed("p2_attack"):
			p2_locked_index = cursor_index
			char_buttons[cursor_index].emit_signal("pressed")
			update_cursor_visuals()

	# BOTH LOCKED IN: PRESS START O A PARA MAG-FIGHT!
	else:
		if event.is_action_pressed("return_to_select") or event.is_action_pressed("p1_attack") or event.is_action_pressed("p2_attack"):
			_on_fight_button_pressed()

func move_spatial(dir: Vector2):
	var current_btn = char_buttons[cursor_index]
	var current_center = current_btn.global_position + (current_btn.size * 0.5)
	var best_index = cursor_index
	var best_score = INF

	for i in range(char_buttons.size()):
		if i == cursor_index:
			continue
		var target_btn = char_buttons[i]
		var target_center = target_btn.global_position + (target_btn.size * 0.5)
		var diff = target_center - current_center

		var in_direction = false
		var primary_dist = 0.0
		var cross_dist = 0.0

		if dir == Vector2.RIGHT and diff.x > 15.0:
			in_direction = true
			primary_dist = diff.x
			cross_dist = abs(diff.y)
		elif dir == Vector2.LEFT and diff.x < -15.0:
			in_direction = true
			primary_dist = -diff.x
			cross_dist = abs(diff.y)
		elif dir == Vector2.DOWN and diff.y > 15.0:
			in_direction = true
			primary_dist = diff.y
			cross_dist = abs(diff.x)
		elif dir == Vector2.UP and diff.y < -15.0:
			in_direction = true
			primary_dist = -diff.y
			cross_dist = abs(diff.x)

		if in_direction:
			var score = primary_dist + (cross_dist * 3.0)
			if score < best_score:
				best_score = score
				best_index = i

	if best_index != cursor_index:
		cursor_index = best_index
		update_cursor_visuals()

func update_cursor_visuals():
	# P1 BLUE BORDER (Habang pumipili o kung naka-lock in na)
	if Global.p1_team.size() < 1:
		place_border_on_button(p1_border, char_buttons[cursor_index], 0.0)
		p2_border.visible = false
	else:
		if p1_locked_index >= 0 and p1_locked_index < char_buttons.size():
			place_border_on_button(p1_border, char_buttons[p1_locked_index], 0.0)

		# P2 RED BORDER (Bahagyang naka-inset nang 4px kung nakatapat sa P1 border para kita pareho!)
		var p2_target_idx = cursor_index if Global.p2_team.size() < 1 else p2_locked_index
		if p2_target_idx >= 0 and p2_target_idx < char_buttons.size():
			var inset = 4.0 if p2_target_idx == p1_locked_index else 0.0
			place_border_on_button(p2_border, char_buttons[p2_target_idx], inset)

	# LIVE PREVIEW: Ipakita agad ang idle showcase ng naka-highlight na character!
	if Global.p1_team.size() < 1 and cursor_index < button_char_names.size():
		show_showcase(1, button_char_names[cursor_index], false)
	elif Global.p2_team.size() < 1 and cursor_index < button_char_names.size():
		show_showcase(2, button_char_names[cursor_index], false)

func show_showcase(player_num: int, char_name: String, is_locked: bool):
	var anim = p1_anim if player_num == 1 else p2_anim
	var lbl = p1_name_label if player_num == 1 else p2_name_label
	
	anim.visible = true
	anim.play(char_name)
	anim.scale = showcase_scales.get(char_name, Vector2(1.0, 1.0))
	anim.offset = showcase_offsets.get(char_name, Vector2.ZERO)
	if player_num == 2 and char_name == "Samurai":
		anim.offset.x -= 45.0
		
	anim.modulate = Color(1, 1, 1, 1.0) if is_locked else Color(1, 1, 1, 0.78)
	
	if lbl:
		lbl.text = char_name.to_upper()

func pick_character(char_name: String):
	if Global.p1_team.size() < 1:
		Global.p1_team.append(char_name)
		show_showcase(1, char_name, true)
			
	elif Global.p2_team.size() < 1:
		Global.p2_team.append(char_name)
		show_showcase(2, char_name, true)
			
	update_ui()

func update_ui():
	if Global.p1_team.size() < 1:
		status_label.text = "PLAYER 1: SELECT YOUR FIGHTER"
		fight_button.disabled = true
	elif Global.p2_team.size() < 1:
		status_label.text = "PLAYER 2: SELECT YOUR FIGHTER"
		fight_button.disabled = true
	else:
		status_label.text = Global.p1_team[0].to_upper() + "  VS  " + Global.p2_team[0].to_upper() + "\nPRESS START TO FIGHT!"
		fight_button.disabled = false

# --- BUTTON SIGNALS ---
func _on_baby_head_pressed():
	pick_character("Baby Head")

func _on_bumble_bee_pressed():
	pick_character("Bumble Bee")

func _on_barbarian_pressed() -> void:
	pick_character("Barbarian")
	
func _on_barbarian_2_pressed() -> void:
	pick_character("Rick")

func _on_allen_pressed() -> void:
	pick_character("Allen")

func _on_samurai_pressed() -> void:
	pick_character("Samurai")

func _on_ninja_pressed() -> void:
	pick_character("Ninja")

func _on_raider_pressed() -> void:
	pick_character("Raider")

func _on_fight_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/battle_arena.tscn")
