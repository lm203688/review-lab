extends SceneTree

# Review demo driver for Foldmark.
# Runs the real build in a real X window and walks a natural session:
# menu -> chapters -> chapter 1 letters -> level 01 (hint, then the folds) ->
# chapters -> chapter 2 letters -> a longer strip (hint + two folds) -> menu ->
# today's Daily Fold (hint + folds) -> menu. Screen is grabbed by ffmpeg.

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _fold_steps(limit: int = 8) -> void:
	var steps: Array = main.current.get("solution", [])
	var done := 0
	for m in steps:
		if main.is_solved or done >= limit:
			break
		main._attempt_fold(String(m[0]), int(m[1]))
		done += 1
		print("t=%.1f fold %s %s" % [Time.get_ticks_msec() / 1000.0, String(m[0]), str(m[1])])
		await _wait(1.7)


func _run() -> void:
	var sp := "/tmp/foldmark_demo_save.json"
	if FileAccess.file_exists(sp):
		DirAccess.remove_absolute(sp)

	main = load("res://scenes/Foldmark.tscn").instantiate()
	main.save_path_override = sp
	root.add_child(main)
	await _wait(1.5)

	# some prior progress so the menus look lived-in
	for i in [0, 1]:
		main._start_level(i)
		for m in (main.current["solution"] as Array):
			if main.is_solved:
				break
			main._attempt_fold(String(m[0]), int(m[1]))

	# 1. Menu
	main._show_menu()
	main.toast_t = 0.0
	await _wait(3.0)

	# 2. Chapter list
	main._show_chapters()
	main.toast_t = 0.0
	await _wait(3.0)

	# 3. Chapter 1 letters
	main._show_letters(0)
	main.toast_t = 0.0
	await _wait(2.6)

	# 4. Level 02: hint first, then fold it
	main._start_level(2)
	main.toast_t = 0.0
	await _wait(2.4)
	main._show_hint()
	await _wait(2.2)
	await _fold_steps(6)
	await _wait(3.0)

	# 5. Chapter 2 letters
	main._show_chapters()
	main.toast_t = 0.0
	await _wait(2.2)
	main._show_letters(1)
	main.toast_t = 0.0
	await _wait(2.6)

	# 6. A longer strip in chapter 2: hint, then fold it in stages
	main._start_level(30)
	main.toast_t = 0.0
	await _wait(2.4)
	main._show_hint()
	await _wait(2.2)
	await _fold_steps(4)
	await _wait(2.6)

	# 7. Back to the menu, then today's Daily Fold
	main._show_menu()
	main.toast_t = 0.0
	await _wait(3.0)
	main._start_daily("")
	main.toast_t = 0.0
	await _wait(2.6)
	main._show_hint()
	await _wait(2.0)
	await _fold_steps(4)
	await _wait(3.0)

	# 8. Menu again
	main._show_menu()
	main.toast_t = 0.0
	await _wait(3.0)

	print("t=%.1f DEMO DONE" % (Time.get_ticks_msec() / 1000.0))
	await _wait(2.0)
	quit(0)