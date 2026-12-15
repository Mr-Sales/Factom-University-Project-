extends Node2D

const Model = preload("res://scripts/StoryModel.gd")
const FONT = preload("res://random bullshit/Monocraft.otf")
const MENU_THEME = preload("res://scenes/menu_theme.tres")
const D = 3  # Diamante
const C = 0  # Carvão
const EPS = Model.EPS  # estrela = vazio
const ANY = Model.ANY  # qualquer
const SHAPES = {0: "circulo", 3: "octogono", -9: "estrela"}
const CREAM = Color(0.95, 0.85, 0.73)
const GREEN = Color(0.57, 0.88, 0.63)
const RED = Color(1.0, 0.50, 0.49)
const GOLD = Color(1.0, 0.80, 0.44)
const MUTED = Color(0.55, 0.52, 0.62)
const BG = Color(0.15, 0.13, 0.19)
const PANEL = Color(0.23, 0.22, 0.29)
const EDGE = Color(0.42, 0.38, 0.48)
const SPEED = 1.2  # passos por segundo (o modo infinito é mais rápido)
const EDITOR = Rect2(190, 548, 710, 166)

var level = 1
var uses_stack = false
var states = []
var labels = []
var accepting = [1]
var words = []        # as 3 primeiras são aceitas e as 3 últimas, rejeitadas
var transitions = []
var origin = -1       # máquina de saída da conexão em criação
var editing = []      # [de, para] da esteira aberta no editor
var editor = []       # nós do editor
var dropdown = null
var dropdown_key = ""
var results = []
var path = []
var positions = []
var stacks = []
var used = []
var word_index = -1
var step = 0.0
var marked = false
var accepted_now = false
var won = false
var message = ""
var fonts = {}

func _ready():
	if Engine.has_meta("story_level"):
		level = Engine.get_meta("story_level")
	uses_stack = level == 2
	for size in [16, 19, 22]:
		var font = DynamicFont.new()
		font.font_data = FONT
		font.size = size
		fonts[size] = font
	if level == 1:
		states = [Vector2(330, 437), Vector2(800, 375), Vector2(800, 500)]
		labels = ["INÍCIO", "FIM (aceita)", "DESCARTE"]
		words = [[D, C, C], [D], [D, D, D], [C, C, C], [C, D, D], [C, C, D, C, D]]
		message = "Aceite só as cargas que começam com Diamante."
	else:
		states = [Vector2(260, 440), Vector2(580, 440), Vector2(900, 440)]
		labels = ["JUNTAR", "ENTREGAR", "FIM (aceita)"]
		accepting = [2]
		words = [[C, D], [C, C, D, D], [C, C, C, D, D, D], [C, C, D], [C, D, D], [C, D, C, D]]
		message = "O Carvão já empilha. Faltam o Diamante e o fim!"
	_preset()
	for i in range(states.size()):
		var b = _button("", Rect2(states[i] - Vector2(45, 45), Vector2(90, 90)), "_on_state", [i])
		for style in ["normal", "hover", "pressed", "focus"]:
			b.add_stylebox_override(style, StyleBoxEmpty.new())
	_button("TESTAR", Rect2(910, 640, 150, 50), "_on_test", [])
	_button("LIMPAR", Rect2(1070, 640, 140, 50), "_on_clear", [])
	_button("VOLTAR", Rect2(30, 654, 140, 42), "_on_back", [])
	for n in [1, 2]:
		var b = _button("NÍVEL %d" % n, Rect2(30, 556 + (n - 1) * 48, 140, 42), "_on_level", [n])
		b.disabled = n == level

# No nível 2 a esteira do Carvão vem pronta, como exemplo.
func _preset():
	transitions = []
	if level == 2:
		transitions.append({"from": 0, "to": 0, "read": C, "top": ANY, "push": C})

func _new_rule(a, b):
	return {"from": a, "to": b, "read": D, "top": ANY, "push": EPS}

func _short(i):
	return labels[i].split(" ")[0]

func _make_button(text, rect, method, args):
	var b = Button.new()
	b.text = text
	b.theme = MENU_THEME
	b.add_font_override("font", fonts[16])
	b.rect_position = rect.position
	b.rect_size = rect.size
	b.connect("pressed", self, method, args)
	return b

