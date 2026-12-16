extends SceneTree
const Puzzle = preload("res://scripts/StackNDPuzzle.gd")

func _init():
var rng = RandomNumberGenerator.new()
rng.seed = 24680
var failures = 0

var m = [1, 3, 0, 4, 2, Puzzle.EPSILON, Puzzle.EPSILON]
if not Puzzle.accepts([0, 1], m):
failures += 1
if not Puzzle.accepts([2, 3], m):
failures += 1
if Puzzle.accepts([0, 3], m):
failures += 1
if Puzzle.accepts([1, 0], m):
failures += 1

for _i in range(2000):
var data = Puzzle.generate(rng)
if data.cases.size() != 4:
failures += 1
var accept_count = 0
var reject_count = 0
var words_seen = []
for c in data.cases:
if c.word.size() < 2 or c.word.size() > 3:
failures += 1
if words_seen.has(c.word):
failures += 1
words_seen.append(c.word)
if c.should_accept:
accept_count += 1
else:
reject_count += 1
if accept_count != 3 or reject_count != 1:
failures += 1
if not Puzzle.is_solved(data.cases, data.solution):
failures += 1
if Puzzle.is_solved(data.cases, data.machines):
failures += 1

if failures == 0:
print("StackNDPuzzle: todos os testes passaram (2000 desafios).")
else:
printerr("StackNDPuzzle: %d falhas." % failures)
quit(0 if failures == 0 else 1)