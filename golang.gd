extends RefCounted
# Pip's Go: a small part of the real Go language. Everything that runs here is valid Go.
# parse() checks the program and turns it into simple steps. next() runs one thread until Pip has something to do.
const THINGS = ["ember","ore","metal","part","box","battery","ship","smelter","radar","charger","me","bug"]
# name: [what goes in the brackets, what comes back]
const FUNCS = {"goTo":[["Thing"],""],"goToSpot":[["int","int"],""],"forward":[["int"],""],"back":[["int"],""],"turnLeft":[[],""],"turnRight":[[],""],"grab":[[],""],"drop":[[],""],"bubble":[[],""],"charge":[[],""],"wait":[["int"],""],"say":[["..."],""],
	"canSee":[["Thing"],"bool"],"near":[["Thing"],"bool"],"holding":[["Thing"],"bool"],"bugNear":[[],"bool"],"power":[[],"int"],"up":[["int"],""],"down":[["int"],""],"land":[[],""],"heat":[[],"int"],"flying":[[],"bool"]}
const KEYS = ["for","range","if","else","func","return","break","continue","go","var","package","import","true","false","len","append"]
const TYPES = ["int","string","bool","Thing"]
const KIND = {"int":"a number","string":"words in quotes","bool":"a yes or no","Thing":"a thing, like ember","":"nothing"}
# Pip's old words, and how Go says the same thing
const OLD = {"repeat":"for range 4 {","until":"for canSee(ember) {","teach":"func fetch() {","when":"if bugNear() {","end":"}","left":"turnLeft()","right":"turnRight()","forever":"for {"}

var err = ""; var err_line = -1; var whens = []
var ask: Callable        # asks the game a question: canSee, near, holding, bugNear, power
var T = []; var p = 0    # tokens, and where we are
var code = []; var sigs = {}; var scopes = []; var slots = 0; var loops = []; var result = null; var whole = false

func fail(m, l = -1):
	if err == "": err = m; err_line = l if l >= 0 else T[min(p, T.size() - 1)].l if T.size() else 0
	return ""

func tokens(src):
	T = []; var re = RegEx.create_from_string("^(?:(\\s+)|(//.*)|(\"(?:[^\"\\\\]|\\\\.)*\")|(\\d+)|([A-Za-z_]\\w*)|(:=|==|!=|<=|>=|&&|\\|\\||\\+\\+|--|\\+=|-=|\\*=|/=|[-+*/%<>=!(){}\\[\\],;.]))")
	var rows = src.split("\n")
	for l in rows.size():
		var s = rows[l]; var last = null
		if "____" in s: return fail("Fill in the gap here.", l)
		while s != "":
			var m = re.search(s)
			if m == null:
				if s[0] == "\"": return fail("These words need a \" at the end too.", l)
				if s[0] in ["“", "”", "'"]: return fail("Use plain double quotes, like \"hello\".", l)
				if s[0] == ":": return fail("A : on its own doesn't work here. Did you mean := ?", l)
				return fail("I don't know what %s means here." % s[0], l)
			s = s.substr(m.get_end())
			if m.get_string(1) != "" or m.get_string(2) != "": continue
			last = {"k":"str" if m.get_string(3) != "" else "num" if m.get_string(4) != "" else "id" if m.get_string(5) != "" else "op","v":m.get_string(),"l":l}
			T.append(last)
		# Go quietly ends a line after a word, a number or a closing bracket
		if last and (last.k in ["str", "num"] or (last.k == "id" and not last.v in ["for","range","if","else","func","go","var","package","import"]) or last.v in [")", "]", "}", "++", "--"]): T.append({"k":"op","v":";","l":l,"auto":true})
	T.append({"k":"end","v":"","l":max(0, rows.size() - 1)})

func at(v): return T[p].v == v and T[p].k != "str"
func take(): var t = T[p]; p = min(p + 1, T.size() - 1); return t
func want(v, m): 
	if at(v): take(); return true
	fail(m); return false
