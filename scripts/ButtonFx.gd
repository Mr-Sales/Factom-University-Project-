extends Node
# Efeito de botão: cresce um pouco no hover e faz o pulinho ao clicar,
# igual ao de colocar máquina. Use como filho de qualquer Button.

export var hover_scale = 1.08
export var click_pulse = true

var button = null
var tween = null
var hovered = false
var focused = false

func _ready():
	button = get_parent()
	tween = Tween.new()
	add_child(tween)
	button.connect("mouse_entered", self, "_on_enter")
	button.connect("mouse_exited", self, "_on_exit")
	button.connect("focus_entered", self, "_on_focus_in")
	button.connect("focus_exited", self, "_on_focus_out")
	button.connect("button_down", self, "_on_down")
	button.connect("visibility_changed", self, "_on_visibility")

func _target():
	if button.disabled or not (hovered or focused):
		return 1.0
	return hover_scale

func _grow():
	button.rect_pivot_offset = button.rect_size / 2.0
	tween.stop_all()
	tween.remove_all()
	tween.interpolate_property(button, "rect_scale", button.rect_scale, Vector2.ONE * _target(), 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT)
	tween.start()

func _on_enter():
	hovered = true
	_grow()

func _on_exit():
	hovered = false
	_grow()

func _on_focus_in():
	focused = true
	_grow()

func _on_focus_out():
	focused = false
	_grow()

func _on_down():
	if not click_pulse:
		return
	button.rect_pivot_offset = button.rect_size / 2.0
	tween.stop_all()
	tween.remove_all()
	tween.interpolate_property(button, "rect_scale", Vector2.ONE * 0.88, Vector2.ONE * _target(), 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
	tween.start()

func _on_visibility():
	if not button.visible:
		hovered = false
		focused = false
		tween.stop_all()
		button.rect_scale = Vector2.ONE
