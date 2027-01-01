extends CanvasLayer
const Data = preload("res://missions.gd")
const Lang = preload("res://lang.gd")
const Go = preload("res://golang.gd")
const Map = preload("res://map.gd")
var mini_map; var big; var big_m; var big_t
const INK = Color("b9f0c4"); const DARK = Color("06110b"); const PLATE = Color("08140e"); const LINE = Color("1d5233"); const TEAL = Color("2f7d4e"); const RED = Color("74e898"); const SAND = Color("9fd8ae"); const SUN = Color("f2b84b"); const KEY = Color("10281a")
var g; var root; var coding = false; var paused = false
var f1; var f2; var fb; var th
var top; var use_box; var use_l; var jet; var keys; var msg; var msg_t = 0.0; var card; var code_p; var ed; var err; var go_b; var words; var mini; var mini_l; var hinted = 0; var talk; var pw; var isgo = false; var hls = {}

func font(n, big = false):
	var f = load("res://fonts/%s.woff2" % n)
	return f
func _ready():
	g.up.changed.connect(updated)
	f1 = font("ibm-plex-mono-latin-500-normal"); fb = font("ibm-plex-mono-latin-700-normal"); f2 = font("vt323-latin-400-normal")
	th = Theme.new(); th.default_font = f1; th.default_font_size = 20
	for s in [["normal", KEY], ["hover", LINE], ["pressed", TEAL], ["disabled", Color("d9e2e4")], ["focus", Color(0, 0, 0, 0)]]: th.set_stylebox(s[0], "Button", _edge(sb(s[1], 12, 16, 6)))
	th.get_stylebox("focus", "Button").border_color = Color("1b7fd4"); th.get_stylebox("focus", "Button").set_border_width_all(3)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: th.set_color(c, "Button", INK)
	th.set_font("font", "Button", f2); th.set_color("font_color", "Label", INK); th.set_font("bold_font", "RichTextLabel", fb); th.set_color("default_color", "RichTextLabel", INK)
	root = Control.new(); root.theme = th; root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	fade = ColorRect.new(); fade.color = Color(0.02, 0.04, 0.03, 0); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(fade)
	_hud(); _code(); refresh(); hud(false); root.move_child(fade, -1)
func sb(c, r = 16, px = 18, py = 12):
	var s = StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(mini_r(r)); s.content_margin_left = px; s.content_margin_right = px; s.content_margin_top = py; s.content_margin_bottom = py; s.anti_aliasing = true
	return s
func mini_r(r): return 3 if r > 9 else 2
func _edge(s): s.border_color = TEAL; s.set_border_width_all(2); return s
func panel(p, c, r = 16, px = 18, py = 12):
	var n = PanelContainer.new(); n.add_theme_stylebox_override("panel", sb(c, r, px, py)); p.add_child(n); return n
func label(p, t, size = 20, c = INK, f = null, wrap = false):
	if f == f2: size = int(size * 1.35)   # this font is drawn small
	var l = Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c)
	if f: l.add_theme_font_override("font", f)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l); return l
func btn(p, t, cb, c = null, fc = DARK, size = 20):
	var b = Button.new(); b.text = t; b.pressed.connect(func(): g.sfx.play("click", -14); cb.call()); b.focus_mode = Control.FOCUS_NONE if menu else Control.FOCUS_ALL; b.add_theme_font_size_override("font_size", int(size * 1.35))
	if c != null and c != SAND:
		for s in [["normal", c], ["hover", c.lightened(0.15)], ["pressed", c.darkened(0.12)]]: b.add_theme_stylebox_override(s[0], sb(s[1], 12, 14, 4))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, fc)
	p.add_child(b); return b
func cap(p, t, size):   # a key that looks like a key
	var k = panel(p, Color("e9e4d4"), 2, 10, 1); var s = k.get_theme_stylebox("panel"); s.set_corner_radius_all(5); s.border_color = Color("8f8976"); s.border_width_bottom = 4; s.border_width_right = 1; s.border_width_left = 1; s.border_width_top = 1
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER; label(k, t, size, DARK, fb).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; k.custom_minimum_size.x = 36; return k
func vb(p, s = 10): var v = VBoxContainer.new(); v.add_theme_constant_override("separation", s); p.add_child(v); return v
func hb(p, s = 10): var v = HBoxContainer.new(); v.add_theme_constant_override("separation", s); p.add_child(v); return v
func place(n, preset, off = Vector2.ZERO):
	n.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	n.grow_horizontal = {0:1, 1:0, 2:1, 3:0, 5:2, 7:2, 8:2}.get(preset, 2); n.grow_vertical = {0:1, 1:1, 2:0, 3:0, 5:1, 7:0, 8:2}.get(preset, 2)
	n.offset_left += off.x; n.offset_right += off.x; n.offset_top += off.y; n.offset_bottom += off.y

