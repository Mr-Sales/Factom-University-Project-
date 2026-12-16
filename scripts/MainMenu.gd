extends Control

const ButtonFx = preload("res://scripts/ButtonFx.gd")

const VELOCIDADE = 100.0
const TEMPO_QUEDA = 2.4
const TEMPO_SUBIDA = 2.2
const PAUSA = 0.6
const ESCALA_ICONE = 2
const FORMA = "circulo"

const PONTO_DEDOS = Vector2(125, 670)
const DISTANCIA_GARRA = 800.0
const ESTEIRA_Y = 0.83
const CENTRO_X = 0.5
const FIM_X = 1

onready var play_button = $CenterContainer/VBoxContainer/PlayButton
onready var stack_button = $CenterContainer/VBoxContainer/StackRow/StackButton
onready var stack_nd_button = $CenterContainer/VBoxContainer/StackRow/StackNDButton
onready var quit_button = $CenterContainer/VBoxContainer/QuitButton
onready var items_layer = $ItemsLayer
onready var machine_layer = $MachineLayer
onready var garra = $Garra

var node_maquina = null
var tween_garra = null

var garra_baixo = Vector2.ZERO
var garra_cima = Vector2.ZERO
var offset_item = Vector2.ZERO

func _ready():
	var tela = get_viewport_rect().size
	var garra_editor = garra.position.round()

	offset_item = (PONTO_DEDOS - garra.texture.get_size() / 2.0).round()

	var y_esteira = round(tela.y * ESTEIRA_Y)
	garra_baixo = Vector2(garra_editor.x, y_esteira - offset_item.y).round()
	garra_cima = (garra_baixo - Vector2(0, DISTANCIA_GARRA)).round()
	garra.position = garra_cima

	tween_garra = Tween.new()
	add_child(tween_garra)

	var pos_maquina = Vector2(round(tela.x * CENTRO_X), y_esteira)
	node_maquina = _criar_maquina("estado_circulo", pos_maquina, "circulo")

	play_button.connect("pressed", self, "_on_play_pressed")
	quit_button.connect("pressed", self, "_on_quit_pressed")
	stack_button.connect("pressed", self, "_on_stack_pressed")
	stack_nd_button.connect("pressed", self, "_on_stack_nd_pressed")
	play_button.grab_focus()

	play_button.add_child(ButtonFx.new())
	quit_button.add_child(ButtonFx.new())
	stack_button.add_child(ButtonFx.new())
	stack_nd_button.add_child(ButtonFx.new())

	stack_button.connect("mouse_entered", self, "_on_PlayButton_mouse_entered")
	stack_button.connect("focus_entered", self, "_on_PlayButton_mouse_entered")
	stack_nd_button.connect("mouse_entered", self, "_on_PlayButton_mouse_entered")
	stack_nd_button.connect("focus_entered", self, "_on_PlayButton_mouse_entered")
	play_button.connect("focus_entered", self, "_on_PlayButton_mouse_entered")
	quit_button.connect("focus_entered", self, "_on_QuitButton_mouse_entered")
	_ciclo()

func _on_play_pressed():
	$click_play.play()
	get_tree().change_scene("res://scenes/Main.tscn")

func _on_stack_pressed():
	$click_play.play()
	get_tree().change_scene("res://scenes/StackMode.tscn")

func _on_stack_nd_pressed():
	$click_play.play()
	get_tree().change_scene("res://scenes/StackNDMode.tscn")

func _on_PlayButton_mouse_entered():
	$hover.play()

func _on_quit_pressed():
	$click_exit.play()
	get_tree().quit()

func _on_QuitButton_mouse_entered():
	$hover.play()

func _criar_maquina(sprite_nome, pos, icone_nome = ""):
	var holder = Node2D.new()
	holder.position = pos
	machine_layer.add_child(holder)

	var s = Sprite.new()
	Sprites.apply(s, sprite_nome)
	s.scale = Vector2.ONE * Sprites.PIXEL_SCALE
	holder.add_child(s)

	if icone_nome != "":
		var ico = Sprite.new()
		Sprites.apply(ico, icone_nome)
		ico.scale = Vector2.ONE * ESCALA_ICONE
		holder.add_child(ico)

	return holder

func _bump(holder, forca = 0.12):
	if holder == null:
		return
	var tw = Tween.new()
	holder.add_child(tw)
	tw.interpolate_property(holder, "scale", Vector2.ONE * (1.0 + forca), Vector2.ONE, 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
	tw.connect("tween_all_completed", tw, "queue_free")
	tw.start()

func _ciclo():
	while true:
		if not is_inside_tree(): return

		var item = Sprite.new()
		Sprites.apply(item, FORMA)
		item.scale = Vector2.ONE * Sprites.PIXEL_SCALE
		item.position = garra_cima + offset_item
		items_layer.add_child(item)

		tween_garra.interpolate_property(garra, "position", garra_cima, garra_baixo, TEMPO_QUEDA, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		tween_garra.interpolate_property(item, "position", garra_cima + offset_item, garra_baixo + offset_item, TEMPO_QUEDA, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		tween_garra.start()
		yield(tween_garra, "tween_all_completed")
		if not is_inside_tree(): return

		_levar_item(item)

		tween_garra.interpolate_property(garra, "position", garra_baixo, garra_cima, TEMPO_SUBIDA, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		tween_garra.start()
		yield(tween_garra, "tween_all_completed")
		if not is_inside_tree(): return

		yield(get_tree().create_timer(PAUSA), "timeout")

func _levar_item(item):
	var tela = get_viewport_rect().size
	var forma_refinada = FORMA + "_branco"

	var p_esteira = garra_baixo + offset_item
	var p_centro = Vector2(round(tela.x * CENTRO_X), p_esteira.y)
	var p_fim = Vector2(round(tela.x * FIM_X), p_esteira.y)

	var tw = Tween.new()
	item.add_child(tw)

	var t2 = p_esteira.distance_to(p_centro) / VELOCIDADE
	tw.interpolate_property(item, "position", p_esteira, p_centro, t2, Tween.TRANS_LINEAR)
	tw.start()
	yield(tw, "tween_all_completed")
	if not is_inside_tree(): return

	_bump(node_maquina, 0.15)
	yield(get_tree().create_timer(0.25), "timeout")
	if not is_inside_tree(): return

	Sprites.apply(item, forma_refinada)
	_bump(node_maquina, 0.08)

	var t4 = p_centro.distance_to(p_fim) / VELOCIDADE
	tw.interpolate_property(item, "position", p_centro, p_fim, t4, Tween.TRANS_LINEAR)
	tw.interpolate_property(item, "modulate:a", 1.0, 0.0, 0.4, Tween.TRANS_LINEAR, Tween.EASE_IN, t4 - 0.4)
	tw.start()
	yield(tw, "tween_all_completed")
	if not is_inside_tree(): return

	item.queue_free()
