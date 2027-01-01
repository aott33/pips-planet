extends RefCounted
# Everything you see is built here: blocky shapes with small pixel textures painted by code.
static var mats = {}
static var texs = {}
static func _h(x, y, s = 0): var v = sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return v - floor(v)
static func _n(x, y, p, s = 0):   # smooth noise that repeats every 64 pixels
	var q = 64.0 / p; var a = x / p; var b = y / p; var i = floor(a); var j = floor(b); var u = smoothstep(0.0, 1.0, a - i); var v = smoothstep(0.0, 1.0, b - j)
	return lerp(lerp(_h(fposmod(i, q), fposmod(j, q), s), _h(fposmod(i + 1, q), fposmod(j, q), s), u), lerp(_h(fposmod(i, q), fposmod(j + 1, q), s), _h(fposmod(i + 1, q), fposmod(j + 1, q), s), u), v)
static func tex(k):
	if texs.has(k): return texs[k]
	var im = Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var g = _h(x, y); var c = 0.8
			var big = _n(x, y, 16, 1) * 0.6 + _n(x, y, 8, 2) * 0.4
			match k:
				"grit": c = 0.72 + big * 0.2 + (g - 0.5) * 0.16 - (0.18 if g > 0.965 else 0.0)
				"rock": c = 0.5 + _n(x * 0.5 if false else x, y * 1.0, 16, 4) * 0.3 + _n(x, y, 4, 5) * 0.2 + (g - 0.5) * 0.14 - (0.22 if abs(_n(x, y, 16, 7) - 0.5) < 0.025 else 0.0)
				"panel":
					var px = x % 32; var py = y % 32
					c = 0.9 - big * 0.13 + (g - 0.5) * 0.05 + (_h(x / 32, y / 32, 3) - 0.5) * 0.1
					if px == 0 or py == 0: c *= 0.5
					elif px == 1 or py == 1: c += 0.07
					elif (px == 4 or px == 28) and (py == 4 or py == 28): c *= 0.62
					if _n(x, 3, 4, 9) > 0.7 and py > 3: c *= 0.86
				"steel": c = 0.74 + _n(x, y, 16, 6) * 0.12 + (_h(3, y) - 0.5) * 0.12 + (g - 0.5) * 0.06 - (0.16 if g > 0.985 else 0.0)
				"cloth": c = 0.84 + _n(x, y, 8, 8) * 0.14 + (0.03 if (x + y) % 2 == 0 else -0.03) - (0.12 if y % 16 == 0 else 0.0)
				"bark": c = 0.55 + _n(x, 1, 4, 3) * 0.3 + (g - 0.5) * 0.2
				"tread": c = 0.38 if y % 8 < 3 else 0.8 + (g - 0.5) * 0.12
				"foil": c = 0.55 + abs(_n(x, y, 8, 2) - _n(x, y, 4, 3)) * 0.9 + (g - 0.5) * 0.1
			var col = Color(c, c, c)
			if k == "hazard": col = Color(0.8, 0.58, 0.12) * (0.85 + big * 0.2) if (x + y) % 32 < 16 else Color(0.11, 0.11, 0.11) * (0.8 + g * 0.4)
			if k == "gas":
				var b = _n(y + sin(x * TAU / 64) * 1.5, 2, 8, 4) * 0.7 + _n(y, 5, 4, 1) * 0.3; col = Color(0.55, 0.42, 0.3).lerp(Color(0.93, 0.86, 0.74), b)
			im.set_pixel(x, y, col)
	im.generate_mipmaps(); texs[k] = ImageTexture.create_from_image(im); return texs[k]
static func mat(c, glow = 0.0, rough = 0.85, metal = 0.0, t = "", s = 1.0):
	var k = "%s|%s|%s|%s|%s|%s" % [c, glow, rough, metal, t, s]
	if mats.has(k): return mats[k]
	var m = StandardMaterial3D.new(); var col = c if c is Color else Color(c)
	m.albedo_color = col; m.roughness = rough; m.metallic = metal; m.metallic_specular = 0.35
	if t != "":
		m.albedo_texture = tex(t); m.uv1_triplanar = true; m.uv1_triplanar_sharpness = 8.0; m.uv1_scale = Vector3.ONE * s; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if glow > 0: m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = glow
	if col.a < 1: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats[k] = m
	return m
static func steel(c = "8d9296", s = 1.0): return mat(c, 0, 0.5, 0.35, "steel", s)
static func panel(c = "d6d4cc", s = 0.8): return mat(c, 0, 0.7, 0.05, "panel", s)
static func dark(): return mat("34373a", 0, 0.8, 0.1, "steel")
static func hazard(s = 1.0): return mat("ffffff", 0, 0.8, 0.0, "hazard", s)
static func add(p, mesh, m, pos = Vector3.ZERO, rot = Vector3.ZERO, scl = Vector3.ONE):
	var i = MeshInstance3D.new(); i.mesh = mesh; i.material_override = m if m is Material else mat(m); i.position = pos; i.rotation = rot; i.scale = scl
	p.add_child(i); return i
