class_name RoomBrowser
extends Node
## Birleşik açık oda tarayıcısı: LAN UDP keşfi (LanDiscovery) + HTTP dizini (/api/rooms).
## Aynı oda kodunu tekilleştirir; masaüstünde LAN bağlantısını, Web/PWA'da WSS proxy'yi önceler.

signal rooms_changed(rooms: Array)

const HTTP_POLL_INTERVAL := 2.5
const LAN_POLL_INTERVAL := 0.25
const DEFAULT_DESKTOP_HTTP_ORIGIN := "http://127.0.0.1:8080"
const DEFAULT_DESKTOP_WS_ORIGIN := "ws://127.0.0.1:8080"
const DEFAULT_PROXY_PORT := ":8080"

var _lan := LanDiscovery.new()
var _http: HTTPRequest = null
var _http_origin := ""
var _ws_origin := ""
var _browsing := false
var _http_in_flight := false
var _http_timer := 0.0
var _lan_timer := 0.0
var _lan_rooms: Array[Dictionary] = []
var _http_rooms: Array[Dictionary] = []
var _merged: Array[Dictionary] = []
var _last_sig := "[]"


func _init() -> void:
	_init_default_origins()


func _ready() -> void:
	_ensure_http()


func _exit_tree() -> void:
	stop_browsing()


static func resolve_join_url(url: String, code: String, is_web: bool, web_ws_origin := "") -> String:
	var target := url.strip_edges()
	var norm_code := NetRoom.normalize_code(code)
	var ws_origin := web_ws_origin.strip_edges().trim_suffix("/")
	if target == "":
		if is_web and norm_code != "" and ws_origin != "":
			return ws_origin + "/ws/" + norm_code
		return ""
	if norm_code == "":
		return target
	var lower := target.to_lower()
	if lower.contains("/ws/"):
		return target
	var is_wss := lower.begins_with("wss://")
	var is_ws := lower.begins_with("ws://")
	var authority := target
	if is_wss:
		authority = target.substr(6)
	elif is_ws:
		authority = target.substr(5)
	authority = authority.trim_suffix("/")
	if authority == "" or authority.contains("/") or authority.contains("?") or authority.contains("#"):
		return target
	if is_web or is_wss or (is_ws and authority.ends_with(DEFAULT_PROXY_PORT) and authority.length() > DEFAULT_PROXY_PORT.length()):
		return target.trim_suffix("/") + "/ws/" + norm_code
	return target


static func merge_rooms(lan_rooms: Array, http_rooms: Array, is_web: bool, ws_origin: String) -> Array[Dictionary]:
	var ws_base := ws_origin.strip_edges().trim_suffix("/")
	var by_code := {}
	var order: Array[String] = []
	var primary_is_http := is_web

	if primary_is_http:
		_append_normalized_rooms(http_rooms, true, ws_base, by_code, order)
		_append_normalized_rooms(lan_rooms, false, ws_base, by_code, order)
	else:
		_append_normalized_rooms(lan_rooms, false, ws_base, by_code, order)
		_append_normalized_rooms(http_rooms, true, ws_base, by_code, order)

	var out: Array[Dictionary] = []
	for code in order:
		out.append((by_code[code] as Dictionary).duplicate())
	return out


static func _as_str(v: Variant, fallback := "") -> String:
	return v if v is String else fallback


static func _as_int(v: Variant, fallback := 0) -> int:
	if v is int:
		return v
	if v is float and is_finite(v):
		return int(v)
	return fallback


static func _as_bool(v: Variant, fallback := false) -> bool:
	return v if v is bool else fallback


static func _append_normalized_rooms(items: Array, from_http: bool, ws_base: String, by_code: Dictionary, order: Array[String]) -> void:
	for item in items:
		if not (item is Dictionary):
			continue
		var d: Dictionary = item
		if (d.has("private") and _as_bool(d.get("private"), true)) or (d.has("is_private") and _as_bool(d.get("is_private"), true)):
			continue
		var code := NetRoom.normalize_code(_as_str(d.get("code")))
		if code == "" or by_code.has(code):
			continue
		var url := ""
		if from_http:
			var ws_path := _as_str(d.get("ws_path")).strip_edges()
			if ws_path == "":
				var direct := _as_str(d.get("url")).strip_edges()
				if direct != "":
					url = direct
				else:
					ws_path = "/ws/" + code
			if url == "" and ws_base != "":
				if not ws_path.begins_with("/"):
					ws_path = "/" + ws_path
				url = ws_base + ws_path
		else:
			url = _as_str(d.get("url")).strip_edges()
		if url == "":
			continue
		var rname := _as_str(d.get("name")).strip_edges()
		if rname == "":
			rname = "Oda %s" % code
		var default_src := "Sunucu" if from_http else "Wi-Fi"
		var src := _as_str(d.get("source"), default_src).strip_edges()
		if src == "":
			src = default_src
		by_code[code] = {
			"code": code,
			"name": rname,
			"host": _as_str(d.get("host")),
			"players": maxi(0, _as_int(d.get("players"), 0)),
			"max_players": maxi(1, _as_int(d.get("max_players"), NetRoom.MAX_PLAYERS)),
			"map_index": _as_int(d.get("map_index"), 0),
			"mode_index": _as_int(d.get("mode_index"), 0),
			"state": _as_int(d.get("state"), NetRoom.STATE_LOBBY),
			"url": url,
			"source": src,
		}
		order.append(code)


