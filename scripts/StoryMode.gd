extends Node2D

const Model = preload("res://scripts/StoryModel.gd")
const FONT = preload("res://random bullshit/Monocraft.otf")
const MENU_THEME = preload("res://scenes/menu_theme.tres")
const D = 3  # Diamante
const C = 0  # Carvão
const SHAPES = {3: "octogono", 0: "circulo"}
const CREAM = Color(0.95, 0.85, 0.73)
const GREEN = Color(0.57, 0.88, 0.63)
const RED = Color(1.0, 0.50, 0.49)
const GOLD = Color(1.0, 0.80, 0.44)

# Nível 1: começa com Diamante. Estado 0 é o inicial.
var states = [Vector2(400, 390), Vector2(840, 320), Vector2(840, 500)]
var labels = ["INÍCIO", "FIM (aceita)", "DESCARTE"]
var accepting = [1]
var alphabet = [D, C]
# As 3 primeiras devem ser aceitas e as 3 últimas, rejeitadas.
var words = [[D, C, C], [D], [D, D, D], [C, C, C], [C, D, D], [C, C, D, C, D]]

var transitions = []
var origin = -1
var selected = []          # [de, para] da esteira em edição
var results = []
var path = []
var word_index = -1
var step = 0.0
var won = false
var message = "Aceite só as cargas que começam com Diamante."
var fonts = {}
var toggles = []

func _ready():
	for size in [16, 22]:
		var font = DynamicFont.new()
		font.font_data = FONT
		font.size = size
		fonts[size] = font
	for i in range(states.size()):
		var b = _button("", Rect2(states[i] - Vector2(45, 45), Vector2(90, 90)), "_on_state", [i])
		for style in ["normal", "hover", "pressed", "focus"]:
			b.add_stylebox_override(style, StyleBoxEmpty.new())
	for i in range(alphabet.size()):
		var b = _button("", Rect2(500 + i * 150, 640, 130, 50), "_on_symbol", [alphabet[i]])
		b.text = "Diamante" if alphabet[i] == D else "Carvão"
		b.visible = false
		toggles.append(b)
	_button("TESTAR", Rect2(900, 640, 160, 50), "_on_test", [])
	_button("LIMPAR", Rect2(1080, 640, 160, 50), "_on_clear", [])
	_button("VOLTAR", Rect2(30, 644, 140, 42), "_on_back", [])

func _button(text, rect, method, args):
	var b = Button.new()
	b.text = text
	b.theme = MENU_THEME
	b.add_font_override("font", fonts[16])
	b.rect_position = rect.position
	b.rect_size = rect.size
	b.connect("pressed", self, method, args)
	add_child(b)
	return b

func _on_back():
	get_tree().change_scene("res://scenes/StackSelect.tscn")

func _stop():
	word_index = -1
	results = []
	won = false

func _on_state(i):
	_stop()
	if origin == -1:
		origin = i
		selected = []
		message = "Saída: %s. Clique no destino (pode ser o mesmo)." % labels[i]
	else:
		selected = [origin, i]
		origin = -1
		message = "Escolha abaixo o que essa esteira transporta."
	for b in toggles:
		b.visible = not selected.empty()

func _on_symbol(symbol):
	_stop()
	for t in transitions:
		if t.from == selected[0] and t.to == selected[1] and t.read == symbol:
			transitions.erase(t)
			return
	# Determinístico: cada minério sai de um estado por um único caminho.
	for t in transitions.duplicate():
		if t.from == selected[0] and t.read == symbol:
			transitions.erase(t)
	transitions.append({"from": selected[0], "to": selected[1], "read": symbol, "pop": -1, "push": -1})

func _on_clear():
	_stop()
	transitions = []
	selected = []
	origin = -1
	for b in toggles:
		b.visible = false
	message = "Aceite só as cargas que começam com Diamante."

func _on_test():
	_stop()
	message = "Testando..."
	_next_word()

func _next_word():
	word_index += 1
	step = 0.0
	if word_index < words.size():
		path = Model.run(words[word_index], transitions, accepting).path
		return
	word_index = -1
	if results.has(false):
		message = "Errou as cargas com borda dourada. Ajuste as esteiras."
		return
	var counter = _counterexample([])
	won = counter == null
	if won:
		message = "NÍVEL 1 CONCLUÍDO!"
	else:
		var names = []
		for s in counter:
			names.append("D" if s == D else "C")
		message = "Quase! Falha com a carga: " + PoolStringArray(names).join(" ")