func skip(): while at(";"): take()
func emit(op, a = null): code.append([op, a, T[max(0, p - 1)].l]); return code.size() - 1

func parse(src) -> bool:
	err = ""; err_line = -1; code = []; sigs = {}; scopes = []; loops = []; p = 0; result = null; slots = 0
	tokens(src)
	if err != "": return false
	# every { needs a }
	var open = []
	for t in T:
		if t.k == "op" and t.v in ["{", "("]: open.append(t)
		if t.k == "op" and t.v in ["}", ")"]:
			if open.is_empty(): fail("There is an extra %s here." % t.v, t.l); return false
			var o = open.pop_back()
			if (o.v == "{") != (t.v == "}"): fail("This %s needs a %s to close it." % [o.v, "}" if o.v == "{" else ")"], o.l); return false
		if t.k == "op" and t.v == ";" and t.has("auto") and open and open.back().v == "(": fail("This ( needs a ) to close it.", open.back().l); return false
	if open: fail("This %s needs a %s to close it." % [open.back().v, "}" if open.back().v == "{" else ")"], open.back().l); return false
	# find the func lines first, so they can be used before they are written
	var bodies = []; var depth = 0; var i = 0; whole = false
	while i < T.size():
		var t = T[i]
		if t.k == "op" and t.v == "{": depth += 1
		elif t.k == "op" and t.v == "}": depth -= 1
		elif t.k == "id" and t.v == "package" and depth == 0: whole = true
		elif t.k == "id" and t.v == "func" and depth == 0:
			p = i; var f = head()
			if err != "": return false
			if f.name == "main": whole = true
			f.end = _close(p); bodies.append(f); f.start = i; i = f.end; continue
		i += 1
	p = 0
	if whole: _file(bodies)
	else:
		scopes = [{}]
		skip()
		while err == "" and T[p].k != "end":
			var b = bodies.filter(func(q): return q.start == p)
			if b: p = b[0].end; skip()
			else: stmt()
		_leave()
	if err == "" and not whole: emit("halt")
	for f in bodies:
		if err != "": break
		sigs[f.name].at = code.size(); p = f.body; slots = 0; result = f.res; scopes = [{}]; loops = []
		for q in f.params: scopes[0][q[0]] = {"s":slots,"t":q[1],"used":true,"l":0}; slots += 1
		code.append(["args", f.params.map(func(q): return q[0]), T[f.start].l])
		var ends = block()
		if err == "" and f.res != "" and not ends: fail("%s has to give something back, so it must finish with return." % f.name, T[f.end - 1].l)
		_leave(); code.append(["ret", false, T[f.end - 1].l])
	return err == ""

func _close(k):   # index just after the } that matches the { at k
	var d = 0
	while k < T.size():
		if T[k].k == "op" and T[k].v == "{": d += 1
		if T[k].k == "op" and T[k].v == "}":
			d -= 1
			if d == 0: return k + 1
		k += 1
	return k
func head():   # func name(a int, b Thing) bool {
	take(); var n = take()
	if n.k != "id": return fail("Give your func a name, like func fetch() {")
	if FUNCS.has(n.v) or n.v in KEYS or n.v in THINGS: return fail("%s already means something. Pick a new name." % n.v, n.l)
	if sigs.has(n.v): return fail("There are two funcs called %s." % n.v, n.l)
	if not want("(", "%s needs ( ) after its name." % n.v): return ""
	var ps = []
	while err == "" and not at(")"):
		var a = take()
		if a.k != "id": return fail("Put a name and a type in the ( ), like what Thing.")
		ps.append([a.v, "" if at(",") or at(")") else type()])
		if at(","): take()
		elif not at(")"): return fail("Put a comma between these.")
	for k in range(ps.size() - 1, -1, -1):   # a, b int
		if ps[k][1] == "": if k + 1 < ps.size() and ps[k + 1][1] != "": ps[k][1] = ps[k + 1][1]
		if ps[k][1] == "": return fail("What kind of thing is %s? Try %s Thing or %s int." % [ps[k][0], ps[k][0], ps[k][0]], n.l)
	take(); var r = "" if at("{") else type()
	if err != "": return ""
	if not at("{"): return fail("This line needs a { at the end.", n.l)
	if n.v == "main" and (ps or r != ""): return fail("main has nothing in its ( ).", n.l)
	sigs[n.v] = {"p":ps.map(func(q): return q[1]), "r":r, "at":-1}
	return {"name":n.v, "params":ps, "res":r, "body":p}
