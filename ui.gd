extends CanvasLayer
const Data = preload("res://missions.gd")
const Lang = preload("res://lang.gd")
const Map = preload("res://map.gd")
var mini_map; var big; var big_m; var big_t
const INK = Color("ece7d8"); const DARK = Color("171a19"); const LINE = Color("6b531f"); const PLATE = Color("23282a"); const TEAL = Color("5b6467"); const RED = Color("b2432a"); const SAND = Color("c3bca8"); const SUN = Color("d9a441")
var g; var root; var coding = false; var paused = false
var f1; var f2; var fb; var th
var top; var use_box; var use_l; var jet; var keys; var msg; var msg_t = 0.0; var card; var code_p; var ed; var err; var go_b; var words; var mini; var mini_l; var hinted = 0; var talk

func font(n, big = false):
	var f = load("res://fonts/%s.woff2" % n)
	return f
func _ready():
	f1 = font("andika-latin-400-normal"); fb = font("andika-latin-700-normal"); f2 = font("chakra-petch-latin-700-normal")
	th = Theme.new(); th.default_font = f1; th.default_font_size = 20
	for s in [["normal", SAND], ["hover", SAND.lightened(0.45)], ["pressed", SAND.darkened(0.15)], ["disabled", Color("d9e2e4")], ["focus", Color(0, 0, 0, 0)]]: th.set_stylebox(s[0], "Button", sb(s[1], 12, 16, 8))
	th.get_stylebox("focus", "Button").border_color = Color("1b7fd4"); th.get_stylebox("focus", "Button").set_border_width_all(3)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: th.set_color(c, "Button", DARK)
	th.set_font("font", "Button", f2); th.set_color("font_color", "Label", INK); th.set_font("bold_font", "RichTextLabel", fb); th.set_color("default_color", "RichTextLabel", INK)
	root = Control.new(); root.theme = th; root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	_hud(); _code(); refresh(); hud(false)
func sb(c, r = 16, px = 18, py = 12):
	var s = StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(mini_r(r)); s.content_margin_left = px; s.content_margin_right = px; s.content_margin_top = py; s.content_margin_bottom = py; s.anti_aliasing = true
	return s
func mini_r(r): return 3 if r > 9 else 2
func panel(p, c, r = 16, px = 18, py = 12):
	var n = PanelContainer.new(); n.add_theme_stylebox_override("panel", sb(c, r, px, py)); p.add_child(n); return n
func label(p, t, size = 20, c = INK, f = null, wrap = false):
	var l = Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c)
	if f: l.add_theme_font_override("font", f)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l); return l
func btn(p, t, cb, c = null, fc = DARK, size = 20):
	var b = Button.new(); b.text = t; b.pressed.connect(func(): g.sfx.play("click", -14); cb.call()); b.add_theme_font_size_override("font_size", size)
	if c != null:
		for s in [["normal", c], ["hover", c.lightened(0.15)], ["pressed", c.darkened(0.12)]]: b.add_theme_stylebox_override(s[0], sb(s[1], 12, 18, 9))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, fc)
	p.add_child(b); return b
func cap(p, t, size):   # a key that looks like a key
	var k = panel(p, Color("e9e4d4"), 2, 10, 1); var s = k.get_theme_stylebox("panel"); s.set_corner_radius_all(5); s.border_color = Color("8f8976"); s.border_width_bottom = 4; s.border_width_right = 1; s.border_width_left = 1; s.border_width_top = 1
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER; label(k, t, size, DARK, f2).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; k.custom_minimum_size.x = 36; return k
func vb(p, s = 10): var v = VBoxContainer.new(); v.add_theme_constant_override("separation", s); p.add_child(v); return v
func hb(p, s = 10): var v = HBoxContainer.new(); v.add_theme_constant_override("separation", s); p.add_child(v); return v
func place(n, preset, off = Vector2.ZERO):
	n.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	n.grow_horizontal = {0:1, 1:0, 2:1, 3:0, 5:2, 7:2, 8:2}.get(preset, 2); n.grow_vertical = {0:1, 1:1, 2:0, 3:0, 5:1, 7:0, 8:2}.get(preset, 2)
	n.offset_left += off.x; n.offset_right += off.x; n.offset_top += off.y; n.offset_bottom += off.y

