extends Node
# Generic review-recording autopilot v7 — NO per-game hooks.
#
# Inert unless APP_REVIEW_AUTOPILOT == "1".
#
# v6 diagnosis on Shadowplay: synthetic events ARE delivered (probe saw them),
# no card/map layer was blocking, ZOOM=1.0 so design coords are 1:1, but the
# probe taps sat 3 px below the HUD row and the drag starts missed every
# fragment bbox. So v7 keeps the modality mix of v5 and fixes the geometry:
# the bottom control row of these 9:16 Godot builds sits at ~89.5% of the
# design height, and drag starts are spread across the lower third so at
# least one grab lands on a piece.
#
# Optional plan override: APP_REVIEW_PLAN -> JSON list, same action names.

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


func _ready() -> void:
	if OS.get_environment(ENV) != "1":
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_log_file = FileAccess.open(LOGPATH, FileAccess.WRITE)
	_plan = _load_plan()
	await get_tree().process_frame
	await get_tree().process_frame
	_space = _resolve_space()
	_log("autopilot v7 armed, %d actions, space=%s" % [_plan.size(), str(_space)])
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
	# HUD row of the 9:16 layout sits just under 90% of the design height.
	p.append({"t": "tap", "x": 0.333, "y": 0.895})
	p.append({"t": "wait", "ms": 2600})
	p.append({"t": "tap", "x": 0.822, "y": 0.895})
	p.append({"t": "wait", "ms": 2600})
	p.append({"t": "key", "code": "escape"})
	p.append({"t": "wait", "ms": 1200})
	# Sweep drag starts across the piece field; one of them grabs a fragment.
	p.append({"t": "drag", "x": 0.30, "y": 0.72, "x2": 0.44, "y2": 0.52, "ms": 900})
	p.append({"t": "wait", "ms": 700})
	p.append({"t": "drag", "x": 0.62, "y": 0.76, "x2": 0.50, "y2": 0.55, "ms": 900})
	p.append({"t": "wait", "ms": 700})
	p.append({"t": "drag", "x": 0.45, "y": 0.66, "x2": 0.52, "y2": 0.50, "ms": 900})
	p.append({"t": "wait", "ms": 700})
	p.append({"t": "drag", "x": 0.80, "y": 0.70, "x2": 0.58, "y2": 0.50, "ms": 900})
	p.append({"t": "wait", "ms": 700})
	p.append({"t": "drag", "x": 0.22, "y": 0.66, "x2": 0.40, "y2": 0.48, "ms": 900})
	p.append({"t": "wait", "ms": 700})
	p.append({"t": "drag", "x": 0.55, "y": 0.74, "x2": 0.48, "y2": 0.50, "ms": 900})
	p.append({"t": "wait", "ms": 1200})
	p.append({"t": "tap", "x": 0.333, "y": 0.895})
	p.append({"t": "wait", "ms": 2600})
	p.append({"t": "tap", "x": 0.50, "y": 0.45})
	p.append({"t": "wait", "ms": 2000})
	p.append({"t": "buttons", "count": 4, "ms": 900})
	p.append({"t": "wait", "ms": 1500})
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


func _key(name: String) -> void:
	var code := KEY_ESCAPE
	if name == "hint":
		code = KEY_H
	elif name == "undo":
		code = KEY_Z
	elif name == "map":
		code = KEY_M
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventKey.new()
	up.keycode = code
	up.physical_keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	_log("key %s" % name)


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
			continue
		_tap_at(b.get_global_rect().get_center())
		_log("button %s" % label)
		done += 1
		await get_tree().create_timer(1.1).timeout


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
	elif kind == "key":
		_key(str(act.get("code", "escape")))
		_wait = 0.5
		_idx += 1
		_busy = false
	elif kind == "buttons":
		await _tap_buttons(int(act.get("count", 4)))
		_wait = float(act.get("ms", 1000)) / 1000.0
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