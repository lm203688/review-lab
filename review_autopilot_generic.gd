extends Node
# Generic review-recording autopilot — NO per-game hooks.
#
# Armed only when the env var below is "1"; in a normal build it is inert.
# It drives the app with real pointer events: first it taps visible buttons
# (start / continue / next), then it sweeps a 3x3 grid over the play area,
# alternating with the bottom action strip, which is enough to make any
# tap-to-play puzzle visibly respond on camera.
#
# Writes user://autopilot_done when the scripted run finishes so the capture
# workflow can stop recording early.

const ENV := "APP_REVIEW_AUTOPILOT"
const MARKER := "user://autopilot_done"
const LOGPATH := "user://autopilot.log"

var _log_file: FileAccess = null
var _plan: Array = []          # [[nx, ny, wait_after], ...] in 0..1 screen space
var _idx := 0
var _wait := 0.0
var _started := false


func _ready() -> void:
	if OS.get_environment(ENV) != "1":
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_log_file = FileAccess.open(LOGPATH, FileAccess.WRITE)
	_plan = _build_plan()
	_log("autopilot armed, %d steps" % _plan.size())
	set_process(true)


func _log(msg: String) -> void:
	if _log_file != null:
		_log_file.store_line("%d  %s" % [Time.get_ticks_msec(), msg])
		_log_file.flush()


func _build_plan() -> Array:
	var p: Array = []
	# 1) start / continue: the middle and lower-middle of the title screen
	p.append([0.50, 0.50, 2.2])
	p.append([0.50, 0.62, 2.0])
	p.append([0.50, 0.74, 2.2])
	# 2) two passes over a 3x3 grid, then a bottom-strip tap (hint / next / menu)
	for pass_i in 2:
		for gy in [0.34, 0.50, 0.66]:
			for gx in [0.24, 0.50, 0.76]:
				p.append([gx, gy, 1.5])
		p.append([0.50, 0.90, 1.8])
		p.append([0.82, 0.90, 1.6])
	# 3) a third, slower pass so the clip ends on a visibly changed board
	for gy in [0.42, 0.58]:
		for gx in [0.30, 0.50, 0.70]:
			p.append([gx, gy, 1.8])
	p.append([0.50, 0.50, 3.0])
	return p


func _visible_buttons(node: Node, out: Array) -> void:
	if node is BaseButton and is_instance_valid(node):
		var b := node as BaseButton
		if b.is_visible_in_tree() and b.size.x > 8.0 and b.size.y > 8.0:
			out.append(b)
	for c in node.get_children():
		_visible_buttons(c, out)


func _button_center() -> Variant:
	var list: Array = []
	var scene := get_tree().current_scene
	if scene == null:
		return null
	_visible_buttons(scene, list)
	if list.is_empty():
		return null
	# prefer the widest button in the lower half of the screen: usually the CTA
	var best: BaseButton = null
	var best_area := 0.0
	for b in list:
		var r: Rect2 = b.get_global_rect()
		if r.size.x * r.size.y > best_area:
			best_area = r.size.x * r.size.y
			best = b
	if best == null:
		return null
	return best.get_global_rect().get_center()


func _tap(pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	ev.global_position = pos
	Input.parse_input_event(ev)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	Input.parse_input_event(up)
	_log("tap %.0f,%.0f" % [pos.x, pos.y])


func _process(delta: float) -> void:
	if _idx >= _plan.size():
		return
	if not _started:
		_wait -= delta
		if _wait > -4.0:
			return
		_started = true
		_log("first tap")
	_wait -= delta
	if _wait > 0.0:
		return
	var step: Array = _plan[_idx]
	var screen := Vector2(get_viewport().get_visible_rect().size)
	var pos := Vector2(step[0] * screen.x, step[1] * screen.y)
	# on the title screen a real button is more reliable than a blind coordinate
	if _idx < 3:
		var c = _button_center()
		if c != null:
			pos = c
	_tap(pos)
	_wait = float(step[2])
	_idx += 1
	if _idx >= _plan.size():
		var f := FileAccess.open(MARKER, FileAccess.WRITE)
		if f != null:
			f.store_line("done")
			f.close()
		_log("autopilot done")