extends Node2D

const Puzzle = preload("res://scripts/StackNDPuzzle.gd")
const ButtonFx = preload("res://scripts/ButtonFx.gd")
const Ring = preload("res://scripts/Ring.gd")
const UiStyle = preload("res://scripts/UiStyle.gd")
const MENU_THEME = preload("res://scenes/menu_theme.tres")
const FONT_DATA = preload("res://random bullshit/Monocraft.otf")

const TEX_PANEL = preload("res://random bullshit/botoes/botao_interface.png")
const TEX_MENU = preload("res://random bullshit/botoes/menu.png")
const TEX_MENU_HOVER = preload("res://random bullshit/botoes/menu_hover.png")
const TEX_JUNCTION = preload("res://sprites/circulo_amarelo.png")
const TEX_OK_DOT = preload("res://sprites/circulo_verde.png")
const TEX_BAD_DOT = preload("res://sprites/circulo_rosa.png")

const SFX_CLICK = preload("res://random bullshit/efeitos sonoros/click.wav")
const SFX_SELECT = preload("res://random bullshit/efeitos sonoros/blipSelect.wav")
const SFX_CLONE = preload("res://random bullshit/efeitos sonoros/colocar_maquina.mp3")
const SFX_POP = preload("res://random bullshit/efeitos sonoros/melhorar_maquina.mp3")
const SFX_FAIL = preload("res://random bullshit/efeitos sonoros/explosion.wav")
const SFX_ACCEPT = preload("res://random bullshit/efeitos sonoros/powerUp.wav")
const SFX_WIN = preload("res://random bullshit/efeitos sonoros/powerUp_maquinas.wav")
const BGM = preload("res://random bullshit/musicas/The Facsimile - Amos Roddy.mp3")

const CELL = 60.0
const SPEED = 420.0

const CREAM = Color(0.95, 0.85, 0.73)
const WHITE = Color(0.94, 0.92, 0.95)
const MUTED = Color(0.67, 0.66, 0.74)
const GREEN = Color(0.45, 0.92, 0.58)
const RED = Color(1.0, 0.42, 0.45)
const GOLD = Color(1.0, 0.80, 0.44)
const CYAN = Color(0.46, 0.84, 0.98)
const PINK = Color(0.98, 0.55, 0.82)
const BG = Color(0.15, 0.13, 0.19)
const PANEL_BG = Color(0.21, 0.20, 0.27)

const BRANCH_COLORS = [GOLD, CYAN, PINK, GREEN, CREAM, Color(0.75, 0.65, 1.0)]

enum { EDITING, RUNNING, FAILED, WON }
enum { PENDING, ACTIVE, PASSED, WRONG }
enum { READING, MOVING, AT_LAYER, BETWEEN }

var rng = RandomNumberGenerator.new()
var round_number = 0
var attempts = 0
var cases = []
var machines = []
var case_status = []
var last_signature = ""

var slot_positions = []
var start_pos = Vector2(140, 370)
var end_pos = Vector2(1100, 370)
var routes = {}
var junctions = []
var machine_buttons = []
var slot_feedback = {}

var textures = {}
var fonts = {}
var panel_style = null

var play_button = null
var reset_button = null
var menu_button = null

var sfx_click = null
var sfx_select = null
var sfx_clone = null
var sfx_pop = null
var sfx_fail = null
var sfx_accept = null
var sfx_win = null

var state = EDITING
var phase = READING
var case_index = -1
var read_index = 0
var read_stack = []
var layer = 0
var clones = []
var next_clone_id = 0
var timer = 0.0
var message = ""
var detail = ""

