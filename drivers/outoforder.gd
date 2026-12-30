extends SceneTree

# Review demo driver for Compile Errors: Out of Order (Volume II, Book 13).
# Natural real-window session: coach -> proof 1 tap, undo, ink spent, undo recovery,
# restart, hint and clean solve -> proof 2 clean solve -> proof 8 hint and clean solve ->
# proof index chapters -> press notes and detail -> manual -> daily proof -> settings -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _first_movable(i0: int = 0) -> int:
	var n: int = E.grid_size(main.level)
	for i in range(i0, n * n):
		if not E.is_given(main.level, i):
			return i
	return -1


func _solve_with_taps(step: float) -> int:
	var sol: Array = E.solution_values(main.level)
	var n: int = E.grid_size(main.level)
	var taps := 0
	for i in range(n * n):
		if E.is_given(main.level, i):
			continue
		var guard := 0
		while not main.solved and not main.failed and int(main.cells[i]) != int(sol[i]) and guard <= n:
			main._toggle_cell(i)
			taps += 1
			guard += 1
			await _wait(step)
	if taps > 0:
		await _wait(1.4)
	return taps


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://struck_proof_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2026-12-31"
	print("DEMO start screen=", main.screen)

	# 1. First-run coach card.
	await _wait(3.8)

	# 2. OPEN THE FIRST PROOF -> proof 1, one tap and undo.
	main._on_button("coach_start")
	await _wait(2.8)
	print("DEMO proof01 screen=", main.screen, " idx=", main.level_index, " n=", E.grid_size(main.level), " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	var c: int = _first_movable(0)
	for _k in range(3):
		main._toggle_cell(c)
		await _wait(0.8)
	await _wait(1.0)
	main._undo()
	await _wait(1.6)

	# 3. Spend the budget on one movable cell until INK SPENT, then undo recovery and restart.
	var budget: int = int(main.level.get("budget", 19))
	while not main.failed and main.taps_used < budget + 1:
		main._toggle_cell(c)
		await _wait(0.22)
	await _wait(2.6)
	print("DEMO proof01 failed=", main.failed, " taps=", main.taps_used, " budget=", budget)
	main._undo()
	await _wait(1.8)
	main._restart()
	await _wait(2.0)

	# 4. HINT, then solve proof 1 clean.
	main._hint()
	await _wait(2.2)
	var t1: int = await _solve_with_taps(0.55)
	await _wait(3.0)
	print("DEMO proof01 solved=", main.solved, " rating=", main.run_rating, " taps=", t1)

	# 5. NEXT -> proof 2 clean solve.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO proof02 idx=", main.level_index, " par=", main.level.get("par", 0))
	var t2: int = await _solve_with_taps(0.45)
	await _wait(2.8)
	print("DEMO proof02 solved=", main.solved, " rating=", main.run_rating, " taps=", t2)

	# 6. Proof 8: hint and clean solve.
	main._start_level(7, true)
	await _wait(2.6)
	print("DEMO proof08 idx=", main.level_index, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.0)
	var t3: int = await _solve_with_taps(0.5)
	await _wait(3.0)
	print("DEMO proof08 solved=", main.solved, " rating=", main.run_rating, " taps=", t3)

	# 7. PROOF INDEX: chapter tabs and next chapter.
	main._on_button("pages")
	await _wait(2.6)
	print("DEMO ledger screen=", main.screen, " chapter=", main.chapter_view)
	main._on_button("ch_next")
	await _wait(1.8)
	main._on_button("ch:4")
	await _wait(2.2)
	main._on_button("ledger_back")
	await _wait(2.4)

	# 8. PRESS NOTES and note detail, page 2.
	main._on_button("codex")
	await _wait(2.6)
	print("DEMO notes screen=", main.screen)
	main._on_button("note:0")
	await _wait(2.8)
	main._on_button("detail_back")
	await _wait(2.0)
	main._on_button("codex_next")
	await _wait(2.0)
	main._on_button("codex_back")
	await _wait(2.2)

	# 9. HOW TO PASS A PROOF.
	main._on_button("manual")
	await _wait(3.0)
	main._on_button("manual_back")
	await _wait(2.4)

	# 10. DAILY PROOF for the current date.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily key=", main.daily_date, " n=", E.grid_size(main.level), " par=", main.level.get("par", 0))
	var t4: int = await _solve_with_taps(0.12)
	await _wait(3.0)
	print("DEMO daily solved=", main.solved, " rating=", main.run_rating, " taps=", t4)
	main._on_button("next")
	await _wait(2.4)

	# 11. SETTINGS: toggle sound off and on, then title.
	main._on_button("settings")
	await _wait(2.4)
	main._on_button("sound")
	await _wait(1.2)
	main._on_button("sound")
	await _wait(1.8)
	main._on_button("back_settings")
	await _wait(2.2)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size())
	quit(0)