static func node(p, pos = Vector3.ZERO, name = ""):
	var n = Node3D.new(); n.position = pos
	if name != "": n.name = name
	p.add_child(n); return n
static func ball(r, seg = 12): var s = SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = seg; s.rings = max(3, seg / 2); return s
static func cyl(r0, r1, h, seg = 8): var s = CylinderMesh.new(); s.bottom_radius = r0; s.top_radius = r1; s.height = h; s.radial_segments = seg; s.rings = 1; return s
static func box(x, y, z): var s = BoxMesh.new(); s.size = Vector3(x, y, z); return s
static func tor(r0, r1): var s = TorusMesh.new(); s.inner_radius = r0; s.outer_radius = r1; s.rings = 24; s.ring_segments = 6; return s
# a box that gets narrower toward the top: the main building block
static func taper(w, d, h, w2, d2): 
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); var v = []
	for q in [[w, d, -h], [w2, d2, h]]:
		for c in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: v.append(Vector3(c[0] * q[0], q[2], c[1] * q[1]) / 2)
	for f in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]:
		for i in [0, 1, 2, 0, 2, 3]: st.add_vertex(v[f[i]])
	st.generate_normals(); return st.commit()
static func facet(mesh, jit = 0.0, sd = 0):
	var a = mesh.get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(0)
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	for i in a[Mesh.ARRAY_INDEX]:
		var v = a[Mesh.ARRAY_VERTEX][i]; st.add_vertex(v * (1.0 + jit * (_h(round(v.x * 50) + round(v.y * 50) * 3, round(v.z * 50), sd) - 0.5)))
	st.generate_normals(); return st.commit()
static func beam(p, a, c, r, m):
	var l = add(p, cyl(r, r, a.distance_to(c), 5), m, (a + c) / 2); l.quaternion = Quaternion(Vector3.UP, (c - a).normalized()); return l

static func hot(c):   # glows the same colour in sun or shade
	if not mats.has("hot" + c): var m = StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var q = Color(c); m.albedo_color = Color(q.r * 1.7, q.g * 1.7, q.b * 1.7); mats["hot" + c] = m
	return mats["hot" + c]
# orange outside, yellow inside, hanging down from the nozzle
static func jetfire(p, r, h):
	for q in [["ff6a14", 1.0, 1.0], ["ffb52e", 0.66, 0.72], ["fff0b0", 0.36, 0.42]]:
		var m = StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(q[0]); m.disable_fog = true; m.cull_mode = BaseMaterial3D.CULL_FRONT if q[1] > 0.4 else BaseMaterial3D.CULL_BACK
		var f = add(p, cyl(0.0, r * q[1], h * q[2], 8), m, Vector3(0, -h * q[2] / 2, 0)); f.cast_shadow = 0; f.sorting_offset = 1.0 - q[1]
	var l = OmniLight3D.new(); l.light_color = Color("ff9a4a"); l.light_energy = 1.6; l.omni_range = h * 4.0; l.position.y = -h * 0.7; p.add_child(l)

