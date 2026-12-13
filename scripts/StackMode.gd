extends Node2D

const Puzzle = preload("res://scripts/StackPuzzle.gd")
const ButtonFx = preload("res://scripts/ButtonFx.gd")
const FONT = preload("res://random bullshit/Monocraft.otf")
const MENU_THEME = preload("res://scenes/menu_theme.tres")
const CLICK = preload("res://random bullshit/efeitos sonoros/click.wav")
const SUCCESS = preload("res://random bullshit/efeitos sonoros/powerUp.wav")
const MACHINE_SOUND = preload("res://random bullshit/efeitos sonoros/melhorar_maquina.mp3")
const MUSIC = preload("res://random bullshit/musicas/The Facsimile - Amos Roddy.mp3")
const CELL = 60.0
const SPEED = 440.0
const CREAM = Color(0.95, 0.85, 0.73)
const WHITE = Color(0.94, 0.92, 0.95)
const MUTED = Color(0.67, 0.66, 0.74)
const GREEN = Color(0.57, 0.88, 0.63)
const RED = Color(1.0, 0.50, 0.49)
const GOLD = Color(1.0, 0.80, 0.44)
const BG = Color(0.15, 0.13, 0.19)
const PANEL = Color(0.23, 0.22, 0.29)
const EDGE = Color(0.42, 0.38, 0.48)

enum { EDITING, RUNNING, FAILED, WON }
enum { PENDING, ACTIVE, ACCEPTED, REJECTED }
enum { READING, MOVING, AT_MACHINE, BETWEEN }

var rng = RandomNumberGenerator.new()
var round_number = 0
var attempts = 0
var words = []
var machines = []
var word_status = []
var positions = []
var routes = []
var previous_rows = []
var previous_words = []
var machine_buttons = []
var textures = {}
var fonts = {}
var play_button
var reset_button
var click_sound
var success_sound
var machine_sound
var state = EDITING
var phase = READING
var word_index = -1
var read_index = 0
var stack = []
var processed = []
var segment = 0
var path_index = 0
var token_pos = Vector2.ZERO
var token_visible = false
var timer = 0.0
var active_machine = -1
var active_result = 0
var message = ""
var detail = ""

func _ready():
	rng.randomize()
	for size in [15, 17, 19, 22, 28]:
		var font = DynamicFont.new()
		font.font_data = FONT
		font.size = size
		fonts[size] = font
	for shape in Puzzle.SHAPES:
		for key in [shape, shape + "_branco", "estado_" + shape]:
			textures[key] = Sprites.get_texture(key)
	for key in ["estado_inicio", "estado_fim", "esteira", "esteira_curva"]:
		textures[key] = Sprites.get_texture(key)
	click_sound = _audio(CLICK, -15.0)
	success_sound = _audio(SUCCESS, -11.0)
	machine_sound = _audio(MACHINE_SOUND, -12.0)
	_audio(MUSIC, -13.0).play()
	play_button = _button("PLAY", Rect2(446, 642, 180, 54), "_on_play")
	reset_button = _button("RESET", Rect2(654, 642, 180, 54), "_on_reset")
	_button("MENU", Rect2(1112, 16, 144, 42), "_on_menu")
	_new_round()

func _audio(stream, volume):
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	add_child(player)
	return player

func _button(caption, rect, method):
	var button = Button.new()
	button.text = caption
	button.theme = MENU_THEME
	button.add_font_override("font", fonts[22])
	button.rect_position = rect.position
	button.rect_size = rect.size
	add_child(button)
	button.add_child(ButtonFx.new())
	button.connect("pressed", self, method)
	button.connect("mouse_entered", self, "_hover_sound")
	return button

func _hover_sound():
	click_sound.play()

func _on_menu():
	get_tree().change_scene("res://scenes/MainMenu.tscn")

func _new_round():
	round_number += 1
	attempts = 0
	var data = Puzzle.generate(rng)
	# Evita repetir o desafio imediatamente anterior, mesmo se o RNG coincidir.
	while data.words == previous_words:
		data = Puzzle.generate(rng)
	words = data.words
	previous_words = words.duplicate(true)
	machines = data.machines
	_generate_layout()
	_build_machine_buttons()
	_reset_run()