func _button(text, rect, method, args):
	var b = _make_button(text, rect, method, args)
	add_child(b)
	return b

func _on_back():
	get_tree().change_scene("res://scenes/StackSelect.tscn")

func _on_level(n):
	Engine.set_meta("story_level", n)
	get_tree().reload_current_scene()

# Verdade sobre a linguagem do nível.
func _expected(word):
	if level == 1:
		return word.size() > 0 and word[0] == D
	var half = word.size() / 2
	if half == 0 or word.size() % 2 != 0:
		return false
	for i in range(word.size()):
		if word[i] != (C if i < half else D):
			return false
	return true

func _stop():
	word_index = -1
	results = []
	won = false

# ---------- conexões ----------

func _rule_ids(key):
	var ids = []
	for i in range(transitions.size()):
		if transitions[i].from == key[0] and transitions[i].to == key[1]:
			ids.append(i)
	return ids

func _on_state(i):
	_stop()
	if origin == -1:
		_close_editor()
		origin = i
		message = "Saída: %s. Clique no destino (ou no vazio para cancelar)." % _short(i)
		return
	var key = [origin, i]
	if _rule_ids(key).empty():
		transitions.append(_new_rule(origin, i))
	editing = key
	origin = -1
	message = "Esteira pronta. Ajuste as regras abaixo."
	_rebuild_editor()

func _unhandled_input(event):
	if not (event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT):
		return
	var p = get_global_mouse_position()
	if not editing.empty() and EDITOR.has_point(p):
		_close_dropdown()
		return
	var key = _belt_at(p)
	if key != null and origin == -1:
		_stop()
		editing = key
		message = "Editando a esteira. Clique no vazio para fechar."
		_rebuild_editor()
		return
	if origin != -1:
		message = "Conexão cancelada."
	origin = -1
	_close_editor()

# Qual esteira (ou etiqueta de regra) está sob o ponto.
func _belt_at(p):
	var seen = []
	for t in transitions:
		var key = [t.from, t.to]
		if seen.has(key):
			continue
		seen.append(key)
		var pts = _points(key[0], key[1])
		for i in range(pts.size() - 1):
			if Geometry.get_closest_point_to_segment_2d(p, pts[i], pts[i + 1]).distance_to(p) < 16:
				return key
		var mid = _mid(pts)
		for i in range(_rule_ids(key).size()):
			var c = mid + Vector2(0, -28 - i * 30)
			if abs(p.x - c.x) < 62 and abs(p.y - c.y) < 15:
				return key
	return null

# ---------- editor ----------

func _close_editor():
	editing = []
	_rebuild_editor()

func _close_dropdown():
	if dropdown != null:
		dropdown.queue_free()
	dropdown = null
	dropdown_key = ""

func _sym_name(value, kind):
	if value == C:
		return "Carvão"
	if value == D:
		return "Diamante"
	if value == ANY:
		return "qualquer"
	return {"read": "fim da carga", "top": "pilha vazia", "push": "nada"}[kind]

func _options(kind):
	if kind == "top":
		return [ANY, C, D, EPS]
	if kind == "read" and level == 1:
		return [C, D]
	return [C, D, EPS]

# Botão com o sprite do minério (ou estrela) e o nome ao lado.
func _sym_button(value, kind, rect, method, args, arrow = false):
	var b = _make_button(("    " if value != ANY else "  ") + _sym_name(value, kind), rect, method, args)
	b.align = Button.ALIGN_LEFT
	if value != ANY:
		var icon = TextureRect.new()
		icon.texture = Sprites.get_texture(SHAPES[value])
		icon.expand = true
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.rect_position = Vector2(8, (rect.size.y - 26) / 2)
		icon.rect_size = Vector2(26, 26)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
	if arrow:
		var v = Label.new()
		v.text = "v"
		v.add_font_override("font", fonts[16])
		v.rect_position = Vector2(rect.size.x - 20, rect.size.y / 2 - 10)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
	return b

