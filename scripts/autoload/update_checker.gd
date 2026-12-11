extends Node
## UpdateChecker - tells the player when a newer build of the game exists.
##
## The installed version is stamped into res://version.gd by CI on every build
## (see .github/workflows/android.yml). At runtime we ask GitHub for the latest
## release and compare the two semver strings. Nothing here can break the game:
## if the network is unavailable the check simply reports "no update".

signal update_available(latest_version: String, download_url: String)
signal check_finished(current_version: String, latest_version: String, has_update: bool)

const REPO := "ahmed1p7/tiny-hero"
const API_URL := "https://api.github.com/repos/" + REPO + "/releases/latest"
const RELEASE_PAGE := "https://github.com/" + REPO + "/releases/latest"
const CURRENT_VERSION: String = preload("res://version.gd").VERSION
const TIMEOUT := 8.0

var latest_version := ""
var download_url := ""
var _running := false
var _done := false


## Version of the build that is currently installed.
func current_version() -> String:
	return CURRENT_VERSION


## Starts a background check against GitHub Releases.
## Does nothing if a check is already running or already finished (pass force=true to redo it).
func check(force: bool = false) -> void:
	if _running:
		return
	if _done and not force:
		return
	_running = true
	print("[T] update: check start")
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	http.use_threads = true
	add_child(http)
	http.request_completed.connect(_on_request_completed.bind(http))
	var err := http.request(API_URL, [
		"Accept: application/vnd.github+json",
		"User-Agent: TinyHero-Android/" + CURRENT_VERSION,
	])
	if err != OK:
		_running = false
		http.queue_free()
		check_finished.emit(CURRENT_VERSION, "", false)


func _on_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, http: Node) -> void:
	print("[T] update: response result=", result, " code=", code, " bytes=", body.size())
	_running = false
	_done = true
	if is_instance_valid(http):
		http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		check_finished.emit(CURRENT_VERSION, "", false)
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		check_finished.emit(CURRENT_VERSION, "", false)
		return
	var tag := str(data.get("tag_name", "")).strip_edges()
	if tag == "":
		check_finished.emit(CURRENT_VERSION, "", false)
		return
	var url := ""
	var assets = data.get("assets", [])
	if assets is Array:
		for a in assets:
			if a is Dictionary and str(a.get("name", "")).to_lower().ends_with(".apk"):
				url = str(a.get("browser_download_url", ""))
				break
	if url == "":
		url = str(data.get("html_url", RELEASE_PAGE))
	latest_version = tag
	download_url = url
	var has_update := is_newer(tag, CURRENT_VERSION)
	check_finished.emit(CURRENT_VERSION, tag, has_update)
	if has_update:
		update_available.emit(tag, url)


## Opens the APK (or the release page) in the system browser.
func open_download() -> void:
	var url := download_url if download_url != "" else RELEASE_PAGE
	OS.shell_open(url)


## Splits "v1.2.3" / "1.2.3+build.7" into [major, minor, patch].
static func parse_version(v: String) -> Array:
	var s := v.strip_edges()
	if s.begins_with("v") or s.begins_with("V"):
		s = s.substr(1)
	var out: Array = [0, 0, 0]
	var parts := s.split(".", false)
	for i in range(mini(3, parts.size())):
		var chunk := str(parts[i]).split("+")[0].split("-")[0]
		out[i] = int(chunk) if chunk.is_valid_int() else 0
	return out


## True when `latest` is a strictly newer version than `current`.
static func is_newer(latest: String, current: String) -> bool:
	var a := parse_version(latest)
	var b := parse_version(current)
	for i in range(3):
		if a[i] > b[i]:
			return true
		if a[i] < b[i]:
			return false
	return false
