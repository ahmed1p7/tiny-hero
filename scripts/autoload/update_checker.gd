extends Node
## UpdateChecker autoload - in-game update prompt against GitHub releases.

signal update_available(latest_version: String, download_url: String)

const REPO := "ahmed1p7/tiny-hero"
const API_URL := "https://api.github.com/repos/" + REPO + "/releases/latest"
const RELEASE_PAGE := "https://github.com/" + REPO + "/releases/latest"
const CURRENT_VERSION: String = preload("res://version.gd").VERSION
const TIMEOUT := 8.0

var latest_version := ""
var download_url := ""
var _running := false
var _done := false

func current_version() -> String:
	return CURRENT_VERSION

func check(force: bool = false) -> void:
	if _running or (_done and not force):
		return
	_running = true
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	http.use_threads = true
	add_child(http)
	http.request_completed.connect(_on_done.bind(http))
	if http.request(API_URL, ["Accept: application/vnd.github+json",
			"User-Agent: ChaosStone-Android/" + CURRENT_VERSION]) != OK:
		_running = false
		http.queue_free()

func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, http: Node) -> void:
	_running = false
	if is_instance_valid(http):
		http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not (data is Dictionary):
		return
	var tag := str(data.get("tag_name", "")).strip_edges()
	if tag == "":
		return
	var url := ""
	for a in data.get("assets", []):
		if a is Dictionary and str(a.get("name", "")).to_lower().ends_with(".apk"):
			url = str(a.get("browser_download_url", ""))
			break
	if url == "":
		url = RELEASE_PAGE
	latest_version = tag
	download_url = url
	if is_newer(tag, CURRENT_VERSION):
		update_available.emit(tag, url)

static func parse_version(v: String) -> Array:
	var s := v.strip_edges().lstrip("vV")
	var out: Array = [0, 0, 0]
	var parts := s.split(".", false)
	for i in range(mini(3, parts.size())):
		var chunk := str(parts[i]).split("+")[0].split("-")[0]
		out[i] = int(chunk) if chunk.is_valid_int() else 0
	return out

static func is_newer(latest: String, current: String) -> bool:
	var a := parse_version(latest)
	var b := parse_version(current)
	for i in range(3):
		if a[i] > b[i]:
			return true
		if a[i] < b[i]:
			return false
	return false

func open_download() -> void:
	OS.shell_open(download_url if download_url != "" else RELEASE_PAGE)
