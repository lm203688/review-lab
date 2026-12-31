extends SceneTree

# Review demo driver for Compile Errors: The Star Chart (Volume II, Book 15).
# Natural real-window session: coach -> chart 1 given-star refusal, conflict and undo,
# taps-spent lock and undo/restart recovery, hint and clean solve -> chart 2 clean solve ->
# chart 8 hint and clean solve -> chart index chapters -> ledger notes and detail ->
# manual -> daily chart -> settings -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve_missing(step: float) -> int:
	var taps := 0
	for idx in E.solution_indices(main.level):
		if E.is_given(main.level, int(idx)):
			continue
		main._on_button("cell:%d" % int(idx))
		taps += 1
		await _wait(step)
	if taps > 0:
		await _wait(1.4)
	return taps


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://star_chart_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2027-01-01"
	print("DEMO start screen=", main.screen)

	# 1. First-run coach card.
	await _wait(3.8)

	# 2. OPEN THE FIRST CHART -> chart 1 (5x5, 4 pinned stars, par 1, budget 11).
	main._on_button("coach_start")
	await _wait(2.8)
	print("DEMO chart01 screen=", main.screen, " idx=", main.level_index, " n=", E.grid_size(main.level), " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))

	# Pinned star refusal: tap an already charted star.
	main._on_button("cell:2")
	await _wait(1.8)
	print("DEMO pinned message=", main.message, " taps=", main.taps_used)

	# Conflict: place a star on the same row as a pinned star, then undo.
	main._on_button("cell:0")
	await _wait(1.6)
	print("DEMO conflict message=", main.message, " taps=", main.taps_used)
	main._undo()
	await _wait(1.6)

	# 3. Spend the budget on one cell until TAPS SPENT, then undo recovery and restart.
	main._restart()
	await _wait(1.4)
	var budget: int = int(main.level.get("budget", 11))
	while not main.failed and main.taps_used < budget + 1:
		main._on_button("cell:0")
		await _wait(0.35)
	await _wait(3.0)
	print("DEMO chart01 failed=", main.failed, " taps=", main.taps_used, " budget=", budget, " message=", main.message)
	main._undo()
	await _wait(1.8)
	main._restart()
	await _wait(2.0)

	# 4. HINT, then solve chart 1 clean.
	main._hint()
	await _wait(2.2)
	print("DEMO chart01 hint=", main.message)
	var t1: int = await _solve_missing(0.8)
	await _wait(3.0)
	print("DEMO chart01 solved=", main.solved, " rating=", main.run_rating, " taps=", t1)

	# 5. NEXT -> chart 2 clean solve.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO chart02 idx=", main.level_index, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	var t2: int = await _solve_missing(0.6)
	await _wait(2.8)
	print("DEMO chart02 solved=", main.solved, " rating=", main.run_rating, " taps=", t2)

	# 6. Chart 8 (index 7): hint and clean solve.
	main._start_level(7, true)
	await _wait(2.6)
	print("DEMO chart08 idx=", main.level_index, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.2)
	print("DEMO chart08 hint=", main.message)
	var t3: int = await _solve_missing(0.7)
	await _wait(3.0)
	print("DEMO chart08 solved=", main.solved, " rating=", main.run_rating, " taps=", t3)

	# 7. CHART INDEX: chapter tabs and back to title.
	main._on_button("pages")
	await _wait(2.6)
	print("DEMO ledger screen=", main.screen, " chapter=", main.chapter_view)
	main._on_button("ch:4")
	await _wait(2.0)
	main._on_button("ch:5")
	await _wait(2.0)
	main._on_button("ledger_back")
	await _wait(2.2)

	# 8. LEDGER NOTES and note detail, second notes page.
	main._on_button("notes")
	await _wait(2.6)
	print("DEMO notes screen=", main.screen)
	main._on_button("note:0")
	await _wait(2.8)
	print("DEMO note detail screen=", main.screen)
	main._on_button("detail_back")
	await _wait(2.0)
	main._on_button("notes_next")
	await _wait(2.0)
	main._on_button("notes_back")
	await _wait(2.2)

	# 9. HOW TO PLAY.
	main._on_button("manual")
	await _wait(3.0)
	main._on_button("manual_back")
	await _wait(2.4)

	# 10. DAILY CHART for the fixed demo date.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " n=", E.grid_size(main.level), " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	var t4: int = await _solve_missing(0.7)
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
