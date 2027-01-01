extends RefCounted
# Pip's language. parse() turns text into steps, then next() hands out one step at a time.
const THINGS = ["ember","ore","metal","battery","part","box","charger","ship","smelter","radar","me","bug"]
const CHECKS = ["flying","box","charger","bug","ember","ore","metal","part","holding","ship","smelter","radar","me"]
const WORDS = ["go","back","up","down","land","left","right","grab","drop","bubble","charge","say","wait","repeat","until","if","else","when","teach","end"]
const SAME = {"forward":"go","move":"go","walk":"go","drive":"go","backward":"back","take":"grab","get":"grab","pick":"grab","put":"drop","zap":"bubble","forever":"repeat","loop":"repeat","otherwise":"else","whenever":"when"}
const THING_SAME = {"boxes":"box","crystal":"ember","crystals":"ember","embers":"ember","ores":"ore","metals":"metal","parts":"part","bugs":"bug","spider":"bug","spiders":"bug","home":"ship","rocket":"ship","radio":"radar","tower":"radar","astronaut":"me"}
const NUMS = ["zero","one","two","three","four","five","six","seven","eight","nine","ten"]

var err = ""
var err_line = -1
var root = []
var whens = []
var taught = {}
var vars = {}    # numbers the program has given names to
var trouble = ""
var frames = []
var check: Callable   # asks the game: is this true right now?

func _fail(m, l):
	err = m
	err_line = l
	return false

func near_word(w, list):
	var best = ""
	var bd = 99
	for x in list:
		var d = _dist(w, x)
		if d < bd:
			bd = d
			best = x
	return " Did you mean %s?" % best if bd <= (1 if w.length() < 4 else 2) else ""

func _dist(a, b):
	var p = range(b.length() + 1)
	for i in range(1, a.length() + 1):
		var q = [i]
		for j in range(1, b.length() + 1):
			q.append(min(q[j-1] + 1, p[j] + 1, p[j-1] + (0 if a[i-1] == b[j-1] else 1)))
		p = q
	return p[b.length()]

# a number, a named number, or a sum of them. Plain numbers stay plain; the rest is worked out while Pip runs.
func _value(t, lv = 0):
	if lv == 2:
		if t.is_empty(): return null
		if t[0].is_valid_int(): return int(t.pop_front())
		if t[0] in NUMS: return NUMS.find(t.pop_front())
		if vars.has(t[0]) or t[0] in ["power", "heat"]: return {"v":t.pop_front()}
		return null
	var a = _value(t, lv + 1)
	while a != null and not t.is_empty() and t[0] in (["+", "-"] if lv == 0 else ["*"]):
		var o = t.pop_front(); var b = _value(t, lv + 1)
		if b == null: trouble = "There is a number missing after the %s." % o; return a
		a = {"o":o,"a":a,"b":b}
	return a
func work_out(x):
	if x is int: return x
	if x.has("v"):
		if x.v in ["power", "heat"]: return check.call(x.v)
		if vars[x.v] == null: trouble = "%s doesn't have a number yet. Start with %s = 1." % [x.v, x.v]; return 0
		return vars[x.v]
	var a = work_out(x.a); var b = work_out(x.b)
	return a + b if x.o == "+" else a - b if x.o == "-" else a * b
func truth(s):   # is this if, until or when true right now?
	if s.c != "?": return check.call(s.c, s.get("arg")) != s.no
	var a = work_out(s.l); var b = work_out(s.r)
	return {"<":a < b,">":a > b,"<=":a <= b,">=":a >= b,"=":a == b,"!=":a != b}[s.o] != s.no
func watch(_th = null):
	var out = {}
	for n in vars: if vars[n] != null: out[n] = vars[n]
	return out

func _num(t, d):
	var v = _value(t)
	if v == null: return d
	if not t.is_empty() and t[0] in ["time","times","step","steps"]: t.pop_front()
	return v