func _rebuild_editor():
	_close_dropdown()
	for n in editor:
		n.queue_free()
	editor = []
	if editing.empty():
		return
	var ids = _rule_ids(editing)
	var add = _button("+ REGRA", Rect2(540, 552, 110, 28), "_on_add", [])
	add.disabled = ids.size() >= 3
	editor.append(add)
	editor.append(_button("APAGAR", Rect2(660, 552, 110, 28), "_on_delete_belt", []))
	editor.append(_button("FECHAR", Rect2(780, 552, 110, 28), "_close_editor", []))
	var kinds = ["read", "top", "push"] if uses_stack else ["read"]
	var widths = {"read": 200, "top": 190, "push": 170}
	for n in range(ids.size()):
		var rule = transitions[ids[n]]
		var x = 205
		var y = 606 + n * 36
		for kind in kinds:
			var rect = Rect2(x, y, widths[kind], 32)
			var field = _sym_button(rule[kind], kind, rect, "_toggle_dropdown", [rule, kind, rect], true)
			add_child(field)
			editor.append(field)
			x += widths[kind] + 10
		editor.append(_button("X", Rect2(x, y, 44, 32), "_on_remove", [rule]))

func _toggle_dropdown(rule, kind, rect):
	var key = str(rect)
	var same = dropdown_key == key
	_close_dropdown()
	if same:
		return
	var options = _options(kind)
	var h = options.size() * 36 + 8
	var box = ColorRect.new()
	box.color = EDGE
	box.rect_position = Vector2(rect.position.x - 2, rect.position.y - h - 6)
	box.rect_size = Vector2(rect.size.x + 4, h)
	var inner = ColorRect.new()
	inner.color = PANEL
	inner.rect_position = Vector2(2, 2)
	inner.rect_size = box.rect_size - Vector2(4, 4)
	box.add_child(inner)
	for i in range(options.size()):
		box.add_child(_sym_button(options[i], kind, Rect2(4, 4 + i * 36, rect.size.x - 4, 32), "_pick", [rule, kind, options[i]]))
	add_child(box)
	dropdown = box
	dropdown_key = key

func _pick(rule, kind, value):
	_stop()
	rule[kind] = value
	_rebuild_editor()

func _on_add():
	_stop()
	transitions.append(_new_rule(editing[0], editing[1]))
	_rebuild_editor()

func _on_remove(rule):
	_stop()
	transitions.erase(rule)
	_rebuild_editor()

func _on_delete_belt():
	_stop()
	for i in range(transitions.size() - 1, -1, -1):
		if transitions[i].from == editing[0] and transitions[i].to == editing[1]:
			transitions.remove(i)
	_close_editor()

func _on_clear():
	_stop()
	_preset()
	origin = -1
	_close_editor()
	message = "Esteiras removidas."

# ---------- teste ----------

# Duas regras que servem para o mesmo caso seriam não determinísticas.
func _conflict():
	for i in range(transitions.size()):
		for j in range(i + 1, transitions.size()):
			var a = transitions[i]
			var b = transitions[j]
			var same_read = a.read == b.read
			if a.from == b.from and same_read and Model.compatible(a.top, b.top):
				return _short(a.from)
	return ""

func _on_test():
	_stop()
	var conflict = _conflict()
	if conflict != "":
		message = "Conflito em %s: duas regras para o mesmo caso." % conflict
		return
	message = "Testando..."
	_next_word()

func _next_word():
	word_index += 1
	step = 0.0
	marked = false
	if word_index < words.size():
		var result = Model.run(words[word_index], transitions, accepting)
		path = result.path
		positions = result.positions
		stacks = result.stacks
		used = result.rules
		accepted_now = result.accepted
		return
	word_index = -1
	if results.has(false):
		message = "Errou as cargas com borda dourada. Ajuste as esteiras."
		return
	var counter = _counterexample([])
	won = counter == null
	if won:
		message = "NÍVEL %d CONCLUÍDO!" % level
	else:
		var names = []
		for s in counter:
			names.append("D" if s == D else "C")
		message = "Quase! Falha com a carga: " + PoolStringArray(names).join(" ")

# Testa todas as cargas de até 7 minérios, para a solução não ser decorada.
func _counterexample(word):
	if Model.run(word, transitions, accepting).accepted != _expected(word):
		return word
	if word.size() < 7:
		for s in [D, C]:
			var found = _counterexample(word + [s])
			if found != null:
				return found
	return null