func _generate_layout():
	positions.clear()
	routes.clear()
	var count = machines.size() + 2
	var rows = []
	var changes = 0
	while changes < 2 or rows == previous_rows:
		rows = []
		changes = 0
		for i in range(count):
			rows.append(rng.randi_range(0, 2))
			if i > 0 and rows[i] != rows[i - 1]:
				changes += 1
	previous_rows = rows.duplicate()
	var start_x = (1280.0 - (count - 1) * 180.0) / 2.0
	for i in range(count):
		positions.append(Vector2(start_x + i * 180.0, 254.0 + rows[i] * 120.0))
	for i in range(count - 1):
		var a = positions[i]
		var b = positions[i + 1]
		var bend_x = a.x + CELL * rng.randi_range(1, 2)
		var path = [a]
		var point = a
		while point.x < bend_x:
			point.x += CELL
			path.append(point)
		while point.y != b.y:
			point.y += CELL * sign(b.y - point.y)
			path.append(point)
		while point.x < b.x:
			point.x += CELL
			path.append(point)
		routes.append(path)

func _build_machine_buttons():
	for button in machine_buttons:
		remove_child(button)
		button.queue_free()
	machine_buttons.clear()
	for i in range(machines.size()):
		var button = Button.new()
		button.name = "Machine_%d" % (i + 1)
		button.rect_position = positions[i + 1] - Vector2(47, 47)
		button.rect_size = Vector2(94, 94)
		for style in ["normal", "hover", "pressed", "disabled", "focus"]:
			button.add_stylebox_override(style, StyleBoxEmpty.new())
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.connect("pressed", self, "_cycle_machine", [i])
		button.connect("mouse_entered", self, "_hover_sound")
		add_child(button)
		machine_buttons.append(button)

func _cycle_machine(index):
	if state != EDITING:
		return
	machines[index] = (machines[index] + 1) % Puzzle.SHAPES.size()
	click_sound.play()
	_update_controls()
	update()

func _update_controls():
	play_button.disabled = state != EDITING
	reset_button.disabled = false
	for i in range(machine_buttons.size()):
		var button = machine_buttons[i]
		button.disabled = state != EDITING
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if state == EDITING else Control.CURSOR_ARROW
		button.hint_tooltip = "Máquina %d: %s | Clique para trocar" % [i + 1, Puzzle.NAMES[machines[i]]] if state == EDITING else ""

func _reset_run():
	state = EDITING
	phase = READING
	word_status.clear()
	for _word in words:
		word_status.append(PENDING)
	word_index = -1
	read_index = 0
	stack.clear()
	processed.clear()
	segment = 0
	path_index = 0
	token_visible = false
	token_pos = positions[0]
	active_machine = -1
	active_result = 0
	timer = 0.0
	message = "Configure a linha de produção"
	detail = "Clique nas máquinas para trocar o tipo; depois pressione PLAY."
	_update_controls()
	update()

func _on_reset():
	click_sound.play()
	# Mantém a configuração escolhida para permitir corrigir a tentativa.
	_reset_run()

func _on_play():
	if state != EDITING:
		return
	click_sound.play()
	state = RUNNING
	attempts += 1
	_update_controls()
	_begin_word(0)

func _begin_word(index):
	word_index = index
	word_status[index] = ACTIVE
	stack.clear()
	processed.clear()
	read_index = 0
	segment = 0
	path_index = 0
	token_pos = positions[0]
	token_visible = true
	active_machine = -1
	active_result = 0
	phase = READING
	timer = 0.18
	message = "Sequência %d: leitura da entrada" % (index + 1)
	detail = "INÍCIO: cada minério lido é empilhado (push)."

func _begin_segment(index):
	segment = index
	path_index = 0
	token_pos = routes[index][0]
	phase = MOVING
	active_machine = -1
	active_result = 0

func _arrive():
	if segment == routes.size() - 1:
		_finish_word()
		return
	active_machine = segment
	var top = Puzzle.pop_matching(stack, machines[segment])
	if top != -1:
		processed.append(top)
		active_result = 1
		machine_sound.play()
		message = "Máquina %d: topo compatível!" % (segment + 1)
		detail = "%s foi desempilhado (pop) e segue refinado até o Fim." % Puzzle.NAMES[top]
	else:
		active_result = -1 if not stack.empty() else 0
		message = "Máquina %d: nenhuma retirada" % (segment + 1)
		detail = "Pilha vazia: segue sem alteração." if stack.empty() else "O topo não corresponde à máquina. A pilha segue intacta."
	phase = AT_MACHINE
	timer = 0.42

func _finish_word():
	token_visible = false
	var accepted = stack.empty()
	word_status[word_index] = ACCEPTED if accepted else REJECTED
	message = "Sequência %d: %s" % [word_index + 1, "ACEITA" if accepted else "REJEITADA"]
	detail = "Todos os minérios foram refinados; pilha vazia." if accepted else "Ainda há minérios na pilha. O Fim não aceita a sequência."
	if accepted:
		success_sound.play()
	phase = BETWEEN
	timer = 0.9

