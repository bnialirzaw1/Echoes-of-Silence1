extends Node
## Persistent per-player JSON storage (synced into games by Pillowfort).
##
## Registered as the `PillowfortStorage` autoload singleton. Survives reloads,
## browser restarts, and game updates. Direct `user://` files live in memory
## only in the sandboxed web player and reset on reload.
## Limits: <= 64 KB JSON per key, up to 64 keys, <= 256 KB total per player.
##
## Every async method returns a Dictionary:
##   `{ "ok": true, "data": <Variant>, "error": "" }` on success, or
##   `{ "ok": false, "data": null, "error": "<message>" }` on failure.
## Outside the browser (native Android / desktop builds) data is persisted to a
## local JSON file at `user://pillowfort_storage.json`, so progress survives
## app restarts on phones as well.

const _BRIDGE_GLOBAL := "pillowfortGodotBridge"

var _bridge: JavaScriptObject
var _bridge_checked := false
var _next_request_id := 1
var _pending_callbacks: Dictionary = {}
var _auto_save_callbacks: Dictionary = {}


class _PendingRequest extends RefCounted:
	signal completed(result: Dictionary)
	var done := false
	var result: Dictionary = {}

	func resolve(res: Dictionary) -> void:
		if done:
			return
		done = true
		result = res
		completed.emit(res)


func _exit_tree() -> void:
	var bridge := _get_bridge()
	if bridge != null:
		for sub_id in _auto_save_callbacks.keys():
			bridge.storageUnsubscribeAutoSave(sub_id)
	_auto_save_callbacks.clear()
	_pending_callbacks.clear()


## Reads stored JSON for `key`, returning `default_value` in `data` when unset
## (or outside the browser).
func get_value(key: String, default_value: Variant = null) -> Dictionary:
	var bridge := _get_bridge()
	if bridge == null:
		return _local_get(key, default_value)
	return await _call_bridge("get", {"key": key, "defaultValue": default_value})


## Saves JSON-serializable `value` under `key` to host cache + cloud.
func set_value(key: String, value: Variant) -> Dictionary:
	var bridge := _get_bridge()
	if bridge == null:
		return _local_set(key, value)
	return await _call_bridge("set", {"key": key, "value": value})


## Deletes a single stored key.
func delete_key(key: String) -> Dictionary:
	var bridge := _get_bridge()
	if bridge == null:
		return _local_delete(key)
	return await _call_bridge("delete", {"key": key})


## Clears all stored keys for this player and game.
func clear() -> Dictionary:
	var bridge := _get_bridge()
	if bridge == null:
		return _local_clear()
	return await _call_bridge("clear", {})


## Lists stored keys (`data` is an Array of String).
func keys() -> Dictionary:
	var bridge := _get_bridge()
	if bridge == null:
		_local_ensure_loaded()
		return {"ok": true, "data": _local_data.keys(), "error": ""}
	return await _call_bridge("keys", {})


## Runs `callback(reason: String)` synchronously on tab hide/close, host flush,
## and every `intervalMs` (default 10000, min 1000; 0 disables timer).
## Return a Dictionary of `{ key: value }` entries (or a single value when
## `options["key"]` is set), or `null` to skip saving. Must not `await`.
## Returns a `Callable` that unsubscribes the listener.
func on_auto_save(callback: Callable, options: Dictionary = {}) -> Callable:
	if not callback.is_valid():
		return func() -> void: pass
	var bridge := _get_bridge()
	if bridge == null:
		return _local_subscribe(callback, options)
	var js_cb := JavaScriptBridge.create_callback(func(js_args: Array) -> void:
		if not callback.is_valid():
			return
		var raw_reason: Variant = js_args[0] if js_args.size() > 0 else null
		var reason := str(raw_reason) if raw_reason != null else ""
		var payload: Variant = callback.call(reason)
		if payload == null:
			return
		var json := JSON.stringify(payload)
		if js_args.size() > 1 and js_args[1] != null:
			js_args[1].submit(json)
	)
	var sub_id := int(bridge.storageSubscribeAutoSave(JSON.stringify(options), js_cb))
	if sub_id == 0:
		return func() -> void: pass
	_auto_save_callbacks[sub_id] = js_cb
	return func() -> void:
		if not _auto_save_callbacks.has(sub_id):
			return
		_auto_save_callbacks.erase(sub_id)
		var current_bridge := _get_bridge()
		if current_bridge != null:
			current_bridge.storageUnsubscribeAutoSave(sub_id)


func _get_bridge() -> JavaScriptObject:
	if _bridge_checked:
		return _bridge
	_bridge_checked = true
	if OS.has_feature("web"):
		_bridge = JavaScriptBridge.get_interface(_BRIDGE_GLOBAL)
	return _bridge


func _call_bridge(method: String, args: Dictionary) -> Dictionary:
	var bridge := _get_bridge()
	if bridge == null:
		return {"ok": false, "data": null, "error": "Storage bridge unavailable"}
	var req := _PendingRequest.new()
	var req_id := _next_request_id
	_next_request_id += 1
	var cb := JavaScriptBridge.create_callback(func(js_args: Array) -> void:
		_pending_callbacks.erase(req_id)
		var raw_arg: Variant = js_args[0] if js_args.size() > 0 else null
		var raw := str(raw_arg) if raw_arg != null else ""
		req.resolve(_parse_result(raw))
	)
	_pending_callbacks[req_id] = cb
	bridge.storageCall(method, JSON.stringify(args), cb)
	if not req.done:
		await req.completed
	return req.result