static func astronaut(p):
	var n = node(p); var b = node(n, Vector3.ZERO, "body")
	var suit = mat("dad7cd", 0, 0.95, 0, "cloth", 2.2); var grey = mat("7f8384", 0, 0.9, 0, "cloth", 2.2); var red = mat("9c3324", 0, 0.9, 0, "cloth", 2.0); var st = steel("a7abad", 2.0)
	add(b, taper(0.40, 0.27, 0.26, 0.44, 0.29), suit, Vector3(0, 0.98, 0)); add(b, taper(0.45, 0.30, 0.44, 0.54, 0.33), suit, Vector3(0, 1.32, 0))
	add(b, box(0.47, 0.06, 0.32), st, Vector3(0, 1.1, 0)); add(b, cyl(0.19, 0.19, 0.07), st, Vector3(0, 1.56, 0.01))
	add(b, box(0.27, 0.2, 0.1), mat("5d6163", 0, 0.7, 0.2, "panel", 3.0), Vector3(0, 1.33, 0.2)); add(b, box(0.05, 0.04, 0.02), mat("c2452d", 0.5), Vector3(-0.07, 1.38, 0.26)); add(b, box(0.1, 0.05, 0.02), mat("8fb8a8", 0.5), Vector3(0.05, 1.38, 0.26))
	for s in [-1, 1]: add(b, cyl(0.022, 0.022, 0.42, 5), grey, Vector3(0.17 * s, 1.27, 0.17), Vector3(0.2, 0, 0.12 * s))
	add(b, facet(ball(0.215, 10)), mat("e2e0d8", 0, 0.5, 0, "cloth", 1.5), Vector3(0, 1.73, -0.01), Vector3.ZERO, Vector3(1, 1.05, 1.05))
	add(b, facet(ball(0.19, 10)), mat("b07a26", 0.06, 0.12, 0.75), Vector3(0, 1.735, 0.065), Vector3.ZERO, Vector3(0.93, 0.8, 0.98)); add(b, box(0.36, 0.05, 0.2), "dad7cd", Vector3(0, 1.9, 0.09), Vector3(0.25, 0, 0))
	for s in [-1, 1]: add(b, box(0.06, 0.1, 0.12), grey, Vector3(0.22 * s, 1.76, 0)); add(b, box(0.03, 0.05, 0.02), mat("fff1c9", 1.4), Vector3(0.22 * s, 1.79, 0.07))
	add(b, box(0.5, 0.66, 0.24), panel("cfcdc4", 1.8), Vector3(0, 1.33, -0.29)); add(b, box(0.42, 0.1, 0.2), grey, Vector3(0, 1.71, -0.28)); add(b, box(0.3, 0.08, 0.02), red, Vector3(0, 1.5, -0.42)); add(b, cyl(0.008, 0.008, 0.4, 4), dark(), Vector3(0.18, 1.92, -0.32))
	for s in [-1, 1]:
		add(b, cyl(0.1, 0.06, 0.16), dark(), Vector3(0.15 * s, 0.92, -0.3)); var f = node(b, Vector3(0.15 * s, 0.85, -0.33), "flame%d" % s); f.rotation.x = 0.22; f.visible = false; jetfire(f, 0.1, 0.85)
		var arm = node(b, Vector3(0.33 * s, 1.48, 0), "arm%d" % s); add(arm, box(0.17, 0.19, 0.2), suit); add(arm, taper(0.13, 0.14, 0.3, 0.16, 0.17), suit, Vector3(0.01 * s, -0.18, 0)); add(arm, box(0.165, 0.045, 0.175), red, Vector3(0.01 * s, -0.16, 0))
		var el = node(arm, Vector3(0.015 * s, -0.34, 0), "elbow"); add(el, box(0.13, 0.1, 0.14), grey); add(el, taper(0.11, 0.12, 0.26, 0.13, 0.14), suit, Vector3(0, -0.15, 0)); add(el, box(0.13, 0.035, 0.14), st, Vector3(0, -0.28, 0)); add(el, box(0.1, 0.16, 0.13), grey, Vector3(0, -0.37, 0.01))
		var leg = node(b, Vector3(0.12 * s, 0.9, 0), "leg%d" % s); add(leg, taper(0.17, 0.19, 0.42, 0.21, 0.24), suit, Vector3(0, -0.2, 0)); add(leg, box(0.2, 0.045, 0.23), red, Vector3(0, -0.16, 0))
		var kn = node(leg, Vector3(0, -0.42, 0), "knee"); add(kn, box(0.18, 0.13, 0.2), grey); add(kn, taper(0.16, 0.18, 0.32, 0.18, 0.2), suit, Vector3(0, -0.18, 0)); add(kn, box(0.18, 0.14, 0.33), grey, Vector3(0, -0.4, 0.05)); add(kn, box(0.19, 0.04, 0.35), dark(), Vector3(0, -0.46, 0.05))
	return n