func _hud():
	top = panel(root, Color(0.03, 0.075, 0.05, 0.6), 14, 8, 5); place(top, Control.PRESET_TOP_LEFT, Vector2(12, 12)); top.mouse_filter = Control.MOUSE_FILTER_STOP; top.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var h = hb(top, 7); cap(h, "F1", 15); label(h, "Mission", 16, Color.WHITE); top.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: mission())
	for c in h.get_children(): c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	use_box = panel(root, SUN, 14, 20, 8); var ub = hb(use_box, 12); cap(ub, "E", 24); use_l = label(ub, "", 24, DARK, f2); place(use_box, Control.PRESET_CENTER_BOTTOM, Vector2(0, -92))
	keys = panel(root, Color(0.03, 0.075, 0.05, 0.78), 14, 16, 8); hb(keys, 26); place(keys, Control.PRESET_CENTER_BOTTOM, Vector2(0, -16))
	jet = ProgressBar.new(); jet.show_percentage = false; jet.custom_minimum_size = Vector2(190, 18); jet.max_value = 1; jet.add_theme_stylebox_override("background", sb(Color(0.03, 0.075, 0.05, 0.78), 9, 0, 0)); jet.add_theme_stylebox_override("fill", sb(SUN, 9, 0, 0)); root.add_child(jet); place(jet, Control.PRESET_CENTER_BOTTOM, Vector2(0, -68))
	msg = panel(root, Color(0.03, 0.085, 0.055, 0.92), 16, 22, 10); label(msg, "", 22, INK, fb); place(msg, Control.PRESET_CENTER_TOP, Vector2(0, 108)); msg.visible = false
	mini = panel(root, Color(0.03, 0.085, 0.055, 0.88), 16, 14, 10); place(mini, Control.PRESET_TOP_RIGHT, Vector2(-16, 16)); var v = vb(mini, 6); label(v, "Pip is working", 20, INK, f2); mini_l = RichTextLabel.new(); mini_l.bbcode_enabled = true; mini_l.fit_content = true; mini_l.autowrap_mode = TextServer.AUTOWRAP_OFF; mini_l.scroll_active = false; mini_l.custom_minimum_size.x = 220; v.add_child(mini_l); btn(v, "Stop Pip", func(): g.stop_pip("OK, I stopped."), RED, DARK)
	mini.visible = false
	mini_map = Map.new(); mini_map.g = g; mini_map.f = fb; root.add_child(mini_map); mini_map.position = Vector2(12, 58); mini_map.size = Vector2(176, 176); mini_map.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	big = panel(root, PLATE, 16, 16, 12); var bv = vb(big, 8); var bh = hb(bv, 12); var bl = label(bh, "Map", 26, INK, f2); bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn(bh, "Close", func(): big_map(false), null, DARK, 18)
	big_m = Map.new(); big_m.g = g; big_m.f = fb; big_m.big = true; big_m.custom_minimum_size = Vector2(560, 560); bv.add_child(big_m); big_m.said = _picked; big_t = label(bv, "", 19, INK, fb); big.visible = false
	pw = panel(root, Color(0.03, 0.075, 0.05, 0.78), 14, 10, 6); var ph = hb(pw, 8); label(ph, "Pip", 15, INK, fb); var pb = ProgressBar.new(); pb.custom_minimum_size = Vector2(112, 18); pb.add_theme_font_size_override("font_size", 14); pb.add_theme_stylebox_override("background", sb(DARK, 4, 0, 0)); pb.add_theme_stylebox_override("fill", sb(Color("3f9a58"), 4, 0, 0)); pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ph.add_child(pb); pw.position = Vector2(12, 242)
	talk = panel(root, Color(0.03, 0.085, 0.055, 0.9), 16, 14, 6); label(talk, "", 20, INK, fb); talk.visible = false
func hud(b):
	if not b or not (g.M.has("power") or g.M.has("heat")): pw.visible = false
	else: pw.visible = true
	for n in [top, use_box, keys, jet]: n.visible = b
func refresh():   # new mission loaded
	if not ed: return
	mini_map.paint(); big_m.land = mini_map.land; big_m.pick = null
	hinted = 0; ed.text = g.save.code.get(g.M.n, g.M.get("start", "")); ed.clear_undo_history(); err.text = ""
	for c in words.get_children(): c.queue_free()
	for w in g.M.get("words", "").split(",", false):
		btn(words, w, add_word.bind(w), Color("d39a83") if w.get_slice(" ", 0) in ["repeat","until","if","else","when","teach","for","func","return"] else Color("a9bcbc"))
	var things = ["ship"]
	for k in g.M.items: if k != "battery" and not k in things: things.push_front(k)
	for k in ["smelter", "radar"]: if g.M.has(k): things.append(k)
	if g.M.has("bugs"): things.append("bug")
	if g.M.has("charger"): things.append("charger")
	if g.M.has("things"): things = Array(g.M.things.split(",", false))
	isgo = g.M.get("lang") == "go"; _tongue(); pw.visible = g.M.has("power") or g.M.has("heat"); pw.get_child(0).get_child(0).text = "Heat" if g.M.has("heat") else "Pip"
	if g.M.has("words"): for w in things: btn(words, w, add_thing.bind(w), Color("d8bd74"))
	var row = keys.get_child(0); row.add_theme_constant_override("separation", 22)
	for c in row.get_children(): row.remove_child(c); c.queue_free()
	for k in controls(): var h = hb(row, 8); cap(h, k[0], 15); label(h, k[1], 17, INK)
	keys.reset_size(); place(keys, Control.PRESET_CENTER_BOTTOM, Vector2(0, -16))
	last = g.M.goals.map(g.goal_at); msg_t = 0.0
func controls():
	var l = [["Arrow keys", "Walk"], ["Space", "Fly"], ["E", "Use"]]
	if g.pip: l += [["P", "Tell Pip"], ["Tab", "Drive Pip"]]
	if g.M.has("bugs"): l.append(["F", "Bubble"])
	l.append(["M", "Map"])
	return l
