extends Control
# The radar map. Small in the corner; click it (or press M) for the big one.
# Coordinates are always positive: the ship sits at 40 40, right is more, up is more.
const COL = {"box":"d9c27a","charger":"7fd08a","lamp":"6b6a4c","lit":"ffe27a","ember":"ff7a3c","ore":"c89a62","metal":"d5e2e8","battery":"8fdc8a","part":"f2d265","bug":"e06ad0","ship":"ffffff","smelter":"ff9d3a","radar":"8ed3d8","me":"7fe0ff","pip":"ffb03a"}
const CALL = {"box":"Mystery box","charger":"Charger","lamp":"Lamp","lit":"Lamp","ember":"Hot ember","ore":"Ore","metal":"Metal","battery":"Battery","part":"Ship part","bug":"Silly bug","ship":"Ship","smelter":"Smelter","radar":"Radar","me":"You","pip":"Pip"}
var g; var big = false; var f; var pick = null; var land; var said: Callable
static func coord(p): return Vector2i(roundi(p.x) + 40, 40 - roundi(p.z))
func at(p): return Vector2(p.x + 40, p.z + 40) / 80 * size.x
func paint():   # draw the land once per mission
	pick = null; var im = Image.create_empty(120, 120, false, Image.FORMAT_RGB8)
	for y in range(120):
		for x in range(120):
			var h = g.ground(x / 1.5 - 40, y / 1.5 - 40); var c = Color("16262a")
			if h > 0.0: c = Color("3b4a3c").lerp(Color("7d8a62"), clamp((h - 0.2) / 2.0, 0, 1)); c = c.darkened(0.14) if int(h * 4) % 2 == 0 else c
			im.set_pixel(x, y, c)
	for s in g.solids:
		var q = Vector2i(int((s.x + 40) * 1.5), int((s.z + 40) * 1.5)); var r = int(round(s.r * 1.5))
		for a in range(-r, r + 1): for b in range(-r, r + 1): if a * a + b * b <= r * r and q.x + a in range(120) and q.y + b in range(120): im.set_pixel(q.x + a, q.y + b, Color("9aa59a") if s.bottom > 1 else im.get_pixel(q.x + a, q.y + b).darkened(0.3))
	land = ImageTexture.create_from_image(im)
func blips():   # only what the radar can see right now
	var l = []
	if not g.radar_on(): return l
	for p in g.places: l.append({"k":p.name, "p":p.pos})
	for i in g.lamps: l.append({"k":"lit" if i.lit else "lamp", "p":i.pos})
	for i in g.items: if i.by == null and i.get("seen"): l.append({"k":i.kind, "p":i.pos, "o":i})
	for b in g.bugs: if b.up < 0 and b.get("seen"): l.append({"k":"bug", "p":b.seen, "o":b})
	if g.pip: l.append({"k":"pip", "p":g.pip.pos})
	l.append({"k":"me", "p":g.me.pos})
	return l
func _draw():
	if land == null or not g.playing: return
	var w = size.x; var r = Rect2(Vector2.ZERO, size)
	if not g.radar_on():
		draw_rect(r, Color("0f1516")); var n = 60 if big else 22
		for i in range(int(n * n * 0.35)): var c = randf() * 0.22; draw_rect(Rect2(Vector2(randi() % n, randi() % n) * w / n, Vector2.ONE * w / n), Color(c, c * 1.1, c))
		var t = ["No signal", "Build the radar" if g.place("radar") else ""]; var fs = 34 if big else 17
		draw_rect(Rect2(0, w / 2 - fs * 1.5, w, fs * 3), Color(0.06, 0.08, 0.08, 0.85))
		for i in 2: draw_string(f, Vector2(0, w / 2 - fs * 0.2 + i * fs * 1.2), t[i], HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color("e8a04a") if i == 0 else Color("ece7d8"))
	else:
		draw_texture_rect(land, r, false)
		if big:
			for i in range(1, 8):
				var q = i * w / 8; draw_line(Vector2(q, 0), Vector2(q, w), Color(1, 1, 1, 0.13)); draw_line(Vector2(0, q), Vector2(w, q), Color(1, 1, 1, 0.13))
				draw_string(f, Vector2(q - 20, w - 6), str(i * 10), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color("ece7d8")); draw_string(f, Vector2(5, q + 6), str(80 - i * 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ece7d8"))
		var o = at(g.radar_at()); var u = w / 80
		for i in range(14): var a = g.sweep - i * 0.035; draw_line(o, _edge(o, Vector2(sin(a), -cos(a)) * g.radar_range() * u), Color(0.6, 1, 0.75, 0.4 * (1 - i / 14.0)), 2.0 if big else 1.5)
		var s = 7.0 if big else 3.6
		for b in blips():
			var p = at(b.p); var c = Color(COL[b.k])
			match b.k:
				"me":
					var d = Vector2(sin(g.me.yaw), cos(g.me.yaw)); var e = Vector2(-d.y, d.x); draw_colored_polygon([p + d * s * 2.0, p - d * s + e * s * 1.2, p - d * s - e * s * 1.2], Color("10181a")); draw_colored_polygon([p + d * s * 1.6, p - d * s * 0.7 + e * s * 0.85, p - d * s * 0.7 - e * s * 0.85], c)
				"ship", "smelter", "radar", "charger": draw_rect(Rect2(p - Vector2.ONE * s * 1.25, Vector2.ONE * s * 2.5), Color("10181a")); draw_rect(Rect2(p - Vector2.ONE * s, Vector2.ONE * s * 2), c)
				_: draw_circle(p, s * 1.2, Color("10181a")); draw_circle(p, s * 0.9, c)
			if big and b.k in ["ship", "smelter", "radar", "charger", "pip", "me"]: draw_string_outline(f, p + Vector2(-60, -14), CALL[b.k], HORIZONTAL_ALIGNMENT_CENTER, 120, 15, 5, Color("10181a")); draw_string(f, p + Vector2(-60, -14), CALL[b.k], HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color("ece7d8"))
		if big and pick: draw_arc(at(pick.p), 16, 0, TAU, 24, Color("ffffff"), 2.5)
	draw_rect(r, Color("5b6467"), false, 3)
func _edge(o, v):   # stop the beam at the side of the map
	var k = 1.0; var w = size.x
	for i in 2:
		if v[i] > 0: k = min(k, (w - o[i]) / v[i])
		elif v[i] < 0: k = min(k, -o[i] / v[i])
	return o + v * k
func _gui_input(e):
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	if not big: g.ui.big_map(true); return
	pick = null; var bd = 26.0
	for b in blips():
		if at(b.p).distance_to(e.position) < bd: bd = at(b.p).distance_to(e.position); pick = b
	said.call(pick)
