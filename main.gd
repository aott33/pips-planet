extends Node3D
# Pip's Planet: you are the astronaut, Pip is your robot.
const Lang = preload("res://lang.gd")
const Go = preload("res://golang.gd")
const Look = preload("res://look.gd")
const Data = preload("res://missions.gd")
const Ui = preload("res://ui.gd")
const Sfx = preload("res://sfx.gd")
const SIZE = 34.0      # island radius in metres
const STEP = 2.0       # how far "go 1" drives
const NAMES = {"ember":"hot ember","ore":"ore","metal":"metal","battery":"battery","part":"ship part","box":"mystery box"}
var ui; var sfx; var cam; var sun; var env; var world; var ball
var mi = 0; var M = {}; var pal = {}; var noise = FastNoiseLite.new()
var me = {}; var pip = {}; var who
var items = []; var places = []; var bugs = []; var solids = []; var puff_mesh = Look.ball(0.5, 7); var bits = []; var plants = []
var sweep = 0.0; var guide = 0.0; var idle = 0.0; var active = false; var orbit = 2.4; var shot = {}   # active: a mission is under way, so the menu can go back to it. radar beam angle, seconds of arrow left, seconds since the last bit of progress
var inp = {"move":Vector2.ZERO,"jet":false}; var manual = false   # manual: tests feed inp themselves
var fuel = 1.0; var yaw = 0.0; var pitch = 0.32; var zoom = 9.0; var clock = 0.0
var words = Lang.new(); var golang = Go.new(); var lang = words; var threads = []; var lamps = []; var running = false; var act = null; var cool = 0.0; var line = -1; var said = 0.0
var grid; var won = false; var flying = -1.0; var playing = false; var mark; var arrow; var aim = null
var save = {"done":{},"code":{},"sound":true,"pixels":true,"full":true}; var saving = true; var post; var up