func _ready():
	rng.randomize()
	for size in [13, 15, 17, 20, 22]:
		var f = DynamicFont.new()
		f.font_data = FONT_DATA
		f.size = size
		f.use_filter = false
		f.use_mipmaps = false
		fonts[size] = f

	panel_style = UiStyle.nine(TEX_PANEL, 5, Sprites.PIXEL_SCALE)

	for shape in Puzzle.SHAPES:
		for key in [shape, shape + "_branco", "estado_" + shape]:
			textures[key] = Sprites.get_texture(key)
	for key in ["estado_inicio", "estado_inicio_limpo", "estado_fim", "esteira", "esteira_curva"]:
		textures[key] = Sprites.get_texture(key)

	sfx_click = _audio(SFX_CLICK, -15.0)
	sfx_select = _audio(SFX_SELECT, -12.0)
	sfx_clone = _audio(SFX_CLONE, -11.0)
	sfx_pop = _audio(SFX_POP, -11.0)
	sfx_fail = _audio(SFX_FAIL, -13.0)
	sfx_accept = _audio(SFX_ACCEPT, -10.0)
	sfx_win = _audio(SFX_WIN, -9.0)
	_audio(BGM, -14.0).play()

	_setup_layout()
	_setup_controls()
	_new_round()

func _audio(stream, volume):
	var p = AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume
	add_child(p)
	return p

func _setup_layout():
	slot_positions = [
		Vector2(380, 250),
		Vector2(380, 490),
		Vector2(620, 250),
		Vector2(620, 370),
		Vector2(620, 490),
		Vector2(860, 250),
		Vector2(860, 490),
	]

	routes["start>0"] = [Vector2(140, 370), Vector2(200, 370), Vector2(260, 370), Vector2(260, 310), Vector2(260, 250), Vector2(320, 250), Vector2(380, 250)]
	routes["start>1"] = [Vector2(140, 370), Vector2(200, 370), Vector2(260, 370), Vector2(260, 430), Vector2(260, 490), Vector2(320, 490), Vector2(380, 490)]

	routes["0>2"] = [Vector2(380, 250), Vector2(440, 250), Vector2(500, 250), Vector2(560, 250), Vector2(620, 250)]
	routes["0>3"] = [Vector2(380, 250), Vector2(440, 250), Vector2(500, 250), Vector2(500, 310), Vector2(500, 370), Vector2(560, 370), Vector2(620, 370)]
	routes["1>3"] = [Vector2(380, 490), Vector2(440, 490), Vector2(500, 490), Vector2(500, 430), Vector2(500, 370), Vector2(560, 370), Vector2(620, 370)]
	routes["1>4"] = [Vector2(380, 490), Vector2(440, 490), Vector2(500, 490), Vector2(560, 490), Vector2(620, 490)]

	routes["2>5"] = [Vector2(620, 250), Vector2(680, 250), Vector2(740, 250), Vector2(800, 250), Vector2(860, 250)]
	routes["3>5"] = [Vector2(620, 370), Vector2(680, 370), Vector2(740, 370), Vector2(740, 310), Vector2(740, 250), Vector2(800, 250), Vector2(860, 250)]
	routes["3>6"] = [Vector2(620, 370), Vector2(680, 370), Vector2(740, 370), Vector2(740, 430), Vector2(740, 490), Vector2(800, 490), Vector2(860, 490)]
	routes["4>6"] = [Vector2(620, 490), Vector2(680, 490), Vector2(740, 490), Vector2(800, 490), Vector2(860, 490)]

	routes["5>end"] = [Vector2(860, 250), Vector2(920, 250), Vector2(980, 250), Vector2(980, 310), Vector2(980, 370), Vector2(1040, 370), Vector2(1100, 370)]
	routes["6>end"] = [Vector2(860, 490), Vector2(920, 490), Vector2(980, 490), Vector2(980, 430), Vector2(980, 370), Vector2(1040, 370), Vector2(1100, 370)]

	# Pontos de BIFURCAÇÃO (onde ocorre clonagem em paralelo)
	junctions = [
		Vector2(260, 370),
		Vector2(500, 250),
		Vector2(500, 490),
		Vector2(740, 370),
	]

	for i in range(slot_positions.size()):
		var b = Button.new()
		b.name = "NDMachine_" + str(i)
		b.rect_position = slot_positions[i] - Vector2(43, 43)
		b.rect_size = Vector2(86, 86)
		b.focus_mode = Control.FOCUS_NONE
		for style_name in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_stylebox_override(style_name, StyleBoxEmpty.new())
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.connect("pressed", self, "_cycle_machine", [i, 1])
		b.connect("gui_input", self, "_on_machine_gui_input", [i])
		b.connect("mouse_entered", self, "_hover_sound")
		add_child(b)
		machine_buttons.append(b)