func parse(src: String) -> bool:
	err = ""; err_line = -1; root = []; whens = []; taught = {}; frames = []; vars = {}; trouble = ""
	var re = RegEx.create_from_string("[a-z]+|\\d+|[<>=!]=|[<>=+*-]")
	var rows = src.to_lower().split("\n")
	var toks = []
	for r in rows:
		var t = []
		if not r.strip_edges().begins_with("#"):
			for m in re.search_all(r): t.append(m.get_string())
		toks.append(t)
		if t.size() > 1 and t[0] == "teach": taught[t[1]] = []
		if t.size() > 1 and t[1] == "=" and t[0].is_valid_identifier() and not t[0] in WORDS and not t[0] in THINGS and not t[0] in ["power", "heat"]: vars[t[0]] = null
	var cur = root
	var open = []
	for line in range(rows.size()):
		var t = toks[line]
		if "__" in rows[line]: return _fail("Fill in the gap here.", line)
		while not t.is_empty():
			var w = t.pop_front()
			if trouble != "": return _fail(trouble, line)
			if vars.has(w):
				if t.is_empty() or t[0] != "=": return _fail("%s is a number. Use it like go %s, or change it like %s = %s + 1." % [w, w, w, w], line)
				t.pop_front(); var v = _value(t)
				if v == null: return _fail("%s = what? Put a number after the =." % w, line)
				cur.append({"op":"set","name":w,"to":v,"line":line}); continue
			if not t.is_empty() and t[0] == "=": return _fail("%s already means something. Pick another name." % w, line)
			if not w[0] in "abcdefghijklmnopqrstuvwxyz0123456789": continue
			if not taught.has(w) and SAME.has(w): w = SAME[w]
			if w == "turn" and not t.is_empty() and t[0] in ["left","right"]: w = t.pop_front()
			if w == "go" and t.size() > 1 and t[0] == "to" and t[1].is_valid_int():
				if t.size() < 3 or not t[2].is_valid_int(): return _fail("Pip needs two numbers, like go to 40 50.", line)
				if int(t[1]) > 80 or int(t[2]) > 80: return _fail("The map only goes up to 80.", line)
				cur.append({"op":"goto","what":"spot","x":int(t[1]),"y":int(t[2]),"line":line}); t = t.slice(3); continue
			var th = _thing(t) if w == "go" else ""
			if w == "go" and th != "":
				if th.begins_with("?"):
					return _fail("Go to what? Try go to ember." if th == "?" else "Pip can't go to \"%s\".%s" % [th.substr(1), near_word(th.substr(1), THINGS)], line)
				cur.append({"op":"goto","what":th,"line":line})
			elif w in ["go","back","up","down","wait"]:
				var n = _num(t, 1)
				if n is int and n > 60: return _fail("%d is too big. Try a smaller number." % n, line)
				cur.append({"op":w,"n":n,"line":line})
			elif w in ["left","right","grab","drop","bubble","charge","land"]:
				cur.append({"op":w,"line":line})
				if w in ["grab","drop"]: t.clear()
			elif w == "say":
				var s = src.split("\n")[line].strip_edges()
				if t.size() == 1 and vars.has(t[0]) or t == ["power"] or t == ["heat"]: cur.append({"op":"say","n":{"v":t[0]},"line":line}); t.clear(); continue
				cur.append({"op":"say","text":s.substr(s.find(" ") + 1).left(50) if " " in s else "...","line":line})
				t.clear()
			elif w == "repeat":
				var s = {"op":"repeat","n":_num(t, -1),"body":[],"line":line}
				if not t.is_empty() and t[0] == "forever": t.pop_front()
				cur.append(s); open.append([s, cur]); cur = s.body
			elif w in ["until","if","when"]:
				var no = false
				while not t.is_empty() and t[0] in ["no","not","there","is","are","a","the","any","near"]:
					if t.pop_front() in ["no","not"]: no = not no
				if t.is_empty(): return _fail("%s what? Try %s bug." % [w, w], line)
				var left = _value(t); var c = "?"; var cmp = {}
				if left != null:
					var o = t.pop_front() if not t.is_empty() else ""
					o = {"==":"=","is":"=","under":"<","over":">"}.get(o, o)
					if not o in ["<", ">", "<=", ">=", "=", "!="]: return _fail("Compare it with something, like %s power < 40." % w, line)
					cmp = {"l":left,"o":o,"r":_value(t)}
					if cmp.r == null: return _fail("Compare it with a number, like %s power < 40." % w, line)
				else:
					c = t.pop_front(); c = THING_SAME.get(c, c)
				if c == "holding" and not t.is_empty() and THING_SAME.get(t[0], t[0]) in THINGS: cmp = {"arg":THING_SAME.get(t[0], t[0])}; t.pop_front()
				if c != "?" and not c in CHECKS: return _fail("Pip can't check for \"%s\".%s" % [c, near_word(c, CHECKS)], line)
				if not t.is_empty() and t[0] in ["near","left","close","then"]: t.pop_front()
				var s = {"op":w,"c":c,"no":no,"body":[],"alt":[],"line":line}
				s.merge(cmp)
				if w == "when":
					if not open.is_empty(): return _fail("Put when on its own, not inside another block.", line)
					whens.append(s)
				else: cur.append(s)
				open.append([s, cur]); cur = s.body
			elif w == "else":
				if open.is_empty() or open.back()[0].op != "if": return _fail("This else needs an if above it.", line)
				cur = open.back()[0].alt
			elif w == "teach":
				if t.is_empty(): return _fail("Teach which word? Try teach fetch.", line)
				var k = t.pop_front()
				if k in WORDS or k in THINGS or SAME.has(k): return _fail("Pip already knows %s. Pick a new name." % k, line)
				if not open.is_empty(): return _fail("Teach a word on its own, not inside another block.", line)
				open.append([{"op":"teach","line":line}, cur]); cur = taught[k]
			elif w == "end":
				if open.is_empty(): return _fail("There is an extra end here.", line)
				cur = open.pop_back()[1]
			elif taught.has(w): cur.append({"op":"call","w":w,"line":line})
			elif not cur.is_empty() and cur.back().line == line and cur.back().op in ["go", "back", "up", "down", "repeat", "wait"]: return _fail("Pip doesn't know \"%s\". If it is a number, start with %s = 1." % [w, w], line)
			else: return _fail("Pip doesn't know \"%s\".%s" % [w, near_word(w, WORDS + taught.keys())], line)
	if trouble != "": return _fail(trouble, rows.size() - 1)
	if not open.is_empty(): return _fail("This %s needs an end." % open.back()[0].op, open.back()[0].line)
	return true