func _process(delta):
	if word_index >= 0:
		step += delta * SPEED
		var last = path.size() - 1
		if not marked and step >= last:
			marked = true
			results.append(accepted_now == _expected(words[word_index]))
		if step >= last + 0.7:
			_next_word()
	update()

# ---------- desenho ----------

# Pontos da esteira entre dois estados (loop quando são iguais).
func _points(a, b):
	var p = states[a]
	var q = states[b]
	if a == b:
		return [p + Vector2(-25, -45), p + Vector2(-55, -75), p + Vector2(55, -75), p + Vector2(25, -45)]
	var side = (q - p).normalized().tangent() * 18
	return [p + side + (q - p).normalized() * 55, q + side - (q - p).normalized() * 55]

func _mid(pts):
	return (pts[pts.size() / 2 - 1] + pts[pts.size() / 2]) / 2

func _icon(symbol, center, size = 30):
	draw_texture_rect(Sprites.get_texture(SHAPES[symbol]), Rect2(center - Vector2.ONE * size / 2, Vector2.ONE * size), false)

func _text(value, pos, color = CREAM, size = 16):
	draw_string(fonts[size], pos, value, color)

func _center(value, pos, color = CREAM, size = 16):
	_text(value, pos - Vector2(fonts[size].get_string_size(value).x / 2, 0), color, size)

func _panel(rect):
	draw_rect(rect, PANEL)
	draw_rect(rect, EDGE, false, 2.0)

func _draw():
	draw_rect(Rect2(0, 0, 1280, 720), BG)
	for x in range(10, 1280, 30):
		for y in range(195, 550, 30):
			draw_rect(Rect2(x, y, 2, 2), Color(1, 1, 1, 0.08))
	var current_rule = -1
	var current = []
	if word_index >= 0:
		var i = int(step)
		var last = path.size() - 1
		var idx = min(i, last)
		current = stacks[idx]
		if i < last:
			current_rule = used[i]
	_draw_belts(current_rule)
	for i in range(states.size()):
		if i == origin:
			draw_arc(states[i], 52, 0, TAU, 48, GOLD, 4.0)
		var sprite = "estado_fim" if accepting.has(i) else ("estado_inicio" if i == 0 else "estado_circulo")
		draw_texture_rect(Sprites.get_texture(sprite), Rect2(states[i] - Vector2(48, 48), Vector2(96, 96)), false)
		_center(labels[i], states[i] + Vector2(0, 62))
	_draw_top()
	if word_index >= 0:
		_draw_token()
	if uses_stack:
		_draw_stack(current)
	if not editing.empty():
		_panel(EDITOR)
		_text("Esteira: %s > %s" % [_short(editing[0]), _short(editing[1])], Vector2(205, 574), GOLD)
		_text("LÊ", Vector2(205, 598), MUTED)
		if uses_stack:
			_text("TOPO (desempilha)", Vector2(415, 598), MUTED)
			_text("EMPILHA", Vector2(615, 598), MUTED)
	_center(message, Vector2(640, 224), GREEN if won else CREAM, 22)

func _draw_token():
	var i = int(step)
	var last = path.size() - 1
	var idx = min(i, last)
	var pos = states[path[last]]
	var star = false
	if i < last:
		var pts = _points(path[i], path[i + 1])
		var f = (step - i) * (pts.size() - 1)
		var k = int(f)
		pos = pts[k].linear_interpolate(pts[k + 1], f - k)
		star = transitions[used[i]].read == EPS
	var shift = 0
	if star:
		_icon(EPS, pos + Vector2(0, -38), 26)
		shift = 1
	var word = words[word_index]
	for j in range(positions[idx], word.size()):
		_icon(word[j], pos + Vector2((j - positions[idx] + shift) * 26, -38), 26)

func _draw_belts(current_rule):
	var groups = {}
	for i in range(transitions.size()):
		var key = [transitions[i].from, transitions[i].to]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(i)
	if not editing.empty() and not groups.has(editing):
		groups[editing] = []
	for key in groups:
		var pts = _points(key[0], key[1])
		var color = GOLD if key == editing else MUTED
		for i in range(pts.size() - 1):
			draw_line(pts[i], pts[i + 1], color, 10.0)
		var tip = pts[-1]
		var dir = (tip - pts[-2]).normalized()
		draw_colored_polygon(PoolVector2Array([tip + dir * 8, tip - dir * 14 + dir.tangent() * 13, tip - dir * 14 - dir.tangent() * 13]), color)
		var mid = _mid(pts)
		for n in range(groups[key].size()):
			var ti = groups[key][n]
			_draw_rule(transitions[ti], mid + Vector2(0, -28 - n * 30), ti == current_rule)