func set_api_origin(http_origin: String, ws_origin: String) -> void:
	_http_origin = http_origin.strip_edges().trim_suffix("/")
	_ws_origin = ws_origin.strip_edges().trim_suffix("/")
	_recompute_rooms()


func start_browsing() -> void:
	_browsing = true
	if not OS.has_feature("web"):
		_lan.start_listening()
	refresh_now()


func stop_browsing() -> void:
	_browsing = false
	_lan.stop_listening()
	if _http != null and _http_in_flight:
		_http.cancel_request()
		_http_in_flight = false


func refresh_now() -> void:
	_lan_timer = LAN_POLL_INTERVAL
	_http_timer = HTTP_POLL_INTERVAL
	_poll_lan()
	_fetch_http()


func get_rooms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in _merged:
		out.append(r.duplicate())
	return out


func resolve_lan_code(code: String) -> String:
	var norm := NetRoom.normalize_code(code)
	if norm == "":
		return ""
	var now := _now_sec()
	_lan.poll(now)
	var found := _lan.resolve_private_code(norm, now)
	var url := String(found.get("url", ""))
	if url != "":
		return url
	for r in _merged:
		if String(r.get("code", "")) == norm:
			return String(r.get("url", ""))
	return ""


func _process(delta: float) -> void:
	if not _browsing:
		return
	_lan_timer -= delta
	if _lan_timer <= 0.0:
		_lan_timer = LAN_POLL_INTERVAL
		_poll_lan()
	_http_timer -= delta
	if _http_timer <= 0.0:
		_http_timer = HTTP_POLL_INTERVAL
		_fetch_http()


func _init_default_origins() -> void:
	if OS.has_feature("web"):
		var origin := str(JavaScriptBridge.eval("window.location.origin || ''")).strip_edges()
		var proto := str(JavaScriptBridge.eval("window.location.protocol || ''")).strip_edges()
		var host := str(JavaScriptBridge.eval("window.location.host || ''")).strip_edges()
		if origin != "":
			_http_origin = origin.trim_suffix("/")
		if host != "":
			var ws_scheme := "wss://" if proto == "https:" else "ws://"
			_ws_origin = ws_scheme + host
	else:
		_http_origin = DEFAULT_DESKTOP_HTTP_ORIGIN
		_ws_origin = DEFAULT_DESKTOP_WS_ORIGIN


## Oda API'si için HTTPRequest. Web'de gzip gövdeyi tarayıcı açar ama
## Content-Encoding başlığı kalır; accept_gzip açıkken Godot ikinci kez açmaya
## çalışır ve istek düşer (Cloudflare tüneli yanıtları gzip'ler).
static func make_http(timeout_sec: float) -> HTTPRequest:
	var http := HTTPRequest.new()
	http.accept_gzip = false
	http.timeout = timeout_sec
	return http


## Oda açma yalnızca sunucu açıkça izin vermediğinde kapanır. Yanıt hiç gelmediyse
## (ör. açılış takılması yüzünden zaman aşımı) denemeye izin ver; oluşturma isteği
## gerçek hatayı zaten kendisi gösterir.
static func can_create_from_health(result: int, response_code: int, body: PackedByteArray) -> bool:
	if result != HTTPRequest.RESULT_SUCCESS:
		return true
	if response_code != 200:
		return false
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	return parsed is Dictionary and bool(parsed.get("can_create", false))


func _ensure_http() -> void:
	if _http != null:
		return
	_http = make_http(2.0)
	add_child(_http)
	_http.request_completed.connect(_on_http_completed)


func _poll_lan() -> void:
	var now := _now_sec()
	_lan.poll(now)
	_lan_rooms = _lan.get_public_rooms(now)
	_recompute_rooms()


func _fetch_http() -> void:
	if _http_origin == "" or _http_in_flight or not is_inside_tree():
		return
	_ensure_http()
	var err := _http.request(_http_origin + "/api/rooms")
	if err == OK:
		_http_in_flight = true


func _on_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_http_in_flight = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if not _http_rooms.is_empty():
			_http_rooms.clear()
			_recompute_rooms()
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		if not _http_rooms.is_empty():
			_http_rooms.clear()
			_recompute_rooms()
		return
	var raw_list: Array = []
	if json.data is Array:
		raw_list = json.data
	elif json.data is Dictionary and json.data.get("rooms") is Array:
		raw_list = json.data.get("rooms")
	var parsed: Array[Dictionary] = []
	for item in raw_list:
		if item is Dictionary:
			parsed.append(item)
	_http_rooms = parsed
	_recompute_rooms()


func _recompute_rooms() -> void:
	var next := merge_rooms(_lan_rooms, _http_rooms, OS.has_feature("web"), _ws_origin)
	var sig := JSON.stringify(next)
	if sig != _last_sig:
		_last_sig = sig
		_merged = next
		rooms_changed.emit(get_rooms())


static func _now_sec() -> float:
	return float(Time.get_ticks_msec()) * 0.001
