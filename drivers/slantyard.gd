extends SceneTree

# Review demo driver for Compile Errors: The Slant Yard (Volume II, Book 16).
# Natural real-window session: coach -> Bay 01 conflict and undo -> hint ->
# clean solve at par -> Bay 02 hint and clean solve -> Bay 03 -> bay index
# chapters -> press notes and detail -> manual -> daily bay -> settings -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve_clean(step: float) -> int:
	var taps := 0
	var sol: Array = E.solution_cells(main.level)
	for idx in range(sol.size()):
		var steps: int = E.taps_to_solution(main.level, main.cells, idx)
		for _k in range(steps):
			main._on_button("cell:%d" % idx)
			taps += 1
			await _wait(step)
			if main.solved:
				break
		if main.solved:
			break
	if taps > 0:
		await _wait(1.4)
	return taps


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://slant_yard_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2027-01-01"
	print("DEMO start screen=", main.screen)

	# 1. First-run coach card.
	await _wait(4.0)

	# 2. OPEN THE FIRST BAY -> Bay 01 (5x5, par 37, budget 47).
	main._on_button("coach_start")
	await _wait(3.0)
	print("DEMO bay01 screen=", main.screen, " idx=", main.level_index, " n=", E.grid_size(main.level), " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))

	# Conflict: place one wrong brace at cell 1 (row 1 col 2) so joint row 1 col 3 is overfull, then UNDO.
	main._on_button("cell:1")
	await _wait(2.0)
	print("DEMO conflict message=", main.message, " taps=", main.taps_used)
	main._undo()
	await _wait(1.8)
	print("DEMO undo message=", main.message, " taps=", main.taps_used)

	# 3. HINT, then solve Bay 01 clean at par.
	main._hint()
	await _wait(2.2)
	print("DEMO bay01 hint=", main.message)
	var t1: int = await _solve_clean(0.24)
	await _wait(3.0)
	print("DEMO bay01 solved=", main.solved, " rating=", main.run_rating, " taps=", t1)

	# 4. NEXT -> Bay 02: hint and clean solve.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO bay02 idx=", main.level_index, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.2)
	print("DEMO bay02 hint=", main.message)
	var t2: int = await _solve_clean(0.24)
	await _wait(3.0)
	print("DEMO bay02 solved=", main.solved, " rating=", main.run_rating, " taps=", t2)

	# 5. NEXT -> Bay 03, then BAY INDEX with chapters.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO bay03 idx=", main.level_index, " n=", E.grid_size(main.level))
	main._on_button("pages")
	await _wait(2.6)
	print("DEMO ledger screen=", main.screen, " chapter=", main.chapter_view)
	main._on_button("ch:5")
	await _wait(2.0)
	main._on_button("ledger_back")
	await _wait(2.2)

	# 6. PRESS NOTES and note detail (The Spent Chalk unlocked by Bay 01).
	main._on_button("notes")
	await _wait(2.8)
	print("DEMO notes screen=", main.screen, " page=", main.notes_page)
	main._on_button("note:0")
	await _wait(3.0)
	print("DEMO note detail screen=", main.screen, " idx=", main.note_detail)
	main._on_button("detail_back")
	await _wait(1.8)
	main._on_button("notes_back")
	await _wait(2.0)

	# 7. HOW TO READ A SLANT BAY.
	main._on_button("manual")
	await _wait(3.2)
	print("DEMO manual screen=", main.screen)
	main._on_button("manual_back")
	await _wait(2.0)

	# 8. DAILY BAY for the fixed demo date.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " n=", E.grid_size(main.level), " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.4)
	print("DEMO daily hint=", main.message)
	main._on_button("cell:0")
	await _wait(0.7)
	main._on_button("cell:0")
	await _wait(0.7)
	main._undo()
	await _wait(1.2)
	print("DEMO daily undo message=", main.message)
	main._on_button("back_title")
	await _wait(2.2)

	# 9. SETTINGS: toggle sound off and on, then title.
	main._on_button("settings")
	await _wait(2.6)
	print("DEMO settings screen=", main.screen)
	main._on_button("sound")
	await _wait(1.3)
	main._on_button("sound")
	await _wait(1.3)
	main._on_button("back_settings")
	await _wait(2.0)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size())
	quit(0)
