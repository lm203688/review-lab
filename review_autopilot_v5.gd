extends Node
# Generic review-recording autopilot v5 — NO per-game hooks.
#
# Armed only when APP_REVIEW_AUTOPILOT == "1"; inert in a normal build.
#
# v5 adds an input probe and tri-modal delivery. v3/v4 produced pixel-identical
# frames across every gesture, which means the synthetic events never reached
# the game (not that the game ignored them). So this version:
#   * installs an _input probe that logs every event it actually receives
#     (proves delivery, and shows whether the game's own handlers can see them)
#   * delivers each gesture three ways: Input.parse_input_event(touch),
#     Input.parse_input_event(mouse) and Viewport.push_input(mouse), which
#     bypasses the Input singleton's buffered flush used by movie-maker runs
#
# Optional plan override: APP_REVIEW_PLAN -> JSON list of
#   {"t":"tap","x":0.5,"y":0.5} | {"t":"drag",...} | {"t":"wait","ms":800}
#   {"t":"buttons","count":6,"ms":1200}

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
var _space := Vector2.ZERO
var _probe_count := 0


func _ready() -> void:
	if OS.get_environment(ENV) != "1":
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_log_file = FileAccess.open(LOGPATH, FileAccess.WRITE)
	_plan = _load_plan()
	await get_tree().process_frame
	await get_tree().process_frame
	_space = _resolve_space()
	_log("autopilot v5 armed, %d actions, space=%s" % [_plan.size(), str(_space)])
	set_process_input(true)
	set_process(true)


func _log(msg: String) -> void:
	if _log_file != null:
		_log_file.store_line("%d  %s" % [Time.get_ticks_msec(), msg])
		_log_file.flush()


func _resolve_space() -> Vector2:
	var vp := get_viewport()
	var visible: Vector2 = vp.get_visible_rect().size
	var design := Vector2.ZERO
	var win := get_window()
	if win != null:
		design = Vector2(win.content_scale_size)
	_log("visible_rect=%s content_scale_size=%s" % [str(visible), str(design)])
	if design.x > 1.0 and design.y > 1.0:
		return design
	return visible


func _input(event: InputEvent) -> void:
	if _probe_count >= 12:
		return
	_probe_count += 1
	var kind: String = event.get_class()
	var pos: Vector2 = Vector2.ZERO
	if event is InputEventMouse:
		pos = (event as InputEventMouse).position
	elif event is InputEventScreenTouch:
		pos = (event as InputEventScreenTouch).position
	elif event is InputEventScreenDrag:
		pos = (event as InputEventScreenDrag).position
	_log("probe #%d %s @ %.1f,%.1f" % [_probe_count, kind, pos.x, pos.y])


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
	p.append({"t": "wait", "ms": 900})
	p.append({"t": "drag", "x": 0.30, "y": 0.78, "x2": 0.50, "y2": 0.36, "ms": 700})
	p.append({"t": "wait", "ms": 900})
	p.append({"t": "drag", "x": 0.62, "y": 0.80, "x2": 0.46, "y2": 0.42, "ms": 700})
	p.append({"t": "wait", "ms": 900})
	p.append({"t": "tap", "x": 0.36, "y": 0.92})
	p.append({"t": "wait", "ms": 1600})
	p.append({"t": "tap", "x": 0.86, "y": 0.92})
	p.append({"t": "wait", "ms": 2000})
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 1200})
	p.append({"t": "drag", "x": 0.80, "y": 0.68, "x2": 0.56, "y2": 0.44, "ms": 900})
	p.append({"t": "wait", "ms": 900})
	p.append({"t": "buttons", "count": 6, "ms": 1300})
	p.append({"t": "drag", "x": 0.42, "y": 0.72, "x2": 0.52, "y2": 0.40, "ms": 900})
	p.append({"t": "wait", "ms": 1500})
	p.append({"t": "tap", "x": 0.50, "y": 0.50})
	p.append({"t": "wait", "ms": 2000})
	return p


func _pos(nx: float, ny: float) -> Vector2:
	return Vector2(nx * _space.x, ny * _space.y)


func _send_touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _send_mouse(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	if pressed:
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(ev)
	var vp := get_viewport()
	if vp != null:
		vp.push_input(ev)


func _send_drag(pos: Vector2, rel: Vector2) -> void:
	var td := InputEventScreenDrag.new()
	td.index = 0
	td.position = pos
	td.relative = rel
	Input.parse_input_event(td)
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	mv.relative = rel
	mv.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(mv)
	var vp := get_viewport()
	if vp != null:
		vp.push_input(mv)


func _tap_at(pos: Vector2) -> void:
	_send_touch(pos, true)
	_send_mouse(pos, true)
	_send_touch(pos, false)
	_send_mouse(pos, false)


func _tap(nx: float, ny: float) -> void:
	_tap_at(_pos(nx, ny))
	_log("tap %.3f,%.3f" % [nx, ny])


func _drag(nx: float, ny: float, nx2: float, ny2: float, ms: int) -> void:
	var a := _pos(nx, ny)
	var b := _pos(nx2, ny2)
	_send_touch(a, true)
	_send_mouse(a, true)
	var steps: int = 12
	var step_ms: int = max(16, int(ms / steps))
	for i in range(1, steps + 1):
		await get_tree().create_timer(float(step_ms) / 1000.0).timeout
		var t := float(i) / float(steps)
		_send_drag(a.lerp(b, t), (b - a) / float(steps))
	_send_touch(b, false)
	_send_mouse(b, false)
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
		_tap_at(c)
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
		_log("autopilot done, probe events seen: %d" % _probe_count)