var last = []
var keep = ""   # the program a message is about; editing it clears the message
func tick():
	if msg_t > 0: msg_t -= get_process_delta_time(); msg.visible = msg_t > 0 and not coding
	else: msg.visible = false
	mini_map.visible = g.playing and g.flying < 0 and card == null and not big.visible
	if card or not g.playing or g.flying >= 0: big.visible = false
	if mini_map.visible: mini_map.queue_redraw()
	if big.visible: big_m.queue_redraw()
	var tx = g.pip.label.text if g.pip and g.playing and g.flying < 0 and card == null else ""
	var at = g.pip.pos + Vector3(0, 2.0, 0) if tx != "" else Vector3.ZERO
	talk.visible = tx != "" and not g.cam.is_position_behind(at)
	if talk.visible:
		if talk.get_child(0).text != tx: talk.get_child(0).text = tx; talk.reset_size()
		var sp = g.cam.unproject_position(at) - Vector2(talk.size.x / 2, talk.size.y); var vs = root.size
		talk.position = Vector2(clamp(sp.x, 8, max(8, vs.x - talk.size.x - 8 - (510 if coding else 0))), clamp(sp.y, 8, vs.y - 160))
	if not g.playing or g.flying >= 0: return
	var p = g.prompt(); use_box.visible = p != "" and not coding and card == null and not big.visible; use_l.text = p; jet.value = g.fuel; jet.visible = g.fuel < 0.99
	keys.visible = not coding and card == null and not big.visible; top.visible = keys.visible
	var s = g.M.goals.map(g.goal_at)
	if s != last and msg_t > 3.8: last = s   # something more important was just said
	if s != last:   # the list lives on the F1 page, so say how it is going when something changes
		if not g.won:
			for i in range(s.size()):
				if i < last.size() and s[i][0] > last[i][0]: toast("%s:  %s" % [g.M.goals[i].text, "done!" if s[i][0] >= s[i][1] else "%d of %d" % s[i]])
		last = s
	mini.visible = g.running and not coding
	if mini.visible:
		var out = ""; var rows = ed.text.split("\n")
		for i in range(rows.size()):
			var r = rows[i].replace("\t", "  ").replace("[", "[lb]").replace("  ", "    ")
			out += ("[bgcolor=#1d5233] %s [/bgcolor]" % r if i == g.line else " " + r + " ") + ("\n" if i < rows.size() - 1 else "")
		if g.threads:
			var w = g.lang.watch(g.threads[0].th)
			for n in w: if not w[n] is Array: out += "\n[color=#f2b84b] %s = %s[/color]" % [n, w[n]]
		if mini_l.text != out: mini_l.text = out; mini.reset_size(); place(mini, Control.PRESET_TOP_RIGHT, Vector2(-16, 16))
	if pw.visible: pw.get_child(0).get_child(1).value = g.pip.heat if g.M.has("heat") else g.pip.power; pw.get_child(0).get_child(1).modulate = Color(1, 0.5, 0.4) if (g.pip.heat > 70 if g.M.has("heat") else g.pip.power < 30) else Color.WHITE
	if coding: _mark(g.line if g.running else -1, LINE)
func toast(t): msg.get_child(0).text = t; msg.reset_size(); place(msg, Control.PRESET_CENTER_TOP, Vector2(0, 108)); msg_t = 4.0; msg.visible = true
func busy(): return coding or card != null or big.visible
func ran(): if ed: _mark(-1, LINE)

# ---------- map ----------
func big_map(on):
	big.visible = on and g.playing and card == null
	if not big.visible: return
	big_m.pick = null; _picked(null); big.reset_size(); big.position = Vector2(max(8, (root.size.x - (510 if coding else 0) - big.size.x) / 2), (root.size.y - big.size.y) / 2)
func _picked(b):
	if b == null: big_t.text = "Click something on the map to see where it is." if g.radar_on() else "This map needs a working radar."; return
	var c = Map.coord(b.p); big_t.text = "%s is at  %d %d" % [Map.CALL[b.k], c.x, c.y] + (("        Pip:  goToSpot(%d, %d)" if isgo else "        Pip:  go to %d %d") % [c.x, c.y] if g.pip and b.k != "pip" else "")

# ---------- big cards ----------
func close(): if card: card.queue_free(); card = null; paused = false; menu = false; feed = null
func _card(w):
	close(); card = Control.new(); card.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(card); paused = true
	var c = CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); card.add_child(c)
	var p = panel(c, PLATE, 26, 34, 26); p.custom_minimum_size.x = w; var s = p.get_theme_stylebox("panel"); s.border_color = TEAL; s.set_border_width_all(3)
	return vb(p, 12)
