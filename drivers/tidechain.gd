extends SceneTree

# Review demo driver for Compile Errors: The Tide Chain (Volume II, Book 18).
# Natural real-window session: coach -> Crossing 01 double line, crossing refusal,
# overfull warning, undo, hint, clean par solve -> Crossing 02 hint and par solve ->
# 6x6 Crossing 16 -> 7x7 Crossing 46 -> final Crossing 90 peek -> index chapters ->
# Press Notes and detail -> HOW TO PLAY -> daily chain -> settings -> title.

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _clear_selection() -> void:
	if main.eng != null and int(main.eng.selected) >= 0:
		main._tap_sea()
		await _wait(0.18)


func _edge_index(a: int, b: int) -> int:
	var e = main.eng
	for i in range(e.edges.size()):
		var ed: Dictionary = e.edges[i]
		if (int(ed["a"]) == a and int(ed["b"]) == b) or (int(ed["a"]) == b and int(ed["b"]) == a):
			return i
	return -1


func _solve_remaining(step: float) -> int:
	var taps := 0
	var e = main.eng
	var sol: Array = e.solution.duplicate()
	for item in sol:
		var ed: Dictionary = item
		var a: int = int(ed["a"])
		var b: int = int(ed["b"])
		var mult: int = int(ed["mult"])
		var ei: int = _edge_index(a, b)
		if ei < 0:
			continue
		while int(e.links[ei]) != mult:
			await _clear_selection()
			main._on_button("island:%d" % a)
			await _wait(step * 0.55)
			main._on_button("island:%d" % b)
			taps += 1
			await _wait(step)
			if bool(main.solved):
				break
		if bool(main.solved):
			break
	if taps > 0 and not bool(main.solved):
		await _wait(1.0)
	return taps


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://tide_chain_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2027-01-01"
	print("DEMO start screen=", main.screen)

	# 1. First-run coach card.
	await _wait(4.0)

	# 2. OPEN THE FIRST CROSSING -> Crossing 01 (5x5, nine islands, par 10, budget 20).
	main._on_button("coach_start")
	await _wait(3.0)
	print("DEMO crossing01 screen=", main.screen, " idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))

	# Build one real solution double: row 3 col 2 (island 4, clue 3) to row 4 col 2 (island 6, clue 3).
	main._on_button("island:4")
	await _wait(0.7)
	main._on_button("island:6")
	await _wait(1.4)
	print("DEMO single message=", main.message, " taps=", main.eng.taps)
	main._on_button("island:6")
	await _wait(1.8)
	print("DEMO double message=", main.message, " taps=", main.eng.taps)

	# Crossing refusal: add row1 col2 (1) to row3 col2 (4), then try row2 col1 (2) to row2 col4 (3).
	await _clear_selection()
	main._on_button("island:1")
	await _wait(0.6)
	main._on_button("island:4")
	await _wait(1.4)
	print("DEMO vertical line message=", main.message, " taps=", main.eng.taps)
	await _clear_selection()
	main._on_button("island:2")
	await _wait(0.6)
	main._on_button("island:3")
	await _wait(2.0)
	print("DEMO crossing message=", main.message, " taps=", main.eng.taps)
	main._on_button("undo")
	await _wait(1.8)
	print("DEMO undo message=", main.message, " taps=", main.eng.taps)

	# Overfull warning: row3 col2 (4) to row3 col3 (5, clue 1) once is legal, twice overfills it.
	await _clear_selection()
	main._on_button("island:4")
	await _wait(0.6)
	main._on_button("island:5")
	await _wait(1.2)
	main._on_button("island:5")
	await _wait(2.0)
	print("DEMO overfull message=", main.message, " taps=", main.eng.taps)
	main._on_button("undo")
	await _wait(1.6)
	print("DEMO undo2 message=", main.message, " taps=", main.eng.taps)

	# HINT, then solve Crossing 01 clean at par from the remaining board.
	await _clear_selection()
	main._hint()
	await _wait(2.2)
	print("DEMO crossing01 hint=", main.message)
	var t1: int = await _solve_remaining(0.26)
	await _wait(3.0)
	print("DEMO crossing01 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t1)

	# 3. NEXT -> Crossing 02: hint and clean par solve.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO crossing02 idx=", main.level_index, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.2)
	print("DEMO crossing02 hint=", main.message)
	var t2: int = await _solve_remaining(0.24)
	await _wait(3.0)
	print("DEMO crossing02 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t2)

	# 4. Index -> chapter II -> Crossing 16 (6x6): hint and clean par solve.
	main._on_button("pages")
	await _wait(2.4)
	print("DEMO index screen=", main.screen, " chapter=", main.chapter_view)
	main._on_button("ch:1")
	await _wait(1.8)
	main._on_button("lvl:15")
	await _wait(2.4)
	print("DEMO crossing16 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.0)
	print("DEMO crossing16 hint=", main.message)
	var t16: int = await _solve_remaining(0.22)
	await _wait(2.8)
	print("DEMO crossing16 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t16)

	# 5. Index -> chapter IV -> Crossing 46 (7x7): hint and clean par solve.
	main._on_button("pages")
	await _wait(2.2)
	main._on_button("ch:3")
	await _wait(1.6)
	main._on_button("lvl:45")
	await _wait(2.4)
	print("DEMO crossing46 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.0)
	print("DEMO crossing46 hint=", main.message)
	var t46: int = await _solve_remaining(0.21)
	await _wait(2.8)
	print("DEMO crossing46 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t46)

	# 6. Index -> chapter VI -> final Crossing 90 (7x7) peek.
	main._on_button("pages")
	await _wait(2.2)
	main._on_button("ch:5")
	await _wait(1.6)
	main._on_button("lvl:89")
	await _wait(3.2)
	print("DEMO crossing90 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("to_index")
	await _wait(2.2)
	main._on_button("index_back")
	await _wait(2.0)

	# 7. PRESS NOTES and note detail (note n01 unlocked by Crossing 01).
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

	# 8. HOW TO PLAY.
	main._on_button("manual")
	await _wait(3.2)
	print("DEMO manual screen=", main.screen)
	main._on_button("manual_back")
	await _wait(2.0)

	# 9. DAILY CHAIN for the fixed demo date.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.4)
	print("DEMO daily hint=", main.message, " taps=", main.eng.taps)
	main._on_button("back_title")
	await _wait(2.2)

	# 10. SETTINGS: toggle sound off and on, then title.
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