func type():
	var t = take()
	if t.v == "[" and at("]"): take(); var e = type(); return "[]" + e if e != "" else ""
	if t.v in TYPES: return t.v
	for q in TYPES: if t.v.to_lower() == q.to_lower(): return fail("Go spells that %s." % q, t.l)
	return fail("%s isn't a type. Try int, string, bool or Thing." % t.v, t.l)
func _file(bodies):
	skip()
	if not at("package"): fail("A whole Go program starts with package main.", T[p].l); return
	take()
	if take().v != "main": fail("It should say package main."); return
	skip(); var fmt = -1
	while at("import"):
		var l = take().l; var n = take()
		if n.v != "\"fmt\"": fail("Pip only has one import: \"fmt\".", l); return
		fmt = l; skip()
	while err == "" and T[p].k != "end":
		var b = bodies.filter(func(q): return q.start == p)
		if b: p = b[0].end; skip()
		else: fail("In a whole program, this has to go inside func main() { }."); return
	if not sigs.has("main"): fail("Where does Pip start? Add func main() { }.", T[-1].l); return
	if fmt >= 0 and not T.any(func(t): return t.v == "fmt"): fail("You import fmt but never use it. Go doesn't allow that.", fmt); return
	code.append(["call", ["main", 0], 0]); code.append(["halt", null, 0])

# ---------- names ----------
func look(n):
	for k in range(scopes.size() - 1, -1, -1): if scopes[k].has(n): return scopes[k][n]
	return null
func declare(n, t, l):
	if n == "_": return -1
	if n in KEYS or n in TYPES: fail("%s is a Go word. Pick another name." % n, l); return -1
	scopes[-1][n] = {"s":slots,"t":t,"used":false,"l":l}; slots += 1; return slots - 1
func _leave():
	var s = scopes.pop_back()
	for n in s: if not s[n].used and err == "": fail("You make %s but never use it. Go doesn't allow that." % n, s[n].l)
func near_word(w):
	var best = ""; var bd = 99; var all = FUNCS.keys() + THINGS + sigs.keys(); for s in scopes: all += s.keys()
	for x in all:
		var d = _dist(w.to_lower(), x.to_lower())
		if d < bd: bd = d; best = x
	return best if bd <= (1 if w.length() < 4 else 2) else ""
func _dist(a, b):
	var q = range(b.length() + 1)
	for i in range(1, a.length() + 1):
		var r = [i]
		for j in range(1, b.length() + 1): r.append(min(r[j-1] + 1, q[j] + 1, q[j-1] + (0 if a[i-1] == b[j-1] else 1)))
		q = r
	return q[b.length()]
func unknown(t):
	if OLD.has(t.v): return fail("%s is one of Pip's old words. In Go, write %s" % [t.v, OLD[t.v]], t.l)
	var n = near_word(t.v)
	return fail("Pip doesn't know %s.%s" % [t.v, " Did you mean %s?%s" % [n, " Capital letters matter in Go." if n.to_lower() == t.v.to_lower() else ""] if n != "" else " Write func %s() { } to teach him." % t.v if at("(") else " If it is a number, make it first with %s := 1." % t.v], t.l)

