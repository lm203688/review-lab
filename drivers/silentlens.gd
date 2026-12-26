extends SceneTree

# Review demo driver for Echoes: Silent Lens.
# Runs the real build in a real X window and walks a natural session:
# title -> chapter card -> studio (lens, focus, moment, frame the shot) ->
# capture -> star review -> keep -> contact sheet -> chapter card ->
# a second studio shot -> retake -> ending. Screen is grabbed by ffmpeg.

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve_slow() -> void:
	var a: Dictionary = main.state.assignment
	var f := int(a["focal_idx"])
	var fo := int(a["focus_idx"])
	main._on_lens_pressed(f)
	await _wait(1.5)
	main._on_focus_pressed(fo)
	await _wait(1.5)
	var target_m := int(a["moment_idx"])
	var guard := 0
	while main.state.moment_idx != target_m and guard < 4:
		main._on_moment_step(1)
		guard += 1
		await _wait(1.3)
	var pos: Vector2 = a["positions"][fo]
	main.state.set_frame_center(pos)
	main._art.queue_redraw()
	main._sync_studio_ui()
	print("t=%.1f framed" % (Time.get_ticks_msec() / 1000.0))
	await _wait(2.2)


func _run() -> void:
	var save_path := "user://demo_silent_lens_save.json"
	var abs_save := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)
	OS.set_environment("SILENT_LENS_SAVE", save_path)

	main = load("res://scenes/Studio.tscn").instantiate()
	root.add_child(main)
	await _wait(1.5)
	main.meta.set_setting("sound", false)
	main.meta.set_setting("reduce_motion", false)
	main.meta.set_setting("high_contrast", false)
	main._rebuild_ui()
	await _wait(1.0)

	# 1. Title
	await _wait(3.2)

	# 2. Chapter card
	main._show_chapter_card(0, 0)
	await _wait(2.8)

	# 3. First studio brief: pick the lens, the focus and the moment, frame the shot
	main._open_studio(0, "normal")
	await _wait(2.8)
	await _solve_slow()

	# 4. Capture and read the star review
	main._capture_btn.pressed.emit()
	await _wait(3.0)

	# 5. Keep the frame, look at the contact sheet
	main._keep_btn.pressed.emit()
	await _wait(2.2)
	main._show_album()
	await _wait(3.0)

	# 6. Next chapter card
	main._show_chapter_card(1, 6)
	await _wait(2.6)

	# 7. Second studio brief, then retake
	main._open_studio(7, "normal")
	await _wait(2.6)
	await _solve_slow()
	main._capture_btn.pressed.emit()
	await _wait(3.0)
	main._on_retake_pressed()
	await _wait(2.0)

	# 8. Populate a completed gallery and show the ending
	for i in range(main.Data.total_assignments()):
		var a: Dictionary = main.Data.assignment_at(i)
		main.meta.best_stars[str(a["id"])] = 3
		if not main.meta.completed.has(str(a["id"])):
			main.meta.completed.append(str(a["id"]))
	main._show_ending()
	await _wait(3.5)

	print("t=%.1f DEMO DONE" % (Time.get_ticks_msec() / 1000.0))
	await _wait(2.0)
	quit(0)