static func robot(p):
	var n = node(p); var b = node(n, Vector3.ZERO, "body"); var st = steel("7d8285", 1.6); var pa = panel("cbc7bb", 1.5); var orange = mat("b0602a", 0, 0.75, 0.1, "steel", 1.4)
	for s in [-1, 1]:
		var tr = mat("2c2d2e", 0, 0.95, 0, "tread", 1.6)
		add(b, box(0.26, 0.4, 0.92), tr, Vector3(0.5 * s, 0.27, 0))
		for z in [-1, 1]: add(b, cyl(0.2, 0.2, 0.26, 8), tr, Vector3(0.5 * s, 0.27, 0.46 * z), Vector3(0, 0, PI / 2))
		for z in [-0.42, -0.14, 0.14, 0.42]: add(b, cyl(0.11, 0.11, 0.29, 8), st, Vector3(0.5 * s, 0.22, z), Vector3(0, 0, PI / 2))
		add(b, box(0.3, 0.035, 1.2), orange, Vector3(0.5 * s, 0.51, 0)); add(b, box(0.05, 0.05, 0.03), mat("d8452c", 0.9), Vector3(0.5 * s, 0.56, -0.58))
	add(b, box(0.72, 0.24, 1.06), dark(), Vector3(0, 0.42, 0)); add(b, box(0.68, 0.3, 0.72), pa, Vector3(0, 0.68, -0.12)); add(b, box(0.7, 0.07, 0.74), orange, Vector3(0, 0.79, -0.12)); add(b, box(0.72, 0.12, 0.03), hazard(2.0), Vector3(0, 0.5, 0.55))
	add(b, box(0.46, 0.26, 0.2), mat("4b4f45", 0, 0.8, 0.1, "panel", 2.0), Vector3(0, 0.7, -0.56)); add(b, cyl(0.012, 0.004, 1.1, 4), dark(), Vector3(-0.28, 1.35, -0.4)); add(b, box(0.08, 0.14, 0.08), "b8862c", Vector3(0.28, 0.9, -0.4))
	add(b, cyl(0.09, 0.07, 0.42, 8), st, Vector3(0, 1.0, -0.05)); add(b, box(0.16, 0.08, 0.16), dark(), Vector3(0, 1.2, -0.05))
	var w = node(b, Vector3(0, 0.84, -0.3), "wings"); w.visible = false
	for s in [-1, 1]:
		add(w, taper(1.5, 0.75, 0.07, 1.42, 0.68), pa, Vector3(1.05 * s, 0, 0), Vector3(0, 0.16 * s, 0.1 * s)); add(w, box(0.34, 0.08, 0.72), orange, Vector3(1.78 * s, 0.07 * 1, 0.1), Vector3(0, 0.16 * s, 0.1 * s)); add(w, box(0.05, 0.42, 0.42), orange, Vector3(1.9 * s, 0.24, -0.1))
		add(w, cyl(0.15, 0.2, 0.4), dark(), Vector3(0.95 * s, -0.14, 0.0)); add(w, cyl(0.21, 0.21, 0.08), st, Vector3(0.95 * s, 0.05, 0.0)); var fl = node(w, Vector3(0.95 * s, -0.32, 0.0), "flame%d" % s); fl.visible = false; jetfire(fl, 0.13, 0.8)
	var h = node(b, Vector3(0, 1.24, -0.03), "head"); add(h, box(0.56, 0.27, 0.32), pa, Vector3(0, 0.14, 0)); add(h, box(0.5, 0.2, 0.04), mat("17191a", 0, 0.4), Vector3(0, 0.14, 0.17)); add(h, box(0.6, 0.035, 0.44), orange, Vector3(0, 0.3, 0.04))
	for s in [-1, 1]:
		add(h, cyl(0.085, 0.085, 0.1, 10), st, Vector3(0.13 * s, 0.14, 0.21), Vector3(PI / 2, 0, 0)); add(h, cyl(0.06, 0.06, 0.02, 10), mat("8ed3d8", 1.5), Vector3(0.13 * s, 0.14, 0.265), Vector3(PI / 2, 0, 0)).name = "eye%d" % s
	for s in [-1, 1]:
		beam(b, Vector3(0.2 * s, 0.62, 0.4), Vector3(0.22 * s, 0.86, 0.72), 0.04, st); beam(b, Vector3(0.22 * s, 0.86, 0.72), Vector3(0.24 * s, 0.6, 0.98), 0.035, st); add(b, box(0.05, 0.2, 0.18), dark(), Vector3(0.24 * s, 0.55, 1.0)); add(b, box(0.09, 0.09, 0.09), orange, Vector3(0.22 * s, 0.86, 0.72))
	return n

static func item(p, kind):
	var n = node(p)
	match kind:
		"ember":   # a lump of glowing coal: bright inside, black crust on top
			var g = node(n); g.scale = Vector3.ONE * 0.74
			add(g, facet(ball(0.33, 8), 0.3, 4), hot("f2500f"), Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1.08, 0.92, 1)); add(g, facet(ball(0.2, 7), 0.3, 2), hot("ff8a1e"), Vector3(0.08, 0.42, 0.14))
			for q in [[0.2, 0.46, -0.14, 0.17], [-0.2, 0.44, 0.08, 0.16], [0.0, 0.58, -0.06, 0.14], [-0.12, 0.24, -0.26, 0.19], [0.27, 0.16, 0.12, 0.15], [-0.25, 0.13, 0.16, 0.14]]: add(g, facet(ball(q[3], 6), 0.45, int(q[0] * 90)), mat("2b2320", 0, 0.95, 0, "rock", 2.4), Vector3(q[0], q[1], q[2]))
			var l = OmniLight3D.new(); l.light_color = Color("ff7a2a"); l.light_energy = 0.7; l.omni_range = 2.2; l.position.y = 0.7; n.add_child(l)
		"ore": add(n, facet(ball(0.38, 8), 0.45, 5), mat("6e4530", 0, 0.95, 0, "rock", 1.6), Vector3(0, 0.26, 0), Vector3.ZERO, Vector3(1.1, 0.85, 1)); for q in [[0.2, 0.42, 0.18], [-0.2, 0.36, 0.22], [0.02, 0.5, -0.16]]: add(n, facet(ball(0.12, 5), 0.3), mat("c9a35a", 0.12, 0.3, 0.7), Vector3(q[0], q[1], q[2]))
		"box": add(n, box(0.66, 0.56, 0.66), panel("8c7a4a", 1.6), Vector3(0, 0.29, 0)); for s in [-1, 1]: add(n, box(0.1, 0.6, 0.7), steel("5f6265", 2.0), Vector3(0.22 * s, 0.3, 0)); add(n, box(0.06, 0.24, 0.02), mat("ffd34d", 0.8), Vector3(0.0, 0.34, 0.345)); add(n, box(0.16, 0.06, 0.02), mat("ffd34d", 0.8), Vector3(0.0, 0.44, 0.345)); add(n, box(0.06, 0.06, 0.02), mat("ffd34d", 0.8), Vector3(0.0, 0.16, 0.345))
		"metal": for i in range(3): add(n, taper(0.66, 0.2, 0.14, 0.58, 0.14), steel("b9c0c4", 1.5), Vector3(0, 0.08 + (0.15 if i == 2 else 0.0), [-0.12, 0.12, 0.0][i]))
		"battery": add(n, box(0.5, 0.42, 0.3), mat("3d4238", 0, 0.8, 0.1, "panel", 2.0), Vector3(0, 0.23, 0)); add(n, box(0.52, 0.1, 0.32), hazard(2.2), Vector3(0, 0.3, 0)); add(n, box(0.12, 0.06, 0.02), mat("7fd08a", 1.2), Vector3(0, 0.16, 0.155)); for s in [-1, 1]: add(n, cyl(0.04, 0.04, 0.1, 6), steel("c08a3e"), Vector3(0.14 * s, 0.48, 0))
		"part":
			var a = node(n, Vector3(0, 0.36, 0)); a.rotation.x = PI / 2; add(a, cyl(0.33, 0.33, 0.12, 10), steel("8d9296", 1.6)); add(a, cyl(0.14, 0.14, 0.36, 8), steel("b0602a", 1.6)); add(a, cyl(0.24, 0.24, 0.16, 10), dark())
			for i in range(8): add(a, box(0.11, 0.12, 0.12), steel("8d9296", 1.6), Vector3(cos(i * PI / 4) * 0.36, 0, sin(i * PI / 4) * 0.36), Vector3(0, -i * PI / 4, 0))
	return n

