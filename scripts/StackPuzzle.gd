extends Reference
# Modelo independente da interface: AP com leitura, push e pop LIFO.
# Cada palavra é executada do zero. Uma máquina consome no máximo um topo.
const SHAPES = ["circulo", "triangulo", "quadrado", "octogono", "estrela", "losangulo"]
const NAMES = ["Carvão", "Prisma", "Quadrado", "Diamante", "Estrela", "Robô"]

static func push_symbol(stack, symbol):
	stack.append(symbol)

static func pop_matching(stack, symbol):
	if not stack.empty() and stack.back() == symbol:
		return stack.pop_back()
	return -1

static func accepts(word, machines):
	var stack = []
	for symbol in word:
		push_symbol(stack, symbol)
	for machine in machines:
		pop_matching(stack, machine)
	return stack.empty()

static func accepts_all(words, machines):
	for word in words:
		if not accepts(word, machines):
			return false
	return true

static func shuffled(values, rng):
	var result = values.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var temp = result[i]
		result[i] = result[j]
		result[j] = temp
	return result

static func word_from_indices(solution, indices):
	var ordered = indices.duplicate()
	ordered.sort()
	var word = []
	# A ordem de entrada é o inverso da ordem em que a pilha será desempilhada.
	for i in range(ordered.size() - 1, -1, -1):
		word.append(solution[ordered[i]])
	return word

static func generate(rng):
	var count = rng.randi_range(4, 5)
	var solution = shuffled([0, 1, 2, 3, 4, 5], rng)
	solution.resize(count)
	var indices = []
	for i in range(count):
		indices.append(i)
	indices = shuffled(indices, rng)
	# As duas primeiras palavras, juntas, exigem todos os tipos da solução.
	var split = rng.randi_range(max(1, count - 3), min(3, count - 1))
	var first = []
	var second = []
	for i in range(count):
		if i < split:
			first.append(indices[i])
		else:
			second.append(indices[i])
	var words = [word_from_indices(solution, first), word_from_indices(solution, second)]
	if rng.randi_range(0, 1) == 1:
		# Enumera subconjuntos de 1 a 3 posições, excluindo palavras repetidas.
		var choices = []
		for mask in range(1, 1 << count):
			var subset = []
			for i in range(count):
				if (mask & (1 << i)) != 0:
					subset.append(i)
			if subset.size() <= 3:
				var candidate = word_from_indices(solution, subset)
				if not words.has(candidate):
					choices.append(candidate)
		words.append(choices[rng.randi_range(0, choices.size() - 1)])
	words = shuffled(words, rng)
	var machines = []
	for i in range(count):
		machines.append(rng.randi_range(0, SHAPES.size() - 1))
	# Nunca começar com o desafio resolvido por acaso.
	if accepts_all(words, machines):
		var wrong = (words[0].back() + 1) % SHAPES.size()
		for i in range(count):
			machines[i] = wrong
	return {"words": words, "machines": machines, "solution": solution}