func _ready():
	words.check = check; golang.ask = ask
	if FileAccess.file_exists("user://save.json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
		if j is Dictionary: save.merge(j, true)
		for k in save.code: save.code[k] = str(save.code[k]).replace("crystal", "ember")   # programs saved by version 1.0
		for d in [save.code, save.done]:   # older saves used mission numbers
			for k in d.keys(): if k.is_valid_int(): d[["Crash landing","Wake up Pip","Ember hunt","Build the radar","Bug trouble","Islands in the sky","Playground"][clamp(int(k), 0, 6)]] = d[k]; d.erase(k)
	if not save.full: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	sfx = Sfx.new(); add_child(sfx); sfx.on = save.sound
	cam = Camera3D.new(); cam.fov = 52; cam.far = 700; add_child(cam)
	sun = DirectionalLight3D.new(); sun.rotation = Vector3(-0.85, 0.7, 0); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 60; sun.light_energy = 0.72; add_child(sun)
	env = WorldEnvironment.new(); env.environment = Environment.new(); add_child(env)
	load_mission(next_up())
	# chunky pixels and fewer colours, like an old PC game. The words on screen stay sharp.
	var cl = CanvasLayer.new(); cl.layer = 0; add_child(cl); post = ColorRect.new(); post.set_anchors_preset(Control.PRESET_FULL_RECT); post.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(post); post.visible = save.pixels
	var ps = Shader.new(); ps.code = """shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_nearest; uniform float rows = 340.0;
void fragment(){ vec2 n = vec2(floor(rows*SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x), rows); vec2 c = floor(SCREEN_UV*n); vec3 k = texture(scr,(c+0.5)/n).rgb;
 k = mix(vec3(dot(k,vec3(0.3,0.59,0.11))), k, 0.9);
 int x = int(c.x)%4; int y = int(c.y)%4; int b[16] = {0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5}; float d = (float(b[y*4+x])+0.5)/16.0-0.5;
 COLOR = vec4(floor(k*31.0+d*0.9+0.5)/31.0, 1.0); }"""
	var pm = ShaderMaterial.new(); pm.shader = ps; post.material = pm
	up = load("res://update.gd").new(); add_child(up)
	ui = Ui.new(); ui.g = self; add_child(ui)
	ui.title()

func next_up():   # the first mission not done yet
	for i in Data.LIST.size() - 1: if not save.done.has(Data.LIST[i].n): return i
	return Data.LIST.size() - 1
func store():
	if saving: FileAccess.open("user://save.json", FileAccess.WRITE).store_string(JSON.stringify(save))

# ---------- making the world ----------
func ground(x, z):
	var r = Vector2(x, z).length()
	var edge = SIZE + noise.get_noise_2d(x * 1.5, z * 1.5) * 5
	var h = 1.0 + (noise.get_noise_2d(x * 2.2 + 90, z * 2.2) * 1.5) * smoothstep(5.0, 13.0, r)
	return lerp(max(h, 0.45), -2.6, smoothstep(edge - 6.0, edge + 3.0, r))

# height of whatever you would land on, and it includes tops of rocks and sky islands
func floor_at(x, z, y):
	var h = ground(x, z)
	for s in solids:
		if s.top > h and s.top <= y + 0.45 and Vector2(x - s.x, z - s.z).length() < s.r: h = s.top
	return h

func solid(x, z, r, top, bottom = -9.0): solids.append({"x":x,"z":z,"r":r,"top":top,"bottom":bottom})

func load_mission(i):
	mi = i; M = Data.LIST[i]; pal = Data.PLANETS[M.p]
	stop_pip()
	if world: remove_child(world); world.queue_free()
	world = Node3D.new(); add_child(world)
	items = []; places = []; bugs = []; solids = []; bits = []; plants = []; won = false; flying = -1.0; fuel = 1.0; aim = null
	noise.seed = pal.seed; noise.frequency = 0.03
	seed(pal.seed * 100 + i)
	_sky(); _land()
	var ship = _place("ship", 0, 0, 2.3, Look.ship(world), {}); ship.node.rotation.y = 0.5
	for g in M.goals:
		if g.t == "ship": ship.want[g.item] = g.n
	lamps = []
	if M.get("free"): ship.want = {"ember":99,"part":99}
	if M.has("smelter"): _place("smelter", M.smelter[0], M.smelter[1], 1.5, Look.smelter(world), {"ore":99})
	if M.has("radar"):
		var t = _place("radar", M.radar[0], M.radar[1], 0.5, Look.tower(world), {"metal":3})
		for g in M.goals:
			if g.t == "build": t.want.metal = g.n
		t.node.get_node("build").scale = Vector3(1, 0.02, 1)
	if M.has("charger"): _place("charger", M.charger[0], M.charger[1], 0.9, Look.charger(world), {})
	for l in M.get("lamps", []):
		var p = Vector3(l[0], ground(l[0], l[1]), l[1]); var was = lamps.back().pos if lamps else Vector3(M.pip[0], 0, M.pip[1]); var n = Look.lamp(world); n.position = p
		lamps.append({"pos":p,"node":n,"lit":false})
		var far = flat(was, p); var k = STEP   # a mark on the ground for every step
		while k < far - 0.5: var q = was.lerp(p, k / far); Look.add(world, Look.box(0.34, 0.06, 0.34), Look.mat("d9c27a", 0.25), Vector3(q.x, ground(q.x, q.z) + 0.03, q.z)); k += STEP
	for l in M.get("rings", []):   # like lamps, but up in the air. The third number is how many steps up
		var b = ground(M.pip[0], M.pip[1]); var p = Vector3(l[0], b + l[2] * STEP, l[1]); var was = lamps.back().pos if lamps else Vector3(M.pip[0], b, M.pip[1]); var n = Look.ring(world)
		n.position = p; n.rotation.y = atan2(p.x - was.x, p.z - was.z); lamps.append({"pos":p,"node":n,"lit":false,"ring":true})
		if not M.get("manual"):   # a mark for every step: first up or down, then along
			var c = Vector3(was.x, p.y, was.z)
			for q in [[was, c], [c, p]]: for k in range(1, int(round(q[0].distance_to(q[1]) / STEP))): Look.add(world, Look.box(0.16, 0.16, 0.16), Look.hot("c9a03a"), q[0].move_toward(q[1], k * STEP) + Vector3(0, 0.7, 0)).cast_shadow = 0
			if was != c: Look.add(world, Look.box(0.16, 0.16, 0.16), Look.hot("c9a03a"), c + Vector3(0, 0.7, 0)).cast_shadow = 0
	if M.has("tower"): var h = M.tower[2]; var q = Vector3(M.tower[0], ground(M.tower[0], M.tower[1]), M.tower[1]); Look.add(world, Look.facet(Look.cyl(1.9, 1.1, h, 9), 0.1, 4), Look.mat(pal.rock, 0, 1.0, 0, "rock", 0.5), q + Vector3(0, h / 2 - 0.3, 0)); solid(q.x, q.z, 1.7, q.y + h)
	for s in M.get("sky", []):
		solid(s[0], s[1], s[2], s[3], s[3] - 1.6)
		var n = Look.node(world, Vector3(s[0], s[3], s[1]))
		Look.add(n, Look.facet(Look.cyl(s[2] * 1.02, s[2] * 1.05, 0.4, 11)), Look.mat(pal.land2, 0, 1.0, 0, "grit", 0.4), Vector3(0, -0.2, 0))
		Look.add(n, Look.facet(Look.cyl(0.4, s[2], 2.4, 9), 0.2, 3), Look.mat(pal.rock, 0, 1.0, 0, "rock", 0.5), Vector3(0, -1.55, 0))
	for k in M.items:
		for p in M.items[k]:
			var y = ground(p[0], p[1])
			if p.size() > 2: y = max(y, 0.0)
			if p.size() > 2 and p[2] < 0: y = M.sky[-p[2] - 1][3]
			elif p.size() > 2:
				y += p[2]
				solid(p[0], p[1], 1.5, y)
				Look.add(world, Look.facet(Look.cyl(1.9, 1.5, p[2] + 1.0, 9), 0.08, 2), Look.mat(pal.rock, 0, 1.0, 0, "rock", 0.5), Vector3(p[0], y - (p[2] + 1.0) / 2, p[1]))
			_item(k, Vector3(p[0], y, p[1]))
	for b in M.get("boxes", []): _item("box", Vector3(b[0], ground(b[0], b[1]), b[1])).inside = b[2]
	for b in M.get("bugs", []): bugs.append({"home":Vector2(b[0], b[1]),"pos":Vector3(b[0], ground(b[0], b[1]), b[1]),"node":Look.bug(world, bugs.size()),"dir":randf() * TAU,"t":0.0,"flee":0.0,"up":-1.0})
	_decor()
	me = _actor("me", Look.astronaut(world), 3.5, 5.5)
	pip = {}
	if M.has("pip"):
		pip = _actor("pip", Look.robot(world), M.pip[0], M.pip[1])
		pip.on = not M.get("asleep", false); pip.power = 100.0; pip.heat = 0.0; pip.flying = false; pip.node.get_node("body/wings").visible = M.has("wings"); pip.yaw = M.get("face", 0.6)
		pip.label = Label3D.new(); pip.label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; pip.label.font_size = 64; pip.label.outline_size = 22; pip.label.pixel_size = 0.0065; pip.label.no_depth_test = true
		pip.label.modulate = Color("ffffff"); pip.label.outline_modulate = Color("17343c"); pip.label.visible = false; pip.label.width = 700; pip.label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; pip.label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; pip.node.add_child(pip.label)
	who = me; guide = 0.0; idle = 0.0; sweep = 0.0
	yaw = PI + 0.5; zoom = 8.0; pitch = 0.24
	mark = Look.node(world); Look.add(mark, Look.cyl(0.0, 0.32, 0.6, 4), Look.mat("ff7a1e", 1.0)); Look.add(mark, Look.box(0.2, 0.4, 0.2), Look.mat("ff7a1e", 1.0), Vector3(0, 0.45, 0))
	arrow = Look.node(world); Look.add(arrow, Look.cyl(0.3, 0.0, 0.7, 3), Look.mat("ff7a1e", 1.0), Vector3(0, 0.12, 1.3), Vector3(PI / 2, 0, 0), Vector3(1, 1, 0.25))
	_nav(); _cam(1.0, true)
	if ui: ui.refresh()

func _actor(kind, n, x, z):
	var a = {"kind":kind,"node":n,"pos":Vector3(x, ground(x, z), z),"yaw":0.6,"vy":0.0,"hold":null,"walk":0.0,"dizzy":0.0,"speed":0.0,"on":true,"air":false}
	_show(a, 0.0)
	return a
func _place(name, x, z, r, n, want):
	var p = {"name":name,"pos":Vector3(x, ground(x, z), z),"r":r,"node":n,"want":want,"got":{},"queue":0,"t":0.0,"built":0.0,"out":0}
	n.position = p.pos; places.append(p); solid(x, z, r, p.pos.y + 9)
	return p
func _item(kind, pos):
	var it = {"kind":kind,"pos":pos,"home":pos,"node":Look.item(world, kind),"by":null}
	it.node.position = pos; items.append(it)
	return it

func _sky():
	var e = env.environment; var hor = Color(pal.hor)
	var sm = ProceduralSkyMaterial.new(); sm.sky_top_color = Color(pal.top); sm.sky_horizon_color = hor; sm.sky_curve = 0.18; sm.ground_horizon_color = hor; sm.ground_bottom_color = hor.darkened(0.4); sm.sun_angle_max = 6.0; sm.sun_curve = 0.1
	if pal.cloud > 0:
		var cn = FastNoiseLite.new(); cn.seed = pal.seed; cn.frequency = 0.012; cn.fractal_octaves = 4
		var im = cn.get_seamless_image(512, 256); var ci = Image.create_empty(512, 256, false, Image.FORMAT_RGBA8)
		for y in range(256):
			for x in range(512): ci.set_pixel(x, y, Color(1, 0.98, 0.94, smoothstep(0.62 - pal.cloud * 0.3, 0.95 - pal.cloud * 0.15, im.get_pixel(x, y).r) * smoothstep(128.0, 96.0, y) * 0.5))
		sm.sky_cover = ImageTexture.create_from_image(ci); sm.sky_cover_modulate = hor.lightened(0.35)
	e.sky = Sky.new(); e.sky.sky_material = sm; e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = hor.lerp(Color("aab4c4"), 0.5); e.ambient_light_energy = 0.42 if pal.cloud > 0 else 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 1.6
	e.fog_enabled = true; e.fog_light_color = hor; e.fog_density = 0.0075 if pal.cloud > 0 else 0.0015; e.fog_sky_affect = 0.0
	sun.light_color = Color(pal.sun); sun.light_energy = pal.light; sun.rotation = Vector3(-0.62, 0.75, 0)
	ball = Look.node(world, Vector3(-150, 88, -330)); ball.rotation = Vector3(0.5, 0, 0.35)
	var gas = pal.ball == "gas"; var bm = Look.mat("ffffff" if gas else pal.ball, 0, 1.0, 0, "gas" if gas else "rock", 0.012).duplicate(); bm.disable_fog = true
	if not gas: bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.albedo_color.a = 0.4
	var bb = Look.add(ball, Look.ball(62 if gas else 26, 32), bm); bb.cast_shadow = 0
	if gas:
		var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(5):
			for q in range(48):
				var c = Color([0.75, 0.6, 0.85, 0.5, 0.7][k], [0.66, 0.52, 0.76, 0.44, 0.62][k], [0.52, 0.42, 0.62, 0.36, 0.5][k]); var r0 = 82 + k * 9; var r1 = r0 + (8.4 if k != 2 else 6.0)
				for v in [[r0, q], [r1, q], [r1, q + 1], [r0, q], [r1, q + 1], [r0, q + 1]]: st.set_color(c); st.add_vertex(Vector3(cos(v[1] * TAU / 48), 0, sin(v[1] * TAU / 48)) * v[0])
		var rm = StandardMaterial3D.new(); rm.vertex_color_use_as_albedo = true; rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.cull_mode = BaseMaterial3D.CULL_DISABLED; rm.disable_fog = true; Look.add(ball, st.commit(), rm).cast_shadow = 0
		var mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Look.box(1.3, 1.3, 1.3); mm.instance_count = 500
		for q in range(500):
			var a = randf() * TAU; var h = randf_range(0.08, 1.4); mm.set_instance_transform(q, Transform3D(Basis().scaled(Vector3.ONE * randf_range(0.5, 1.3)), Vector3(cos(a) * cos(h), sin(h), sin(a) * cos(h)) * 520))
		var s = MultiMeshInstance3D.new(); s.multimesh = mm; var sm3 = StandardMaterial3D.new(); sm3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm3.albedo_color = Color("c9ccd2"); sm3.disable_fog = true; s.material_override = sm3; s.cast_shadow = 0; world.add_child(s)
	var pl = PlaneMesh.new(); pl.size = Vector2(1100, 1100)
	var sh = Shader.new(); sh.code = """shader_type spatial;
uniform vec3 deep : source_color; varying vec3 w; uniform float calm = 0.0;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 q = floor(w.xz*3.0)/3.0; float t = TIME*(1.0-calm); float far = 1.0-smoothstep(30.0,110.0,length(w.xz));
 float a = sin(q.x*0.9+t*0.9+sin(q.y*0.5)*1.7)+sin(q.y*1.3-t*0.7+sin(q.x*0.6)*1.9)+0.6*sin((q.x+q.y)*2.3+t*1.6);
 NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(cos(q.x*1.1+t+q.y*0.4),0.0,sin(q.y*1.4-t*0.8+q.x*0.5),0.0)).xyz*0.07*far);
 ALBEDO = deep*(1.0+a*0.07*far)+vec3(0.16)*step(2.15,a)*far; ALPHA = 0.9; ROUGHNESS = 0.22; SPECULAR = 0.5; }"""
	var sm2 = ShaderMaterial.new(); sm2.shader = sh; sm2.set_shader_parameter("deep", Color(pal.sea)); sm2.set_shader_parameter("calm", 1.0 if gas else 0.0); Look.add(world, pl, sm2)
	# mountains all the way round the horizon
	var mt = SurfaceTool.new(); mt.begin(Mesh.PRIMITIVE_TRIANGLES); mt.set_smooth_group(-1)
	var hp = func(q, k): var a = (q % 72) * TAU / 72; var rr = [120.0, 138.0, 158.0, 185.0][k] + noise.get_noise_2d(cos(a) * 150, sin(a) * 150) * 20; var top = [-3.0, 0.45, 1.0, 0.1][k]; var hh = 13.0 + noise.get_noise_2d(cos(a) * 260 + 50, sin(a) * 260) * 20 + Look._h(q % 72, k) * 7; return Vector3(cos(a) * rr, top * hh if k > 0 else -3.0, sin(a) * rr)
	for q in range(72):
		for k in range(3): for v in [[q, k], [q, k + 1], [q + 1, k + 1], [q, k], [q + 1, k + 1], [q + 1, k]]: mt.add_vertex(hp.call(v[0], v[1]))
	mt.generate_normals(); var fm = Look.mat(pal.far, 0, 1.0, 0, "rock", 0.03).duplicate(); fm.cull_mode = BaseMaterial3D.CULL_DISABLED; Look.add(world, mt.commit(), fm).cast_shadow = 0

func _land():
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	var N = 46; var S = 1.25; N = int(SIZE * 1.35 / S)
	var a = Color(pal.land); var b = Color(pal.land2); var c = Color(pal.beach)
	var pt = func(i, j): return Vector3((i + 0.5 * (abs(j) % 2)) * S, ground((i + 0.5 * (abs(j) % 2)) * S, j * S), j * S)
	for j in range(-N, N):
		for i in range(-N, N):
			var p = [pt.call(i, j), pt.call(i + 1, j), pt.call(i, j + 1), pt.call(i + 1, j + 1)]
			var tr = [[p[0], p[1], p[2]], [p[1], p[3], p[2]]] if abs(j) % 2 == 0 else [[p[0], p[1], p[3]], [p[0], p[3], p[2]]]
			for t in tr:
				var m = (t[0] + t[1] + t[2]) / 3
				if m.y < -2.5: continue
				var k = clamp((m.y - 0.7) / 0.9 + noise.get_noise_2d(m.x * 6, m.z * 6) * 0.5, 0.0, 1.0)
				for v in t:
					k = clamp((v.y - 0.7) / 0.9 + noise.get_noise_2d(v.x * 6, v.z * 6) * 0.9, 0.0, 1.0)
					st.set_color(a.lerp(b, k).lerp(c, smoothstep(0.62, 0.3, v.y)) * (1.0 if v.y > 0.1 else 0.6)); st.add_vertex(v)
	st.generate_normals()
	var mt = StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.roughness = 1.0; mt.metallic_specular = 0.1; mt.albedo_texture = Look.tex("grit"); mt.uv1_triplanar = true; mt.uv1_world_triplanar = true; mt.uv1_scale = Vector3.ONE * 0.28; mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS; mt.detail_enabled = false
	Look.add(world, st.commit(), mt)

func _free(x, z, d):
	if Vector2(x, z).length() < 6 + d or ground(x, z) < 0.5: return false
	for s in solids:
		if Vector2(x - s.x, z - s.z).length() < s.r + d + 1.4: return false
	for it in items:
		if Vector2(x - it.pos.x, z - it.pos.z).length() < d + 2.2: return false
	for i in lamps.size():   # keep the lamp path clear
		var a = Vector2(lamps[i].pos.x, lamps[i].pos.z); var b = Vector2(lamps[i - 1].pos.x, lamps[i - 1].pos.z) if i else Vector2(M.pip[0], M.pip[1])
		if Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, b).distance_to(Vector2(x, z)) < d + 1.8: return false
	return not M.has("pip") or Vector2(x - M.pip[0], z - M.pip[1]).length() > d + 2.5