static func ship(p):
	var n = node(p); var b = node(n, Vector3.ZERO, "hull"); var st = steel("8d9296"); var pa = panel("d3d1c8", 0.55); var foil = mat("a8762c", 0, 0.45, 0.45, "foil", 0.7)
	var prof = [[1.7, 1.75, 1.0, 1.0, foil], [1.45, 1.55, 2.0, 0.3, dark()], [1.55, 1.5, 2.3, 2.1, pa], [1.5, 1.05, 4.4, 1.2, pa], [1.05, 0.8, 5.6, 0.25, dark()], [0.75, 0.45, 5.85, 0.7, mat("9c3324", 0, 0.8, 0.05, "panel", 0.8)]]
	for q in prof: add(b, facet(cyl(q[0], q[1], q[3], 8)), q[4], Vector3(0, q[2] + q[3] / 2, 0), Vector3(0, PI / 8, 0))
	add(b, box(1.0, 1.35, 0.12), mat("5d6163", 0, 0.7, 0.2, "panel", 0.9), Vector3(0, 3.05, 1.42)); add(b, box(1.16, 0.12, 0.14), hazard(0.8), Vector3(0, 3.8, 1.42)); add(b, box(0.3, 0.3, 0.05), mat("1b2224", 0, 0.15, 0.4), Vector3(0, 3.3, 1.49)); add(b, box(1.2, 0.08, 0.6), st, Vector3(0, 2.32, 1.7))
	for s in [-1, 1]:
		add(b, box(0.05, 2.3, 0.07), st, Vector3(0.24 * s, 1.2, 2.02), Vector3(-0.08, 0, 0)); add(b, taper(0.5, 0.06, 0.5, 0.36, 0.06), mat("1b2224", 0, 0.12, 0.5), Vector3(0.38 * s, 4.9, 1.24), Vector3(-0.36, 0.12 * s, 0)); add(b, box(0.06, 1.7, 0.04), mat("9c3324", 0, 0.8), Vector3(0.62 * s, 3.3, 1.405))
		add(b, box(0.3, 0.3, 0.3), dark(), Vector3(1.55 * s, 4.1, 0)); for z in [-1, 1]: add(b, cyl(0.1, 0.04, 0.2, 6), st, Vector3(1.55 * s, 4.1, 0.22 * z), Vector3(-PI / 2 * z, 0, 0))
	for i in range(7): add(b, box(0.48, 0.04, 0.05), st, Vector3(0, 0.3 + i * 0.32, 2.11 - i * 0.026))
	for i in range(4):
		var l = node(b); l.rotation.y = i * PI / 2 + PI / 4; beam(l, Vector3(0, 1.9, 1.5), Vector3(0, 0.15, 2.9), 0.09, st); beam(l, Vector3(0.6, 1.1, 1.4), Vector3(0, 0.45, 2.65), 0.05, st); beam(l, Vector3(-0.6, 1.1, 1.4), Vector3(0, 0.45, 2.65), 0.05, st); add(l, cyl(0.42, 0.34, 0.14, 8), foil, Vector3(0, 0.1, 2.9))
	add(b, cyl(0.75, 0.35, 0.65, 10), dark(), Vector3(0, 0.75, 0)); beam(b, Vector3(0.3, 6.5, 0), Vector3(0.3, 7.5, 0), 0.02, dark()); add(b, facet(cyl(0.05, 0.4, 0.2, 8)), panel(), Vector3(-0.35, 6.75, 0), Vector3(0.6, 0, 0.5))
	var fl = node(b, Vector3(0, 0.6, 0), "flame"); fl.visible = false; jetfire(fl, 0.6, 3.2)
	add(n, cyl(3.9, 4.1, 0.14, 8), mat("77736b", 0, 0.95, 0, "grit", 0.4), Vector3(0, 0.0, 0), Vector3(0, PI / 8, 0))
	for i in range(8): add(n, box(0.9, 0.05, 0.22), hazard(1.0), Vector3(sin(i * PI / 4) * 3.45, 0.07, cos(i * PI / 4) * 3.45), Vector3(0, i * PI / 4, 0)); add(n, box(0.14, 0.22, 0.14), mat("e8a04a", 1.1), Vector3(sin(i * PI / 4 + 0.39) * 3.75, 0.1, cos(i * PI / 4 + 0.39) * 3.75))
	return n
