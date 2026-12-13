extends Control

const ButtonFx = preload("res://scripts/ButtonFx.gd")

const VELOCIDADE = 100.0
const TEMPO_QUEDA = 2.4
const TEMPO_SUBIDA = 2.2
const PAUSA = 0.6                       # espera com a garra fora da tela
const ESCALA_ICONE = 2
const FORMA = "circulo"

const PONTO_DEDOS = Vector2(125, 670)   # pixel entre os dedos, dentro da imagem da Garra (1280x720)
const DISTANCIA_GARRA = 800.0           # quanto a garra sobe até sair da tela
const ESTEIRA_Y = 0.83                  # altura da esteira, em proporção da tela
const CENTRO_X = 0.5                    # x da máquina, em proporção da tela
const FIM_X = 1                         # x onde o item some, em proporção da tela

onready var play_button = $CenterContainer/VBoxContainer/PlayButton
onready var stack_button = $CenterContainer/VBoxContainer/StackButton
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

	# Distância do centro do sprite da Garra até o ponto entre os dedos
	offset_item = (PONTO_DEDOS - garra.texture.get_size() / 2.0).round()

	# A garra desce até os dedos chegarem na altura da esteira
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
	play_button.grab_focus()
	
	# animações legais para os botões
	play_button.add_child(ButtonFx.new())
	quit_button.add_child(ButtonFx.new())
	stack_button.add_child(ButtonFx.new())
	stack_button.connect("mouse_entered", self, "_on_PlayButton_mouse_entered")
	stack_button.connect("focus_entered", self, "_on_PlayButton_mouse_entered")

	play_button.connect("focus_entered", self, "_on_PlayButton_mouse_entered")
	quit_button.connect("focus_entered", self, "_on_QuitButton_mouse_entered")
	_ciclo()

func _on_play_pressed():
	$click_play.play()
	get_tree().change_scene("res://scenes/Main.tscn")

func _on_stack_pressed():
	$click_play.play()
	get_tree().change_scene("res://scenes/StackSelect.tscn")

func _on_PlayButton_mouse_entered():
	$hover.play()


func _on_quit_pressed():
	$click_exit.play()
	get_tree().quit()

func _on_QuitButton_mouse_entered():
	$hover.play()


# ---------- Máquina ----------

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

# ---------- Ciclo da garra ----------

func _ciclo():
	while true:
		if not is_inside_tree(): return

		# A garra nasce fora da tela já segurando o item
		var item = Sprite.new()
		Sprites.apply(item, FORMA)
		item.scale = Vector2.ONE * Sprites.PIXEL_SCALE
		item.position = garra_cima + offset_item
		items_layer.add_child(item)

		# Desce com o item
		tween_garra.interpolate_property(garra, "position", garra_cima, garra_baixo, TEMPO_QUEDA, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		tween_garra.interpolate_property(item, "position", garra_cima + offset_item, garra_baixo + offset_item, TEMPO_QUEDA, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		tween_garra.start()
		yield(tween_garra, "tween_all_completed")
		if not is_inside_tree(): return

		# Solta o item: ele segue sozinho pela esteira (sem yield, roda em paralelo)
		_levar_item(item)

		# A garra sobe para fora da tela
		tween_garra.interpolate_property(garra, "position", garra_baixo, garra_cima, TEMPO_SUBIDA, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		tween_garra.start()
		yield(tween_garra, "tween_all_completed")
		if not is_inside_tree(): return

		# Só então começa o próximo item
		yield(get_tree().create_timer(PAUSA), "timeout")
# ---------- Caminho do item na esteira ----------

func _levar_item(item):
	var tela = get_viewport_rect().size
	var forma_refinada = FORMA + "_branco"

	var p_esteira = garra_baixo + offset_item
	var p_centro = Vector2(round(tela.x * CENTRO_X), p_esteira.y)
	var p_fim = Vector2(round(tela.x * FIM_X), p_esteira.y)

	var tw = Tween.new()
	item.add_child(tw)

	# Anda pela esteira até a máquina
	var t2 = p_esteira.distance_to(p_centro) / VELOCIDADE
	tw.interpolate_property(item, "position", p_esteira, p_centro, t2, Tween.TRANS_LINEAR)
	tw.start()
	yield(tw, "tween_all_completed")
	if not is_inside_tree(): return

	# Refinamento na máquina
	_bump(node_maquina, 0.15)
	yield(get_tree().create_timer(0.25), "timeout")
	if not is_inside_tree(): return

	Sprites.apply(item, forma_refinada)
	_bump(node_maquina, 0.08)

	# Segue até o fim da esteira e some
	var t4 = p_centro.distance_to(p_fim) / VELOCIDADE
	tw.interpolate_property(item, "position", p_centro, p_fim, t4, Tween.TRANS_LINEAR)
	tw.interpolate_property(item, "modulate:a", 1.0, 0.0, 0.4, Tween.TRANS_LINEAR, Tween.EASE_IN, t4 - 0.4)
	tw.start()
	yield(tw, "tween_all_completed")
	if not is_inside_tree(): return

	item.queue_free()