# ---------- statements. Each says true if the program can't carry on past it ----------
func block():
	if not want("{", "This line needs a { at the end."): return false
	scopes.append({}); var ends = false; skip()
	while err == "" and not at("}") and T[p].k != "end": ends = stmt()
	take(); _leave(); return ends
func stmt():
	var t = T[p]; var ends = false
	match t.v if t.k == "id" else "":
		"for": ends = for_stmt()
		"if": ends = if_stmt()
		"else": fail("else goes on the same line as the } before it, like this: } else {"); return false
		"func": fail("A func can't go inside another block."); return false
		"return":
			take()
			if result == null: fail("return only works inside a func."); return false
			if result == "":
				if not at(";") and not at("}"): fail("This func doesn't give anything back. Add a type after its ( ) if it should."); return false
				emit("ret", false)
			else:
				if at(";") or at("}"): fail("What should it give back? It needs %s." % KIND.get(result, result)); return false
				if same(expr(), result, "This func gives back", t.l): emit("ret", true)
			ends = true
		"break", "continue":
			take()
			if loops.is_empty(): fail("%s only works inside a for loop." % t.v, t.l); return false
			loops[-1][t.v].append(emit("jmp"))
			if t.v == "break": loops[-1].broke = true
			ends = true
		_: 
			if t.k == "op" and t.v == "{": ends = block()
			else: simple()
	if err != "": return ends
	if at("}"): return ends
	if at(";"): skip(); return ends
	if T[p].v == "=" : fail("Use := to make something new, and = to change it.")
	elif T[p].v == "{": fail("I didn't expect a { here.")
	else: fail("I didn't expect %s here. Put each job on its own line." % T[p].v)
	return ends
func same(a, b, who, l):
	if err != "": return false
	if a == b: return true
	fail("%s %s, but this is %s." % [who, KIND.get(b, "a list"), KIND.get(a, "a list")], l); return false
func simple():
	var t = T[p]; var n = T[min(p + 1, T.size() - 1)]
	if t.k == "id" and t.v == "go":
		take(); var f = T[p]
		if f.k == "id" and f.v == "to": return fail("In Go, write goTo(ember) with a capital T and brackets.", f.l)
		if f.k == "num": return fail("In Go, write forward(%s)." % f.v, f.l)
		if not sigs.has(f.v): return fail("go starts one of your own funcs, like go watch().", f.l)
		take(); args(f, sigs[f.v].p); emit("go", [f.v, sigs[f.v].p.size()]); return
	if t.k == "id" and t.v == "var":
		take(); var v = take(); if v.k != "id": return fail("Give it a name, like var count = 0.")
		var ty = "" if at("=") else type()
		if at("="):
			take(); var e = expr()
			if err != "": return
			if e == "": return fail("That doesn't give anything back.", v.l)
			if ty != "" and not same(e, ty, "%s is" % v.v, v.l): return
			ty = e
		elif err == "": emit("push", {"int":0,"string":"","bool":false,"Thing":""}.get(ty, []))
		if err == "": emit("set", [declare(v.v, ty, v.l), v.v])
		return
	if t.k == "id" and n.k == "op" and n.v == ":=":
		take(); take()
		if scopes[-1].has(t.v): return fail("%s is already made. Use = to change it." % t.v, t.l)
		var e = expr()
		if err != "": return
		if e == "": return fail("That doesn't give anything back to keep.", t.l)
		emit("set", [declare(t.v, e, t.l), t.v]); return
	if t.k == "id" and n.k == "op" and n.v in ["=", "+=", "-=", "*=", "/=", "++", "--"]:
		var v = look(t.v)
		if v == null:
			if n.v == "=" and not FUNCS.has(t.v) and not t.v in THINGS: return fail("%s is new, so use := the first time." % t.v, t.l)
			return unknown(t)
		take(); take()
		if n.v != "=": emit("get", v.s)
		if n.v in ["++", "--"]:
			if v.t != "int": return fail("%s only works on numbers." % n.v, t.l)
			emit("push", 1); emit("bin", n.v[0])
		else:
			if not same(expr(), v.t, "%s is" % t.v, t.l): return
			if n.v != "=": 
				if v.t != "int" and not (v.t == "string" and n.v == "+="): return fail("%s only works on numbers." % n.v, t.l)
				emit("bin", n.v[0])
		emit("set", [v.s, t.v]); return
	if t.k == "id" and OLD.has(t.v) and look(t.v) == null: return unknown(t)
	if t.k == "id" and not n.v in ["(", "."] and look(t.v) == null and not t.v in THINGS:
		if FUNCS.has(t.v) or sigs.has(t.v): return fail("%s needs ( ) after it." % t.v, t.l)
		return unknown(t)
	var start = code.size(); var e = expr()
	if err != "": return
	if not code[-1][0] in ["call", "act", "ask"] or code.size() == start: return fail("This line doesn't do anything.", t.l)
	if e != "": emit("pop")