static func smelter(p):
	var n = node(p); var st = steel("6f7376", 0.9); var rust = mat("7a4a30", 0, 0.9, 0.15, "steel", 0.7)
	add(n, box(3.4, 0.24, 3.4), mat("77736b", 0, 0.95, 0, "grit", 0.5), Vector3(0, 0.08, 0)); add(n, box(3.42, 0.06, 0.2), hazard(0.8), Vector3(0, 0.2, 1.6))
	add(n, facet(cyl(1.15, 1.0, 1.9, 8)), rust, Vector3(0, 1.1, 0)); add(n, facet(cyl(0.85, 1.25, 0.8, 8)), st, Vector3(0, 2.4, 0)); add(n, cyl(1.05, 1.05, 0.06, 8), mat("ff7a2e", 1.6), Vector3(0, 2.68, 0)); for y in [0.6, 1.6]: add(n, cyl(1.18, 1.18, 0.12, 8), st, Vector3(0, y, 0))
	add(n, box(1.0, 0.8, 0.7), dark(), Vector3(0, 0.6, 1.1)); add(n, box(0.6, 0.35, 0.05), mat("ff8a3a", 1.5), Vector3(0, 0.6, 1.46)); add(n, box(1.05, 0.1, 0.75), hazard(1.2), Vector3(0, 1.02, 1.1))
	add(n, cyl(0.26, 0.2, 3.4, 8), st, Vector3(-1.2, 1.9, -0.8)); add(n, cyl(0.28, 0.28, 0.2, 8), mat("9c3324", 0, 0.8), Vector3(-1.2, 3.4, -0.8)); beam(n, Vector3(-1.2, 2.2, -0.8), Vector3(-0.4, 2.2, -0.3), 0.14, st); add(n, box(0.5, 0.9, 0.35), panel("8a8d7c", 1.2), Vector3(1.3, 0.65, -1.0)); add(n, box(0.1, 0.06, 0.02), mat("7fd08a", 1.2), Vector3(1.3, 0.9, -0.82))
	return n
static func tower(p):
	var n = node(p); add(n, box(2.7, 0.2, 2.7), mat("77736b", 0, 0.95, 0, "grit", 0.5), Vector3(0, 0.04, 0)); for i in range(4): add(n, box(2.7, 0.05, 0.16), hazard(1.0), Vector3(sin(i * PI / 2) * 1.25, 0.14, cos(i * PI / 2) * 1.25), Vector3(0, i * PI / 2, 0))
	var b = node(n, Vector3.ZERO, "build"); var red = mat("9c3324", 0, 0.8, 0.1, "steel"); var wh = mat("c9c7be", 0, 0.8, 0.1, "steel")
	for i in range(5):
		var y = i * 1.25; var r0 = 0.95 - i * 0.16; var r1 = r0 - 0.16; var m = red if i % 2 == 0 else wh
		for k in range(4):
			var s = Vector3(cos(k * PI / 2 + PI / 4), 0, sin(k * PI / 2 + PI / 4)); var t = Vector3(cos(k * PI / 2 + PI * 0.75), 0, sin(k * PI / 2 + PI * 0.75))
			beam(b, s * r0 + Vector3(0, y, 0), s * r1 + Vector3(0, y + 1.25, 0), 0.055, m); beam(b, s * r0 + Vector3(0, y, 0), t * r1 + Vector3(0, y + 1.25, 0), 0.03, m); beam(b, s * r1 + Vector3(0, y + 1.25, 0), t * r1 + Vector3(0, y + 1.25, 0), 0.035, m)
	beam(b, Vector3(0, 6.2, 0), Vector3(0, 7.8, 0), 0.04, wh); add(b, ball(0.1, 6), mat("ff4a2e", 2.5), Vector3(0, 7.85, 0)); var sp = node(b, Vector3(0, 6.35, 0), "spin"); add(sp, facet(cyl(0.12, 0.95, 0.35, 10)), panel("cfcdc4", 1.0), Vector3(0, 0, -0.5), Vector3(-PI / 2 + 0.15, 0, 0)); add(sp, box(0.3, 0.3, 0.4), dark()); add(b, facet(cyl(0.05, 0.4, 0.15, 8)), panel("cfcdc4", 1.0), Vector3(-0.35, 5.2, -0.2), Vector3(PI / 2, -1.9, 0))
	return n
