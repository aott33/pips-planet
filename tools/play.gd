extends SceneTree
# Plays every mission with the real controls. Run: godot --headless --path . -s tools/play.gd
var g
func _initialize():
	g = load("res://main.tscn").instantiate(); g.saving = false; g.manual = true; root.add_child(g); go.call_deferred()
func run(sec):
	for i in range(int(sec * 60)): g.sim(1.0 / 60)
func way(to):
	var out = []
	for c in g.grid.get_id_path(g._cell(g.me.pos), g._cell(to)): out.append(Vector3(c.x, 0, c.y))
	return out
func walk(to, near, t = 40.0):
	var p = way(to); 
	while t > 0:
		t -= 1.0 / 60
		if g.flat(g.me.pos, to) < near and abs(to.y - g.me.pos.y) < 0.7 and not g.me.air: g.inp.move = Vector2.ZERO; g.inp.jet = false; g.sim(1.0 / 60); return true
		while p.size() and g.flat(p[0], g.me.pos) < 0.5: p.pop_front()
		var q = p[0] if p.size() > 1 else to; var hi = to.y > g.me.pos.y + 0.2 and p.size() < 6
		var d = Vector2(q.x - g.me.pos.x, q.z - g.me.pos.z).normalized(); var f = Vector2(sin(g.yaw), cos(g.yaw)); var r = Vector2(-f.y, f.x)
		g.inp.jet = hi and g.fuel > 0.02 and (g.me.air or g.fuel > 0.95)
		g.inp.move = Vector2(d.dot(r), d.dot(f)) * (0.0 if hi and g.me.pos.y < to.y - 0.6 and g.flat(g.me.pos, to) < 3.2 else 1.0)
		g.sim(1.0 / 60)
	g.inp.move = Vector2.ZERO; g.inp.jet = false; return false
func fetch(kind, pl, r):
	var it = null
	for x in g.items: if x.kind == kind and x.by == null and (it == null or g.flat(x.pos, g.me.pos) < g.flat(it.pos, g.me.pos)): it = x
	if it == null: return "none"
	var a = walk(it.pos, 1.8)
	if not a: return "cannot reach %s at %s from %s" % [kind, it.pos, g.me.pos]
	g.use(); if not g.me.hold: return "no grab"
	var to = g.pip.pos if pl == "pip" else g.place(pl).pos; g.inp.jet = false
	if not walk(Vector3(to.x, g.ground(to.x, to.z), to.z), r): return "cannot carry to %s, at %s" % [pl, g.me.pos]
	g.use(); return "ok"
func go():
	g.playing = true; var bad = 0
	var N = load("res://missions.gd").LIST.size()
	for i in range(N):   # every button help text must work, or say there is a gap
		var m = load("res://missions.gd").LIST[i]
		for k in ["start", "outline"]: if m.has(k) and ((g.golang if m.get("lang") == "go" else g.words).parse(m[k]) or not (g.golang if m.get("lang") == "go" else g.words).err in ["Fill in the gap here.", "You need something here"]) and "____" in m[k]: bad += 1; print("BAD ", k, i)
	for i in range(N - 1):   # the last one is the playground
		g.load_mission(i); g.ui.hud(true); var log = []; var t0 = g.clock
		for m in g.M.goals:
			if m.get("item") == "part" and g.M.get("lang") != "go": for k in range(m.n): log.append(fetch("part", "ship", 4.6))
			if m.t == "wake": log.append(fetch("battery", "pip", 2.5))
		if g.M.get("manual"):   # fly Pip through the rings with the keys
			g.swap(); var n = 0
			while not g.won and n < 60 * 90:
				n += 1; var l = g.lamps.filter(func(q): return not q.lit)[0]; var d = Vector2(l.pos.x - g.pip.pos.x, l.pos.z - g.pip.pos.z); var far = d.length(); d = d.normalized(); var f = Vector2(sin(g.yaw), cos(g.yaw)); var r = Vector2(-f.y, f.x)
				g.inp.jet = g.pip.pos.y < l.pos.y + 0.2; g.inp.move = Vector2(d.dot(r), d.dot(f)) * (0.0 if far < 3 and abs(g.pip.pos.y - l.pos.y) > 1 else 1.0); g.sim(1.0 / 60)
			g.inp.jet = false; g.inp.move = Vector2.ZERO; log.append("flew %ds" % (n / 60)); run(6); g.swap()
		if g.M.has("answer"):
			for tries in range(3):
				if tries and (g.won or g.M.has("radar")): break
				if not g.run_pip(g.M.answer): log.append(g.lang.err)
				var n = 0
				while g.running and n < 400:
					run(1); n += 1
				log.append("pip %ds: %s" % [n, g.pip.label.text])
		if g.M.has("radar"):
			for k in range(6): 
				if g.won: break
				run(3); log.append(fetch("metal", "radar", 2.8))
		var w = g.won
		if w: walk(Vector3(3.5, g.ground(3.5, 4), 4), 1.0); g.use(); 
		print(i + 1, " ", g.M.n, " WON=", w, " LIFT=", g.flying >= 0, " ", int(g.clock - t0), "s ", log)
		if not w or g.flying < 0: bad += 1
		run(6); g.playing = true
	g.load_mission(4); var L = g.words
	for s in ["goo to ember", "go to embr", "repeat 3\ngrab", "end", "when bug\nbubble\nend", "go to", "if bugg\nend", "teach go\nend", "teach a\na\nend\na", "Go To The Embers", "go to 50 45\nsay hi", "go to 40", "go to 99 5", "go to 2 2", "go to ____", "repeat ____\nend", "when spider\nbubble\nend", "go to tower", "go to crystal", "repeat\nend", "go steps", "steps = 2\ngo steps\nsteps = steps + 1\nsay steps", "steps + 1", "steps =", "ship = 3", "if power\nend", "if power < 40\nsay low\nelse\nsay fine\nend", "n = 3\nuntil n = 0\nn = n - 1\nend\nsay n", "if holding ember\nend", "go power - 98", "n = n + 1", "charge"]:
		var ok = g.run_pip(s); if ok: run(1.5)
		print("%-24s" % s.replace("\n", "/"), " -> ", "ok " + g.pip.label.text if ok else L.err)
	g.stop_pip(); print("FAILED ", bad); quit(1 if bad else 0)