func cond(who):
	var l = T[p].l; var e = expr()
	if err != "": return
	if at("="): return fail("Use == to ask if they are the same. One = changes it.")
	if e != "bool": fail("%s needs a yes-or-no question, like canSee(ember) or count < 5." % who, l)
func if_stmt():
	take()
	if at("{"): fail("if what? Try if canSee(ember) {"); return false
	cond("if"); if err != "": return false
	var j = emit("jz"); var a = block(); var b = false
	if at("else"):
		var k = emit("jmp"); take(); code[j][1] = code.size()
		if at("if"): b = if_stmt()
		else: b = block()
		code[k][1] = code.size()
	else: code[j][1] = code.size()
	return a and b
func for_stmt():
	var l = take().l; scopes.append({}); loops.append({"break":[],"continue":[],"broke":false})
	# what sort of loop is it? look ahead to the {
	var k = p; var semi = false; var rng = -1; var d = 0
	while T[k].k != "end":
		if T[k].k == "op" and T[k].v == "{":
			if k > 1 and T[k - 1].v in TYPES and T[k - 2].v == "]": k = _close(k); continue
			break
		if T[k].v == ";" and T[k].k == "op":
			if T[k].has("auto"): fail("This line needs a { at the end.", l); return false
			semi = true
		if T[k].v == "range" and T[k].k == "id": rng = k
		k += 1
	var forever = false
	if rng >= 0:
		var names = []
		if p != rng:
			while err == "" and not at(":="):
				var n = take()
				if n.k != "id": fail("A range loop looks like for range 4 { or for i := range 4 {", l); return false
				names.append(n)
				if at(","): take()
				elif not at(":="): fail("Use := before range.", l); return false
			take()
		take(); var t = expr()
		if err != "": return false
		if t != "int" and not t.begins_with("[]"): fail("range needs a number or a list.", l); return false
		if t == "int" and names.size() > 1: fail("range over a number only gives you one name.", l); return false
		var ls = slots; var ix = slots + 1; slots += 2
		emit("set", [ls, ""]); emit("push", 0); emit("set", [ix, ""])
		var top = code.size(); emit("get", ix); emit("get", ls)
		if t != "int": emit("len")
		emit("bin", "<"); loops[-1]["break"].append(emit("jz"))
		if names.size() > 0 and names[0].v != "_": emit("get", ix); emit("set", [declare(names[0].v, "int", names[0].l), names[0].v])
		if names.size() > 1 and names[1].v != "_": emit("get", ls); emit("get", ix); emit("index"); emit("set", [declare(names[1].v, t.substr(2), names[1].l), names[1].v])
		block(); for c in loops[-1]["continue"]: code[c][1] = code.size()
		emit("get", ix); emit("push", 1); emit("bin", "+"); emit("set", [ix, ""]); emit("loop", top); code[-1][2] = l
	elif semi:
		if not at(";"): simple()
		if not want(";", "A counting loop looks like for i := 0; i < 4; i++ {"): return false
		var top = code.size(); var has = not at(";")
		if has: cond("for"); loops[-1]["break"].append(emit("jz"))
		if not want(";", "A counting loop needs two ; like for i := 0; i < 4; i++ {"): return false
		var post = p; p = k; block(); var after = p
		if err != "": return false
		for c in loops[-1]["continue"]: code[c][1] = code.size()
		p = post
		if not at("{"): simple()
		if err == "" and p != k: fail("I didn't expect %s here." % T[p].v)
		if err != "": return false
		p = after; emit("loop", top); code[-1][2] = l; forever = not has
	else:
		var top = code.size(); forever = at("{")
		if not forever: cond("for"); loops[-1]["break"].append(emit("jz"))
		if err != "": return false
		block(); for c in loops[-1]["continue"]: code[c][1] = code.size()
		emit("loop", top); code[-1][2] = l
	var q = loops.pop_back(); for b in q["break"]: code[b][1] = code.size()
	_leave(); return forever and not q.broke