func _hud():
	top = panel(root, Color(0.08, 0.09, 0.09, 0.6), 14, 8, 5); place(top, Control.PRESET_TOP_LEFT, Vector2(12, 12)); top.mouse_filter = Control.MOUSE_FILTER_STOP; top.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var h = hb(top, 7); cap(h, "F1", 15); label(h, "Mission", 16, Color.WHITE); top.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: mission())
	for c in h.get_children(): c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	use_box = panel(root, SUN, 14, 20, 8); var ub = hb(use_box, 12); cap(ub, "E", 24); use_l = label(ub, "", 24, DARK, f2); place(use_box, Control.PRESET_CENTER_BOTTOM, Vector2(0, -92))
	keys = panel(root, Color(0.08, 0.09, 0.09, 0.78), 14, 16, 8); hb(keys, 26); place(keys, Control.PRESET_CENTER_BOTTOM, Vector2(0, -16))
	jet = ProgressBar.new(); jet.show_percentage = false; jet.custom_minimum_size = Vector2(190, 18); jet.max_value = 1; jet.add_theme_stylebox_override("background", sb(Color(0.08, 0.09, 0.09, 0.78), 9, 0, 0)); jet.add_theme_stylebox_override("fill", sb(SUN, 9, 0, 0)); root.add_child(jet); place(jet, Control.PRESET_CENTER_BOTTOM, Vector2(0, -68))
	msg = panel(root, Color(0.1, 0.12, 0.12, 0.92), 16, 22, 10); label(msg, "", 22, INK, fb); place(msg, Control.PRESET_CENTER_TOP, Vector2(0, 108)); msg.visible = false
	mini = panel(root, Color(0.1, 0.12, 0.12, 0.88), 16, 14, 10); place(mini, Control.PRESET_TOP_RIGHT, Vector2(-16, 16)); var v = vb(mini, 6); label(v, "Pip is working", 20, INK, f2); mini_l = RichTextLabel.new(); mini_l.bbcode_enabled = true; mini_l.fit_content = true; mini_l.autowrap_mode = TextServer.AUTOWRAP_OFF; mini_l.scroll_active = false; mini_l.custom_minimum_size.x = 220; v.add_child(mini_l); btn(v, "Stop Pip", func(): g.stop_pip("OK, I stopped."), RED, Color.WHITE)
	mini.visible = false
	mini_map = Map.new(); mini_map.g = g; mini_map.f = f2; root.add_child(mini_map); mini_map.position = Vector2(12, 58); mini_map.size = Vector2(176, 176); mini_map.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	big = panel(root, PLATE, 16, 16, 12); var bv = vb(big, 8); var bh = hb(bv, 12); var bl = label(bh, "Map", 26, INK, f2); bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn(bh, "Close", func(): big_map(false), null, DARK, 18)
	big_m = Map.new(); big_m.g = g; big_m.f = f2; big_m.big = true; big_m.custom_minimum_size = Vector2(560, 560); bv.add_child(big_m); big_m.said = _picked; big_t = label(bv, "", 19, INK, fb); big.visible = false
	talk = panel(root, Color(0.1, 0.12, 0.12, 0.9), 16, 14, 6); label(talk, "", 20, INK, fb); talk.visible = false
func hud(b):
	for n in [top, use_box, keys, jet]: n.visible = b