func _pp(p): var n = panel(p, Color("050d08"), 4, 14, 8); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return n
func mission():   # F1
	if not g.playing: return
	if coding: close_code()
	var v = _card(720); label(v, g.M.n, 40, INK, f2); label(v, g.M.story, 19, INK, null, true).custom_minimum_size.x = 640
	if not g.M.goals.is_empty():
		var p = panel(v, Color("0d1f15"), 16, 20, 14); var q = vb(p, 6)
		for x in g.M.goals:
			var a = g.goal_at(x); var h = hb(q, 12); var d = a[0] >= a[1]
			var b = panel(h, Color("3f7a45") if d else SAND, 8, 10, 2); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; label(b, "Done" if d else "%d/%d" % [a[0], a[1]], 18, Color.WHITE if d else DARK, fb); label(h, x.text, 19, INK, fb)
	for q in g.M.get("pairs", []):   # the same thing in Pip's words and in Go
		var bx = hb(v, 12)
		for k in 2:
			var pn = vb(_pp(bx), 2); label(pn, ["Pip's words", "Go"][k], 15, [SAND, SUN][k], fb); label(pn, q[k].replace("\t", "    "), 17, INK, fb)
	if g.M.has("new"): label(panel(v, KEY, 16, 20, 10), g.M.new, 18, SUN, null, true).custom_minimum_size.x = 600
	var ct = HFlowContainer.new(); ct.visible = g.mi < 6 or g.M.get("free", false); ct.add_theme_constant_override("h_separation", 24); ct.add_theme_constant_override("v_separation", 8); v.add_child(ct); ct.custom_minimum_size.x = 640
	for k in controls(): var kh = hb(ct, 8); cap(kh, k[0], 15); label(kh, {"Use":"Pick up, put down, get in","Tell Pip":"Tell Pip what to do","Drive Pip":"Drive or fly Pip yourself","Bubble":"Blow a bubble","Map":"Open the big map"}.get(k[1], k[1]), 17)
	var hint = label(v, "Hint: " + g.M.tip, 18, SUN, null, true); hint.custom_minimum_size.x = 640; hint.visible = false
	var r = hb(v, 10); btn(r, "Let's go!", close, RED, DARK, 26).grab_focus(); btn(r, "Hint", func(): hint.visible = true)
	if not ct.visible: btn(r, "Controls", func(): ct.visible = not ct.visible)
	if g.M.get("arrow", "always") != "always" and not g.M.get("free") and not g.M.has("lamps"): btn(r, "Show me", func(): g.guide = 20.0; close(); toast("Follow the arrow. It will not stay long!"))
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and not DisplayServer.tts_get_voices().is_empty(): btn(r, "Read it to me", func(): DisplayServer.tts_stop(); DisplayServer.tts_speak(g.M.story + " " + g.M.get("new", ""), DisplayServer.tts_get_voices_for_language("en")[0] if DisplayServer.tts_get_voices_for_language("en").size() else DisplayServer.tts_get_voices()[0].id))
	btn(r, "Start again", func(): close(); g.load_mission(g.mi); mission())
	btn(r, "Main menu", title)
# ---------- main menu: a computer terminal ----------
var menu = false; var scroll; var sel = 0; var rows = []; var feed; var file; var go_l; var fade
func dim(a): fade.color.a = a
func dots(a, b, n): return a + " " + ".".repeat(max(2, n - a.length() - b.length())) + " " + b
var added = false; var up_l
func _process(_dt): if up_l and is_instance_valid(up_l) and g.up.state == "getting": up_l.text = "Getting the update: %d%%" % g.up.percent()
func updated():   # the update has news
	if g.up.state == "done": g.store(); OS.create_process(g.up.exe, []); get_tree().quit()
	elif menu: var s = sel; title(); choose(s)
func installer():   # only in the downloaded folder, not once it is in the applications menu
	var d = OS.get_executable_path().get_base_dir(); var home = OS.get_environment("XDG_DATA_HOME") if OS.get_environment("XDG_DATA_HOME") else OS.get_environment("HOME") + "/.local/share"
	return d + "/install.sh" if OS.has_feature("linux") and OS.has_feature("template") and d != home + "/pips-planet" and FileAccess.file_exists(d + "/install.sh") else ""
func add_to_apps():
	added = await g.up.bash([installer()]); g.sfx.play("yay" if added else "oops"); title()