func _setup_controls():
	play_button = _make_button("PLAY", Rect2(446, 646, 180, 50), "_on_play")
	reset_button = _make_button("RESET", Rect2(654, 646, 180, 50), "_on_reset")

	menu_button = TextureButton.new()
	menu_button.texture_normal = TEX_MENU
	menu_button.texture_hover = TEX_MENU_HOVER
	menu_button.expand = true
	menu_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.rect_position = Vector2(1044, 636)
	menu_button.rect_size = Vector2(210, 66)
	menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	menu_button.add_child(ButtonFx.new())
	menu_button.connect("pressed", self, "_on_menu")
	menu_button.connect("mouse_entered", self, "_hover_sound")
	add_child(menu_button)

func _make_button(caption, rect, method):
	var b = Button.new()
	b.text = caption
	b.theme = MENU_THEME
	b.focus_mode = Control.FOCUS_NONE
	b.add_font_override("font", fonts[22])
	b.rect_position = rect.position
	b.rect_size = rect.size
	b.add_child(ButtonFx.new())
	b.connect("pressed", self, method)
	b.connect("mouse_entered", self, "_hover_sound")
	add_child(b)
	return b

func _hover_sound():
	sfx_click.play()

func _on_menu():
	sfx_click.play()
	get_tree().change_scene("res://scenes/MainMenu.tscn")

func _new_round():
	round_number += 1
	attempts = 0
	var data = Puzzle.generate(rng)
	while str(data.cases) == last_signature:
		data = Puzzle.generate(rng)
	last_signature = str(data.cases)
	cases = data.cases
	machines = data.machines
	_reset_run()

func _on_machine_gui_input(event, idx):
	if state != EDITING:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_RIGHT:
		_cycle_machine(idx, -1)

func _cycle_machine(idx, step):
	if state != EDITING:
		return
	var total = Puzzle.SHAPES.size() + 1
	machines[idx] = (machines[idx] + step + total) % total
	sfx_select.play()
	_update_controls()
	update()

func _op_label(op):
	if op == Puzzle.EPSILON:
		return "ε (livre)"
	return Puzzle.NAMES[op]

func _update_controls():
	play_button.disabled = state != EDITING
	reset_button.disabled = false
	for i in range(machine_buttons.size()):
		var b = machine_buttons[i]
		b.disabled = state != EDITING
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if state == EDITING else Control.CURSOR_ARROW
		if state == EDITING:
			b.hint_tooltip = "%s: %s | Esq: próximo, Dir: anterior" % [Puzzle.SLOT_NAMES[i], _op_label(machines[i])]
		else:
			b.hint_tooltip = ""

func _reset_run():
	state = EDITING
	phase = READING
	case_status.clear()
	for _c in cases:
		case_status.append(PENDING)
	case_index = -1
	read_index = 0
	read_stack.clear()
	clones.clear()
	slot_feedback.clear()
	layer = 0
	timer = 0.0
	message = "Configure os ramos do Autômato de Pilha Não-Determinístico"
	detail = "Clique nas máquinas (ou botão direito) para definir o POP ou ε; depois pressione PLAY."
	_update_controls()
	update()

func _on_reset():
	sfx_click.play()
	_reset_run()

func _on_play():
	if state != EDITING:
		return
	sfx_click.play()
	state = RUNNING
	attempts += 1
	_update_controls()
	_begin_case(0)