# Testa todas as cargas de até 6 minérios, para a solução não ser decorada.
func _counterexample(word):
	var expected = word.size() > 0 and word[0] == D
	if Model.run(word, transitions, accepting).accepted != expected:
		return word
	if word.size() < 6:
		for s in alphabet:
			var found = _counterexample(word + [s])
			if found != null:
				return found
	return null

func _process(delta):
	if word_index >= 0:
		step += delta * 2.0
		if step >= path.size() - 1 + 0.6:
			var word = words[word_index]
			var expected = word[0] == D
			results.append(Model.run(word, transitions, accepting).accepted == expected)
			_next_word()
	update()

# Pontos da esteira entre dois estados (loop quando são iguais).
func _points(a, b):
	var p = states[a]
	var q = states[b]
	if a == b:
		return [p + Vector2(-25, -45), p + Vector2(-45, -100), p + Vector2(45, -100), p + Vector2(25, -45)]
	var side = (q - p).normalized().tangent() * 18
	return [p + side + (q - p).normalized() * 55, q + side - (q - p).normalized() * 55]

func _icon(symbol, center, size = 30):
	draw_texture_rect(Sprites.get_texture(SHAPES[symbol]), Rect2(center - Vector2.ONE * size / 2, Vector2.ONE * size), false)

func _text(value, pos, color = CREAM, size = 16):
	draw_string(fonts[size], pos, value, color)

func _center(value, pos, color = CREAM, size = 16):
	_text(value, pos - Vector2(fonts[size].get_string_size(value).x / 2, 0), color, size)

func _draw():
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.15, 0.13, 0.19))
	for x in range(10, 1280, 30):
		for y in range(195, 588, 30):
			draw_rect(Rect2(x, y, 2, 2), Color(1, 1, 1, 0.08))
	var groups = {}
	for t in transitions:
		var key = [t.from, t.to]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t.read)
	if not selected.empty() and not groups.has(selected):
		groups[selected] = []
	for key in groups:
		var pts = _points(key[0], key[1])
		var color = GOLD if key == selected else Color(0.55, 0.52, 0.62)
		for i in range(pts.size() - 1):
			draw_line(pts[i], pts[i + 1], color, 10.0)
		var tip = pts[-1]
		var dir = (tip - pts[-2]).normalized()
		draw_colored_polygon(PoolVector2Array([tip + dir * 8, tip - dir * 14 + dir.tangent() * 13, tip - dir * 14 - dir.tangent() * 13]), color)
		var mid = (pts[pts.size() / 2 - 1] + pts[pts.size() / 2]) / 2
		for i in range(groups[key].size()):
			_icon(groups[key][i], mid + Vector2((i - (groups[key].size() - 1) / 2.0) * 34, 0))
	for i in range(states.size()):
		if i == origin:
			draw_arc(states[i], 52, 0, TAU, 48, GOLD, 4.0)
		var sprite = ["estado_inicio", "estado_fim", "estado_circulo"][i]
		var rect = Rect2(states[i] - Vector2(48, 48), Vector2(96, 96))
		draw_texture_rect(Sprites.get_texture(sprite), rect, false, Color(0.6, 0.6, 0.6) if i == 2 else Color.white)
		_center(labels[i], states[i] + Vector2(0, 70))
	_draw_top()
	if word_index >= 0:
		var i = int(step)
		var pos = states[path[-1]]
		var done = min(i, path.size() - 1)
		if i < path.size() - 1:
			var pts = _points(path[i], path[i + 1])
			var f = (step - i) * (pts.size() - 1)
			var k = int(f)
			pos = pts[k].linear_interpolate(pts[k + 1], f - k)
		var word = words[word_index]
		for j in range(done, word.size()):
			_icon(word[j], pos + Vector2((j - done) * 26, -38), 26)
	_center(message, Vector2(640, 610), GREEN if won else CREAM, 22)

func _panel(rect):
	draw_rect(rect, Color(0.23, 0.22, 0.29))
	draw_rect(rect, Color(0.42, 0.38, 0.48), false, 2.0)

func _draw_top():
	_panel(Rect2(14, 12, 530, 170))
	_text("HISTÓRIA / NÍVEL 1", Vector2(30, 42), CREAM, 22)
	_text("Aceite cargas que COMEÇAM com Diamante.", Vector2(30, 80))
	_text("Ligue: clique na máquina de saída", Vector2(30, 122))
	_text("e depois na de destino.", Vector2(30, 148))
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
			# results[i] diz se o obtido bateu com o esperado.
			var accepted = (words[i][0] == D) == results[i]
			_text("ACEITA" if accepted else "REJEITADA", Vector2(x + 200, y + 6), GREEN if accepted else RED)
			if not results[i]:
				draw_rect(Rect2(x - 8, y - 18, 332, 36), GOLD, false, 2.0)