func refresh():   # new mission loaded
	if not ed: return
	mini_map.paint(); big_m.land = mini_map.land; big_m.pick = null
	hinted = 0; ed.text = g.save.code.get(str(g.mi), g.M.get("start", "")); ed.clear_undo_history(); err.text = ""
	for c in words.get_children(): c.queue_free()
	for w in g.M.get("words", "").split(",", false):
		btn(words, w, add_word.bind(w), Color("d39a83") if w in ["repeat","until","if","else","when","teach"] else Color("a9bcbc"))
	var things = ["ship"]
	for k in g.M.items: if k != "battery" and not k in things: things.push_front(k)
	for k in ["smelter", "radar"]: if g.M.has(k): things.append(k)
	if g.M.has("bugs"): things.append("bug")
	if g.M.has("words"): for w in things: btn(words, w, add_thing.bind(w), Color("d8bd74"))
	var row = keys.get_child(0)
	for c in row.get_children(): row.remove_child(c); c.queue_free()
	for k in controls(): var h = hb(row, 8); cap(h, k[0], 17); label(h, k[1], 19, Color.WHITE)
	keys.reset_size(); place(keys, Control.PRESET_CENTER_BOTTOM, Vector2(0, -16))
	last = g.M.goals.map(g.goal_at)
func controls():
	var l = [["Arrow keys", "Walk"], ["Space", "Fly"], ["E", "Use"]]
	if g.pip: l += [["P", "Tell Pip"], ["Tab", "Drive Pip"]]
	if g.M.has("bugs"): l.append(["F", "Bubble"])
	l.append(["M", "Map"])
	return l
var last = []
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
	var p = g.prompt(); use_box.visible = p != "" and not coding and card == null; use_l.text = p; jet.value = g.fuel; jet.visible = g.fuel < 0.99
	keys.visible = not coding and card == null; top.visible = keys.visible
	var s = g.M.goals.map(g.goal_at)
	if s != last and msg_t > 3.8: last = s   # something more important was just said
	if s != last:   # the list lives on the F1 page, so say how it is going when something changes
		if not g.won:
			for i in range(s.size()):
				if i < last.size() and s[i] != last[i]: toast("%s:  %s" % [g.M.goals[i].text, "done!" if s[i][0] >= s[i][1] else "%d of %d" % s[i]])
		last = s
	mini.visible = g.running and not coding
	if mini.visible:
		var out = ""; var rows = ed.text.split("\n")
		for i in range(rows.size()):
			var r = rows[i].replace("[", "(").replace("  ", "    ")
			out += ("[bgcolor=#6b531f] %s [/bgcolor]" % r if i == g.line else " " + r + " ") + ("\n" if i < rows.size() - 1 else "")
		if mini_l.text != out: mini_l.text = out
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
	var c = Map.coord(b.p); big_t.text = "%s is at  %d %d" % [Map.CALL[b.k], c.x, c.y] + ("        Pip:  go to %d %d" % [c.x, c.y] if g.pip and b.k != "pip" else "")

# ---------- big cards ----------
func close(): if card: card.queue_free(); card = null; paused = false
func _card(w):
	close(); card = Control.new(); card.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(card); paused = true
	var c = CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); card.add_child(c)
	var p = panel(c, PLATE, 26, 34, 26); p.custom_minimum_size.x = w; var s = p.get_theme_stylebox("panel"); s.border_color = TEAL; s.set_border_width_all(3)
	return vb(p, 12)