func _begin_case(idx):
	case_index = idx
	case_status[idx] = ACTIVE
	read_index = 0
	read_stack.clear()
	clones.clear()
	slot_feedback.clear()
	next_clone_id = 0
	layer = 0
	phase = READING
	timer = 0.20
	var goal_txt = "ACEITAR" if cases[idx].should_accept else "REJEITAR"
	message = "Sequência %d (%s): lendo entrada no INÍCIO" % [idx + 1, goal_txt]
	detail = "Empilhando símbolos antes de bifurcar pelos ramos."

func _spawn_ring(pos, color, r_from = 38.0, r_to = 90.0):
	var r = Ring.new()
	r.color = color
	r.radius_from = r_from
	r.radius_to = r_to
	r.position = pos
	r.z_index = 15
	add_child(r)

func _make_clone(label_name, stack_copy, processed_copy, slot_path, route_key, target_slot):
	var c = {
		"id": next_clone_id,
		"label": label_name,
		"stack": stack_copy.duplicate(),
		"processed": processed_copy.duplicate(),
		"slot_path": slot_path.duplicate(),
		"route": routes[route_key],
		"path_idx": 0,
		"pos": routes[route_key][0],
		"target_slot": target_slot,
		"alive": true,
		"finished": false,
		"accepted": false,
		"status_text": "Na esteira",
	}
	next_clone_id += 1
	return c

func _fork_from_start():
	layer = 1
	phase = MOVING
	clones = [
		_make_clone("Ramo A", read_stack, [], [0], "start>0", 0),
		_make_clone("Ramo B", read_stack, [], [1], "start>1", 1),
	]
	_spawn_ring(start_pos, GOLD, 44.0, 102.0)
	_spawn_ring(Vector2(260, 370), GOLD, 14.0, 44.0)
	sfx_clone.play()
	message = "Bifurcação no INÍCIO: 2 clones paralelos!"
	detail = "A pilha atual foi clonada para os ramos A1 e B1."

func _evaluate_layer():
	slot_feedback.clear()
	var any_alive = false
	var any_pop = false
	var any_fail = false

	for c in clones:
		if not c.alive or c.finished:
			continue
		var s = c.target_slot
		if s == -1:
			c.finished = true
			if c.stack.empty():
				c.accepted = true
				c.status_text = "ACEITO"
				any_pop = true
			else:
				c.alive = false
				c.accepted = false
				c.status_text = "SOBROU"
				any_fail = true
			continue

		var op = machines[s]
		if op == Puzzle.EPSILON:
			c.status_text = "ε: passou"
			if not slot_feedback.has(s):
				slot_feedback[s] = 0
			any_alive = true
		else:
			var top = Puzzle.pop_matching(c.stack, op)
			if top != -1:
				c.processed.append(top)
				c.status_text = "POP " + Puzzle.NAMES[top]
				slot_feedback[s] = 1
				_spawn_ring(slot_positions[s], GREEN, 40.0, 88.0)
				any_pop = true
				any_alive = true
			else:
				c.alive = false
				c.status_text = "MORREU"
				if not slot_feedback.has(s):
					slot_feedback[s] = -1
				_spawn_ring(slot_positions[s], RED, 40.0, 92.0)
				any_fail = true

	if any_pop:
		sfx_pop.play()
	if any_fail:
		sfx_fail.play()

	if layer == 4 or not any_alive:
		_finish_case()
		return

	phase = AT_LAYER
	timer = 0.48
	var alive_count = 0
	for c in clones:
		if c.alive:
			alive_count += 1
	message = "Camada %d: %d ramo(s) sobrevivente(s)" % [layer, alive_count]
	detail = "Ramos incompatíveis morrem (✖); os vivos continuam e podem bifurcar."