func title():
	if coding: close_code()
	if fade.color.a > 0 or g.flying >= 0: g.flying = -1.0; g.active = false; g.load_mission(g.next_up()); dim(0)
	g.sfx.thrust(false); g.playing = false; hud(false); mini.visible = false; big.visible = false; g.store()
	close(); menu = true; paused = true; rows = []; sel = g.mi if g.active else g.next_up()
	card = Control.new(); card.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(card)
	var back = Control.new(); back.set_anchors_preset(Control.PRESET_FULL_RECT); card.add_child(back)
	var mg = MarginContainer.new(); mg.set_anchors_preset(Control.PRESET_FULL_RECT); card.add_child(mg); for k in ["left", "right"]: mg.add_theme_constant_override("margin_" + k, 36)
	mg.add_theme_constant_override("margin_top", 16); mg.add_theme_constant_override("margin_bottom", 18)
	var v = vb(mg, 10); var top_h = hb(v); var nm = label(top_h, "PIP'S PLANET", 42, RED, f2); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_l = null
	match g.up.state:
		"found": btn(top_h, "Update to %s" % g.up.latest, g.up.get_it, null, INK, 17)
		"bad": btn(top_h, "Update didn't work. Try again", g.up.get_it, null, INK, 17)
		"getting": up_l = label(top_h, "Getting the update...", 17)
	if top_h.get_child_count() > 1: top_h.get_child(1).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label(top_h, ("Version %s" % g.up.version if g.up.version != "" else "Mission computer") + "\n%d of %d missions done" % [Data.LIST.filter(func(m): return g.save.done.has(m.n)).size(), Data.LIST.size() - 1], 17, SAND).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var rule = ColorRect.new(); rule.color = TEAL; rule.custom_minimum_size.y = 2; v.add_child(rule)
	var cols = hb(v, 28); cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll = ScrollContainer.new(); scroll.custom_minimum_size.x = 490; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; cols.add_child(scroll)
	var l = vb(scroll, 1); l.custom_minimum_size.x = 470; var was = ""
	for i in range(Data.LIST.size()):
		var m = Data.LIST[i]; var pn = m.get("part", was if was != "" else "Missions")
		if pn != was: was = pn; var hd = label(l, pn.to_upper(), 21, SUN, f2); hd.custom_minimum_size.y = 42; hd.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		var st = "paused" if g.active and i == g.mi else ("done" if g.save.done.has(m.n) else ("next" if i == g.next_up() and not m.get("free") else ""))
		var b = Button.new(); b.focus_mode = Control.FOCUS_NONE; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 36; b.add_theme_font_override("font", fb); b.add_theme_font_size_override("font_size", 18); b.text = dots("%s %s" % [str(i + 1) if not m.get("free") else "*", m.n], st, 34) if st else "%s %s" % [str(i + 1) if not m.get("free") else "*", m.n]
		b.pressed.connect(func(): g.sfx.play("click", -14); if sel == i: start() else: choose(i)); l.add_child(b); rows.append(b)
	var r = vb(cols, 12); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed = Control.new(); feed.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(feed)
	var fp = panel(r, Color("0d1f15"), 4, 20, 14); _edge(fp.get_theme_stylebox("panel")); fp.custom_minimum_size.y = 262; file = vb(fp, 8)
	var bot = hb(v, 10); for k in [["Up / Down", "Choose"], ["Enter", "Start"]] + ([["Esc", "Back to game"]] if g.active else []): cap(bot, k[0], 15); label(bot, k[1], 17); var sp = Control.new(); sp.custom_minimum_size.x = 8; bot.add_child(sp)
	var gap = Control.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bot.add_child(gap)
	if installer() != "" and not added: btn(bot, "Add to apps", add_to_apps, null, INK, 17)
	elif added: label(bot, "Added to your apps!", 17)
	btn(bot, "Sound: on" if g.sfx.on else "Sound: off", func(): g.sfx.on = not g.sfx.on; g.save.sound = g.sfx.on; title(), null, INK, 17)
	btn(bot, "Pixels: on" if g.post.visible else "Pixels: off", func(): g.post.visible = not g.post.visible; g.save.pixels = g.post.visible; title(), null, INK, 17)
	btn(bot, "Full screen", full, null, INK, 17); btn(bot, "Quit", func(): g.store(); get_tree().quit(), null, INK, 17)
	back.draw.connect(func():   # solid everywhere except the camera window
		if feed == null or not is_instance_valid(feed): return
		var w = Rect2(feed.global_position, feed.size); var z = back.size
		for q in [Rect2(0, 0, z.x, w.position.y), Rect2(0, w.end.y, z.x, z.y - w.end.y), Rect2(0, w.position.y, w.position.x, w.size.y), Rect2(w.end.x, w.position.y, z.x - w.end.x, w.size.y)]: back.draw_rect(q, PLATE)
		back.draw_rect(w, TEAL, false, 2); var t = "CAMERA 1   " + str(g.pal.name).to_upper(); back.draw_rect(Rect2(w.position, Vector2(f2.get_string_size(t, 0, -1, 24).x + 24, 32)), PLATE); back.draw_string(f2, w.position + Vector2(12, 23), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, RED))
	feed.resized.connect(back.queue_redraw); feed.item_rect_changed.connect(back.queue_redraw); mg.sort_children.connect(back.queue_redraw)
	var scan = ColorRect.new(); scan.set_anchors_preset(Control.PRESET_FULL_RECT); scan.mouse_filter = Control.MOUSE_FILTER_IGNORE; var sh = Shader.new(); sh.code = "shader_type canvas_item; void fragment(){ float y = mod(FRAGCOORD.y, 4.0); vec2 c = UV - 0.5; COLOR = vec4(0.0, 0.03, 0.01, (y < 2.0 ? 0.2 : 0.0) + dot(c, c) * 0.45); }"; var sm = ShaderMaterial.new(); sm.shader = sh; scan.material = sm; card.add_child(scan)
	choose(sel)
func choose(i):
	sel = i; var m = Data.LIST[i]
	for k in range(rows.size()):
		var on = k == i; for s in ["normal", "hover", "pressed"]: rows[k].add_theme_stylebox_override(s, sb(RED if on else (LINE if s != "normal" else Color(0, 0, 0, 0)), 2, 12, 4))
		for c in ["font_color", "font_hover_color", "font_pressed_color"]: rows[k].add_theme_color_override(c, DARK if on else INK)
	_show_row.call_deferred()
	for c in file.get_children(): file.remove_child(c); c.queue_free()
	label(file, m.n, 28, RED, f2); label(file, m.story, 17, INK, null, true).size_flags_vertical = Control.SIZE_EXPAND_FILL
	for q in m.goals: label(file, "> " + q.text, 17, SUN)
	go_l = btn(file, "", start, RED, DARK, 24); go_l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; go_l.text = "Back to game" if g.active and i == g.mi else "Start mission" if not m.get("free") else "Start playing"
	if not g.active and Data.LIST[g.mi].p != m.p: g.load_mission(i); card.get_child(0).queue_redraw()   # point the camera at that planet
func _show_row():
	for i in 2: await get_tree().process_frame
	if menu and is_instance_valid(scroll) and sel < rows.size(): scroll.scroll_vertical = int(rows[sel].position.y - scroll.size.y * 0.5)
