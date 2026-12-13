extends Reference
# Autômato de pilha genérico. Transição: {from, to, read, pop, push}
# pop/push = -1 significa "não mexe na pilha".

# Busca em largura nas configurações. Retorna se aceita e o caminho de estados.
static func run(word, transitions, accepting):
	var queue = [{"state": 0, "pos": 0, "stack": [], "path": [0]}]
	var longest = [0]
	var steps = 0
	while not queue.empty() and steps < 2000:
		steps += 1
		var c = queue.pop_front()
		if c.path.size() > longest.size():
			longest = c.path
		if c.pos == word.size():
			if accepting.has(c.state) and c.stack.empty():
				return {"accepted": true, "path": c.path}
			continue
		for t in transitions:
			if t.from != c.state or t.read != word[c.pos]:
				continue
			var stack = c.stack.duplicate()
			if t.pop != -1:
				if stack.empty() or stack.back() != t.pop:
					continue
				stack.pop_back()
			if t.push != -1:
				stack.append(t.push)
			queue.append({"state": t.to, "pos": c.pos + 1, "stack": stack, "path": c.path + [t.to]})
	return {"accepted": false, "path": longest}