func _advance_after_layer():
	slot_feedback.clear()
	var next_clones = []
	var forked = false

	if layer == 1:
		layer = 2
		for c in clones:
			if not c.alive:
				continue
			var s = c.target_slot
			if s == 0:
				next_clones.append(_make_clone(c.label + "1", c.stack, c.processed, c.slot_path + [2], "0>2", 2))
				next_clones.append(_make_clone(c.label + "2", c.stack, c.processed, c.slot_path + [3], "0>3", 3))
				_spawn_ring(Vector2(500, 250), GOLD, 12.0, 36.0)
				forked = true
			elif s == 1:
				next_clones.append(_make_clone(c.label + "1", c.stack, c.processed, c.slot_path + [3], "1>3", 3))
				next_clones.append(_make_clone(c.label + "2", c.stack, c.processed, c.slot_path + [4], "1>4", 4))
				_spawn_ring(Vector2(500, 490), GOLD, 12.0, 36.0)
				forked = true
	elif layer == 2:
		layer = 3
		for c in clones:
			if not c.alive:
				continue
			var s = c.target_slot
			if s == 2:
				next_clones.append(_make_clone(c.label, c.stack, c.processed, c.slot_path + [5], "2>5", 5))
			elif s == 3:
				next_clones.append(_make_clone(c.label + "a", c.stack, c.processed, c.slot_path + [5], "3>5", 5))
				next_clones.append(_make_clone(c.label + "b", c.stack, c.processed, c.slot_path + [6], "3>6", 6))
				_spawn_ring(Vector2(740, 370), GOLD, 12.0, 36.0)
				forked = true
			elif s == 4:
				next_clones.append(_make_clone(c.label, c.stack, c.processed, c.slot_path + [6], "4>6", 6))
	elif layer == 3:
		layer = 4
		for c in clones:
			if not c.alive:
				continue
			var s = c.target_slot
			if s == 5:
				next_clones.append(_make_clone(c.label, c.stack, c.processed, c.slot_path, "5>end", -1))
			elif s == 6:
				next_clones.append(_make_clone(c.label, c.stack, c.processed, c.slot_path, "6>end", -1))

	if next_clones.empty():
		_finish_case()
		return

	clones = next_clones
	phase = MOVING
	if forked:
		sfx_clone.play()
		message = "Clones avançando para a camada %d..." % layer
		detail = "Cada bifurcação cria execuções independentes."
	else:
		message = "Seguindo para o FIM..." if layer == 4 else "Avançando para a camada %d..." % layer
		detail = "Verificando se algum ramo esvazia a pilha no FIM."

func _finish_case():
	var word_accepted = false
	for c in clones:
		if c.finished and c.accepted:
			word_accepted = true
			break

	var expected = cases[case_index].should_accept
	var ok = (word_accepted == expected)
	case_status[case_index] = PASSED if ok else WRONG

	if ok:
		sfx_accept.play()
		_spawn_ring(end_pos, GREEN, 46.0, 110.0)
		if expected:
			message = "Sequência %d: ACEITA corretamente!" % (case_index + 1)
			detail = "Pelo menos um ramo chegou ao FIM com a pilha vazia."
		else:
			message = "Sequência %d: REJEITADA corretamente!" % (case_index + 1)
			detail = "Nenhum ramo conseguiu aceitar a impureza."
	else:
		sfx_fail.play()
		_spawn_ring(end_pos, RED, 46.0, 110.0)
		if expected:
			message = "Sequência %d FALHOU: deveria aceitar" % (case_index + 1)
			detail = "Todos os ramos morreram ou sobraram minérios na pilha."
		else:
			message = "Sequência %d FALHOU: impureza aceita!" % (case_index + 1)
			detail = "Um dos caminhos deixou a sequência proibida chegar vazia ao FIM."

	phase = BETWEEN
	timer = 0.95