func _decor():
	var n = 0
	for k in range(260):
		var a = randf() * TAU; var r = sqrt(randf()) * (SIZE - 3); var x = cos(a) * r; var z = sin(a) * r
		if n >= 34: break
		if n in [1, 5, 9, 14]:
			var ca = randf() * TAU; x = cos(ca) * randf_range(7.5, 11); z = sin(ca) * randf_range(7.5, 11)
			if _free(x, z, 1.0): var cg = Look.cargo(world, n); cg.position = Vector3(x, ground(x, z), z); cg.rotation.y = randf() * TAU; solid(x, z, 0.85, ground(x, z) + 1.5); n += 1
		elif n % 2 == 0:
			var q = randf_range(0.7, 1.5)
			if _free(x, z, q):
				var h = q * randf_range(0.7, 1.2); Look.rock(world, pal.rock, q, h, k).position = Vector3(x, ground(x, z) + h * 0.25, z); solid(x, z, q * 0.95, ground(x, z) + h * 1.15); n += 1
		elif _free(x, z, 1.1):
			var s = randf_range(0.8, 1.45); var pn = Look.plant(world, pal, s, k); pn.position = Vector3(x, ground(x, z) - 0.05, z); plants.append(pn); solid(x, z, 0.35 * s, ground(x, z) + 2.75 * s); n += 1
	var mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Look.cyl(0.035, 0.0, 0.5, 4) if pal.grow == "pine" else Look.facet(Look.ball(0.13, 5), 0.5, 1)
	var tf = []
	for k in range(420):
		var a = randf() * TAU; var r = sqrt(randf()) * (SIZE - 4); var x = cos(a) * r; var z = sin(a) * r
		if ground(x, z) < 0.6 or r < 4: continue
		for q in range(3): tf.append(Transform3D(Basis.from_euler(Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))).scaled(Vector3.ONE * randf_range(0.6, 1.2)), Vector3(x + randf_range(-0.9, 0.9), ground(x, z) + (0.15 if pal.grow == "pine" else 0.02), z + randf_range(-0.9, 0.9))))
	mm.instance_count = tf.size()
	for i in range(tf.size()): mm.set_instance_transform(i, tf[i])
	var g = MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = Look.mat(pal.tuft if pal.grow == "pine" else pal.rock, 0, 1.0, 0, "grit" if pal.grow == "pine" else "rock", 1.5); world.add_child(g)

