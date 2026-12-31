extends SceneTree

# Review demo driver for Compile Errors: Domino Ledger (Volume II, Book 17).
# Natural real-window session: coach -> Quire 01 duplicate cue and undo -> hint ->
# clean solve at par -> Quire 02 hint and clean solve -> Quire 03 -> quire index
# chapters -> press notes and detail -> manual -> daily ledger -> settings -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve_remaining(step: float) -> int:
	var taps := 0
	var e: E = main.eng
	var sol: Array = e.solution.duplicate()
	for i in range(e.n):
		if int(e.partner[i]) < 0 and int(e.partner[int(sol[i])]) < 0:
			main._on_button("cell:%d" % i)
			taps += 1
			await _wait(step)
			main._on_button("cell:%d" % int(sol[i]))
			taps += 1
			await _wait(step)
			if main.solved:
				break
	if taps > 0:
		await _wait(1.4)
	return taps


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://domino_ledger_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2027-01-01"
	print("DEMO start screen=", main.screen)

	# 1. First-run coach card.
	await _wait(4.0)

	# 2. OPEN THE FIRST LEDGER -> Quire 01 (5x6, par 30, budget 40).
	main._on_button("coach_start")
	await _wait(3.0)
	print("DEMO quire01 screen=", main.screen, " idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))

	# Place one real solution tile (3-4 at cells 21 and 22), then a duplicate 3-4 at cells 0 and 6.
	main._on_button("cell:21")
	await _wait(0.7)
	main._on_button("cell:22")
	await _wait(1.6)
	print("DEMO first tile message=", main.message, " placed=", main.eng.placed_count(), " taps=", main.eng.taps)
	main._on_button("cell:0")
	await _wait(0.7)
	main._on_button("cell:6")
	await _wait(2.0)
	print("DEMO duplicate message=", main.message, " placed=", main.eng.placed_count(), " taps=", main.eng.taps)
	main._on_button("undo")
	await _wait(1.8)
	print("DEMO undo message=", main.message, " placed=", main.eng.placed_count(), " taps=", main.eng.taps)

	# 3. HINT, then solve Quire 01 clean at par from the remaining board.
	main._hint()
	await _wait(2.2)
	print("DEMO quire01 hint=", main.message)
	var t1: int = await _solve_remaining(0.22)
	await _wait(3.0)
	print("DEMO quire01 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t1)

	# 4. NEXT -> Quire 02: hint and clean solve.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO quire02 idx=", main.level_index, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.2)
	print("DEMO quire02 hint=", main.message)
	var t2: int = await _solve_remaining(0.22)
	await _wait(3.0)
	print("DEMO quire02 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t2)

	# 5. NEXT -> Quire 03, then quire index with chapters.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO quire03 idx=", main.level_index, " n=", main.eng.n)
	main._on_button("pages")
	await _wait(2.6)
	print("DEMO ledger screen=", main.screen, " chapter=", main.chapter_view)
	main._on_button("ch:1")
	await _wait(2.0)
	main._on_button("ch:0")
	await _wait(2.0)
	main._on_button("ledger_back")
	await _wait(2.2)

	# 6. PRESS NOTES and note detail (note n01 unlocked by Quire 01).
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

	# 8. DAILY LEDGER for the fixed demo date.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._hint()
	await _wait(2.4)
	print("DEMO daily hint=", main.message)
	var de: E = main.eng
	var dsol: Array = de.solution.duplicate()
	var da := -1
	var db := -1
	for di in range(de.n):
		var dj: int = int(dsol[di])
		if dj != di and int(de.partner[di]) < 0 and int(de.partner[dj]) < 0:
			da = di
			db = dj
			break
	if da >= 0:
		main._on_button("cell:%d" % da)
		await _wait(0.7)
		main._on_button("cell:%d" % db)
		await _wait(1.4)
		print("DEMO daily placed message=", main.message, " placed=", main.eng.placed_count(), " taps=", main.eng.taps)
		main._on_button("undo")
		await _wait(1.4)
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