func _finish_run():
	if not case_status.has(WRONG):
		state = WON
		sfx_win.play()
		message = "DESAFIO APND CONCLUÍDO!"
		detail = "Todas as sequências válidas aceitas e impureza bloqueada. Gerando próxima fase..."
		timer = 2.1
	else:
		state = FAILED
		message = "Algumas sequências falharam"
		detail = "Pressione RESET para ajustar os ramos e tentar novamente."
	_update_controls()

func _process(delta):
	if state == WON:
		timer -= delta
		if timer <= 0.0:
			_new_round()
	elif state == RUNNING:
		if phase == MOVING:
			_move_clones(delta)
		else:
			timer -= delta
			if timer <= 0.0:
				match phase:
					READING:
						var w = cases[case_index].word
						if read_index < w.size():
							Puzzle.push_symbol(read_stack, w[read_index])
							read_index += 1
							sfx_click.play()
							timer = 0.28
						else:
							_fork_from_start()
					AT_LAYER:
						_advance_after_layer()
					BETWEEN:
						if case_index + 1 < cases.size():
							_begin_case(case_index + 1)
						else:
							_finish_run()
	update()

func _move_clones(delta):
	var all_arrived = true
	for c in clones:
		if not c.alive or c.finished:
			continue
		var route = c.route
		if c.path_idx >= route.size() - 1:
			continue
		all_arrived = false
		var remaining = SPEED * delta
		while remaining > 0.0 and c.path_idx < route.size() - 1:
			var target = route[c.path_idx + 1]
			var dist = c.pos.distance_to(target)
			if dist <= remaining:
				c.pos = target
				remaining -= dist
				c.path_idx += 1
			else:
				c.pos += (target - c.pos).normalized() * remaining
				remaining = 0.0
	if all_arrived:
		_evaluate_layer()

func _text(val, pos, size = 15, color = WHITE):
	draw_string(fonts[size], pos, str(val), color)

func _center_text(val, center, size = 15, color = WHITE):
	var w = fonts[size].get_string_size(str(val)).x
	_text(val, center - Vector2(w / 2.0, 0), size, color)

func _panel(rect):
	draw_rect(rect, PANEL_BG)
	draw_style_box(panel_style, rect)

func _sprite(key, center, size, color = Color.white):
	draw_texture_rect(textures[key], Rect2(center - Vector2.ONE * size / 2.0, Vector2.ONE * size), false, color)

func _ore(symbol, center, size = 26, refined = false):
	var key = Puzzle.SHAPES[symbol] + ("_branco" if refined else "")
	_sprite(key, center, size)

func _draw():
	if fonts.empty() or slot_positions.empty():
		return
	draw_rect(Rect2(0, 0, 1280, 720), BG)
	for x in range(20, 1280, 60):
		for y in range(190, 580, 60):
			draw_rect(Rect2(x, y, 2, 2), Color(1, 1, 1, 0.10))

	_draw_hud()
	_draw_routes()
	_draw_machines()
	_draw_clones()
	_draw_bottom()