func start():
	if g.active and sel == g.mi: resume()
	else: play(sel)
func resume(): close(); g.playing = true; hud(true); g._cam(1, true)
func feed_offset(z):   # slide the picture so it sits inside the camera window
	if not is_instance_valid(feed) or feed == null or root.size.y < 1: return Vector2.ZERO
	var m = 2.0 * z * tan(deg_to_rad(g.cam.fov / 2)) / root.size.y; var d = feed.global_position + feed.size / 2 - root.size / 2
	return Vector2(-d.x, d.y) * m
func full(): g.save.full = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED; g.store(); DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
func play(i): close(); dim(0); g.load_mission(i); g.playing = true; g.active = true; hud(true); g.yaw = PI + 0.55; mission()
func _part(m): return ": ".join(Array(m.get("part", "these missions").split("   ")))
func finished():
	var v = _card(600); var end = g.mi >= Data.LIST.size() - 2
	label(v, "Home at last!" if end else "Blast off!", 48, INK, f2); label(v, "You finished every mission, and you can write real Go! The Playground is all yours." if end else ("You finished all of %s!\nNext: %s." % [_part(g.M), _part(Data.LIST[g.mi + 1])] if _part(g.M) != _part(Data.LIST[g.mi + 1]) else "%s is done. Next stop: %s." % [g.M.n, Data.LIST[g.mi + 1].n]), 22, INK, null, true).custom_minimum_size.x = 520
	var h = hb(v); btn(h, "Playground" if end else "Next mission", play.bind(g.mi + 1), RED, DARK, 26).grab_focus(); btn(h, "Main menu", title)

# ---------- telling Pip what to do ----------
func _code():
	code_p = panel(root, PLATE, 22, 20, 16); code_p.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); code_p.offset_left = -500; code_p.offset_right = -14; code_p.offset_top = 14; code_p.offset_bottom = -14
	var v = vb(code_p, 9); label(v, "Tell Pip what to do", 28, INK, f2); words = HFlowContainer.new(); words.add_theme_constant_override("h_separation", 6); words.add_theme_constant_override("v_separation", 6); v.add_child(words)
	ed = CodeEdit.new(); ed.size_flags_vertical = Control.SIZE_EXPAND_FILL; ed.gutters_draw_line_numbers = true; ed.indent_size = 2; ed.indent_use_spaces = true; ed.highlight_current_line = true; ed.add_theme_font_size_override("font_size", 21); ed.add_theme_font_override("font", f1); ed.placeholder_text = "Tap a word, or type here"
	for q in [["font_color", INK], ["caret_color", RED], ["current_line_color", Color("10281a")], ["line_number_color", Color("5f9a72")], ["font_placeholder_color", Color("5f9a72")], ["selection_color", Color("2a6b45")]]: ed.add_theme_color_override(q[0], q[1])
	for q in ["normal", "focus"]: var s = sb(Color("050d08"), 14, 8, 8); s.border_color = TEAL; s.set_border_width_all(3); ed.add_theme_stylebox_override(q, s)
	var hl = CodeHighlighter.new(); hl.number_color = Color("e6c46a"); hl.symbol_color = INK; hl.function_color = INK; hl.member_variable_color = INK
	for w in Lang.WORDS: hl.add_keyword_color(w, Color("e88a68") if w in ["repeat","until","if","else","when","teach","end"] else Color("8ccfd0"))
	for w in Lang.THINGS: hl.add_keyword_color(w, Color("e6c46a"))
	var hg = CodeHighlighter.new(); hg.number_color = Color("e6c46a"); hg.symbol_color = INK; hg.function_color = Color("8ccfd0"); hg.member_variable_color = INK
	for w in Go.KEYS: hg.add_keyword_color(w, Color("e88a68"))
	for w in Go.THINGS: hg.add_keyword_color(w, Color("e6c46a"))
	for w in Go.TYPES: hg.add_keyword_color(w, Color("b9a4e0"))
	hg.add_color_region("//", "", Color("5f9a72"), true); hg.add_color_region("\"", "\"", Color("c9d98a"))
	hls = {false:hl, true:hg}; v.add_child(ed); ed.text_changed.connect(func(): g.save.code[g.M.n] = ed.text; if ed.text != keep: err.text = ""; if g.M.get("free") and isgo != ("(" in ed.text): isgo = not isgo; _tongue(); _mark(-1, LINE)); ed.gui_input.connect(_ed_key)
	err = label(v, "", 17, Color("f0a184"), fb, true)
	var h = hb(v, 8); go_b = btn(h, "Go, Pip!", run, RED, DARK, 26); go_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn(h, "Undo", func(): ed.undo()); btn(h, "Delete line", del_line); 
	var h2 = hb(v, 8); btn(h2, "Help me", helpme); btn(h2, "Clear", func(): ed.select_all(); ed.delete_selection(); ed.grab_focus()); btn(h2, "Close", close_code)
	code_p.visible = false
func open_code():
	if not g.pip.on: toast("Pip is asleep. Find the battery first."); return
	if g.running: g.stop_pip()
	coding = true; code_p.visible = true; hud(false); g.who = g.pip; ed.grab_focus(); ed.set_caret_line(ed.get_line_count() - 1); ed.set_caret_column(99); _gap()
