extends Button

func _ready():
	connect("pressed", self, "_on_pressed")

func _on_pressed():
	$"../../sons/click_exit".play()
	get_tree().change_scene("res://scenes/MainMenu.tscn")


func _on_BackButton_mouse_entered():
	$"../../sons/hover".play()