func _draw_hud():
	_panel(Rect2(14, 10, 412, 166))
	_text("SEQUÊNCIAS (APND)", Vector2(28, 36), 17, CREAM)
	for i in range(cases.size()):
		var y = 62 + i * 28
		var st = case_status[i]
		var goal_ok = cases[i].should_accept
		var color = MUTED
		var label = "AGUARD."
		match st:
			ACTIVE:
				color = GOLD
				label = "RODANDO"
			PASSED:
				color = GREEN
				label = "OK"
			WRONG:
				color = RED
				label = "FALHOU"

		if st == ACTIVE:
			draw_rect(Rect2(24, y - 16, 392, 24), Color(0.36, 0.31, 0.28))

		_text(str(i + 1) + ".", Vector2(28, y), 15, color)
		for j in range(cases[i].word.size()):
			_ore(cases[i].word[j], Vector2(64 + j * 30, y - 5), 24)

		var badge_col = GREEN if goal_ok else RED
		var badge_txt = "ACEITAR" if goal_ok else "REJEITAR"
		_text(badge_txt, Vector2(168, y), 13, badge_col)
		_text(label, Vector2(288, y), 13, color)

		if st == PASSED:
			draw_texture_rect(TEX_OK_DOT, Rect2(388, y - 13, 14, 14), false)
		elif st == WRONG:
			draw_texture_rect(TEX_BAD_DOT, Rect2(388, y - 13, 14, 14), false)

	_panel(Rect2(438, 10, 414, 166))
	_text("FACTOM / PILHA NÃO-DETERMINÍSTICA", Vector2(454, 36), 17, CREAM)
	_text("Desafio %02d  |  Tentativas: %d" % [round_number, attempts], Vector2(454, 60), 15, GOLD)
	_text("1. INÍCIO: empilha e bifurca em clones.", Vector2(454, 88), 13, WHITE)
	_text("2. Máquina: POP exato ou ε; erro mata.", Vector2(454, 112), 13, WHITE)
	_text("3. FIM: aceita se >=1 ramo chegar vazio.", Vector2(454, 136), 13, WHITE)
	_text("Dica: clique dir. volta; 1 palavra é lixo!", Vector2(454, 158), 13, MUTED)

	_panel(Rect2(864, 10, 402, 166))
	_text("PILHAS ATIVAS (RAMOS)", Vector2(880, 36), 17, CREAM)

	if state == RUNNING and phase == READING:
		_text("INÍCIO:", Vector2(880, 68), 15, GOLD)
		for j in range(read_stack.size()):
			_ore(read_stack[j], Vector2(972 + j * 32, 62), 24)
		if read_stack.empty():
			_text("Lendo...", Vector2(972, 68), 15, MUTED)
	elif clones.empty():
		_text("Pressione PLAY para simular os ramos.", Vector2(880, 88), 13, MUTED)
	else:
		var max_rows = min(clones.size(), 4)
		for i in range(max_rows):
			var c = clones[i]
			var y = 62 + i * 28
			var col = BRANCH_COLORS[c.id % BRANCH_COLORS.size()]
			if not c.alive and not c.accepted:
				col = RED
			elif c.accepted:
				col = GREEN
			_text(c.label, Vector2(878, y), 13, col)
			if c.stack.empty():
				_text("VAZIA", Vector2(980, y), 13, GREEN if c.alive or c.accepted else RED)
			else:
				for j in range(c.stack.size()):
					_ore(c.stack[j], Vector2(988 + j * 26, y - 5), 22)
				_text("<", Vector2(988 + c.stack.size() * 26 - 6, y), 13, GOLD)
			_text(c.status_text, Vector2(1134, y), 13, col)
		if clones.size() > 4:
			_text("+%d ramo(s) paralelo(s)" % (clones.size() - 4), Vector2(880, 164), 13, MUTED)

func _draw_routes():
	for pass_straight in [false, true]:
		for key in routes:
			var path = routes[key]
			for i in range(1, path.size() - 1):
				var d_in = (path[i] - path[i - 1]) / CELL
				var d_out = (path[i + 1] - path[i]) / CELL
				var is_straight = (d_in == d_out)
				if is_straight != pass_straight:
					continue
				var tex_key = "esteira" if is_straight else "esteira_curva"
				var angle = d_out.angle() if is_straight else _curve_rotation(d_in, d_out)
				draw_set_transform(path[i], angle, Vector2.ONE)
				_sprite(tex_key, Vector2.ZERO, CELL, Color(1, 1, 1, 0.9))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for jpos in junctions:
		draw_texture_rect(TEX_JUNCTION, Rect2(jpos - Vector2(11, 11), Vector2(22, 22)), false)

func _curve_rotation(d_in, d_out):
	var sides = [-d_in, d_out]
	if sides.has(Vector2.LEFT) and sides.has(Vector2.UP):
		return PI / 2.0
	if sides.has(Vector2.UP) and sides.has(Vector2.RIGHT):
		return PI
	if sides.has(Vector2.RIGHT) and sides.has(Vector2.DOWN):
		return 3.0 * PI / 2.0
	return 0.0