func close_code(): coding = false; code_p.visible = false; g.who = g.me; hud(true); g.store(); ed.release_focus()
func _tongue(): ed.syntax_highlighter = hls[isgo]; ed.indent_use_spaces = not isgo; ed.indent_size = 2; ed.add_theme_font_size_override("font_size", 18 if isgo else 21)
func run():
	if ed.text.strip_edges() == "": err.text = "Add some words first."; return
	if g.run_pip(ed.text): close_code()
	else: g.sfx.play("oops"); keep = ed.text; err.text = "Line %d: %s" % [g.lang.err_line + 1, g.lang.err]; _mark(g.lang.err_line, Color("7a2c1e"))
# help fades: easy missions can show the answer, the middle one an outline, hard ones only a nudge
func helpme():
	hinted += 1
	if hinted == 1: err.text = g.M.tip
	elif g.M.get("help", "answer") == "answer" and g.M.has("answer"): _fill(g.M.answer); err.text = "Here is one way. Read it first, then press Go!"
	elif g.M.has("outline"): _fill(g.M.outline); err.text = "Here is the shape of it. You fill in the gaps."; _gap()
	else: err.text = g.M.get("nudge", g.M.tip) if hinted % 2 == 0 else g.M.tip
	keep = ed.text
func _fill(t): ed.select_all(); ed.insert_text_at_caret(t)
func _gap(from = 0):   # select the next gap, so typing or tapping fills it
	for n in range(ed.get_line_count()):
		var i = (n + from) % ed.get_line_count()
		var k = ed.get_line(i).find("____")
		if k >= 0: ed.select(i, k, i, k + 4); ed.grab_focus(); return
func _mark(l, c): for i in range(ed.get_line_count()): ed.set_line_background_color(i, c if i == l else Color(0, 0, 0, 0))
func del_line():
	var l = ed.get_caret_line()
	ed.begin_complex_operation()
	if ed.get_line_count() == 1: ed.set_line(0, "")
	else: ed.remove_line_at(l)
	ed.end_complex_operation(); ed.grab_focus(); ed.text_changed.emit()
# what each Go button types. ____ is a gap to fill in, and a line ending in { brings its } along
const GO = {"up":"up(____)","down":"down(____)","for heat":"for heat() > ____ {","wait":"wait(1)","climbs :=":"climbs := []int{____, ____}","for climbs":"for _, c := range climbs {","goTo":"goTo(____)","forward":"forward(____)","for range":"for range ____ {","for canSee":"for canSee(____) {","if holding":"if holding(____) {","if":"if ____ {","if bugNear":"if bugNear() {","for":"for {",
	"for steps > 0":"for steps > 0 {","steps :=":"steps := ____","steps--":"steps--","for i":"for i := ____; i <= ____; i++ {","func":"func ____() {","fetch":"fetch(____)","return":"return ____","power":"power() < ____","jobs :=":"jobs := []Thing{____, ____}","for jobs":"for _, job := range jobs {","go watch":"go watch()"}
func _inside():   # on a line that opens a block, the next word belongs inside it
	var l = ed.get_caret_line(); var t = ed.get_line(l); var first = t.strip_edges().get_slice(" ", 0)
	if not (t.strip_edges().ends_with("{") if isgo else first in ["repeat","until","if","else","when","teach"]) or ed.has_selection(): return
	var ind = t.left(t.length() - t.strip_edges(true, false).length()) + ("\t" if isgo else "  ")
	if l + 1 >= ed.get_line_count() or ed.get_line(l + 1).strip_edges() != "": ed.set_caret_column(t.length()); ed.insert_text_at_caret("\n" + ind)
	ed.set_caret_line(l + 1); ed.set_caret_column(99)
func add_go(w):
	if w != "else" and w != "power": _inside()
	var l = ed.get_caret_line(); var t = ed.get_line(l); var s = GO.get(w, w + "()")
	ed.begin_complex_operation()
	if w == "else":   # goes onto the next }
		while l < ed.get_line_count() and ed.get_line(l).strip_edges() != "}": l += 1
		if l < ed.get_line_count(): t = ed.get_line(l); ed.set_line(l, t + " else {\n" + t.replace("}", "\t\n") + t); l += 1
		else: err.text = "else comes after an if. Add the if first."; keep = ed.text
	elif w == "power" or ed.has_selection() and not s.ends_with("{") and ed.get_selected_text() == "____" and t.strip_edges() != "____": ed.insert_text_at_caret(s)
	else:
		if w == "func" and g.M.has("outline") and "what Thing" in g.M.outline: s = "func ____(what Thing) {"
		if w == "func" and g.M.has("outline") and ") bool" in g.M.outline: s = "func ____() bool {"
		var ind = t.left(t.length() - t.lstrip("\t").length()); var free = t.strip_edges() in ["", "____"]
		if s.begins_with("func"): ind = ""
		ed.deselect(); ed.select(l, 0, l, t.length())
		ed.insert_text_at_caret(("" if free else t + "\n") + ind + s + ("\n" + ind + "\t\n" + ind + "}" if s.ends_with("{") else ""))
		l += (0 if free else 1) + (1 if s.ends_with("{") else 0)
	ed.end_complex_operation(); ed.deselect(); ed.set_caret_line(min(l, ed.get_line_count() - 1)); ed.set_caret_column(99); ed.grab_focus(); ed.text_changed.emit()
	if "____" in s: _gap(max(0, l - 1))