func _thing(t):
	var to = false
	if not t.is_empty() and t[0] == "to":
		to = true
		t.pop_front()
	while not t.is_empty() and t[0] in ["the","a","an","my","nearest"]: t.pop_front()
	if t.is_empty(): return "?" if to else ""
	var w = THING_SAME.get(t[0], t[0])
	if w in THINGS:
		t.pop_front()
		return w
	return "?" + w if to else ""

func begin():
	frames = [{"list":root,"i":0,"kind":"","n":0,"s":null}]
	return {}

func _push(s, list, kind, n = 0): frames.append({"list":list,"i":0,"kind":kind,"n":n,"s":s})

func in_when(_th = null):
	for f in frames:
		if f.kind == "when": return true
	return false

func interrupt(w, resume):
	frames.append({"list":w.body,"i":0,"kind":"when","n":0,"s":w,"resume":resume})

func next(_th = null) -> Dictionary:
	for guard in range(200):
		if trouble != "": return {"op":"oops","text":trouble,"line":0}
		if frames.is_empty(): return {"op":"done"}
		var f = frames.back()
		if f.i >= f.list.size():
			if f.kind == "repeat":
				if f.n > 0: f.n -= 1
				if f.n != 0:
					f.i = 0
					return {"op":"tick","line":f.s.line}
			elif f.kind == "until" and not truth(f.s):
				f.i = 0
				return {"op":"tick","line":f.s.line}
			frames.pop_back()
			if f.kind == "when" and f.resume != null: return f.resume
			continue
		var s = f.list[f.i]
		f.i += 1
		match s.op:
			"repeat":
				var n = s.n if s.n is int else max(0, work_out(s.n))
				if n != 0: _push(s, s.body, "repeat", n)
			"until":
				if not truth(s): _push(s, s.body, "until")
			"if": _push(s, s.body if truth(s) else s.alt, "if")
			"call":
				if frames.size() > 40: return {"op":"oops","text":"%s keeps calling itself forever!" % s.w,"line":s.line}
				_push(s, taught[s.w], "call")
			"set": vars[s.name] = work_out(s.to); return {"op":"tick","line":s.line}
			_:
				var d = s.duplicate()
				if d.has("n") and not d.n is int:
					d.n = work_out(d.n)
					if d.op == "say": d.text = str(d.n)
					elif d.n < 0: d.op = {"go":"back","back":"go","up":"down","down":"up"}.get(d.op, d.op); d.n = -d.n
					d.n = min(d.n, 60)
				return d
	return {"op":"tick","line":0}
