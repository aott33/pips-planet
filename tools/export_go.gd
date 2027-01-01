extends SceneTree
# Writes every Go program in the game to a folder, each next to a stand-in Pip, for tools/check_go.sh.
const STUB = """package main

type Thing string

const (
	ember, ore, metal, part, box, battery Thing = "ember", "ore", "metal", "part", "box", "battery"
	ship, smelter, radar, charger, me, bug Thing = "ship", "smelter", "radar", "charger", "me", "bug"
)

func goTo(what Thing)          {}
func goToSpot(x, y int)        {}
func forward(steps int)        {}
func back(steps int)           {}
func turnLeft()                {}
func turnRight()               {}
func grab()                    {}
func drop()                    {}
func bubble()                  {}
func charge()                  {}
func wait(seconds int)         {}
func say(words ...any)         {}
func canSee(what Thing) bool   { return false }
func near(what Thing) bool     { return false }
func holding(what Thing) bool  { return false }
func bugNear() bool            { return false }
func power() int               { return 100 }
func heat() int                { return 0 }
func flying() bool             { return false }
func up(steps int)             {}
func down(steps int)           {}
func land()                    {}
"""
func _initialize():
	var out = OS.get_cmdline_user_args()[0]; var all = []
	for c in load("res://tools/go_cases.gd").CASES: if not c[1].begins_with("ERR"): all.append(c[0])
	for m in load("res://missions.gd").LIST: if m.get("lang") == "go": for k in ["answer"]: all.append(m[k])
	for i in all.size():
		var d = "%s/p%03d" % [out, i]; DirAccess.make_dir_recursive_absolute(d)
		FileAccess.open(d + "/pip.go", FileAccess.WRITE).store_string(STUB); FileAccess.open(d + "/main.go", FileAccess.WRITE).store_string(whole(all[i]))
	quit()
func whole(src):   # short programs leave out the package line and main, so add them
	if "package main" in src: return src
	var main = []; var funcs = []; var deep = false
	for l in src.split("\n"):
		if l.begins_with("func "): deep = true
		if deep: funcs.append(l)
		else: main.append("\t" + l)
		if deep and l == "}": deep = false
	return "package main\n\nfunc main() {\n%s\n}\n\n%s\n" % ["\n".join(main), "\n".join(funcs)]