func _finish_run():
	if not word_status.has(REJECTED):
		state = WON
		message = "DESAFIO CONCLUÍDO!"
		detail = "Todas as sequências aceitas. Gerando a próxima linha de produção..."
		success_sound.play()
		timer = 2.0
	else:
		state = FAILED
		message = "Algumas sequências não chegaram ao Fim"
		detail = "Pressione RESET para ajustar as máquinas e tentar novamente."
	_update_controls()

func _process(delta):
	if state == WON:
		timer -= delta
		if timer <= 0.0:
			_new_round()
	elif state == RUNNING:
		if phase == MOVING:
			_move_token(delta)
		else:
			timer -= delta
			if timer <= 0.0:
				match phase:
					READING:
						if read_index < words[word_index].size():
							Puzzle.push_symbol(stack, words[word_index][read_index])
							read_index += 1
							click_sound.play()
							timer = 0.30
						else:
							_begin_segment(0)
					AT_MACHINE:
						_begin_segment(segment + 1)
					BETWEEN:
						if word_index + 1 < words.size():
							_begin_word(word_index + 1)
						else:
							_finish_run()
	# Mantém o destaque de hover/foco e as animações visuais atualizados.
	update()

func _move_token(delta):
	var remaining = SPEED * delta
	var path = routes[segment]
	while remaining > 0.0 and path_index < path.size() - 1:
		var target = path[path_index + 1]
		var distance = token_pos.distance_to(target)
		if distance <= remaining:
			token_pos = target
			remaining -= distance
			path_index += 1
		else:
			token_pos += (target - token_pos).normalized() * remaining
			remaining = 0.0
	if path_index == path.size() - 1:
		_arrive()

# ---------- Renderização: reaproveita os atlas de sprites originais ----------
func _text(value, pos, size = 17, color = WHITE):
	draw_string(fonts[size], pos, str(value), color)

func _center_text(value, center, size = 17, color = WHITE):
	var width = fonts[size].get_string_size(str(value)).x
	_text(value, center - Vector2(width / 2.0, 0), size, color)

func _panel(rect, color = PANEL):
	draw_rect(rect, color)
	draw_rect(rect, EDGE, false, 2.0)

func _sprite(key, center, size, color = Color.white):
	draw_texture_rect(textures[key], Rect2(center - Vector2.ONE * size / 2.0, Vector2.ONE * size), false, color)

func _ore(symbol, center, size = 29, refined = false):
	var key = Puzzle.SHAPES[symbol] + ("_branco" if refined else "")
	_sprite(key, center, size)

func _draw():
	if fonts.empty() or positions.empty():
		return
	draw_rect(Rect2(0, 0, 1280, 720), BG)
	for x in range(10, 1280, 30):
		for y in range(185, 588, 30):
			draw_rect(Rect2(x, y, 2, 2), Color(1, 1, 1, 0.08))
	_draw_hud()
	_draw_routes()
	_draw_machines()
	if token_visible:
		_draw_token()
	_draw_bottom()

func _draw_hud():
	_panel(Rect2(14, 12, 344, 160))
	_text("SEQUÊNCIAS DE ENTRADA", Vector2(28, 39), 19, CREAM)
	for i in range(words.size()):
		var y = 65 + i * 39
		var status = word_status[i]
		var color = MUTED
		var label = "PENDENTE"
		match status:
			ACTIVE:
				color = GOLD
				label = "EM CURSO"
			ACCEPTED:
				color = GREEN
				label = "ACEITA"
			REJECTED:
				color = RED
				label = "REJEITADA"
		if status == ACTIVE:
			draw_rect(Rect2(23, y - 14, 326, 35), Color(0.37, 0.32, 0.29))
		_text(str(i + 1) + ".", Vector2(30, y + 10), 17, color)
		for j in range(words[i].size()):
			_ore(words[i][j], Vector2(75 + j * 43, y + 3), 35)
		_text(label, Vector2(223, y + 10), 15, color)
	_panel(Rect2(370, 12, 490, 160))
	_text("FACTOM / AUTÔMATO DE PILHA", Vector2(386, 39), 22, CREAM)
	_text("Desafio %02d  |  Tentativas %d" % [round_number, attempts], Vector2(386, 67), 17, GOLD)
	_text("1. INÍCIO: empilha os símbolos na ordem.", Vector2(386, 95), 17)
	_text("2. Máquina: retira só o topo compatível.", Vector2(386, 121), 17)
	_text("3. FIM: aceita apenas com a pilha vazia.", Vector2(386, 147), 17)
	_panel(Rect2(872, 12, 394, 160))
	_text("PILHA (LIFO)", Vector2(888, 40), 19, CREAM)
	var y_base = 146
	for i in range(3):
		var y = y_base - i * 27
		var slot = Rect2(890, y - 23, 54, 25)
		draw_rect(slot, BG)
		draw_rect(slot, GOLD if i == stack.size() - 1 else EDGE, false, 1.0)
		if i < stack.size():
			_ore(stack[i], Vector2(917, y - 10), 27)
			if i == stack.size() - 1:
				_text("< TOPO", Vector2(951, y - 3), 15, GOLD)
	if stack.empty():
		_text("Vazia", Vector2(951, 143), 15, GREEN)
	_text("Refinados:", Vector2(1080, 88), 15, MUTED)
	for i in range(processed.size()):
		_ore(processed[i], Vector2(1098 + i * 43, 121), 32, true)
	if processed.empty():
		_text("--", Vector2(1084, 122), 17, MUTED)