# ---------- Pip finds the way ----------
func _nav():
	grid = AStarGrid2D.new(); grid.region = Rect2i(-40, -40, 81, 81); grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; grid.update()
	for x in range(-40, 41):
		for z in range(-40, 41):
			var b = ground(x, z) < 0.3
			for s in solids:
				if s.bottom < 1.0 and Vector2(x - s.x, z - s.z).length() < s.r + 0.75: b = true
			if b: grid.set_point_solid(Vector2i(x, z))
func _cell(p):
	var c = Vector2i(roundi(p.x), roundi(p.z))
	for r in range(0, 6):
		var best = null; var bd = 1e9
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var q = c + Vector2i(x, z)
				if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
					var d = Vector2(q.x - p.x, q.y - p.z).length()
					if d < bd: bd = d; best = q
		if best != null: return best
	return c
func route(to, r):
	var a = _cell(pip.pos); var best = []; var bl = 1e9
	var goals = [_cell(to)]
	if r > 0:
		goals = []
		for i in range(12): goals.append(_cell(to + Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12)) * (r + 1.3)))
	for g in goals:
		var p = grid.get_id_path(a, g)
		if p.size() > 0 and p.size() < bl: bl = p.size(); best = p
	var out = []
	for c in best: out.append(Vector3(c.x, 0, c.y))
	if out.size() > 1: out.pop_front()
	return out
func place(name):
	for p in places:
		if p.name == name: return p
	return null
func flat(a, b): return Vector2(a.x - b.x, a.z - b.z).length()
func _high(it): return it.pos.y > max(0.0, ground(it.pos.x, it.pos.z)) + 1.0
func find(kind):   # nearest thing of this kind that Pip can reach
	var best = null; var bd = 1e9
	for it in items:
		if it.kind == kind and it.by == null and (M.has("wings") or not _high(it)):
			var d = flat(it.pos, pip.pos)
			if d < bd: bd = d; best = it
	return best
func near_bug(a, r):
	var best = null
	for b in bugs:
		if b.up < 0 and flat(b.pos, a.pos) < r: r = flat(b.pos, a.pos); best = b
	return best
func ask(w, a):   # the same questions, from a Go program
	match w:
		"bugNear": return check("bug")
		"power", "heat", "flying": return check(w)
		"holding": return check("holding", a[0])
		"near": return check(a[0]) if place(a[0]) or a[0] in ["me", "bug"] else find(a[0]) != null and flat(find(a[0]).pos, pip.pos) < 4
	return true if place(a[0]) or a[0] == "me" else bugs.size() > 0 if a[0] == "bug" else find(a[0]) != null
func check(c, what = null):
	match c:
		"power": return int(ceil(pip.power))
		"heat": return int(pip.heat)
		"flying": return pip.flying
		"bug": return near_bug(pip, 6.0) != null
		"holding": return pip.hold != null and (what == null or pip.hold.kind == what)
		"me": return flat(me.pos, pip.pos) < 4
		"ember", "ore", "metal", "part", "box": return find(c) != null
	var p = place(c)
	return p != null and flat(p.pos, pip.pos) < p.r + 3

# ---------- picking up, putting down ----------
func home_for(a):
	if a.hold == null: return null
	for p in places:
		if p.want.has(a.hold.kind) and flat(p.pos, a.pos) < p.r + 2.7 and abs(p.pos.y - a.pos.y) < 2.5 and p.got.get(a.hold.kind, 0) < p.want[a.hold.kind]: return p
	return null
func reach(a):
	var best = null; var bd = 2.3
	for it in items:
		if it.by == null and abs(it.pos.y - a.pos.y) < 1.6 and flat(it.pos, a.pos) < bd: bd = flat(it.pos, a.pos); best = it
	return best
func take(a):
	var it = reach(a)
	if it == null: return "Nothing here to pick up."
	if a.kind == "me" and it.kind == "ember": return "Ouch, too hot! That is a job for Pip."
	if a.kind == "me" and it.kind == "box": return "It is locked. Pip has the key."
	if it.kind == "box":   # surprise!
		var n = _item(it.inside, it.pos); n.home = it.home; items.erase(it); it.node.queue_free(); burst(it.pos + Vector3(0, 0.5, 0), "d9c27a", 12); bubble_say("It is %s!" % ("an " + it.inside if it.inside in ["ember", "ore"] else it.inside), 1.6); it = n
	it.by = a; a.hold = it; sfx.play("grab")
	return ""
func put(a):
	var it = a.hold
	if it == null: return "Not holding anything."
	var p = home_for(a)
	if p:
		p.got[it.kind] = p.got.get(it.kind, 0) + 1
		a.hold = null; items.erase(it); it.node.queue_free(); burst(p.pos + Vector3(0, 1.5, 0), "ffd34d", 16); sfx.play("home")
		if p.name == "smelter": p.queue += 1
		if p.name == "radar" and p.got.metal >= p.want.metal: say("The radar is up! Now the map works. Press M."); burst(p.pos + Vector3(0, 4, 0), "7ff3ff", 40)
		goals_check()
	else: let_go(a, 0.9)
	return ""
func let_go(a, d):
	var it = a.hold; if it == null: return
	var q = a.pos + Vector3(sin(a.yaw), 0, cos(a.yaw)) * d
	if ground(q.x, q.z) < 0.3 and floor_at(q.x, q.z, a.pos.y) < 0.3: q = a.pos
	it.pos = Vector3(q.x, floor_at(q.x, q.z, a.pos.y), q.z); it.by = null; a.hold = null
	it.node.position = it.pos; it.node.rotation = Vector3.ZERO; sfx.play("drop")
func use():   # the E key
	if flying >= 0: return
	if who.kind == "pip":
		var e = put(pip) if pip.hold else take(pip)
		if e: bubble_say(e)
		return
	if me.hold and me.hold.kind == "battery" and pip and not pip.on and flat(me.pos, pip.pos) < 3:
		items.erase(me.hold); me.hold.node.queue_free(); me.hold = null; pip.on = true; sfx.play("wake"); burst(pip.pos + Vector3(0, 1, 0), "7ff3ff", 30)
		bubble_say("Hello! I am Pip. Press P and tell me what to do."); goals_check(); return
	if me.hold: put(me); return
	if reach(me):
		var e = take(me)
		if e: say(e); sfx.play("oops")
		return
	if won and flat(me.pos, Vector3.ZERO) < 7.0: lift_off(); return
	if pip and pip.on and flat(me.pos, pip.pos) < 3 and ui: ui.open_code()
func prompt():
	if flying >= 0: return ""
	if who.kind == "pip": return "Put down" if pip.hold else ("Pick up " + NAMES[reach(pip).kind] if reach(pip) else "")
	if me.hold:
		if me.hold.kind == "battery" and pip and not pip.on and flat(me.pos, pip.pos) < 3: return "Give Pip the battery"
		var p = home_for(me)
		return "Put it in the " + p.name if p else "Put down"
	var it = reach(me)
	if it: return "Too hot! Ask Pip" if it.kind == "ember" else "Locked. Ask Pip" if it.kind == "box" else "Pick up " + NAMES[it.kind]
	if won and flat(me.pos, Vector3.ZERO) < 7.0: return "Blast off!"
	if pip and pip.on and flat(me.pos, pip.pos) < 3: return "Talk to Pip"
	return ""

# ---------- goals ----------
func goal_at(g):
	match g.t:
		"wake": return [1 if pip.on else 0, 1]
		"ship": return [place("ship").got.get(g.item, 0), g.n]
		"lamps": return [lamps.filter(func(l): return l.lit).size(), lamps.size()]
		"smelt": return [place("smelter").got.get(g.item, 0), g.n]
		"build": return [place("radar").got.get("metal", 0), g.n]
	return [0, 1]
func goals_check():
	idle = 0.0; guide = 0.0
	if won or M.get("free"): return
	for g in M.goals:
		var a = goal_at(g)
		if a[0] < a[1]: return
	won = true; save.done[M.n] = true; store()
	sfx.play("win"); say("You did it! Go to the ship and press E to blast off.")