# Etiqueta da regra: lê , topo / empilha
func _draw_rule(t, c, active):
	var wide = 62 if uses_stack else 22
	draw_rect(Rect2(c.x - wide, c.y - 13, wide * 2, 26), Color(0.15, 0.13, 0.19, 0.9))
	draw_rect(Rect2(c.x - wide, c.y - 13, wide * 2, 26), GOLD if active else EDGE, false, 2.0)
	if not uses_stack:
		_icon(t.read, c, 22)
		return
	_icon(t.read, c + Vector2(-44, 0), 22)
	_center(",", c + Vector2(-28, 5))
	if t.top == ANY:
		_center("qq", c + Vector2(-8, 5), MUTED)
	else:
		_icon(t.top, c + Vector2(-8, 0), 22)
	_center("/", c + Vector2(10, 5))
	_icon(t.push, c + Vector2(32, 0), 22)

# Pilha no mesmo estilo do modo infinito, com Z0 na base.
func _draw_stack(stack):
	_panel(Rect2(1050, 196, 216, 400))
	_text("PILHA (LIFO)", Vector2(1066, 228), CREAM, 19)
	var shown = int(min(stack.size(), 6))
	for i in range(shown + 1):
		var y = 556 - i * 40
		var slot = Rect2(1066, y - 34, 70, 34)
		draw_rect(slot, BG)
		draw_rect(slot, GOLD if i == shown else EDGE, false, 2.0 if i == shown else 1.0)
		if i == 0:
			_center("Z0", Vector2(1101, y - 11), MUTED)
		else:
			_icon(stack[stack.size() - shown + i - 1], Vector2(1101, y - 17), 28)
		if i == shown and i > 0:
			_text("< TOPO", Vector2(1146, y - 11), GOLD)
	if stack.empty():
		_text("Vazia", Vector2(1146, 545), GREEN)

func _draw_top():
	_panel(Rect2(14, 12, 530, 170))
	_text("HISTÓRIA / NÍVEL %d" % level, Vector2(30, 42), CREAM, 22)
	if level == 1:
		_text("Aceite cargas que COMEÇAM com Diamante.", Vector2(30, 76))
		_text("1. Clique na máquina de saída", Vector2(30, 112))
		_text("2. Clique na de destino (vazio cancela)", Vector2(30, 138))
		_text("3. Clique na esteira para editar", Vector2(30, 164))
	else:
		_text("N Carvões e depois N Diamantes.", Vector2(30, 70))
		_text("LÊ: minério da carga (estrela: fim).", Vector2(30, 98))
		_text("TOPO: minério que é desempilhado.", Vector2(30, 122))
		_text("EMPILHA: o que entra na pilha.", Vector2(30, 146))
		_text("Estrela = vazio. Qualquer = não olha.", Vector2(30, 170), GOLD)
	_panel(Rect2(556, 12, 348, 170))
	_panel(Rect2(916, 12, 348, 170))
	_text("CARGAS ACEITAS", Vector2(572, 42), GREEN, 22)
	_text("CARGAS REJEITADAS", Vector2(932, 42), RED, 22)
	for i in range(words.size()):
		var x = 572 if i < 3 else 932
		var y = 80 + (i % 3) * 38
		if i == word_index:
			draw_rect(Rect2(x - 8, y - 18, 332, 36), Color(0.37, 0.32, 0.29))
		for j in range(words[i].size()):
			_icon(words[i][j], Vector2(x + 14 + j * 34, y))
		if i < results.size():
			var accepted = _expected(words[i]) == results[i]
			_text("ACEITA" if accepted else "REJEITADA", Vector2(x + 215, y + 6), GREEN if accepted else RED)
			if not results[i]:
				draw_rect(Rect2(x - 8, y - 18, 332, 36), GOLD, false, 2.0)
