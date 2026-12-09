extends Control

func _ready() -> void:
	Global.play_menu_bgm()

func _process(delta: float) -> void:
	pass

func _input(event):
	# Palitan ang "return_to_select" kung iba ang exact action name ng Xbox Start button mo sa Input Map (halimbawa: "start")
	if event.is_action_pressed("return_to_select"):
		_on_button_pressed()

func _on_button_pressed():
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")