func say(t): if ui: ui.toast(t)
func bubble_say(t, s = 3.5): pip.label.text = t; said = s
# the arrow helps less as you get better: always, then only when stuck, then only if you ask
func guided(): return won or guide > 0 or M.get("arrow", "always") == "always" or (M.arrow == "stuck" and idle > 60)

# ---------- radar ----------
func radar_on():   # early planets are in reach of the ship's own radar, later ones need one built
	if ship_radar(): return true
	var p = place("radar"); return p != null and p.built >= 1.0
func ship_radar(): return M.get("ship_radar", true)
func radar_at(): return Vector3.ZERO if ship_radar() else place("radar").pos
func radar_range(): return 26.0 if ship_radar() else 48.0
func _radar(dt):
	if not radar_on(): return
	var a = sweep; sweep = fmod(sweep + dt * 2.4, TAU); var c = radar_at()
	if not ship_radar(): place("radar").node.get_node("build/spin").rotation.y = -sweep
	for o in items + bugs:   # the beam has to pass over something before it shows up
		var d = Vector2(o.pos.x - c.x, o.pos.z - c.z)
		if d.length() < radar_range() and fposmod(atan2(d.x, -d.y) - a, TAU) <= dt * 2.4 + 0.001: o.seen = o.pos
func hint_target():
	if won: return place("ship").pos + Vector3(0, 7, 0)
	if M.get("free"): return null
	if M.get("manual"):
		if who == me: return pip.pos + Vector3(0, 2.4, 0)
		for l in lamps: if not l.lit: return l.pos + Vector3(0, 2.6, 0)
	var a = who
	if a.hold:
		if a.hold.kind == "battery": return pip.pos + Vector3(0, 2.4, 0) if not pip.on else null
		for p in places:
			if p.want.has(a.hold.kind): return p.pos + Vector3(0, 7.0 if p.name == "ship" else 3.4, 0)
	for g in M.goals:
		var s = goal_at(g); if s[0] >= s[1]: continue
		var k = {"wake":"battery","build":"metal"}.get(g.t, g.get("item", ""))
		if (k == "ember" or M.has("boxes") or M.get("lang") == "go") and a.kind == "me":
			if running: continue
			return pip.pos + Vector3(0, 2.4, 0)
		for kk in [k, "ore"] if k == "metal" else [k]:
			var best = null
			for it in items:
				if it.kind == kk and it.by == null and (best == null or flat(it.pos, a.pos) < flat(best.pos, a.pos)): best = it
			if best: return best.pos + Vector3(0, 1.6, 0)
	return null

# ---------- running Pip's program ----------
func run_pip(src):
	stop_pip(); lang = speaks(src)
	if not lang.parse(src): return false
	if lamps and not M.get("manual"):   # every try starts fresh from the same spot
		for l in lamps: l.lit = false; l.node.get_node("on").visible = false
		if flat(pip.pos, Vector3(M.pip[0], 0, M.pip[1])) > 0.3: burst(pip.pos + Vector3(0, 0.8, 0), "7ff3ff", 14)
		pip.pos = Vector3(M.pip[0], ground(M.pip[0], M.pip[1]), M.pip[1]); pip.flying = false; pip.yaw = M.get("face", 0.6)
	threads = [{"th":lang.begin(),"act":null}]; running = true; act = null; cool = 0.0; who = me
	return true
func speaks(src): return golang if M.get("lang") == "go" or (M.get("free") and "(" in src) else words
func stop_pip(msg = ""):
	running = false; act = null; line = -1; threads = []
	if msg != "" and pip: bubble_say(msg)
	if ui: ui.ran()
func _begin(s):
	act = s; line = s.line; act.t = 0.0
	match s.op:
		"goto":
			act.path = []; act.stuck = 0.0
			var to = null; var r = 0.0
			if s.what == "me": to = me.pos; r = 0.8
			elif s.what == "spot":
				var c = _cell(Vector3(s.x - 40, 0, 40 - s.y)); to = Vector3(c.x, 0, c.y)
				if flat(to, Vector3(s.x - 40, 0, 40 - s.y)) > 4 or (route(to, 0).is_empty() and flat(to, pip.pos) > 1.5): return stop_pip("I can't drive to %d %d." % [s.x, s.y])
			elif s.what == "bug":
				var b = near_bug(pip, 99.0)
				if b: to = b.pos; r = 1.5
			elif s.what in ["ship","smelter","radar","charger"]:
				var p = place(s.what)
				if p: to = p.pos; r = p.r
			else:
				var it = find(s.what); act.it = it
				if it: to = it.pos
			if to == null: return stop_pip(("No more %ss. All done!" if s.what in ["ember","ore","part","bug"] else "No more boxes. All done!" if s.what == "box" else "I can't see any %s here." % s.what).replace("%s", s.what))
			if pip.flying: act.to = to; act.r = r + 1.9 if r > 0 else 0.5; return   # straight there
			if act.get("it") and _high(act.it): return stop_pip("That one is too high to drive to. Try up 3 first." if lang == words else "That one is too high to drive to. Try up(3) first.")
			if pip.pos.y > ground(pip.pos.x, pip.pos.z) + 1.5: return stop_pip("I have to fly to get down from here.")
			act.to = to; act.r = r + 1.9 if r > 0 else 1.2; act.path = route(to, r)
		"up", "down", "land":
			if not M.has("wings"): return stop_pip("I don't have my wings on this mission.")
			if s.op == "up": pip.flying = true
			act.y = pip.pos.y + s.get("n", 99) * STEP * (1 if s.op == "up" else -1)
		"go", "back": act.left = s.n * STEP if not s.has("left") else s.left
		"left", "right": act.a = pip.yaw + (PI / 2 if s.op == "left" else -PI / 2)
		"grab":
			var e = "" if pip.hold else take(pip)
			if e: bubble_say(e, 1.5)
		"drop": if pip.hold: put(pip)
		"bubble": blow(pip)
		"charge":
			act.ok = check("charger") if place("charger") else false
			if not act.ok: bubble_say("I have to be at the charger first.", 2)
		"say": bubble_say(s.text, 2.2)
		"oops": stop_pip(s.text)
func _steer(dt, to, speed):   # drive toward a point; true when there
	var d = Vector2(to.x - pip.pos.x, to.z - pip.pos.z)
	if d.length() < 0.35: return true
	var w = atan2(d.x, d.y); var off = angle_difference(pip.yaw, w)
	pip.yaw = rotate_toward(pip.yaw, w, dt * 5.0)
	if abs(off) < 0.9: move(pip, Vector2(sin(pip.yaw), cos(pip.yaw)) * speed * cos(off), dt)
	return false
func _program(dt):
	cool -= dt
	if pip.dizzy > 0: return
	var from = pip.pos; act = threads[0].act
	if not lang.in_when() and cool <= 0:
		for w in lang.whens:
			if running and lang.truth(w):
				var back = act if act != null and act.op in ["goto", "go", "back", "wait"] else null
				if act != null and back == null: break
				lang.interrupt(w, back); act = null; cool = 0.6
				break
	threads[0].act = act
	for h in threads.duplicate():   # a Go program can have more than one thing going on at once
		if not running: return
		var was = line; act = h.act; _advance(dt, h)
		if running: h.act = act
		if running and h != threads[0]: line = was
	if M.has("power"):
		pip.power -= flat(from, pip.pos) * M.power
		if pip.power <= 0: pip.power = 0.0; stop_pip("Out of power! Let me rest in the sun."); sfx.play("oops")
