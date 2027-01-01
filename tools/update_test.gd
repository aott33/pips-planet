extends SceneTree
# Updates a pretend old copy from a pretend website. Run by update_test.sh.
const Up = preload("res://update.gd")
var bad = 0
func check(what, ok): print("ok   " if ok else "BAD  ", what); bad += 0 if ok else 1
func up(where, exe, version = "1.0.0"):
	var u = Up.new(); u.version = version; u.exe = exe; u.api = where + "/latest.json"; u.site = where; root.add_child(u); u.dir = OS.get_environment("T") + "/work"; return u
func wait(u, states):
	for i in 600:
		if u.state in states: return
		await create_timer(0.02).timeout
func _initialize(): go.call_deferred()
func go():
	check("1.10.0 is newer than 1.9.2", Up.newer("v1.10.0", "1.9.2")); check("1.2 is not newer than 1.2.0", not Up.newer("v1.2", "1.2.0")); check("1.1.0 is not newer than 1.2.0", not Up.newer("v1.1.0", "1.2.0"))
	var t = OS.get_environment("T"); var web = OS.get_environment("WEB")
	for where in ["/copy/PipsPlanet", "/home/.local/share/pips-planet/PipsPlanet"]:
		var u = up(web + "/good", t + where); u.look(); await wait(u, ["found"]); check("finds 9.0.0", u.state == "found" and u.latest == "9.0.0")
		u.get_it(); await wait(u, ["done", "bad"]); check("updates " + where, u.state == "done" and "new" in FileAccess.get_file_as_string(t + where))
	var d = up(web + "/damaged", t + "/keep/PipsPlanet"); d.look(); await wait(d, ["found"]); d.get_it(); await wait(d, ["done", "bad"]); check("turns down a damaged download", d.state == "bad" and "old" in FileAccess.get_file_as_string(t + "/keep/PipsPlanet"))
	for q in [["same version", "/good", "9.0.0"], ["download from somewhere else", "/elsewhere", "1.0.0"], ["nothing there", "/none", "1.0.0"]]:
		var n = up(web + q[1], t + "/keep/PipsPlanet", q[2]); n.look(); await create_timer(0.6).timeout; check("stays quiet: " + q[0], n.state == "")
	if OS.get_environment("REAL"):   # the real website, with the real newest release
		var r = Up.new(); r.version = "0.0.1"; r.exe = t + "/keep/PipsPlanet"; root.add_child(r); r.dir = t + "/work"; r.look()
		for i in 20: if r.state == "": await create_timer(1).timeout
		check("GitHub has version " + r.latest, r.state == "found"); r.get_it()
		for i in 120: if r.state == "getting": await create_timer(1).timeout
		check("gets it and puts it in place", r.state == "done" and FileAccess.open(r.exe, FileAccess.READ).get_length() > 1000000)
	print("UPDATE TESTS FAILED ", bad); quit(1 if bad else 0)
