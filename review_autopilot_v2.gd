extends Node
# Generic review-recording autopilot v2 — NO per-game hooks.
#
# Armed only when APP_REVIEW_AUTOPILOT == "1"; inert in a normal build.
# v2 adds real DRAG gestures (press -> interpolated motion -> release) because
# most of the puzzle titles are drag-to-place, where tap-only input looks dead.
#
# Optional plan override: APP_REVIEW_PLAN points at a JSON file, a list of
#   {"t":"tap","x":0.5,"y":0.5}
#   {"t":"drag","x":0.3,"y":0.8,"x2":0.5,"y2":0.35,"ms":700}
#   {"t":"wait","ms":1500}
# Coordinates are 0..1 of the visible viewport, so one plan fits every device.
# Without an override a generic tap/drag sweep is used.

const ENV := "APP_REVIEW_AUTOPILOT"
const PLAN_ENV := "APP_REVIEW_PLAN"
const MARKER := "user://autopilot_done"
const LOGPATH := "user://autopilot.log"
const START_DELAY := 3.0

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
	_log("autopilot v2 armed, %d actions" % _plan.size())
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
	# wake the first screen (title / play CTA lives near the middle)
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 1200})
	# drag a few pieces from the lower half up towards the target area
	var pairs := [
		[0.30, 0.78, 0.50, 0.36],
		[0.62, 0.80, 0.46, 0.42],
		[0.80, 0.68, 0.56, 0.44],
		[0.42, 0.72, 0.52, 0.40],
	]
	for pr in pairs:
		p.append({"t": "drag", "x": pr[0], "y": pr[1], "x2": pr[2], "y2": pr[3], "ms": 700})
		p.append({"t": "wait", "ms": 900})
	# exercise the bottom action strip (undo / hint / map / next)
	p.append({"t": "tap", "x": 0.18, "y": 0.92})
	p.append({"t": "wait", "ms": 1200})
	p.append({"t": "tap", "x": 0.36, "y": 0.92})
	p.append({"t": "wait", "ms": 1600})
	p.append({"t": "tap", "x": 0.84, "y": 0.92})
	p.append({"t": "wait", "ms": 2200})
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 1200})
	# a second, slower placement pass so the clip ends on a changed board
	for pr in pairs:
		p.append({"t": "drag", "x": pr[0], "y": pr[1], "x2": pr[2], "y2": pr[3], "ms": 1000})
		p.append({"t": "wait", "ms": 1100})
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 2500})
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
	var steps := 12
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