func mission():   # F1
	if not g.playing: return
	if coding: close_code()
	var v = _card(720); label(v, g.M.n, 40, INK, f2); label(v, g.M.story, 22, INK, null, true).custom_minimum_size.x = 640
	if not g.M.goals.is_empty():
		var p = panel(v, Color("171b1c"), 16, 20, 14); var q = vb(p, 6)
		for x in g.M.goals:
			var a = g.goal_at(x); var h = hb(q, 12); var d = a[0] >= a[1]
			var b = panel(h, Color("3f7a45") if d else SAND, 8, 10, 2); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; label(b, "Done" if d else "%d/%d" % [a[0], a[1]], 18, Color.WHITE if d else DARK, fb); label(h, x.text, 22, INK, fb)
	if g.M.has("new"): label(panel(v, SAND, 16, 20, 12), g.M.new, 20, DARK, null, true).custom_minimum_size.x = 600
	var ct = HFlowContainer.new(); ct.add_theme_constant_override("h_separation", 24); ct.add_theme_constant_override("v_separation", 8); v.add_child(ct); ct.custom_minimum_size.x = 640
	for k in controls(): var kh = hb(ct, 8); cap(kh, k[0], 17); label(kh, {"Use":"Pick up, put down, get in","Tell Pip":"Tell Pip what to do","Drive Pip":"Drive Pip yourself","Bubble":"Blow a bubble","Map":"Open the big map"}.get(k[1], k[1]), 19)
	var hint = label(v, "Hint: " + g.M.tip, 20, SUN, null, true); hint.custom_minimum_size.x = 640; hint.visible = false
	var r = hb(v, 10); btn(r, "Let's go!", close, RED, Color.WHITE, 26).grab_focus(); btn(r, "Hint", func(): hint.visible = true)
	if g.mi > 1 and not g.M.get("free"): btn(r, "Show me", func(): g.guide = 20.0; close(); toast("Follow the arrow. It will not stay long!"))
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and not DisplayServer.tts_get_voices().is_empty(): btn(r, "Read it to me", func(): DisplayServer.tts_stop(); DisplayServer.tts_speak(g.M.story + " " + g.M.get("new", ""), DisplayServer.tts_get_voices_for_language("en")[0] if DisplayServer.tts_get_voices_for_language("en").size() else DisplayServer.tts_get_voices()[0].id))
	btn(r, "Start again", func(): close(); g.load_mission(g.mi); mission())
	btn(r, "All missions", title)
func title():
	g.playing = false; hud(false); coding = false; code_p.visible = false; mini.visible = false; g.stop_pip()
	var v = _card(760); label(v, "Pip's Planet", 60, INK, f2); label(v, "You fly. You build. And you teach a robot to help.", 22)
	var n = int(g.save.open)
	btn(v, ("Play: " if g.save.done.is_empty() else "Keep going: ") + Data.LIST[n].n, play.bind(n), RED, Color.WHITE, 28).grab_focus()
	var gr = GridContainer.new(); gr.columns = 3; gr.add_theme_constant_override("h_separation", 10); gr.add_theme_constant_override("v_separation", 10); v.add_child(gr)
	for i in range(Data.LIST.size()):
		var d = g.save.done.has(str(i)); var b = btn(gr, ("%d  " % (i + 1) if i < Data.LIST.size() - 1 else "") + Data.LIST[i].n + ("  done" if d else ""), play.bind(i), SUN if d else SAND, DARK, 19); b.custom_minimum_size.x = 222
	var h = hb(v); btn(h, "Sound: on" if g.sfx.on else "Sound: off", func(): g.sfx.on = not g.sfx.on; g.save.sound = g.sfx.on; g.store(); title()); btn(h, "Pixels: on" if g.post.visible else "Pixels: off", func(): g.post.visible = not g.post.visible; g.save.pixels = g.post.visible; g.store(); title()); btn(h, "Full screen", full); btn(h, "Quit", func(): get_tree().quit())
