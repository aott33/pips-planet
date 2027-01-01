extends Node
# Looks for a newer release on GitHub when the game starts, and installs it if the player asks.
# Nothing about the player is sent. With no internet it just stays quiet.
signal changed
const SITE = "https://github.com/aott33/pips-planet/"
var api = "https://api.github.com/repos/aott33/pips-planet/releases/latest"
var site = SITE   # downloads have to come from here
var version = str(ProjectSettings.get_setting("application/config/version", ""))   # package.sh fills this in for releases
var exe = OS.get_executable_path()   # asked once, because Linux changes the answer after the file is replaced
var dir = "user://update"
var state = ""    # "", found, getting, done, bad
var latest = ""; var sum = ""; var url = ""; var req

func _ready():
	# snaps and flatpaks update themselves, and a copy built by hand has no version to compare
	if version != "" and OS.has_feature("template") and OS.has_feature("linux") and not _in_snap() and not FileAccess.file_exists("/.flatpak-info") and DisplayServer.get_name() != "headless": look()
static func newer(a, b):   # is 1.10.0 newer than 1.9.2?
	var x = a.trim_prefix("v").split("."); var y = b.trim_prefix("v").split(".")
	for i in max(x.size(), y.size()):
		var p = int(x[i]) if i < x.size() else 0; var q = int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false
func _ask(to, file, seconds, then):
	if req: req.queue_free()
	req = HTTPRequest.new(); req.timeout = seconds; req.download_file = file; add_child(req)
	req.request_completed.connect(then); var ok = req.request(to, ["Accept: application/vnd.github+json"] if file == "" else []) == OK
	if not ok: then.call(HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray())
func _in_snap(): var s = OS.get_environment("SNAP"); return s != "" and exe.begins_with(s + "/")
func _go(s): state = s; changed.emit()
func look():
	_ask(api, "", 15, func(res, code, _h, body):
		if res != HTTPRequest.RESULT_SUCCESS or code != 200: return
		var j = JSON.parse_string(body.get_string_from_utf8())
		if not j is Dictionary or not j.get("assets") is Array: return
		var tag = str(j.get("tag_name", "")); if not newer(tag, version): return
		for a in j.assets: if a.get("name") == "PipsPlanet-linux.tar.gz":
			url = str(a.get("browser_download_url", "")); sum = str(a.get("digest", "")); latest = tag.trim_prefix("v")
			if url.begins_with(site) and sum.begins_with("sha256:"): _go("found"))
func percent(): return int(100.0 * req.get_downloaded_bytes() / req.get_body_size()) if state == "getting" and req and req.get_body_size() > 0 else 0
func get_it():
	if not state in ["found", "bad"]: return
	_go("getting"); DirAccess.make_dir_recursive_absolute(_path(dir)); DirAccess.remove_absolute(_path(dir) + "/game.tar.gz")
	_ask(url, _path(dir) + "/game.tar.gz", 900, func(res, code, _h, _b): _go("done" if res == HTTPRequest.RESULT_SUCCESS and code == 200 and await _install() else "bad"))
func bash(args):   # not OS.execute: that one pastes the arguments into a shell command, which breaks on names with $ in them
	var p = OS.create_process("bash", args); if p < 0: return false
	while OS.is_process_running(p): await get_tree().process_frame
	return OS.get_process_exit_code(p) == 0
func _path(p): return ProjectSettings.globalize_path(p)
func _install():
	var d = _path(dir)
	if "sha256:" + FileAccess.get_sha256(d + "/game.tar.gz") != sum: push_warning("update: the download is damaged"); return false
	# installed copies go through install.sh, a copy in some other folder is updated where it is
	var data = OS.get_environment("XDG_DATA_HOME") if OS.get_environment("XDG_DATA_HOME") else OS.get_environment("HOME") + "/.local/share"
	var ok = await bash(["-c", """set -e
cd "$1"; rm -rf PipsPlanet; tar xzf game.tar.gz; test -x PipsPlanet/PipsPlanet; to="$(dirname "$2")"
if [ "$to" = "$3/pips-planet" ]; then PipsPlanet/install.sh
else cp PipsPlanet/PipsPlanet "$2.new"; chmod 755 "$2.new"; rm PipsPlanet/PipsPlanet; cp -r PipsPlanet/. "$to/"; mv -f "$2.new" "$2"; fi
rm -rf "$1" """, "update", d, exe, data])
	if not ok: push_warning("update: could not put the new files in place")
	return ok
