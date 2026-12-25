extends SceneTree

# Review demo driver for Echoes: The Last Spoon.
# Runs the real game in a real X window and walks a natural session:
# title -> chapter 1 -> night 1 (progressive pour, promise, seal) -> ledger
# -> chapter 2 -> night 8 (partial pour + scroll) -> how to play -> settings
# -> dawn ending -> title. Screen is grabbed by ffmpeg (x11grab), so the video
# shows the shipped build rendering, not a mock-up.

const Data = preload("res://scripts/data.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	var save_rel := "user://demo_last_spoon_save.json"
	var abs_save := ProjectSettings.globalize_path(save_rel)
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)
	OS.set_environment("LAST_SPOON_SAVE", save_rel)

	main = load("res://scenes/Studio.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.2)
	main.meta.set_setting("sound", false)
	main.meta.set_setting("reduce_motion", false)
	main.meta.set_setting("high_contrast", false)
	main.meta.save_file()

	# 1. Title
	main._show_title()
	await _wait(4.0)

	# 2. Chapter 1 poster
	main._show_chapter(0, "title")
	await _wait(3.0)

	# 3. Night 1 table
	main._open_level(0, false)
	await _wait(3.0)

	var lv: Dictionary = Data.night_at(0)
	var chars: Array = lv["characters"]
	var sol: Dictionary = lv["solution"]
	var door: int = int(lv["door"])

	# 4. Pick the first diner, then pour one portion at a time so the pour is visible
	main._on_first_pressed(str(chars[0]))
	await _wait(1.2)
	var target: Dictionary = {}
	for c in chars:
		target[str(c)] = int(sol.get(str(c), 0))
	var running: Dictionary = {}
	for c in chars:
		running[str(c)] = 0
	for step in range(5):
		var moved := false
		for c in chars:
			var key := str(c)
			if int(running[key]) < int(target[key]):
				running[key] = int(running[key]) + 1
				moved = true
		if not moved:
			break
		main.state.set_amounts(running, 1)
		main._refresh_night()
		await _wait(1.4)

	# 5. Exact pour plus the door setting, then the promise
	main.state.set_amounts(sol, door)
	main._refresh_night()
	await _wait(1.5)
	main._on_promise_pressed("mercy")
	await _wait(1.8)

	# 6. Seal the night
	main._on_seal_pressed()
	await _wait(4.0)

	# 7. Ledger
	main._show_ledger()
	await _wait(3.0)

	# 8. Chapter 2 poster
	main._show_chapter(1, "ledger")
	await _wait(2.5)

	# 9. Night 8 (chapter 2) partial pour, then scroll the long table
	main._open_level(7, false)
	await _wait(2.5)
	var lv7: Dictionary = Data.night_at(7)
	var c0 := str(lv7["characters"][0])
	var partial: Dictionary = {}
	for c in lv7["characters"]:
		partial[str(c)] = 1
	partial[c0] = int(lv7["solution"][c0])
	main.state.set_amounts(partial, 1)
	main._on_first_pressed(c0)
	main._refresh_night()
	await _wait(1.5)
	await _scroll_to(320, 1.0)
	await _wait(1.0)
	await _scroll_to(700, 1.0)
	await _wait(2.0)

	# 10. How to play
	main._show_howto()
	await _wait(3.0)

	# 11. Settings
	main._show_settings()
	await _wait(2.5)

	# 12. Seed a finished ledger so the dawn ending can be shown
	main.meta.reset_all()
	main.meta.set_setting("sound", false)
	main.meta.set_setting("reduce_motion", false)
	main.meta.set_setting("high_contrast", false)
	for i in range(Data.TOTAL_NIGHTS):
		var lv_i: Dictionary = Data.night_at(i)
		var who := str(lv_i["characters"][i % lv_i["characters"].size()])
		main.meta.record_night(str(lv_i["id"]), 3, 0, "mercy" if i >= 3 else "order", who)
	main.meta.save_file()
	main._show_ending()
	await _wait(4.0)

	# 13. Closing title
	main._show_title()
	await _wait(3.0)

	print("DEMO DONE")
	quit(0)


func _scroll_to(target_y: int, dur: float) -> void:
	if main == null or main._night_scroll == null:
		return
	var start: int = int(main._night_scroll.scroll_vertical)
	var steps := 20
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		main._night_scroll.scroll_vertical = int(round(float(start) + (float(target_y) - float(start)) * t))
		await create_timer(dur / float(steps)).timeout