# ---------- expressions. Each gives back its type ----------
const PREC = {"||":1,"&&":2,"==":3,"!=":3,"<":3,">":3,"<=":3,">=":3,"+":4,"-":4,"*":5,"/":5,"%":5}
func expr(lv = 1):
	var a = unary()
	while err == "" and T[p].k == "op" and PREC.get(T[p].v, 0) >= lv:
		var o = take(); var j = -1
		if o.v in ["&&", "||"]: j = emit("and" if o.v == "&&" else "or")
		var b = expr(PREC[o.v] + 1)
		if err != "": return ""
		if a != b: return fail("%s can't mix %s and %s." % [o.v, KIND.get(a, "a list"), KIND.get(b, "a list")], o.l)
		if j >= 0:
			if a != "bool": return fail("%s goes between two yes-or-no questions." % o.v, o.l)
			code[j][1] = code.size(); continue
		if o.v in ["==", "!="]:
			if a == "" or a.begins_with("[]"): return fail("These can't be compared.", o.l)
		elif a != "int" and not (a == "string" and o.v in ["+", "<", ">", "<=", ">="]): return fail("%s only works on numbers." % o.v, o.l)
		emit("bin", o.v); a = "bool" if PREC[o.v] == 3 else a
	return a
func unary():
	if at("!"): take(); return "bool" if same(unary(), "bool", "! flips", T[p - 1].l) and emit("not") >= 0 else ""
	if at("-"): take(); return "int" if same(unary(), "int", "- needs", T[p - 1].l) and emit("neg") >= 0 else ""
	var t = prime()
	while err == "" and at("["):
		if not t.begins_with("[]"): return fail("Only a list can have [ ] after it.")
		take()
		if not same(expr(), "int", "The place in a list is", T[p - 1].l) or not want("]", "This [ needs a ]."): return ""
		emit("index"); t = t.substr(2)
	return t
func args(f, want_t):
	if not want("(", "%s needs ( ) after it." % f.v): return 0
	var n = 0; var any = want_t == ["..."]
	while err == "" and not at(")"):
		if n > 0 and not want(",", "Put a comma between these."): return 0
		if at(")"): break
		var l = T[p].l
		if not any and n >= want_t.size(): fail("%s doesn't need anything in its ( )." % f.v if want_t.is_empty() else "There is too much in the ( ) for %s." % f.v, l); return 0
		if T[p].k == "id" and look(T[p].v) == null and not any and want_t[n] == "Thing" and not T[p].v in THINGS and not FUNCS.has(T[p].v) and not sigs.has(T[p].v): unknown(T[p]); return 0
		var t = expr()
		if err != "": return 0
		if any:
			if t == "": fail("That doesn't give anything back to say.", l); return 0
		elif not same(t, want_t[n], "%s needs" % f.v, l): return 0
		n += 1
	if err != "": return 0
	if not any and n < want_t.size(): fail("%s needs %s in its ( )." % [f.v, KIND.get(want_t[n], "a list")], f.l); return 0
	take(); return n