func _advance(dt, h):
	if act == null:
		var s = lang.next(h.th)
		if s.op == "spawn": threads.append({"th":s.thread,"act":null}); return
		if s.op == "done":
			if h == threads[0]: stop_pip("All done!" if said <= 0 else "")
			else: threads.erase(h)
			return
		_begin(s)
		if not running: return
	var a = act; a.t += dt
	var over = false
	match a.op:
		"goto":
			if a.get("it") and (a.it.by != null or not a.it in items): _begin({"op":"goto","what":a.what,"line":a.line}); return
			if flat(pip.pos, a.to) < a.r and (a.path.size() < 3 or a.what in ["me","bug"]): over = true
			elif a.path.is_empty(): over = _steer(dt, a.to, 5.5 if pip.flying else 4.0) or a.t > (14 if pip.flying else 6)
			elif _steer(dt, a.path[0], 4.0): a.path.pop_front()
			var was = a.get("was", Vector3.ZERO); a.stuck = a.stuck + dt if was.distance_to(pip.pos) < 0.004 else 0.0; a.was = pip.pos
			if a.stuck > 2.5: return stop_pip("I am stuck! Can you help?")
		"go", "back":
			var s = 1 if a.op == "go" else -1; var p0 = pip.pos
			move(pip, Vector2(sin(pip.yaw), cos(pip.yaw)) * min(4.0, max(a.left, 0.001) / dt) * s, dt)
			var d = flat(p0, pip.pos); a.left -= max(d, dt * 0.6); over = a.left <= 0
		"left", "right":
			pip.yaw = rotate_toward(pip.yaw, a.a, dt * 4.0); over = abs(angle_difference(pip.yaw, a.a)) < 0.01
			if over: pip.yaw = a.a
		"up": pip.pos.y = move_toward(pip.pos.y, min(a.y, 34.0), dt * 3.5); over = pip.pos.y >= min(a.y, 34.0) - 0.01
		"down", "land":
			var f = pip_floor(); var low = f if f > 0.2 else 1.2
			pip.pos.y = move_toward(pip.pos.y, max(a.y, low), dt * 3.5); over = pip.pos.y <= max(a.y, low) + 0.01
			if over and f > 0.2 and pip.pos.y <= f + 0.02: pip.flying = false
			elif over and a.op == "land" and pip.flying: bubble_say("I can't land here!", 2)
		"wait": over = a.t > a.n
		"charge": pip.power = min(100.0, pip.power + dt * 40) if a.ok else pip.power; over = not a.ok or pip.power >= 100
		"say": over = a.t > 1.6
		"tick": over = true
		_: over = a.t > 0.4
	if over: act = null

# ---------- moving ----------
func pip_floor():   # what Pip would land on. Thin things like trees don't count
	var h = ground(pip.pos.x, pip.pos.z)
	for s in solids: if s.r >= 1.2 and s.top > h and s.top <= pip.pos.y + 0.45 and flat(pip.pos, Vector3(s.x, 0, s.z)) < s.r: h = s.top
	return h
func _wings(dt):
	if who == pip and inp.jet and not running: pip.flying = true; pip.pos.y = min(pip.pos.y + dt * 4.0, 34.0)
	elif pip.flying and not running: pip.pos.y -= dt * 2.2   # nobody is steering, so sink gently
	var f = pip_floor()
	if not pip.flying: pip.pos.y = max(f, pip.pos.y - dt * 9) if f > 0.2 else pip.pos.y - dt * 9
	elif not running and f > 0.2 and pip.pos.y <= f: pip.flying = false; pip.pos.y = f
	if pip.pos.y < -0.6:
		burst(Vector3(pip.pos.x, 0.2, pip.pos.z), "dff6ff", 22); sfx.play("oops"); stop_pip("Splash! Back to the start to dry off.")
		if pip.hold: var it = pip.hold; it.by = null; pip.hold = null; it.pos = it.home; it.node.position = it.home
		pip.pos = Vector3(M.pip[0], ground(M.pip[0], M.pip[1]), M.pip[1]); pip.flying = false
	if M.has("heat"):
		pip.heat = clamp(pip.heat + dt * (M.heat if pip.flying else -14.0), 0, 100)
		if pip.heat >= 100 and pip.flying: pip.flying = false; stop_pip("My wings got too hot!"); sfx.play("oops"); burst(pip.pos, "ffb04a", 16)
func move(a, v, dt):
	var x = a.pos.x + v.x * dt; var z = a.pos.z + v.y * dt
	var rad = 0.35 if a.kind == "me" else 0.6
	for s in solids:
		if a.pos.y >= s.top - 0.45 or a.pos.y + 1.6 < s.bottom: continue
		var d = Vector2(x - s.x, z - s.z)
		if d.length() < s.r + rad:
			d = d.normalized() if d.length() > 0.01 else Vector2(1, 0)
			x = s.x + d.x * (s.r + rad); z = s.z + d.y * (s.r + rad)
	if a.kind == "pip" and ground(x, z) < 0.22 and not pip.get("flying", false): return
	if Vector2(x, z).length() > 48: return
	a.speed = v.length()
	a.pos.x = x; a.pos.z = z
func blow(a):
	sfx.play("pop"); var b = near_bug(a, 7.0)
	if b: sfx.play("giggle", -6)
	for i in range(6): burst(a.pos + Vector3(sin(a.yaw), 1.0, cos(a.yaw)), "c8f6ff", 1, 0.5)
	if b: a.yaw = atan2(b.pos.x - a.pos.x, b.pos.z - a.pos.z) if a.kind == "me" else a.yaw; b.up = 0.0; Look.add(b.node, Look.ball(0.95), Look.mat(Color(0.75, 0.96, 1, 0.35), 0.2, 0.05), Vector3(0, 0.5, 0))
	return b
func burst(p, col, n, sp = 1.0):
	for i in range(n):
		var q = Look.add(world, Look.box(0.1, 0.1, 0.1), Look.mat(col, 0.8), p)
		bits.append({"n":q,"v":Vector3(randf_range(-3, 3), randf_range(2, 6), randf_range(-3, 3)) * sp,"t":0.9})
func _show(a, dt):
	var n = a.node; n.position = a.pos; n.rotation.y = a.yaw
	var b = n.get_node("body"); a.walk += a.speed * dt * 2.4
	if a.kind == "me":
		var run = clamp(a.speed / 5.0, 0, 1)
		for s in [-1, 1]:
			var ph = sin(a.walk) * s * run; var leg = b.get_node("leg%d" % s); var arm = b.get_node("arm%d" % s)
			leg.rotation.x = -ph * 0.62 - run * 0.1 if not a.air else -0.25 - 0.15 * s; leg.get_node("knee").rotation.x = max(0.0, cos(a.walk) * s) * run * 1.0 + 0.06 if not a.air else 0.6
			arm.rotation.x = -0.75 if a.hold else (ph * 0.5 if not a.air else -0.3); arm.get_node("elbow").rotation.x = -0.65 if a.hold else -0.2 - run * 0.5
			arm.rotation.z = 0.08 * s if not a.air else 0.35 * s
			b.get_node("flame%d" % s).visible = a.get("jet", false); b.get_node("flame%d" % s).scale.y = randf_range(0.7, 1.3)
		b.position.y = abs(cos(a.walk)) * 0.035 * run + sin(clock * 1.6) * 0.004; b.rotation.x = clamp(a.speed * 0.02, 0, 0.12)
	else:
		b.position.y = sin(clock * 22) * 0.006 * clamp(a.speed, 0, 1)
		var h = b.get_node("head"); h.rotation.x = 0.0 if a.on else 0.45; h.rotation.y = sin(clock * 0.7) * 0.3 if a.on and a.speed < 0.1 else 0.0
		for s in [-1, 1]: h.get_node("eye%d" % s).visible = a.on
		var up = a.get("flying", false); b.rotation.x = move_toward(b.rotation.x, clamp(a.speed * 0.03, 0, 0.16) if up else 0.0, dt * 0.8)
		if M.has("wings"):
			for s in [-1, 1]: var fl = b.get_node("wings/flame%d" % s); fl.visible = up; fl.scale.y = randf_range(0.75, 1.25)
			if up: b.position.y += sin(clock * 3) * 0.05
	b.rotation.z = sin(clock * 14) * 0.2 if a.dizzy > 0 else 0.0
	if a.hold:
		a.hold.pos = a.pos + Vector3(sin(a.yaw), 0, cos(a.yaw)) * (0.55 if a.kind == "me" else 1.0) + Vector3(0, 0.88 if a.kind == "me" else 0.42, 0)
		a.hold.node.position = a.hold.pos; a.hold.node.rotation.y = a.yaw
	a.speed = 0.0 if a.kind == "pip" else a.speed
