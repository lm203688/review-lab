extends Node
# Generic review-recording autopilot v3 — NO per-game hooks.
#
# Armed only when APP_REVIEW_AUTOPILOT == "1"; inert in a normal build.
# v3 = v2 drags + a scan of every visible button (by label), which is what
# actually changes screens in these titles (MAP / HINT / UNDO / NEXT / tabs).
# Buttons whose label looks destructive (quit / exit / erase) are skipped so the
# recording never falls out of the app.
#
# Optional plan override: APP_REVIEW_PLAN -> JSON list of
#   {"t":"tap","x":0.5,"y":0.5} | {"t":"drag",...} | {"t":"wait","ms":800}
#   {"t":"buttons","count":8,"ms":1200}

const ENV := "APP_REVIEW_AUTOPILOT"
const PLAN_ENV := "APP_REVIEW_PLAN"
const MARKER := "user://autopilot_done"
const LOGPATH := "user://autopilot.log"
const START_DELAY := 3.0
const SKIP_WORDS := ["quit", "exit", "erase", "delete", "reset", "leave"]

var _log_file: FileAccess = null
var _plan: Array = []
var _idx := 0
var _wait := START_DELAY
var _busy := false


func _ready() -> void:
	if OS.get_environment(ENV) != "1":
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_log_file = FileAccess.open(LOGPATH, FileAccess.WRITE)
	_plan = _load_plan()
	_log("autopilot v3 armed, %d actions" % _plan.size())
	set_process(true)


func _log(msg: String) -> void:
	if _log_file != null:
		_log_file.store_line("%d  %s" % [Time.get_ticks_msec(), msg])
		_log_file.flush()


func _load_plan() -> Array:
	var path := OS.get_environment(PLAN_ENV)
	if path != "" and FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var raw = JSON.parse_string(f.get_as_text())
			f.close()
			if raw is Array and raw.size() > 0:
				_log("plan loaded from %s" % path)
				return raw
	return _default_plan()


func _default_plan() -> Array:
	var p: Array = []
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 1000})
	p.append({"t": "buttons", "count": 6, "ms": 1400})
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 800})
	p.append({"t": "drag", "x": 0.30, "y": 0.78, "x2": 0.50, "y2": 0.36, "ms": 700})
	p.append({"t": "wait", "ms": 700})
	p.append({"t": "drag", "x": 0.62, "y": 0.80, "x2": 0.46, "y2": 0.42, "ms": 700})
	p.append({"t": "wait", "ms": 700})
	p.append({"t": "buttons", "count": 6, "ms": 1400})
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 600})
	p.append({"t": "drag", "x": 0.80, "y": 0.68, "x2": 0.56, "y2": 0.44, "ms": 900})
	p.append({"t": "wait", "ms": 600})
	p.append({"t": "drag", "x": 0.42, "y": 0.72, "x2": 0.52, "y2": 0.40, "ms": 900})
	p.append({"t": "wait", "ms": 600})
	p.append({"t": "buttons", "count": 4, "ms": 1500})
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 2000})
	return p


func _screen() -> Vector2:
	return Vector2(get_viewport().get_visible_rect().size)


func _send_button(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	if pressed:
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(ev)


func _tap(nx: float, ny: float) -> void:
	var s := _screen()
	var pos := Vector2(nx * s.x, ny * s.y)
	_send_button(pos, true)
	_send_button(pos, false)
	_log("tap %.3f,%.3f" % [nx, ny])


func _drag(nx: float, ny: float, nx2: float, ny2: float, ms: int) -> void:
	var s := _screen()
	var a := Vector2(nx * s.x, ny * s.y)
	var b := Vector2(nx2 * s.x, ny2 * s.y)
	_send_button(a, true)
	var steps: int = 12
	var step_ms: int = max(16, int(ms / steps))
	for i in range(1, steps + 1):
		await get_tree().create_timer(float(step_ms) / 1000.0).timeout
		var t := float(i) / float(steps)
		var p := a.lerp(b, t)
		var mv := InputEventMouseMotion.new()
		mv.position = p
		mv.global_position = p
		mv.relative = (b - a) / float(steps)
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mv)
	_send_button(b, false)
	_log("drag %.3f,%.3f -> %.3f,%.3f" % [nx, ny, nx2, ny2])


func _collect_buttons(node: Node, out: Array) -> void:
	if node is BaseButton and is_instance_valid(node):
		var b := node as BaseButton
		if b.is_visible_in_tree() and b.size.x > 24.0 and b.size.y > 18.0:
			out.append(b)
	for c in node.get_children():
		_collect_buttons(c, out)


func _label_of(b: BaseButton) -> String:
	var txt: String = ""
	if b is Button:
		txt = (b as Button).text
	elif b is LinkButton:
		txt = (b as LinkButton).text
	if txt.strip_edges() == "":
		txt = b.name
	return txt.to_lower()


func _tap_buttons(count: int) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		_log("no scene for buttons")
		return
	var list: Array = []
	_collect_buttons(scene, list)
	_log("buttons visible: %d" % list.size())
	var done := 0
	for item in list:
		if done >= count:
			break
		var b := item as BaseButton
		if not is_instance_valid(b) or not b.is_visible_in_tree():
			continue
		var label := _label_of(b)
		var skip := false
		for w in SKIP_WORDS:
			if label.contains(w):
				skip = true
		if skip:
			_log("skip button %s" % label)
			continue
		var c: Vector2 = b.get_global_rect().get_center()
		_send_button(c, true)
		_send_button(c, false)
		_log("button %s @ %.0f,%.0f" % [label, c.x, c.y])
		done += 1
		await get_tree().create_timer(1.2).timeout


func _process(_delta: float) -> void:
	if _busy or _idx >= _plan.size():
		return
	_wait -= _delta
	if _wait > 0.0:
		return
	_busy = true
	var act: Dictionary = _plan[_idx]
	var kind: String = str(act.get("t", "tap"))
	if kind == "wait":
		_wait = float(act.get("ms", 1000)) / 1000.0
		_idx += 1
		_busy = false
	elif kind == "drag":
		await _drag(float(act.get("x", 0.5)), float(act.get("y", 0.8)),
			float(act.get("x2", 0.5)), float(act.get("y2", 0.4)), int(act.get("ms", 700)))
		_wait = 0.25
		_idx += 1
		_busy = false
	elif kind == "buttons":
		await _tap_buttons(int(act.get("count", 5)))
		_wait = float(act.get("ms", 1200)) / 1000.0
		_idx += 1
		_busy = false
	else:
		_tap(float(act.get("x", 0.5)), float(act.get("y", 0.5)))
		_wait = 0.35
		_idx += 1
		_busy = false
	if _idx >= _plan.size():
		var f := FileAccess.open(MARKER, FileAccess.WRITE)
		if f != null:
			f.store_line("done")
			f.close()
		_log("autopilot done")