func prime():
	var t = take()
	if t.k == "num": emit("push", int(t.v)); return "int"
	if t.k == "str": emit("push", t.v.substr(1, t.v.length() - 2).c_unescape()); return "string"
	if t.v == "(": var e = expr(); return e if want(")", "This ( needs a ).") else ""
	if t.v == "[":
		p -= 1; var ty = type()
		if err != "" or not want("{", "A list looks like []Thing{ember, ore}."): return ""
		var n = 0; skip()
		while err == "" and not at("}"):
			if T[p].k == "id" and ty == "[]Thing" and look(T[p].v) == null and not T[p].v in THINGS: return unknown(T[p])
			if not same(expr(), ty.substr(2), "This list holds", t.l): return ""
			n += 1
			if at(","): take()
			elif not at("}"): return fail("Put a comma between the things in a list.")
			skip()
		take(); emit("list", n); return ty
	if t.k != "id": return fail("Something is missing here." if t.v in [";", ")", "{", ""] else "I didn't expect %s here." % t.v, t.l)
	if t.v in ["true", "false"]: emit("push", t.v == "true"); return "bool"
	if t.v == "len":
		if not want("(", "len needs ( ) after it."): return ""
		var e = expr(); if err != "": return ""
		if not e.begins_with("[]") and e != "string": return fail("len counts what is in a list.", t.l)
		if not want(")", "This ( needs a )."): return ""
		emit("len"); return "int"
	if t.v == "append":
		if not want("(", "append needs ( ) after it."): return ""
		var e = expr(); if err != "": return ""
		if not e.begins_with("[]"): return fail("append adds to a list.", t.l)
		while at(","):
			take()
			if not same(expr(), e.substr(2), "This list holds", t.l): return ""
			emit("append")
		return e if want(")", "This ( needs a ).") else ""
	if t.v == "fmt" and at("."):
		take(); var f = take()
		if f.v != "Println": return fail("Pip only knows fmt.Println.", t.l)
		if not T.any(func(q): return q.v == "\"fmt\""): return fail("Add import \"fmt\" at the top to use fmt.", t.l)
		var n = args(f, ["..."]); emit("act", ["say", n]); return ""
	var v = look(t.v)
	if v != null: v.used = true; emit("get", v.s); return v.t
	if sigs.has(t.v):
		if not at("("): return fail("%s needs ( ) after it." % t.v, t.l)
		if t.v == "main": return fail("main runs by itself. You don't need to call it.", t.l)
		args(t, sigs[t.v].p); emit("call", [t.v, sigs[t.v].p.size()]); code[-1][2] = t.l; return sigs[t.v].r
	if FUNCS.has(t.v):
		if not at("("): return fail("%s needs ( ) after it." % t.v, t.l)
		var n = args(t, FUNCS[t.v][0]); emit("act" if FUNCS[t.v][1] == "" else "ask", [t.v, n]); code[-1][2] = t.l; return FUNCS[t.v][1]
	if t.v in THINGS and not at("("): emit("push", t.v); return "Thing"
	return unknown(t)

# ---------- running ----------
func begin(): return thread(0, [])
func thread(pc, a): return {"pc":pc,"st":[],"fr":[{"v":a,"n":{},"ret":-1}]}
func in_when(_th = null): return false
func watch(th):   # the named values in the func that is running, to show on screen
	var out = {}; var f = th.fr.back() if th.get("fr") else null
	if f: for n in f.n: out[n] = f.v[f.n[n]]
	return out
