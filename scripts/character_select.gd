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
		p1_anim.offset = showcase_offsets.get(char_name, Vector2.ZERO)
		
		if p1_name_label:
			p1_name_label.text = char_name.to_upper()
			
	# Player 2 Pick
	elif Global.p2_team.size() < 1:
		Global.p2_team.append(char_name)
		
		p2_anim.visible = true
		p2_anim.play(char_name)
		p2_anim.scale = showcase_scales.get(char_name, Vector2(1.0, 1.0))
		p2_anim.offset = showcase_offsets.get(char_name, Vector2.ZERO)
		if char_name == "Samurai":
			p2_anim.offset.x -= 45.0 
			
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
