extends Control

const FONT = preload("res://random bullshit/Monocraft.otf")
const ButtonFx = preload("res://scripts/ButtonFx.gd")
const CLICK = preload("res://random bullshit/efeitos sonoros/click.wav")
const MENU_THEME = preload("res://scenes/menu_theme.tres")

func _ready():
	var bg = ColorRect.new()
	bg.color = Color(0.15, 0.13, 0.19)
	bg.rect_size = Vector2(1280, 720)
	add_child(bg)
	var font = DynamicFont.new()
	font.font_data = FONT
	font.size = 28
	var title = Label.new()
	title.text = "MODO PILHA"
	title.align = Label.ALIGN_CENTER
	title.rect_position = Vector2(0, 180)
	title.rect_size = Vector2(1280, 40)
	title.add_font_override("font", font)
	add_child(title)
	var options = [["HISTÓRIA", "StoryMode"], ["INFINITO", "StackMode"], ["VOLTAR", "MainMenu"]]
	for i in range(options.size()):
		var button = Button.new()
		button.text = options[i][0]
		button.theme = MENU_THEME
		button.add_font_override("font", font)
		button.rect_position = Vector2(490, 280 + i * 90)
		button.rect_size = Vector2(300, 64)
		button.connect("pressed", self, "_go", [options[i][1]])
		button.connect("mouse_entered", self, "_click")
		add_child(button)
		button.add_child(ButtonFx.new())

func _click():
	var player = AudioStreamPlayer.new()
	player.stream = CLICK
	player.volume_db = -15.0
	add_child(player)
	player.play()
	player.connect("finished", player, "queue_free")

func _go(scene):
	get_tree().change_scene("res://scenes/%s.tscn" % scene)