func text(v): return "yes" if v is bool and v else "no" if v is bool else "[" + " ".join(v.map(text)) + "]" if v is Array else str(v)
func oops(m, l): return {"op":"oops","text":m,"line":l}
func next(th) -> Dictionary:
	var st = th.st
	for guard in 2000:
		var c = code[th.pc]; var f = th.fr.back(); th.pc += 1
		match c[0]:
			"push": st.append(c[1].duplicate() if c[1] is Array else c[1])
			"get": st.append(f.v[c[1]])
			"set":
				var v = st.pop_back(); if c[1][0] < 0: continue
				while f.v.size() <= c[1][0]: f.v.append(null)
				f.v[c[1][0]] = v
				if c[1][1] != "": f.n[c[1][1]] = c[1][0]
			"pop": st.pop_back()
			"args": for i in c[1].size(): f.n[c[1][i]] = i
			"jmp": th.pc = c[1]
			"loop": th.pc = c[1]; return {"op":"tick","line":c[2]}
			"jz": if not st.pop_back(): th.pc = c[1]
			"and", "or":
				if st.back() == (c[0] == "or"): th.pc = c[1]
				else: st.pop_back()
			"not": st.append(not st.pop_back())
			"neg": st.append(-st.pop_back())
			"len": st.append(st.pop_back().size() if st.back() is Array else st.pop_back().length())
			"index":
				var i = st.pop_back(); var l = st.pop_back()
				if i < 0 or i >= l.size(): return oops("There is no number %d in that list. It starts at 0 and has %d." % [i, l.size()], c[2])
				st.append(l[i])
			"append": var v = st.pop_back(); var l = st.pop_back().duplicate(); l.append(v); st.append(l)
			"list": var l = st.slice(st.size() - c[1]); st.resize(st.size() - c[1]); st.append(l)
			"bin":
				var b = st.pop_back(); var a = st.pop_back()
				match c[1]:
					"+": st.append(a + b)
					"-": st.append(a - b)
					"*": st.append(a * b)
					"/", "%":
						if b == 0: return oops("You can't divide by zero.", c[2])
						st.append(a / b if c[1] == "/" else a % b)
					"==": st.append(a == b)
					"!=": st.append(a != b)
					"<": st.append(a < b)
					">": st.append(a > b)
					"<=": st.append(a <= b)
					">=": st.append(a >= b)
			"call", "go":
				var a = st.slice(st.size() - c[1][1]); st.resize(st.size() - c[1][1]); var pc = sigs[c[1][0]].at
				if c[0] == "go": return {"op":"spawn","thread":thread(pc, a),"line":c[2]}
				if th.fr.size() > 60: return oops("%s keeps calling itself forever!" % c[1][0], c[2])
				th.fr.append({"v":a,"n":{},"ret":th.pc}); th.pc = pc
			"ret":
				if f.ret < 0: return {"op":"done"}
				th.pc = f.ret; th.fr.pop_back()
			"halt": return {"op":"done"}
			"ask": var a = st.slice(st.size() - c[1][1]); st.resize(st.size() - c[1][1]); st.append(ask.call(c[1][0], a))
			"act":
				var a = st.slice(st.size() - c[1][1]); st.resize(st.size() - c[1][1]); var l = c[2]
				match c[1][0]:
					"goTo": return {"op":"goto","what":a[0],"line":l}
					"goToSpot": return {"op":"goto","what":"spot","x":a[0],"y":a[1],"line":l}
					"forward": return {"op":"go" if a[0] >= 0 else "back","n":min(abs(a[0]), 60),"line":l}
					"up", "down": return {"op":c[1][0] if a[0] >= 0 else {"up":"down","down":"up"}[c[1][0]],"n":min(abs(a[0]), 60),"line":l}
					"back": return {"op":"back","n":clamp(a[0], 0, 60),"line":l}
					"wait": return {"op":"wait","n":clamp(a[0], 0, 60),"line":l}
					"turnLeft": return {"op":"left","line":l}
					"turnRight": return {"op":"right","line":l}
					"say": return {"op":"say","text":" ".join(a.map(text)).left(60),"line":l}
					_: return {"op":c[1][0],"line":l}
	return {"op":"tick","line":0}
