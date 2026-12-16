extends Reference

const SHAPES = ["circulo", "triangulo", "quadrado", "octogono", "estrela", "losangulo"]
const NAMES = ["Carvão", "Prisma", "Quadrado", "Diamante", "Estrela", "Robô"]
const EPSILON = 6
const SLOT_NAMES = ["A1", "B1", "A2", "C2", "B2", "A3", "B3"]

const PATHS = [
	[0, 2, 5],
	[0, 3, 5],
	[0, 3, 6],
	[1, 3, 5],
	[1, 3, 6],
	[1, 4, 6],
]

static func push_symbol(stack, symbol):
	stack.append(symbol)

static func pop_matching(stack, symbol):
	if not stack.empty() and stack.back() == symbol:
		return stack.pop_back()
	return -1

static func evaluate_path(word, machines, path):
	var stack = []
	for symbol in word:
		push_symbol(stack, symbol)
	for slot in path:
		var op = machines[slot]
		if op == EPSILON:
			continue
		if pop_matching(stack, op) == -1:
			return false
	return stack.empty()

static func accepts(word, machines):
	for path in PATHS:
		if evaluate_path(word, machines, path):
			return true
	return false

static func is_solved(cases, machines):
	for entry in cases:
		if accepts(entry.word, machines) != entry.should_accept:
			return false
	return true

static func shuffled(values, rng):
	var result = values.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var tmp = result[i]
		result[i] = result[j]
		result[j] = tmp
	return result

static func word_for_path(solution, path):
	var pops = []
	for slot in path:
		var op = solution[slot]
		if op != EPSILON:
			pops.append(op)
	var word = []
	for i in range(pops.size() - 1, -1, -1):
		word.append(pops[i])
	return word

static func _reverse_array(arr):
	var out = []
	for i in range(arr.size() - 1, -1, -1):
		out.append(arr[i])
	return out

static func _pick_reject_word(accepted_words, accept_targets, rng):
	var candidates = []
	for w in accept_targets:
		if w.size() >= 2:
			candidates.append(_reverse_array(w))
		var shifted_first = w.duplicate()
		shifted_first[0] = (shifted_first[0] + 1) % SHAPES.size()
		candidates.append(shifted_first)
		var shifted_last = w.duplicate()
		shifted_last[shifted_last.size() - 1] = (shifted_last.back() + 1) % SHAPES.size()
		candidates.append(shifted_last)

	candidates = shuffled(candidates, rng)
	for cand in candidates:
		if not accepted_words.has(cand):
			return cand

	while true:
		var length = rng.randi_range(2, 3)
		var cand = []
		for _i in range(length):
			cand.append(rng.randi_range(0, SHAPES.size() - 1))
		if not accepted_words.has(cand):
			return cand
	return []

static func generate(rng):
	var ores = shuffled([0, 1, 2, 3, 4, 5], rng)
	var a1 = ores[0]
	var b1 = ores[1]
	var a3 = ores[2]
	var b3 = ores[3]
	var c2 = ores[4]
	var a2 = ores[5]
	var b2 = rng.randi_range(0, 5)
	if b2 == c2:
		b2 = (c2 + 1) % SHAPES.size()

	var mode = rng.randi_range(0, 2)
	if mode == 0:
		a2 = EPSILON
	elif mode == 1:
		b2 = EPSILON

	var solution = [a1, b1, a2, c2, b2, a3, b3]

	var w_p0 = word_for_path(solution, PATHS[0])
	var w_p5 = word_for_path(solution, PATHS[5])
	var bridge_idx = rng.randi_range(1, 4)
	var w_bridge = word_for_path(solution, PATHS[bridge_idx])

	var accepted_words = []
	for path in PATHS:
		var w = word_for_path(solution, path)
		if not w.empty() and not accepted_words.has(w):
			accepted_words.append(w)

	var accept_targets = [w_p0, w_p5, w_bridge]
	var reject_word = _pick_reject_word(accepted_words, accept_targets, rng)

	var cases = []
	for w in accept_targets:
		cases.append({"word": w, "should_accept": true})
	cases.append({"word": reject_word, "should_accept": false})
	cases = shuffled(cases, rng)

	var machines = []
	for _i in range(7):
		machines.append(rng.randi_range(0, SHAPES.size() - 1))

	if is_solved(cases, machines):
		var wrong = (a1 + 1) % SHAPES.size()
		machines[0] = wrong
		machines[1] = wrong

	return {"cases": cases, "machines": machines, "solution": solution}