# silly spiders: round, fuzzy, googly eyed, in odd socks and shoes
static func ring(p):   # a hoop in the air to fly through
	var n = node(p); var c = node(n, Vector3(0, 0.75, 0)); c.rotation.x = PI / 2
	add(c, facet(tor(1.5, 1.72)), steel("7d8285", 1.0)); for i in 4: add(c, box(0.3, 0.34, 0.3), hazard(1.6), Vector3(cos(i * PI / 2) * 1.62, 0, sin(i * PI / 2) * 1.62))
	for q in [["next", "2fb0c0", 1.46, 1.76], ["on", "ffc93a", 1.44, 1.78]]: var x = node(n, Vector3(0, 0.75, 0), q[0]); x.visible = false; var t = add(x, facet(tor(q[2], q[3])), hot(q[1]), Vector3.ZERO, Vector3(PI / 2, 0, 0)); t.cast_shadow = 0
	return n
static func lamp(p):   # a plate to drive over, with a light beside it
	var n = node(p); add(n, cyl(0.95, 0.95, 0.08, 10), steel("6f7376", 1.0), Vector3(0, 0.05, 0)); add(n, cyl(0.7, 0.7, 0.05, 10), dark(), Vector3(0, 0.1, 0))
	for s in [Vector3(1.05, 0, 1.05)]: add(n, box(0.1, 1.5, 0.1), dark(), s + Vector3(0, 0.7, 0)); add(n, box(0.3, 0.34, 0.3), mat("5b5a48", 0, 0.4), s + Vector3(0, 1.55, 0)); add(n, box(0.38, 0.06, 0.38), dark(), s + Vector3(0, 1.75, 0))
	var nx = node(n, Vector3.ZERO, "next"); nx.visible = false; add(nx, cyl(0.6, 0.6, 0.05, 10), hot("2f8f9a"), Vector3(0, 0.12, 0))
	var on = node(n, Vector3.ZERO, "on"); on.visible = false; add(on, cyl(0.7, 0.7, 0.06, 10), hot("ffc93a"), Vector3(0, 0.12, 0)); add(on, box(0.32, 0.36, 0.32), hot("ffd76a"), Vector3(1.05, 1.55, 1.05))
	var l = OmniLight3D.new(); l.light_color = Color("ffd27a"); l.light_energy = 1.6; l.omni_range = 5.0; l.position = Vector3(0.9, 1.6, 0.9); on.add_child(l); return n
static func charger(p):
	var n = node(p); add(n, box(2.0, 0.16, 2.0), mat("77736b", 0, 0.95, 0, "grit", 0.5), Vector3(0, 0.05, 0)); add(n, box(1.0, 1.5, 0.7), panel("8a8d7c", 1.0), Vector3(0, 0.85, 0)); add(n, box(1.04, 0.14, 0.74), hazard(1.2), Vector3(0, 1.35, 0))
	add(n, box(0.5, 0.3, 0.04), mat("7fd08a", 1.0), Vector3(0, 1.0, 0.36)); beam(n, Vector3(0.5, 1.2, 0), Vector3(0.95, 0.9, 0.2), 0.05, dark()); beam(n, Vector3(0.95, 0.9, 0.2), Vector3(0.8, 0.3, 0.6), 0.05, dark()); add(n, box(0.16, 0.2, 0.16), mat("b0602a", 0, 0.8), Vector3(0.8, 0.25, 0.62))
	add(n, box(1.7, 0.06, 1.1), mat("1d2c42", 0, 0.25, 0.3, "panel", 2.5), Vector3(0, 2.0, 0), Vector3(0.45, 0, 0)); beam(n, Vector3(0, 1.5, 0), Vector3(0, 2.0, 0), 0.06, dark()); return n
static func bug(p, k = 0):
	var n = node(p); var b = node(n, Vector3.ZERO, "body"); var c = ["b98a3a", "5f8f8a", "a9603f"][k % 3]
	var fur = mat(c, 0, 1.0, 0, "grit", 2.6); var pale = mat(Color(c).lightened(0.4), 0, 1.0, 0, "grit", 2.6); var sock = mat("d8d2c0", 0, 1.0, 0, "cloth", 3.0)
	add(b, facet(ball(0.46, 10), 0.1, 1), fur, Vector3(0, 0.62, -0.3), Vector3.ZERO, Vector3(1.05, 0.92, 1)); add(b, facet(ball(0.36, 10), 0.08, 2), fur, Vector3(0, 0.62, 0.24)); add(b, facet(ball(0.25, 9)), pale, Vector3(0, 0.5, 0.42), Vector3.ZERO, Vector3(1.1, 0.7, 0.8))
	for z in [-0.5, -0.24]: add(b, facet(ball(0.2, 7), 0.1), pale, Vector3(0, 0.99, z), Vector3.ZERO, Vector3(1.3, 0.35, 0.5))
	for q in range(14): var a = q * 2.4; add(b, cyl(0.045, 0.0, 0.17, 4), fur, Vector3(cos(a) * 0.4, 0.68 + sin(q * 1.7) * 0.26, -0.34 + sin(a) * 0.36), Vector3(sin(a) * 1.2, 0, -cos(a) * 1.2))
	add(b, box(0.2, 0.035, 0.03), mat("3a241c"), Vector3(0, 0.49, 0.63)); add(b, box(0.075, 0.09, 0.025), mat("f2eee0"), Vector3(0.035, 0.435, 0.635))
	for s in [-1, 1]:
		var e = node(b, Vector3(0.17 * s, 0.86, 0.44), "eye%d" % s); add(e, ball(0.18 if s > 0 else 0.155, 12), mat("f6f3ea", 0.08, 0.3)); var pu = node(e, Vector3.ZERO, "pupil"); add(pu, ball(0.075, 8), mat("15120f", 0, 0.2), Vector3(0, 0, 0.125 if s > 0 else 0.105))
		for i in range(3):
			var l = node(b, Vector3(0.26 * s, 0.5, -0.38 + i * 0.32), "leg%d_%d" % [s, i]); beam(l, Vector3.ZERO, Vector3(0.24 * s, 0.05, 0), 0.075, fur); beam(l, Vector3(0.24 * s, 0.05, 0), Vector3(0.32 * s, -0.34, 0), 0.065, sock); add(l, box(0.16, 0.1, 0.22), mat(["9c3324", "3f6470", "b0862f"][(k + i) % 3], 0, 0.8), Vector3(0.33 * s, -0.42, 0.04))
	return n