func full(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
func play(i): close(); g.load_mission(i); g.playing = true; hud(true); g.yaw = PI + 0.55; mission()
func finished():
	var v = _card(600); var end = g.mi >= Data.LIST.size() - 2
	label(v, "Home at last!" if end else "Blast off!", 48, INK, f2); label(v, "You finished every mission. The Playground is all yours." if end else "%s is done. Next stop: %s." % [g.M.n, Data.LIST[g.mi + 1].n], 22, INK, null, true).custom_minimum_size.x = 520
	var h = hb(v); btn(h, "Playground" if end else "Next mission", play.bind(g.mi + 1), RED, Color.WHITE, 26).grab_focus(); btn(h, "All missions", title)

# ---------- telling Pip what to do ----------
func _code():
	code_p = panel(root, PLATE, 22, 20, 16); code_p.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); code_p.offset_left = -500; code_p.offset_right = -14; code_p.offset_top = 14; code_p.offset_bottom = -14
	var v = vb(code_p, 9); label(v, "Tell Pip what to do", 28, INK, f2); words = HFlowContainer.new(); words.add_theme_constant_override("h_separation", 6); words.add_theme_constant_override("v_separation", 6); v.add_child(words)
	ed = CodeEdit.new(); ed.size_flags_vertical = Control.SIZE_EXPAND_FILL; ed.gutters_draw_line_numbers = true; ed.indent_size = 2; ed.indent_use_spaces = true; ed.highlight_current_line = true; ed.add_theme_font_size_override("font_size", 24); ed.add_theme_font_override("font", f1); ed.placeholder_text = "Tap a word, or type here"
	for q in [["font_color", INK], ["caret_color", RED], ["current_line_color", Color("20282a")], ["line_number_color", Color("8b9698")], ["font_placeholder_color", Color("8b9698")], ["selection_color", Color("45605f")]]: ed.add_theme_color_override(q[0], q[1])
	for q in ["normal", "focus"]: var s = sb(Color("111516"), 14, 8, 8); s.border_color = TEAL; s.set_border_width_all(3); ed.add_theme_stylebox_override(q, s)
	var hl = CodeHighlighter.new(); hl.number_color = Color("e6c46a"); hl.symbol_color = INK; hl.function_color = INK; hl.member_variable_color = INK
	for w in Lang.WORDS: hl.add_keyword_color(w, Color("e88a68") if w in ["repeat","until","if","else","when","teach","end"] else Color("8ccfd0"))
	for w in Lang.THINGS: hl.add_keyword_color(w, Color("e6c46a"))
	ed.syntax_highlighter = hl; v.add_child(ed); ed.text_changed.connect(func(): g.save.code[str(g.mi)] = ed.text; err.text = ""; _mark(-1, LINE)); ed.gui_input.connect(_ed_key)
	err = label(v, "", 20, Color("f0a184"), fb, true)
	var h = hb(v, 8); go_b = btn(h, "Go, Pip!", run, RED, Color.WHITE, 26); go_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn(h, "Undo", func(): ed.undo()); btn(h, "Delete line", del_line); 
	var h2 = hb(v, 8); btn(h2, "Help me", helpme); btn(h2, "Clear", func(): ed.select_all(); ed.delete_selection(); ed.grab_focus()); btn(h2, "Close", close_code)
	code_p.visible = false
func open_code():
	if not g.pip.on: toast("Pip is asleep. Find the battery first."); return
	if g.running: g.stop_pip()
	coding = true; code_p.visible = true; hud(false); g.who = g.pip; ed.grab_focus(); ed.set_caret_line(ed.get_line_count() - 1); ed.set_caret_column(99); _gap()
func close_code(): coding = false; code_p.visible = false; g.who = g.me; hud(true); g.store(); ed.release_focus()
func run():
	if ed.text.strip_edges() == "": err.text = "Add some words first."; return
	if g.run_pip(ed.text): close_code()
	else: g.sfx.play("oops"); err.text = "Line %d: %s" % [g.lang.err_line + 1, g.lang.err]; _mark(g.lang.err_line, Color("7a2c1e"))
# help fades: easy missions can show the answer, the middle one an outline, hard ones only a nudge
func helpme():
	hinted += 1
	if hinted == 1: err.text = g.M.tip
	elif g.mi < 3 or g.M.get("free"): _fill(g.M.answer); err.text = "Here is one way. Read it first, then press Go!"
	elif g.M.has("outline"): _fill(g.M.outline); err.text = "Here is the shape of it. You fill in the gaps."; _gap()
	else: err.text = g.M.nudge if hinted % 2 == 0 else g.M.tip
func _fill(t): ed.select_all(); ed.insert_text_at_caret(t)
func _gap():   # select the first gap, so typing or tapping fills it
	for i in range(ed.get_line_count()):
		var k = ed.get_line(i).find("____")
		if k >= 0: ed.select(i, k, i, k + 4); ed.grab_focus(); return
