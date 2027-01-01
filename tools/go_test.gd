extends SceneTree
# Tests Pip's Go without the game: what programs do, and what the mistakes say.
const L = preload("res://golang.gd")
func play(src, sees = 3):
	var g = L.new(); var n = [sees]; g.ask = func(w, a): return {"canSee":n[0] > 0,"near":true,"holding":a == ["ember"],"bugNear":false,"power":40,"heat":5,"flying":true}[w]
	if not g.parse(src): return "ERR %d: %s" % [g.err_line + 1, g.err]
	var ths = [g.begin()]; var out = []; var k = 0
	while k < 400 and ths:
		k += 1
		for th in ths.duplicate():
			var s = g.next(th)
			if s.op == "spawn": ths.append(s.thread)
			elif s.op == "done":
				if th == ths[0]: return " ".join(out)
				ths.erase(th)
			elif s.op == "oops": return "OOPS %d: %s" % [s.line + 1, s.text]
			elif s.op != "tick":
				if s.op == "drop": n[0] -= 1
				out.append(s.op + str(s.get("what", s.get("text", s.get("n", "")))))
	return " ".join(out).left(60) + "..."
func _initialize():
	var bad = 0
	for c in load("res://tools/go_cases.gd").CASES:
		var r = play(c[0]); var ok = r == c[1]
		if not ok: bad += 1; print("BAD  ", c[0].replace("\n", " | "), "\n  got  ", r, "\n  want ", c[1])
	print("GO TESTS FAILED ", bad); quit(1 if bad else 0)
