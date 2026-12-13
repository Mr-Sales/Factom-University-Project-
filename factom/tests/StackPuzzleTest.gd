extends SceneTree
# Executar na Godot 3.5: godot --path . -s res://tests/StackPuzzleTest.gd
const Puzzle = preload("res://scripts/StackPuzzle.gd")

func _init():
	var rng = RandomNumberGenerator.new()
	rng.seed = 13579
	var failures = 0
	# Ordem, repetição, topo incorreto e pilha vazia.
	if not Puzzle.accepts([0, 1], [1, 0]):
		failures += 1
	if Puzzle.accepts([0, 1], [0, 1]):
		failures += 1
	if not Puzzle.accepts([0, 0], [0, 0]):
		failures += 1
	if Puzzle.accepts([0, 0], [0]):
		failures += 1
	if not Puzzle.accepts([0, 1], [3, 1, 2, 0]):
		failures += 1
	for _i in range(2000):
		var data = Puzzle.generate(rng)
		if data.words.size() < 2 or data.words.size() > 3:
			failures += 1
		if data.machines.size() < 4 or data.machines.size() > 5:
			failures += 1
		if not Puzzle.accepts_all(data.words, data.solution):
			failures += 1
		if Puzzle.accepts_all(data.words, data.machines):
			failures += 1
		for word in data.words:
			if word.size() < 1 or word.size() > 3:
				failures += 1
			if data.words.count(word) != 1:
				failures += 1
	if failures == 0:
		print("StackPuzzle: todos os testes passaram (2000 desafios).")
	else:
		printerr("StackPuzzle: %d falhas." % failures)
	quit(0 if failures == 0 else 1)