func _draw_routes():
	for path in routes:
		for i in range(1, path.size() - 1):
			var d_in = (path[i] - path[i - 1]) / CELL
			var d_out = (path[i + 1] - path[i]) / CELL
			var key = "esteira"
			var angle = d_out.angle()
			if d_in != d_out:
				key = "esteira_curva"
				angle = _curve_rotation(d_in, d_out)
			draw_set_transform(path[i], angle, Vector2.ONE)
			_sprite(key, Vector2.ZERO, CELL)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _curve_rotation(d_in, d_out):
	# Mesma orientação usada em Belt.gd (sprite base liga esquerda e baixo).
	var sides = [-d_in, d_out]
	if sides.has(Vector2.LEFT) and sides.has(Vector2.UP):
		return PI / 2.0
	if sides.has(Vector2.UP) and sides.has(Vector2.RIGHT):
		return PI
	if sides.has(Vector2.RIGHT) and sides.has(Vector2.DOWN):
		return 3.0 * PI / 2.0
	return 0.0

func _draw_machines():
	_sprite("estado_inicio", positions[0], 112)
	_sprite("estado_fim", positions.back(), 112)
	for i in range(machines.size()):
		var center = positions[i + 1]
		var shape = Puzzle.SHAPES[machines[i]]
		var button = machine_buttons[i]
		if state == EDITING and (button.is_hovered() or button.has_focus()):
			draw_arc(center, 52, 0, TAU, 48, CREAM, 2.0, true)
		if active_machine == i:
			var color = GREEN if active_result == 1 else (GOLD if active_result == -1 else MUTED)
			draw_arc(center, 53, 0, TAU, 48, color, 4.0, true)
		_sprite("estado_" + shape, center, 106)
		_ore(machines[i], center, 48)
		var label = "%d. %s" % [i + 1, Puzzle.NAMES[machines[i]]]
		var width = fonts[15].get_string_size(label).x + 14
		var label_rect = Rect2(center.x - width / 2.0, center.y + 51, width, 24)
		draw_rect(label_rect, BG)
		_center_text(label, center + Vector2(0, 68), 15, CREAM)
	if word_index >= 0 and not token_visible and (phase == BETWEEN or state == WON or state == FAILED):
		var color = GREEN if word_status[word_index] == ACCEPTED else RED
		draw_arc(positions.back(), 56, 0, TAU, 48, color, 4.0, true)

func _draw_token():
	# O lote mantém os minérios retirados como carga refinada; a pilha lógica
	# contém apenas os símbolos pendentes. Ambos viajam juntos até o FIM.
	var count = stack.size() + processed.size()
	if count == 0:
		return
	var width = 12 + count * 25
	var center = token_pos + Vector2(0, -34)
	var rect = Rect2(center.x - width / 2.0, center.y - 17, width, 34)
	draw_rect(rect, Color(0.10, 0.09, 0.14, 0.97))
	draw_rect(rect, GOLD, false, 2.0)
	var x = rect.position.x + 18
	for symbol in processed:
		_ore(symbol, Vector2(x, center.y), 24, true)
		x += 25
	for symbol in stack:
		_ore(symbol, Vector2(x, center.y), 24)
		x += 25

func _draw_bottom():
	_panel(Rect2(14, 580, 1252, 126))
	var color = CREAM
	if state == FAILED:
		color = RED
	elif state == WON:
		color = GREEN
	elif state == RUNNING:
		color = GOLD
	_center_text(message, Vector2(640, 609), 22, color)
	_center_text(detail, Vector2(640, 632), 17, WHITE)
	var accepted_count = word_status.count(ACCEPTED)
	_text("Aceitas: %d/%d" % [accepted_count, words.size()], Vector2(32, 669), 19, GREEN)
	_text("Edição: " + ("livre" if state == EDITING else "bloqueada"), Vector2(32, 692), 17, MUTED)
	_text("RESET mantém a configuração", Vector2(895, 670), 15, MUTED)
	_text("e limpa a execução.", Vector2(895, 692), 15, MUTED)