func _mark(l, c): for i in range(ed.get_line_count()): ed.set_line_background_color(i, c if i == l else Color(0, 0, 0, 0))
func del_line():
	var l = ed.get_caret_line()
	ed.begin_complex_operation()
	if ed.get_line_count() == 1: ed.set_line(0, "")
	else: ed.remove_line_at(l)
	ed.end_complex_operation(); ed.grab_focus(); ed.text_changed.emit()
const OPENS = {"repeat":"repeat 4","until":"until no crystal","if":"if bug","when":"when bug","teach":"teach fetch"}
func add_word(w):
	var l = ed.get_caret_line(); var t = ed.get_line(l); var ind = t.left(t.length() - t.lstrip(" ").length()); var s
	var own = w == "when" or w == "teach"
	if own: ind = ""
	if w == "else": ind = ind.left(max(0, ind.length() - 2))
	s = OPENS.get(w, {"go to":"go to crystal","go":"go 1","back":"back 1","say":"say hello","wait":"wait 1"}.get(w, w))
	if w == "until" and not g.M.items.has("crystal"): s = "until no ore"
	if w == "go to" and not g.M.items.has("crystal"): s = "go to ore"
	if g.mi > 2 and not g.M.get("free"): s = {"go to":"go to ____","until":"until ____","if":"if ____","when":"when ____","repeat":"repeat ____","teach":"teach ____"}.get(w, s)
	elif w == "repeat": s = "repeat ____" if g.mi == 2 else s
	ed.begin_complex_operation()
	var gap = t.strip_edges() == "____"
	ed.select(l, 0, l, t.length()); var at = l + (0 if t.strip_edges() == "" or gap else 1)
	var body = ("" if at == l else t + "\n") + ind + s
	if OPENS.has(w): body += "\n" + ind + "  \n" + ind + "end"
	if w == "else": body += "\n" + ind + "  "
	ed.insert_text_at_caret(body); ed.end_complex_operation()
	at += 1 if OPENS.has(w) or w == "else" else 0
	ed.set_caret_line(at); ed.set_caret_column(ed.get_line(at).length()); ed.grab_focus(); ed.text_changed.emit(); if "____" in s or gap: _gap()
func add_thing(w):   # swaps the thing on this line, or the nearest line above that has one
	var re = RegEx.create_from_string("^(\\s*(?:go to|until(?: no)?|if(?: no)?|when))\\s.*"); var l = ed.get_caret_line()
	while l >= 0 and not re.search(ed.get_line(l) + " "): l -= 1
	if l < 0: err.text = "Add go to first, then pick %s." % w; return
	var m = re.search(ed.get_line(l) + " "); ed.begin_complex_operation(); ed.set_line(l, m.get_string(1) + " " + w); ed.end_complex_operation()
	if l == ed.get_caret_line(): ed.set_caret_column(99)
	ed.deselect(); ed.grab_focus(); ed.text_changed.emit(); _gap()
func _ed_key(e):
	if e is InputEventKey and e.pressed and e.keycode in [KEY_ENTER, KEY_KP_ENTER] and not e.ctrl_pressed:
		var t = ed.get_line(ed.get_caret_line()); var first = t.strip_edges().get_slice(" ", 0)
		ed.insert_text_at_caret("\n" + t.left(t.length() - t.lstrip(" ").length()) + ("  " if first in ["repeat","until","if","else","when","teach"] else "")); root.get_viewport().set_input_as_handled()
func _input(e):
	if not (e is InputEventKey and e.pressed and not e.echo): return
	if e.keycode == KEY_F11: full()
	elif e.keycode == KEY_F1 and g.playing and g.flying < 0:
		if card: close()
		else: mission()
	elif e.keycode == KEY_ESCAPE and g.playing and g.flying < 0:
		if card: close()
		elif big.visible: big_map(false)
		elif coding: close_code()
		else: mission()
	elif big.visible and not coding and e.physical_keycode == KEY_M: big_map(false)
	elif coding and e.keycode == KEY_ENTER and e.ctrl_pressed: run()
	else: return
	get_viewport().set_input_as_handled()
