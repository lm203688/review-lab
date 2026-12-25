extends Node
# Diagnostic autopilot v6 — one-off instrumented run to find out why synthetic
# pointer events are delivered (v5 probe saw them) yet never change the frame.
#
# Logs: scene tree summary, whether the scene exposes a card/map layer,
# what its _pick() returns for our drag start, then tries three delivery paths
# in order of least assumption:
#   1. keyboard events (never consumed by GUI hit-testing)
#   2. touch tap on the HUD row
#   3. direct call into the scene's own _hud_tap(), as a coordinate check
# Inert unless APP_REVIEW_AUTOPILOT == "1".

const ENV := "APP_REVIEW_AUTOPILOT"
const LOGPATH := "user://autopilot.log"

var _log_file: FileAccess = null
var _t := 0.0


func _ready() -> void:
	if OS.get_environment(ENV) != "1":
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_log_file = FileAccess.open(LOGPATH, FileAccess.WRITE)
	_log("v6 diagnostic armed")
	set_process(true)


func _log(msg: String) -> void:
	if _log_file != null:
		_log_file.store_line("%d  %s" % [Time.get_ticks_msec(), msg])
		_log_file.flush()


func _key(code: int) -> void:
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


func _touch(pos: Vector2) -> void:
	var a := InputEventScreenTouch.new()
	a.index = 0
	a.position = pos
	a.pressed = true
	Input.parse_input_event(a)
	var b := InputEventScreenTouch.new()
	b.index = 0
	b.position = pos
	b.pressed = false
	Input.parse_input_event(b)


func _describe(node: Node, depth: int) -> void:
	for c in node.get_children():
		_log("%s- %s (%s) vis=%s" % ["  ".repeat(depth), c.name, c.get_class(), str(c is CanvasItem)])
		if depth < 1:
			_describe(c, depth + 1)


func _process(delta: float) -> void:
	_t += delta
	var scene := get_tree().current_scene
	if scene == null:
		return
	if not is_equal_approx(_t, snappedf(_t, 1.0)):
		pass
	if _t < 3.0:
		return
	if _t >= 3.0 and not _done("desc"):
		_mark("desc")
		_log("root children:")
		_describe(get_tree().root, 0)
		_log("scene=%s scripts=%s" % [str(scene.name), str(scene.get_script())])
		if "card_layer" in scene:
			_log("card_layer=%s" % str(scene.card_layer))
		if "map_layer" in scene:
			_log("map_layer=%s" % str(scene.map_layer))
		if "ZOOM" in scene:
			_log("ZOOM=%s position=%s" % [str(scene.ZOOM), str(scene.position)])
		if scene.has_method("_pick"):
			_log("_pick(0.30,0.78 scaled)=%s" % str(scene._pick(Vector2(54, 250))))
			_log("_pick(0.62,0.80 scaled)=%s" % str(scene._pick(Vector2(111, 256))))
	if _t >= 5.0 and not _done("keyH"):
		_mark("keyH")
		_log("send KEY_H (hint)")
		_key(KEY_H)
	if _t >= 9.0 and not _done("touchhud"):
		_mark("touchhud")
		_log("touch HINT row at 64,295 and MAP at 155,295")
		_touch(Vector2(64, 295))
	if _t >= 11.0 and not _done("direct"):
		_mark("direct")
		if scene.has_method("_hud_tap"):
			_log("direct _hud_tap(64,295)=%s" % str(scene._hud_tap(Vector2(64, 295))))
	if _t >= 13.0 and not _done("keyZ"):
		_mark("keyZ")
		_log("send KEY_Z (undo)")
		_key(KEY_Z)
	if _t >= 16.0 and not _done("finish"):
		_mark("finish")
		_log("diagnostic done")


var _marks: Array = []


func _mark(m: String) -> void:
	_marks.append(m)


func _done(m: String) -> bool:
	return _marks.has(m)