func _parse_result(raw: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(raw) if not raw.is_empty() else null
	if parsed is Dictionary:
		return {
			"ok": bool(parsed.get("ok", false)),
			"data": parsed.get("data", null),
			"error": str(parsed.get("error", "")),
		}
	return {"ok": false, "data": null, "error": "Malformed storage bridge response"}


# ---------------------------------------------------------------------------
# Native fallback (Android / desktop): persist everything to a JSON file in
# `user://`, so saves survive app restarts outside the browser.
# ---------------------------------------------------------------------------
const _LOCAL_FILE := "user://pillowfort_storage.json"

var _local_loaded := false
var _local_data: Dictionary = {}
var _local_subs: Dictionary = {}
var _next_local_sub_id := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func _process(delta: float) -> void:
	if _local_subs.is_empty():
		set_process(false)
		return
	var changed := false
	for sub_id in _local_subs.keys():
		if not _local_subs.has(sub_id):
			continue
		var sub: Dictionary = _local_subs[sub_id]
		var interval: float = float(sub["interval"])
		if interval <= 0.0:
			continue
		sub["elapsed"] = float(sub["elapsed"]) + delta
		if float(sub["elapsed"]) >= interval:
			sub["elapsed"] = 0.0
			if _local_run_auto_save(sub, "interval"):
				changed = true
	if changed:
		_local_flush()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_flush_local_auto_saves("hidden")
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_flush_local_auto_saves("hidden")
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_flush_local_auto_saves("close")
		NOTIFICATION_WM_CLOSE_REQUEST:
			_flush_local_auto_saves("close")


func _flush_local_auto_saves(reason: String) -> void:
	if _local_subs.is_empty():
		return
	var changed := false
	for sub_id in _local_subs.keys():
		if _local_subs.has(sub_id) and _local_run_auto_save(_local_subs[sub_id], reason):
			changed = true
	if changed:
		_local_flush()


func _local_run_auto_save(sub: Dictionary, reason: String) -> bool:
	var callback: Callable = sub["callback"]
	if not callback.is_valid():
		return false
	var payload: Variant = callback.call(reason)
	if payload == null:
		return false
	_local_ensure_loaded()
	var options: Dictionary = sub["options"]
	if options.has("key"):
		_local_data[str(options["key"])] = _json_clone(payload)
		return true
	if payload is Dictionary:
		var entries: Dictionary = payload
		if entries.is_empty():
			return false
		for k in entries.keys():
			_local_data[str(k)] = _json_clone(entries[k])
		return true
	return false


func _local_subscribe(callback: Callable, options: Dictionary) -> Callable:
	var interval_ms := float(options.get("intervalMs", 10000))
	var interval := 0.0
	if interval_ms > 0.0:
		interval = maxf(interval_ms, 1000.0) / 1000.0
	var sub_id := _next_local_sub_id
	_next_local_sub_id += 1
	_local_subs[sub_id] = {
		"callback": callback,
		"options": options.duplicate(true),
		"interval": interval,
		"elapsed": 0.0,
	}
	set_process(true)
	return func() -> void:
		_local_subs.erase(sub_id)


func _local_get(key: String, default_value: Variant) -> Dictionary:
	_local_ensure_loaded()
	if _local_data.has(key) and _local_data[key] != null:
		return {"ok": true, "data": _json_clone(_local_data[key]), "error": ""}
	return {"ok": true, "data": default_value, "error": ""}


func _local_set(key: String, value: Variant) -> Dictionary:
	_local_ensure_loaded()
	_local_data[key] = _json_clone(value)
	if _local_flush():
		return {"ok": true, "data": value, "error": ""}
	return {"ok": false, "data": null, "error": "Could not write local save file"}


func _local_delete(key: String) -> Dictionary:
	_local_ensure_loaded()
	_local_data.erase(key)
	if _local_flush():
		return {"ok": true, "data": null, "error": ""}
	return {"ok": false, "data": null, "error": "Could not write local save file"}


func _local_clear() -> Dictionary:
	_local_ensure_loaded()
	_local_data.clear()
	if _local_flush():
		return {"ok": true, "data": null, "error": ""}
	return {"ok": false, "data": null, "error": "Could not write local save file"}


func _local_ensure_loaded() -> void:
	if _local_loaded:
		return
	_local_loaded = true
	_local_data = {}
	for path in [_LOCAL_FILE, _LOCAL_FILE + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary:
			_local_data = parsed
			return


func _local_flush() -> bool:
	var tmp_path := _LOCAL_FILE + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_warning("PillowfortStorage: cannot write save file (error %d)" % FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(_local_data))
	f.close()
	if FileAccess.file_exists(_LOCAL_FILE):
		var bak_path := _LOCAL_FILE + ".bak"
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(bak_path)
		DirAccess.rename_absolute(_LOCAL_FILE, bak_path)
	return DirAccess.rename_absolute(tmp_path, _LOCAL_FILE) == OK


func _json_clone(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))
