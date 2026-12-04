extends Control

@onready var status_label = $StatusLabel
@onready var fight_button = $FightButton

# P1 at P2 Showcase nodes
@onready var p1_anim = $P1Showcase/AnimatedShowcase
@onready var p1_name_label = $P1Showcase/NameLabel

@onready var p2_anim = $P2Showcase/AnimatedShowcase
@onready var p2_name_label = $P2Showcase/NameLabel

var showcase_scales = {
	"Baby Head": Vector2(1.0, 1.0),
	"Bumble Bee": Vector2(2.8, 2.8),
	"Barbarian": Vector2(2.8, 2.8)
}

func _ready():
	Global.p1_team.clear()
	Global.p2_team.clear()
	
	fight_button.disabled = true
	
	# Itago muna pareho sa simula
	for anim in [p1_anim, p2_anim]:
		anim.visible = false
		anim.modulate = Color.WHITE
		
	for lbl in [p1_name_label, p2_name_label]:
		if lbl:
			lbl.text = ""
			
	update_ui()

func pick_character(char_name: String):
	# Player 1 Pick
	if Global.p1_team.size() < 1:
		Global.p1_team.append(char_name)
		
		p1_anim.visible = true
		p1_anim.play(char_name)
		p1_anim.scale = showcase_scales.get(char_name, Vector2(1.0, 1.0))
		
		if p1_name_label:
			p1_name_label.text = char_name.to_upper()
			
	# Player 2 Pick
	elif Global.p2_team.size() < 1:
		Global.p2_team.append(char_name)
		
		p2_anim.visible = true
		p2_anim.play(char_name)
		p2_anim.scale = showcase_scales.get(char_name, Vector2(1.0, 1.0))
		
		# Pulang tint kay P2 kapag mirror match (pareho sila ng pinili ni P1)
		if char_name in Global.p1_team:
			p2_anim.modulate = Color(1.0, 0.5, 0.5)
		else:
			p2_anim.modulate = Color.WHITE
			
		if p2_name_label:
			p2_name_label.text = char_name.to_upper()
			
	update_ui()

func update_ui():
	if Global.p1_team.size() < 1:
		status_label.text = "PLAYER 1: SELECT YOUR FIGHTER"
		fight_button.disabled = true
	elif Global.p2_team.size() < 1:
		status_label.text = "PLAYER 2: SELECT YOUR FIGHTER"
		fight_button.disabled = true
	else:
		status_label.text = Global.p1_team[0].to_upper() + "  VS  " + Global.p2_team[0].to_upper()
		fight_button.disabled = false

# --- BUTTON SIGNALS ---
func _on_baby_head_pressed():
	pick_character("Baby Head")

func _on_bumble_bee_pressed():
	pick_character("Bumble Bee")

func _on_barbarian_pressed() -> void:
	pick_character("Barbarian")
	
func _on_fight_button_pressed():
	get_tree().change_scene_to_file("res://scenes/battle_arena.tscn")
