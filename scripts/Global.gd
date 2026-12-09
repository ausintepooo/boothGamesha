extends Node

var p1_team: Array = []
var p2_team: Array = []

var menu_bgm_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var cursor_sfx_player: AudioStreamPlayer

var menu_bgm_stream: AudioStream = preload("res://assets/BgMusic-soundfx/menu_bgm.mp3") # Palitan kung iba ang filename ng BGM mo
var select_sfx_stream: AudioStream = preload("res://assets/BgMusic-soundfx/hero_select.wav") # Palitan kung iba ang filename ng lock-in SFX mo
var cursor_sfx_stream: AudioStream = preload("res://assets/BgMusic-soundfx/pick-hero.wav")

# Palitan ito kung may blank silence sa unahan ng pick-hero.wav (hal. 1.2 o 2.0)
const CURSOR_START_OFFSET: float = 0.0

func _ready():
	menu_bgm_player = AudioStreamPlayer.new()
	menu_bgm_player.volume_db = -10.0
	add_child(menu_bgm_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.stream = select_sfx_stream
	sfx_player.volume_db = 2.0
	add_child(sfx_player)

	cursor_sfx_player = AudioStreamPlayer.new()
	cursor_sfx_player.stream = cursor_sfx_stream
	cursor_sfx_player.volume_db = 6.0
	add_child(cursor_sfx_player)

func play_menu_bgm():
	if menu_bgm_stream and menu_bgm_player.stream != menu_bgm_stream:
		menu_bgm_player.stream = menu_bgm_stream
	if menu_bgm_player.stream and not menu_bgm_player.playing:
		menu_bgm_player.play()

func stop_menu_bgm():
	if menu_bgm_player and menu_bgm_player.playing:
		menu_bgm_player.stop()

func play_select_sfx():
	if sfx_player and sfx_player.stream:
		sfx_player.play()

func play_cursor_sfx():
	if cursor_sfx_player and cursor_sfx_player.stream:
		cursor_sfx_player.play(CURSOR_START_OFFSET)
