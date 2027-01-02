extends SceneTree

# Review demo driver for Compile Errors: Shadow Census (Volume II, Book 21).
# Natural session: first-run coach -> Chart 01 with a white and a shade placed ->
# touching-shade conflict -> undo -> restart -> free hint -> clean par solve ->
# 7x7 Chart 16 hint and par solve -> 8x8 Chart 46 hint and par solve ->
# index and final Chart 90 peek -> Lantern Notes and detail ->
# HOW TO PLAY -> daily census -> settings -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _tap(idx: int, step: float) -> void:
	main._on_button("cell:%d" % idx)
	await _wait(step)


func _set_cell(idx: int, want: int, step: float) -> int:
	var taps := 0
	var guard := 0
	while main.eng != null and not bool(main.solved) and int(main.eng.values[idx]) != want and guard < 4:
		await _tap(idx, step)
		taps += 1
		guard += 1
	return taps


func _first_blank_for(sym: int, skip: int = -1) -> int:
	var e: E = main.eng
	for idx in range(e.n):
		if idx == skip:
			continue
		if int(e.givens[idx]) == -1 and int(e.solution[idx]) == sym:
			return idx
	return -1


func _plan_touch() -> Dictionary:
	var e: E = main.eng
	var rows: int = e.rows
	var cols: int = e.cols
	for r in range(rows):
		for c in range(cols - 1):
			var a: int = r * cols + c
			var b: int = a + 1
			if int(e.givens[a]) == -1 and int(e.givens[b]) == -1:
				return {"pair": [a, b], "where": "ROW %d COL %d" % [r + 1, c + 1]}
	return {}


func _solve_remaining(step: float) -> int:
	var taps := 0
	var e: E = main.eng
	var sol: Array = e.solution.duplicate()
	for idx in range(e.n):
		if int(e.givens[idx]) != -1:
			continue
		while int(e.values[idx]) != int(sol[idx]):
			await _tap(idx, step)
			taps += 1
			if bool(main.solved):
				break
		if bool(main.solved):
			break
	if taps > 0 and not bool(main.solved):
		await _wait(1.0)
	return taps


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://shadowcensus_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2027-01-01"
	print("DEMO start screen=", main.screen)

	# 1. First-run coach card.
	await _wait(4.0)

	# 2. OPEN THE FIRST CHART -> Chart 01 (6x6, nine lamps, par 37, budget 47).
	main._on_button("coach_start")
	await _wait(3.0)
	print("DEMO chart01 screen=", main.screen, " idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))

	# Place one correct white (one tap) and one correct shade (two taps).
	var w_idx: int = _first_blank_for(0)
	var s_idx: int = _first_blank_for(1, w_idx)
	var w_taps: int = await _set_cell(w_idx, 0, 0.8)
	await _wait(1.2)
	print("DEMO placed white idx=", w_idx, " taps=", w_taps, " message=", main.message, " total_taps=", main.eng.taps)
	var s_taps: int = await _set_cell(s_idx, 1, 0.8)
	await _wait(1.4)
	print("DEMO placed shade idx=", s_idx, " taps=", s_taps, " message=", main.message, " total_taps=", main.eng.taps)

	# Restart to clean, then raise a live touching-shade conflict.
	main._on_button("restart")
	await _wait(1.8)
	print("DEMO restart message=", main.message, " taps=", main.eng.taps)
	var tp: Dictionary = _plan_touch()
	print("DEMO touch plan=", tp)
	if not tp.is_empty():
		for pid in tp["pair"]:
			await _set_cell(int(pid), 1, 0.55)
		await _wait(2.0)
		print("DEMO touch message=", main.message, " taps=", main.eng.taps, " conflicts=", main._conflict_cells().size())
	main._on_button("undo")
	await _wait(1.6)
	print("DEMO undo message=", main.message, " taps=", main.eng.taps)

	# Restart again, take a free hint, then solve Chart 01 clean at par.
	main._on_button("restart")
	await _wait(1.8)
	main._on_button("hint")
	await _wait(2.2)
	print("DEMO chart01 hint=", main.message, " taps=", main.eng.taps)
	var t1: int = await _solve_remaining(0.24)
	await _wait(3.0)
	print("DEMO chart01 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t1)

	# 3. Index -> chapter II -> Chart 16 (7x7): hint and clean par solve.
	main._on_button("pages")
	await _wait(2.2)
	print("DEMO index screen=", main.screen, " chapter=", main.chapter_view)
	main._on_button("ch:1")
	await _wait(1.6)
	main._on_button("lvl:15")
	await _wait(2.4)
	print("DEMO chart16 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("hint")
	await _wait(2.0)
	print("DEMO chart16 hint=", main.message)
	var t16: int = await _solve_remaining(0.22)
	await _wait(2.8)
	print("DEMO chart16 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t16)

	# 4. Index -> chapter IV -> Chart 46 (8x8): hint and clean par solve.
	main._on_button("pages")
	await _wait(2.2)
	main._on_button("ch:3")
	await _wait(1.6)
	main._on_button("lvl:45")
	await _wait(2.4)
	print("DEMO chart46 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("hint")
	await _wait(2.0)
	print("DEMO chart46 hint=", main.message)
	var t46: int = await _solve_remaining(0.21)
	await _wait(2.8)
	print("DEMO chart46 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t46)

	# 5. Index -> chapter VI -> final Chart 90 (8x8) peek.
	main._on_button("pages")
	await _wait(2.2)
	main._on_button("ch:5")
	await _wait(1.6)
	main._on_button("lvl:89")
	await _wait(2.8)
	print("DEMO chart90 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("to_index")
	await _wait(2.2)
	main._on_button("index_back")
	await _wait(2.0)

	# 6. LANTERN NOTES and note detail (note 0 unlocked by Chart 01).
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

	# 7. HOW TO PLAY.
	main._on_button("manual")
	await _wait(3.2)
	print("DEMO manual screen=", main.screen)
	main._on_button("manual_back")
	await _wait(2.0)

	# 8. DAILY CENSUS for the fixed demo date: hint and two placed cells.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("hint")
	await _wait(2.2)
	print("DEMO daily hint=", main.message, " taps=", main.eng.taps)
	var dw: int = _first_blank_for(0)
	var ds: int = _first_blank_for(1, dw)
	await _set_cell(dw, 0, 0.6)
	await _wait(0.8)
	await _set_cell(ds, 1, 0.6)
	await _wait(1.6)
	print("DEMO daily placed taps=", main.eng.taps, " message=", main.message)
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
	await _wait(2.0)
	quit(0)
