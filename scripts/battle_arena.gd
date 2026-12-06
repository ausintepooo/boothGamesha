extends Node2D

@onready var p1_spawn = $P1Spawn
@onready var p2_spawn = $P2Spawn

# I-add mo lang dito ang ibang characters pag nagawa mo na ang .tscn nila sa res://scenes/
var fighter_scenes = {
	"Baby Head": preload("res://scenes/baby_head.tscn")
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

func _ready():
	spawn_fighters()

func spawn_fighters():
	# Fallback ay "Baby Head" muna habang siya pa lang ang nasa fighter_scenes
	var p1_choice = Global.p1_team[0] if Global.p1_team.size() > 0 else "Baby Head"
	var p2_choice = Global.p2_team[0] if Global.p2_team.size() > 0 else "Baby Head"
	
	# Spawn Player 1
	if fighter_scenes.has(p1_choice):
		var p1 = fighter_scenes[p1_choice].instantiate()
		p1.global_position = p1_spawn.global_position
		p1.scale = arena_scales.get(p1_choice, Vector2(0.38, 0.38)) # <-- ITO YUNG KULANG
		if "player_id" in p1:
			p1.player_id = 1
		add_child(p1)
		
	# Spawn Player 2
	if fighter_scenes.has(p2_choice):
		var p2 = fighter_scenes[p2_choice].instantiate()
		p2.global_position = p2_spawn.global_position
		p2.scale = arena_scales.get(p2_choice, Vector2(0.38, 0.38)) # <-- ITO YUNG KULANG
		if "player_id" in p2:
			p2.player_id = 2
		# I-flip si P2 para nakaharap kay P1
		if p2.has_node("AnimatedSprite2D"):
			p2.get_node("AnimatedSprite2D").flip_h = true
		add_child(p2)
