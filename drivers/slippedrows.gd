extends SceneTree

# Review demo driver for Compile Errors: Slipped Rows (Volume II, Book 12).
# Drives the real Godot UI through: coach -> form 1 clean solve -> form 2 hint + solve ->
# form 8 undo, hint, press stopped, undo recovery, restart, clean solve ->
# form index -> press notes -> manual -> daily slip -> settings -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve_with_taps(main_node) -> int:
	var sol: Array = E.solution_offsets(main_node.level)
	var cc: int = E.col_count(main_node.level)
	var taps := 0
	for r in range(sol.size()):
		if main_node.solved or main_node.failed:
			break
		var cur: int = int(main_node.row_offsets[r]) if r < main_node.row_offsets.size() else 0
		var steps: int = (int(sol[r]) - cur + cc) % cc
		for _k in range(steps):
			main_node._toggle_row(r)
			taps += 1
			await _wait(0.8)
	if taps > 0:
		await _wait(1.4)
	return taps


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://slipped_rows_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2026-12-30"
	print("DEMO start screen=", main.screen)

	# 1. First-run coach card
	await _wait(3.8)

	# 2. OPEN THE FIRST FORM -> form 1, one tap seals at par
	main._on_button("coach_start")
	await _wait(2.8)
	print("DEMO form01", main.screen, " idx=", main.level_index, " rows=", E.row_count(main.level), " par=", main.level.get("par", 0))
	var t1: int = await _solve_with_taps(main)
	await _wait(3.0)
	print("DEMO form01 solved=", main.solved, " rating=", main.run_rating, " taps=", t1)

	# 3. NEXT -> form 2; hint, then solve with taps
	main._on_button("next")
	await _wait(2.6)
	print("DEMO form02", main.level_index, " rows=", E.row_count(main.level), " par=", main.level.get("par", 0))
	main._on_button("hint")
	await _wait(2.0)
	var t2: int = await _solve_with_taps(main)
	await _wait(2.8)
	print("DEMO form02 solved=", main.solved, " rating=", main.run_rating, " taps=", t2)

	# 4. Chapter II form 8: undo, hint, press limit, undo recovery, restart, clean solve
	main._start_level(7, false)
	await _wait(2.8)
	print("DEMO form08", main.level_index, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	var sol: Array = E.solution_offsets(main.level)
	var good := -1
	var wrong := -1
	for r in range(sol.size()):
		if int(sol[r]) != 0 and good < 0:
			good = r
		if int(sol[r]) == 0 and wrong < 0:
			wrong = r
	if wrong < 0:
		wrong = 0
	if good >= 0:
		main._toggle_row(good)
		await _wait(1.4)
		main._undo()
		await _wait(1.6)
	main._hint()
	await _wait(2.0)
	if wrong >= 0:
		var budget: int = int(main.level.get("budget", 8))
		for _k in range(budget + 1):
			if main.failed:
				break
			main._toggle_row(wrong)
			await _wait(0.42)
		await _wait(2.2)
		print("DEMO form08 press failed=", main.failed, " turns=", main.turns_used, " budget=", budget)
		if main.history.size() > 0:
			main._undo()
			await _wait(1.8)
	main._restart()
	await _wait(2.2)
	var t3: int = await _solve_with_taps(main)
	await _wait(3.0)
	print("DEMO form08 solved=", main.solved, " rating=", main.run_rating, " taps=", t3)

	# 5. FORM INDEX
	main._on_button("pages")
	await _wait(2.8)
	print("DEMO ledger screen=", main.screen)
	main._on_button("ch_next")
	await _wait(2.0)
	main._on_button("ledger_back")
	await _wait(2.6)

	# 6. PRESS NOTES and note detail
	main._on_button("codex")
	await _wait(2.8)
	print("DEMO notes screen=", main.screen)
	if not main.notes.is_empty():
		var lid := str((main.notes[0] as Dictionary).get("id", ""))
		if bool(main.progress["seen"].get(lid, false)):
			main._on_button("note:0")
			await _wait(2.8)
			main._on_button("detail_back")
			await _wait(2.2)
	main._on_button("codex_next")
	await _wait(2.0)
	main._on_button("codex_back")
	await _wait(2.4)

	# 7. HOW TO PLAY
	main._on_button("manual")
	await _wait(2.8)
	main._on_button("manual_back")
	await _wait(2.4)

	# 8. DAILY SLIP for 30 DEC 2026
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily", main.daily_date, " rows=", E.row_count(main.level), " par=", main.level.get("par", 0))
	var t4: int = await _solve_with_taps(main)
	await _wait(2.8)
	print("DEMO daily solved=", main.solved, " rating=", main.run_rating, " taps=", t4)
	main._on_button("next")
	await _wait(2.6)

	# 9. SETTINGS: toggle sound off and back on
	main._on_button("settings")
	await _wait(2.6)
	main._on_button("sound")
	await _wait(1.4)
	main._on_button("sound")
	await _wait(2.2)
	main._on_button("back_settings")
	await _wait(2.4)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size())
	quit(0)