func bump(a, b):
	a.dizzy = 1.1; b.flee = 3.0; sfx.play("honk"); burst(a.pos + Vector3(0, 1.4, 0), "ffd34d", 8)
	let_go(a, 1.4)
	if a.kind == "pip": bubble_say("Hey! That silly bug honked at me.", 2)
	else: say("Honk! A silly bug bumped you. Press F to blow a bubble.")

func sim(dt):
	clock += dt
	if flying >= 0: return _fly(dt)
	me.dizzy -= dt
	if pip: pip.dizzy -= dt
	# the one you are driving
	var v = inp.move.limit_length(1.0); var d = Vector2(0, 0)
	if v.length() > 0.1 and who.dizzy <= 0:
		var f = Vector2(sin(yaw), cos(yaw)); var r = Vector2(-f.y, f.x)
		d = (f * v.y + r * v.x); var w = atan2(d.x, d.y)
		who.yaw = lerp_angle(who.yaw, w, 1 - exp(-dt * 12))
		yaw += sin(angle_difference(yaw, w)) * dt * 1.7 * v.length()
		if who.kind == "pip" and running: stop_pip("OK, you drive!")
		move(who, d * (6.2 if who.kind == "me" else 4.6), dt)
		if who.kind == "me" and not me.air and int(me.walk / PI) != int((me.walk + me.speed * dt * 2.4) / PI): sfx.play("step", -20)
	elif who.kind == "me": me.speed = 0.0
	if who.kind != "me": me.speed = 0.0
	# jet pack and falling
	var jet = inp.jet and who.kind == "me" and fuel > 0 and me.dizzy <= 0
	if jet and not me.air: me.vy = 4.5
	me.jet = jet; sfx.thrust(jet or (pip and pip.flying))
	if jet and randf() < dt * 22: bits.append({"n":Look.add(world, puff_mesh, Look.mat(Color(0.86, 0.83, 0.78, 0.5), 0.1), me.pos + Vector3(-sin(me.yaw) * 0.5, 0.1, -cos(me.yaw) * 0.5), Vector3.ZERO, Vector3.ONE * 0.3), "v":Vector3(randf_range(-0.5, 0.5), -2.5, randf_range(-0.5, 0.5)), "t":0.45})
	if jet: me.vy = min(me.vy + 27.0 * dt, 4.6); fuel -= dt * 0.55
	me.vy = max(me.vy - pal.g * dt, -5.0 if inp.jet else -14.0)
	var fl = floor_at(me.pos.x, me.pos.z, me.pos.y)
	for s in solids:   # bonk your helmet under a sky island
		if s.bottom > 0 and me.vy > 0 and Vector2(me.pos.x - s.x, me.pos.z - s.z).length() < s.r and me.pos.y + 1.8 < s.bottom and me.pos.y + 1.8 + me.vy * dt > s.bottom: me.vy = 0
	me.pos.y += me.vy * dt
	if me.pos.y <= fl or (not me.air and me.vy <= 0 and me.pos.y - fl < 0.4):
		me.pos.y = fl; me.vy = 0; me.air = false; fuel = min(1.0, fuel + dt * 1.2)
	else: me.air = true
	if me.pos.y < -0.75:
		burst(Vector3(me.pos.x, 0.2, me.pos.z), "dff6ff", 26); sfx.play("oops"); say("Splash! Back to the ship to dry off.")
		if me.hold: me.hold.pos = me.hold.home; me.hold.by = null; me.hold.node.position = me.hold.home; me.hold = null
		me.pos = Vector3(3.5, ground(3.5, 5.5), 5.5); me.vy = 0
	if pip:
		if running: _program(dt)
		elif M.has("power") and pip.power < 35: pip.power += dt * 8
		for i in lamps.size():   # only the next lamp in line lights up
			var l = lamps[i]; var turn = not l.lit and (i == 0 or lamps[i - 1].lit)
			l.node.get_node("next").visible = turn and fmod(clock, 0.8) < 0.5
			var hit = flat(pip.pos, l.pos) < 1.3 and abs(pip.pos.y - l.pos.y) < 1.1 if l.has("ring") else flat(pip.pos, l.pos) < 0.9
			if (running or M.get("manual")) and turn and hit: l.lit = true; l.node.get_node("on").visible = true; sfx.play("grab"); burst(l.pos + Vector3(0, 0.6, 0), "ffd34d", 10); goals_check()
		if M.has("wings"): _wings(dt)
		else: pip.pos.y = ground(pip.pos.x, pip.pos.z)
		said -= dt
		if said <= 0: pip.label.text = "" if pip.on else "z z z"
		_show(pip, dt)
	_show(me, dt)
	_bugs(dt)
	for p in places:
		if p.queue > 0:
			p.t += dt; p.node.scale = Vector3.ONE * (1 + sin(clock * 20) * 0.012)
			if p.t > 2.5:
				p.t = 0.0; p.queue -= 1; p.node.scale = Vector3.ONE; p.out += 1
				var a = 0.2 + p.out * 0.7; var q = p.pos + Vector3(sin(a), 0, cos(a)) * 3.3
				_item("metal", Vector3(q.x, ground(q.x, q.z), q.z)); burst(q + Vector3(0, 0.6, 0), "ff9a3a", 12); sfx.play("grab")
		if p.name == "radar":
			p.built = move_toward(p.built, float(p.got.get("metal", 0)) / p.want.metal, dt * 0.5); p.node.get_node("build").scale.y = max(0.02, p.built)
	for it in items:
		if it.by == null: it.node.rotation.y += dt * 0.8
	for q in bits:
		q.t -= dt; q.v.y -= 9 * dt; q.n.position += q.v * dt; q.n.scale = Vector3.ONE * max(0.01, q.t)
		if q.t <= 0: q.n.queue_free()
	bits = bits.filter(func(q): return q.t > 0)
	guide -= dt; idle += dt
	aim = hint_target() if guided() else null
	_radar(dt)
	mark.visible = aim != null; arrow.visible = aim != null and flat(aim, who.pos) > 4
	if aim != null:
		mark.position = aim + Vector3(0, 0.25 + sin(clock * 4) * 0.2, 0); mark.rotation.y = clock * 2; mark.rotation.x = 0
		arrow.position = who.pos; arrow.rotation.y = atan2(aim.x - who.pos.x, aim.z - who.pos.z)
func _bugs(dt):
	for b in bugs:
		b.t -= dt; b.flee -= dt
		if b.up >= 0:
			b.up += dt; b.pos.y += dt * (0.6 + b.up * 1.6); b.node.position = b.pos; b.node.rotation.y += dt * 2; _silly(b, 3.0); b.node.get_node("body").rotation = Vector3(sin(clock * 2) * 0.5, 0, sin(clock * 1.7) * 0.6)
			if b.up > 3.5: b.node.queue_free()
			continue
		var tgt = null
		for a in [me, pip]:
			if a and a.hold and b.flee <= 0 and flat(a.pos, b.pos) < 6.5 and abs(a.pos.y - b.pos.y) < 1.5: tgt = a
		var sp = 1.0
		if tgt:
			b.dir = atan2(tgt.pos.x - b.pos.x, tgt.pos.z - b.pos.z); sp = 3.3
			if flat(tgt.pos, b.pos) < 1.2: bump(tgt, b); b.dir += PI
		elif b.flee > 0: sp = 3.0
		elif b.t <= 0:
			b.t = randf_range(1, 3); b.dir = randf() * TAU
			if Vector2(b.pos.x, b.pos.z).distance_to(b.home) > 4: b.dir = atan2(b.home.x - b.pos.x, b.home.y - b.pos.z)
		var x = b.pos.x + sin(b.dir) * sp * dt; var z = b.pos.z + cos(b.dir) * sp * dt; var ok = ground(x, z) > 0.4
		for s in solids:
			if s.bottom < 1 and Vector2(x - s.x, z - s.z).length() < s.r + 0.5: ok = false
		if ok: b.pos = Vector3(x, ground(x, z), z)
		else: b.dir += 1.3
		b.node.position = b.pos; b.node.rotation.y = lerp_angle(b.node.rotation.y, b.dir, dt * 8); _silly(b, sp)
	bugs = bugs.filter(func(b): return b.up < 3.5)