static func rock(p, col, r, h, sd): return add(p, facet(ball(1.0, 7 + sd % 3), 0.42, sd), mat(col, 0, 0.98, 0, "rock", 0.7), Vector3.ZERO, Vector3(0, sd, 0), Vector3(r, h, r))
static func plant(p, pal, s, sd):
	var n = node(p); n.scale = Vector3.ONE * s; n.rotation.y = sd; var bk = mat(pal.stem, 0, 0.98, 0, "bark", 1.5)
	match pal.grow:
		"dead":
			beam(n, Vector3.ZERO, Vector3(0.1, 1.2, 0), 0.13, bk); beam(n, Vector3(0.1, 1.2, 0), Vector3(-0.12, 2.1, 0.1), 0.085, bk)
			for i in range(6): var y = 1.0 + i * 0.2; var a = i * 2.4; var q = Vector3(cos(a) * 0.55, y + 0.45, sin(a) * 0.55); beam(n, Vector3(0, y, 0), q, 0.045, bk); beam(n, q, q + Vector3(cos(a + 0.8) * 0.35, 0.3, sin(a + 0.8) * 0.35), 0.022, bk)
		"pine":
			beam(n, Vector3.ZERO, Vector3(0, 1.3, 0), 0.13, bk)
			for i in range(5): add(n, facet(cyl(1.0 - i * 0.18, 0.12 - i * 0.02, 0.85, 7), 0.22, sd + i), mat(pal.cap, 0, 1.0, 0, "grit", 1.4), Vector3(0, 1.0 + i * 0.52, 0), Vector3(0, i, 0))
		"ice": for d in [[0, 0, 0.05, 1.0], [0.3, 0.12, 0.35, 0.65], [-0.28, -0.1, -0.3, 0.75], [0.02, -0.3, 0.1, 0.45]]: var g = node(n, Vector3(d[0], -0.1, d[1])); g.rotation = Vector3(d[1] * 0.9, d[2] * 5, -d[2]); g.scale = Vector3.ONE * d[3]; add(g, facet(cyl(0.34, 0.24, 1.7, 5), 0.1, sd), mat(pal.cap, 0.03, 0.25, 0.1, "rock", 0.8), Vector3(0, 0.85, 0)); add(g, facet(cyl(0.24, 0.0, 0.95, 5)), mat(pal.cap, 0.05, 0.25, 0.1, "rock", 0.8), Vector3(0, 2.17, 0))
	return n
# cargo left around the landing site
static func cargo(p, k):
	var n = node(p)
	match k % 3:
		0: add(n, box(1.1, 1.0, 1.1), panel("7c7f6e", 0.9), Vector3(0, 0.48, 0)); add(n, box(1.14, 0.12, 1.14), hazard(1.0), Vector3(0, 0.75, 0)); add(n, box(0.7, 0.6, 0.7), panel("a59f8f", 1.2), Vector3(0.12, 1.28, -0.1), Vector3(0, 0.4, 0))
		1: for q in [[-0.35, 0.2], [0.38, 0.1], [0.0, -0.5]]: add(n, cyl(0.32, 0.32, 0.95, 10), mat(["9c3324", "566b72", "b0862f"][int(abs(q[1] * 10)) % 3], 0, 0.8, 0.15, "steel"), Vector3(q[0], 0.46, q[1])); add(n, cyl(0.335, 0.335, 0.06, 10), dark(), Vector3(q[0], 0.62, q[1]))
		2: beam(n, Vector3(0, 0, 0), Vector3(0, 1.3, 0), 0.07, steel()); add(n, box(2.0, 0.06, 1.2), mat("1d2c42", 0, 0.25, 0.3, "panel", 2.5), Vector3(0, 1.45, 0), Vector3(0.6, 0, 0)); add(n, box(2.08, 0.05, 1.28), steel(), Vector3(0, 1.41, 0), Vector3(0.6, 0, 0)); add(n, box(0.5, 0.35, 0.4), panel("8a8d7c", 1.2), Vector3(0, 0.2, -0.3))
	return n