const OPENS = {"repeat":"repeat 4","until":"until no ember","if":"if bug","when":"when bug","teach":"teach fetch"}
func add_word(w):
	if isgo: return add_go(w)
	if w != "else" and w != "teach" and w != "when": _inside()
	var l = ed.get_caret_line(); var t = ed.get_line(l); var ind = t.left(t.length() - t.lstrip(" ").length()); var s
	var own = w == "when" or w == "teach"
	if own: ind = ""
	if w == "else": ind = ind.left(max(0, ind.length() - 2))
	s = OPENS.get(w, {"up":"up 1","down":"down 1","until heat":"until heat < 20","go to":"go to ember","go":"go 1","back":"back 1","say":"say hello","wait":"wait 1","steps =":"steps = 1","steps + 1":"steps = steps + 1","if holding":"if holding ember","if power":"if power < 50"}.get(w, w))
	if w == "until" and not g.M.items.has("ember"): s = "until no box" if g.M.has("boxes") else "until no ore"
	if w == "go to" and not g.M.items.has("ember"): s = "go to ore"
	if g.M.get("help", "answer") != "answer": s = {"go to":"go to ____","until":"until ____","if":"if ____","when":"when ____","repeat":"repeat ____","teach":"teach ____","if holding":"if holding ____","if power":"if power < ____","until heat":"until heat < ____"}.get(w, s)
	elif w == "repeat": s = "repeat ____" if g.M.has("start") else s
	ed.begin_complex_operation()
	var gap = t.strip_edges() == "____"
	ed.select(l, 0, l, t.length()); var at = l + (0 if t.strip_edges() == "" or gap else 1)
	var body = ("" if at == l else t + "\n") + ind + s
	var opens = OPENS.has(w) or w.begins_with("if ") or w.begins_with("until ")
	if opens: body += "\n" + ind + "  \n" + ind + "end"
	if w == "else": body += "\n" + ind + "  "
	ed.insert_text_at_caret(body); ed.end_complex_operation()
	at += 1 if opens or w == "else" else 0
	ed.set_caret_line(at); ed.set_caret_column(ed.get_line(at).length()); ed.grab_focus(); ed.text_changed.emit(); if "____" in s or gap: _gap()
func add_thing(w):
	if ed.has_selection() and ed.get_selected_text() == "____": ed.insert_text_at_caret(w); ed.grab_focus(); ed.text_changed.emit(); _gap(ed.get_caret_line()); return
	if isgo:   # swap what is in the brackets on this line
		var l = ed.get_caret_line(); var rg = RegEx.create_from_string("(goTo|canSee|near|holding|fetch)\\([^()]*\\)"); var t = ed.get_line(l)
		if rg.search(t): ed.set_line(l, rg.sub(t, "$1(" + w + ")")); ed.set_caret_column(99); ed.grab_focus(); ed.text_changed.emit()
		else: err.text = "Add goTo first, then pick %s." % w; keep = ed.text
		return
	_swap_thing(w)
func _swap_thing(w):   # swaps the thing on this line, or the nearest line above that has one
	var re = RegEx.create_from_string("^(\\s*(?:go to|until(?: no)?|if(?: no)?(?: holding)?|when))\\s.*"); var l = ed.get_caret_line()
	while l >= 0 and not re.search(ed.get_line(l) + " "): l -= 1
	if l < 0: err.text = "Add go to first, then pick %s." % w; return
	var m = re.search(ed.get_line(l) + " "); ed.begin_complex_operation(); ed.set_line(l, m.get_string(1) + " " + w); ed.end_complex_operation()
	if l == ed.get_caret_line(): ed.set_caret_column(99)
	ed.deselect(); ed.grab_focus(); ed.text_changed.emit(); _gap()
func _ed_key(e):
	if e is InputEventKey and e.pressed and e.keycode in [KEY_ENTER, KEY_KP_ENTER] and not e.ctrl_pressed:
		var t = ed.get_line(ed.get_caret_line()); var first = t.strip_edges().get_slice(" ", 0)
		if isgo:   # a { brings its } along when one is missing
			var ind = t.left(t.length() - t.lstrip("\t").length()); var opens = t.strip_edges().ends_with("{") and ed.get_caret_column() >= t.length()
			if opens and ed.text.count("{") > ed.text.count("}"): ed.insert_text_at_caret("\n" + ind + "\t\n" + ind + "}"); ed.set_caret_line(ed.get_caret_line() - 1); ed.set_caret_column(99)
			else: ed.insert_text_at_caret("\n" + ind + ("\t" if opens else ""))
			root.get_viewport().set_input_as_handled(); return
		ed.insert_text_at_caret("\n" + t.left(t.length() - t.lstrip(" ").length()) + ("  " if first in ["repeat","until","if","else","when","teach"] else "")); root.get_viewport().set_input_as_handled()
func _input(e):
	if not (e is InputEventKey and e.pressed and not e.echo): return
	if e.keycode == KEY_F11: full()
	elif e.keycode == KEY_F1 and not menu and g.playing and g.flying < 0:
		if card: close()
		else: mission()
	elif e.keycode == KEY_ESCAPE:   # the main menu, from anywhere; again to go back
		if not menu: title()
		elif g.active: resume()
	elif menu and e.keycode in [KEY_UP, KEY_DOWN]: choose(posmod(sel + (1 if e.keycode == KEY_DOWN else -1), Data.LIST.size()))
	elif menu and e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: start()
	elif big.visible and not coding and e.physical_keycode == KEY_M: big_map(false)
	elif coding and e.keycode == KEY_ENTER and e.ctrl_pressed: run()
	else: return
	get_viewport().set_input_as_handled()