func _silly(b, sp):   # waddle, flap the legs and roll the googly eyes
	var t = clock * (3.5 + sp * 3.0) + b.home.x; var n = b.node.get_node("body")
	n.position.y = abs(sin(t)) * (0.05 + sp * 0.03); n.rotation = Vector3(0, 0, sin(t) * 0.13)
	for s in [-1, 1]:
		for i in range(3): n.get_node("leg%d_%d" % [s, i]).rotation = Vector3(sin(t + i * 2.1 + s) * 0.45, 0, max(0.0, cos(t + i * 2.1 + s)) * 0.35 * s)
		n.get_node("eye%d" % s).get_node("pupil").rotation = Vector3(sin(t * 0.7 + s) * 0.35, cos(t * 0.5 + s * 1.3) * 0.45, 0)

func lift_off():
	flying = 0.0; stop_pip(); who = me; me.node.visible = false; mark.visible = false; arrow.visible = false; sfx.play("wake")
	if pip: pip.node.visible = false
	for q in bits: q.n.queue_free()
	bits = []
	# a camera on the ground that watches the ship go up
	var a = yaw; var best = a; var bd = -1.0
	for k in range(12):   # pick a clear spot close to where you were looking from
		var t = yaw + [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6][k] * 0.26; var c = Vector2(-sin(t), -cos(t)) * 15.0; var clear = 9.0
		for s in solids: if Vector2(c.x - s.x, c.y - s.z).length() - s.r < clear and s.top > ground(c.x, c.y) + 1.2 and s.r < 2.2: clear = Vector2(c.x - s.x, c.y - s.z).length() - s.r
		if clear > 2.0: best = t; break
		if clear > bd: bd = clear; best = t
	var p = Vector3(-sin(best) * 15, 0, -cos(best) * 15); p.y = max(ground(p.x, p.z), 0.3) + 1.7
	shot = {"from":cam.position, "to":p, "look":cam.position - cam.basis.z * 8.0}
	if ui: ui.hud(false)
func _rise(): return 1.7 * pow(max(0.0, flying - 1.9), 2.5)   # height only depends on time, so it is smooth on any computer
func _fly(dt):
	flying += dt
	var h = place("ship").node.get_node("hull"); var up = _rise(); h.position = Vector3(0, up, 0)
	var burn = clamp((flying - 0.9) / 0.9, 0, 1); var fl = h.get_node("flame"); fl.visible = burn > 0; sfx.thrust(burn > 0)
	var k = max(0.05, burn * (1.0 + 0.1 * sin(flying * 47) + 0.07 * sin(flying * 83))); fl.scale = Vector3(1, k, 1)
	var puffs = 0 if burn <= 0 else (3 if up < 6 else 1)
	for i in puffs:
		var a = randf() * TAU; var low = up < 6; var o = place("ship").pos + (Vector3(cos(a) * 0.8, 0.25, sin(a) * 0.8) if low else Vector3(cos(a) * 0.3, up - 1.5, sin(a) * 0.3))
		var n = Look.add(world, puff_mesh, Look.mat(Color(0.86, 0.83, 0.78, 0.5), 0.1), o); bits.append({"n":n, "v":Vector3(cos(a), 0.12, sin(a)) * randf_range(3, 7) * burn if low else Vector3(cos(a) * 0.6, -3, sin(a) * 0.6), "t":1.5, "s":randf_range(0.7, 1.3)})
	for q in bits:
		q.t -= dt; q.v *= 1.0 - dt * 1.4; q.n.position += q.v * dt; q.n.scale = Vector3.ONE * max(0.01, q.s * (2.2 - q.t) * smoothstep(0.0, 0.7, q.t))
		if q.t <= 0: q.n.queue_free()
	bits = bits.filter(func(q): return q.t > 0)
	if ui: ui.dim(smoothstep(4.9, 5.8, flying))
	if flying > 5.9: _landed()
func _landed():
	sfx.thrust(false); flying = -1.0; playing = false; active = false
	if ui: ui.finished()
func _launch_cam():
	var k = smoothstep(0.0, 1.5, flying); var up = _rise(); var shake = 0.05 * clamp(flying - 0.9, 0, 1) * exp(-up * 0.08)
	cam.position = shot.from.lerp(shot.to, k) + Vector3(sin(flying * 39), sin(flying * 51), 0) * shake
	cam.look_at(shot.look.lerp(place("ship").pos + Vector3(0, 3.4 + up, 0), k)); cam.h_offset = 0; cam.v_offset = 0

# ---------- camera and keys ----------
func _cam(dt, snap = false):
	if flying >= 0: return _launch_cam()
	var p = who.pos; var up = 1.5; var ya = yaw; var pi2 = pitch; var z = zoom
	if not playing: orbit += dt * 0.1; ya = orbit; p = Vector3(0, 1, 0); up = 2.9; pi2 = 0.16; z = 27.0; snap = true   # the camera feed on the menu
	var t = p + Vector3(0, up, 0)
	var c = t + Vector3(-sin(ya) * cos(pi2), sin(pi2), -cos(ya) * cos(pi2)) * z; c.y = max(c.y, ground(c.x, c.z) + 0.8)
	var k = 1.0 if snap else 1 - exp(-dt * 9)
	cam.position = cam.position.lerp(c, k)
	cam.look_at(t if cam.position.distance_to(t) > 0.1 else t + Vector3.FORWARD)
	for n in plants:   # hide plants that block the view
		var ab = Vector2(t.x - cam.position.x, t.z - cam.position.z); var an = Vector2(n.position.x - cam.position.x, n.position.z - cam.position.z)
		var f = clamp(an.dot(ab) / max(ab.length_squared(), 0.01), 0.0, 1.0)
		n.visible = f > 0.8 or an.distance_to(ab * f) > 1.7 * n.scale.x
	var off = ui.feed_offset(z) if ui and not playing else Vector2.ZERO
	cam.h_offset = off.x if not playing else lerp(cam.h_offset, 2.6 if ui and ui.coding else 0.0, k); cam.v_offset = off.y
func _process(dt):
	dt = min(dt, 0.05)
	if not manual: _keys()
	if playing and not (ui and ui.paused): sim(dt)
	elif not playing: clock += dt; _show(me, dt); if pip: _show(pip, dt)
	_cam(dt)
	if ui: ui.tick()
func _k(l):
	for k in l: if Input.is_physical_key_pressed(k): return 1.0
	return 0.0
func _keys():
	inp.move = Vector2.ZERO; inp.jet = false
	if not playing or ui.busy(): return
	inp.move = Vector2(_k([KEY_D, KEY_RIGHT]) - _k([KEY_A, KEY_LEFT]), _k([KEY_W, KEY_UP]) - _k([KEY_S, KEY_DOWN]))
	inp.jet = _k([KEY_SPACE]) > 0
func _unhandled_input(e):
	if not playing: return
	if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_LEFT):
		yaw -= e.relative.x * 0.006; pitch = clamp(pitch + e.relative.y * 0.004, 0.08, 1.2)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = max(5, zoom - 1)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = min(20, zoom + 1)
	if e is InputEventKey and e.pressed and not e.echo and playing and flying < 0 and not ui.busy():
		match e.physical_keycode:
			KEY_E, KEY_ENTER: use()
			KEY_F: if who.kind == "me" and me.dizzy <= 0: blow(me)
			KEY_P: if pip: ui.open_code()
			KEY_TAB: swap()
			KEY_M: ui.big_map(true)
func swap():
	if pip and pip.on: who = pip if who.kind == "me" else me; say(("You are flying Pip. Hold Space to go up. Tab swaps back." if M.has("wings") else "You are driving Pip. Press Tab to swap back.") if who.kind == "pip" else "You are the astronaut again.")
	elif pip: say("Pip is asleep. Find the battery first.")
