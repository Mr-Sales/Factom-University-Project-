extends Reference
# Autômato de pilha. Regra: {from, to, read, top, push}
#   read: minério da carga, ou EPS (estrela = só vale no fim da carga)
#   top:  ANY (não olha nem retira), EPS (só vale com a pilha vazia, Z0)
#         ou um minério (precisa estar no topo e é retirado)
#   push: minério a empilhar, ou EPS (não empilha nada)

const EPS = -9
const ANY = -1

static func top_ok(top, stack):
	if top == ANY:
		return true
	if top == EPS:
		return stack.empty()
	return not stack.empty() and stack.back() == top

static func compatible(a, b):
	return a == ANY or b == ANY or a == b

# Aceita se a carga acabou e a máquina está em um estado de aceitação.
static func run(word, transitions, accepting):
	var first = {"state": 0, "pos": 0, "stack": [], "path": [0], "positions": [0], "stacks": [[]], "rules": []}
	var queue = [first]
	var seen = {str([0, 0, []]): true}
	var best = first
	var steps = 0
	while not queue.empty() and steps < 1500:
		steps += 1
		var c = queue.pop_front()
		if c.pos > best.pos or (c.pos == best.pos and c.path.size() > best.path.size()):
			best = c
		if c.pos == word.size() and accepting.has(c.state):
			return _result(true, c)
		for ti in range(transitions.size()):
			var t = transitions[ti]
			if t.from != c.state or not top_ok(t.top, c.stack):
				continue
			var pos = c.pos
			if t.read == EPS:
				if pos != word.size():
					continue  # a estrela só é lida quando a carga acabou
			else:
				if pos >= word.size() or word[pos] != t.read:
					continue
				pos += 1
			var stack = c.stack.duplicate()
			if t.top != ANY and t.top != EPS:
				stack.pop_back()
			if t.push != EPS:
				stack.append(t.push)
			var key = str([t.to, pos, stack])
			if seen.has(key):
				continue
			seen[key] = true
			queue.append({"state": t.to, "pos": pos, "stack": stack, "path": c.path + [t.to],
				"positions": c.positions + [pos], "stacks": c.stacks + [stack], "rules": c.rules + [ti]})
	return _result(false, best)

static func _result(ok, c):
	return {"accepted": ok, "path": c.path, "positions": c.positions, "stacks": c.stacks, "rules": c.rules}