func _draw_machines():
	_sprite("estado_inicio", start_pos, 96)
	_center_text("INÍCIO", start_pos + Vector2(0, 62), 15, CREAM)

	_sprite("estado_fim", end_pos, 96)
	_center_text("FIM", end_pos + Vector2(0, 62), 15, CREAM)

	for i in range(slot_positions.size()):
		var center = slot_positions[i]
		var op = machines[i]
		var btn = machine_buttons[i]

		if state == EDITING and (btn.is_hovered() or btn.has_focus()):
			draw_arc(center, 46, 0, TAU, 48, CREAM, 2.5, true)

		if slot_feedback.has(i):
			var fb = slot_feedback[i]
			var fb_col = GREEN if fb == 1 else (RED if fb == -1 else GOLD)
			draw_arc(center, 47, 0, TAU, 48, fb_col, 4.0, true)

		if op == Puzzle.EPSILON:
			_sprite("estado_inicio_limpo", center, 86)
			_center_text("ε", center + Vector2(0, 8), 22, Color(0.14, 0.11, 0.16))
		else:
			var shape = Puzzle.SHAPES[op]
			_sprite("estado_" + shape, center, 86)
			_ore(op, center, 38)

		var label_text = "%s: %s" % [Puzzle.SLOT_NAMES[i], "ε" if op == Puzzle.EPSILON else Puzzle.NAMES[op]]
		var label_y = center.y + 52 if i == 3 else center.y + 56
		var w = fonts[13].get_string_size(label_text).x + 12
		draw_rect(Rect2(center.x - w / 2.0, label_y - 14, w, 19), Color(0.12, 0.10, 0.16, 0.92))
		_center_text(label_text, Vector2(center.x, label_y), 13, CREAM)

func _draw_clones():
	if state != RUNNING:
		return

	if phase == READING:
		if not read_stack.empty():
			_draw_batch(start_pos + Vector2(0, -58), [], read_stack, GOLD)
		return

	for i in range(clones.size()):
		var c = clones[i]
		if not c.alive and phase != AT_LAYER:
			continue
		var offset_y = -46.0 - float(i % 2) * 28.0
		if layer == 4 and c.finished:
			offset_y = -58.0
		var col = BRANCH_COLORS[c.id % BRANCH_COLORS.size()]
		if not c.alive:
			col = RED
		elif c.accepted:
			col = GREEN
		_draw_batch(c.pos + Vector2(0, offset_y), c.processed, c.stack, col)

func _draw_batch(center, processed_list, stack_list, border_col):
	var count = max(1, processed_list.size() + stack_list.size())
	var w = 12 + count * 22
	var rect = Rect2(center.x - w / 2.0, center.y - 14, w, 28)
	draw_rect(rect, Color(0.09, 0.08, 0.13, 0.96))
	draw_rect(rect, border_col, false, 2.0)
	var x = rect.position.x + 15
	for s in processed_list:
		_ore(s, Vector2(x, center.y), 20, true)
		x += 22
	for s in stack_list:
		_ore(s, Vector2(x, center.y), 20, false)
		x += 22

func _draw_bottom():
	_panel(Rect2(14, 588, 1252, 118))
	var col = CREAM
	if state == FAILED:
		col = RED
	elif state == WON:
		col = GREEN
	elif state == RUNNING:
		col = GOLD

	_center_text(message, Vector2(640, 616), 20, col)
	_center_text(detail, Vector2(640, 636), 15, WHITE)

	var ok_count = case_status.count(PASSED)
	_text("Corretas: %d/%d" % [ok_count, cases.size()], Vector2(34, 670), 17, GREEN)
	_text("Edição: " + ("livre" if state == EDITING else "bloqueada"), Vector2(34, 694), 15, MUTED)
