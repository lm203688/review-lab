extends SceneTree

# Review demo driver for Compile Errors: The Bit Loom (Volume II, Book 19).
# Natural session: first-run coach -> Pattern 01 with a 0 and a 1 placed ->
# triple conflict -> undo -> overflow conflict -> restart -> free hint ->
# clean par solve -> 6x8 Pattern 16 hint and par solve -> 8x8 Pattern 46 hint and
# par solve -> index and final Pattern 90 peek -> Press Notes and detail ->
# HOW TO PLAY -> daily weave -> settings -> title.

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


func _plan_triple() -> Dictionary:
	var e: E = main.eng
	var rows: int = e.rows
	var cols: int = e.cols
	for r in range(rows):
		for c in range(cols - 2):
			for sym in [1, 0]:
				var ok: bool = true
				var picks: Array = []
				for k in range(3):
					var idx: int = r * cols + c + k
					if e.is_given(idx):
						if int(e.givens[idx]) != sym:
							ok = false
					else:
						picks.append(idx)
				if ok and picks.size() > 0:
					return {"picks": picks, "sym": sym, "where": "ROW %d" % (r + 1)}
	for c in range(cols):
		for r in range(rows - 2):
			for sym in [1, 0]:
				var ok2: bool = true
				var picks2: Array = []
				for k in range(3):
					var idx2: int = (r + k) * cols + c
					if e.is_given(idx2):
						if int(e.givens[idx2]) != sym:
							ok2 = false
					else:
						picks2.append(idx2)
				if ok2 and picks2.size() > 0:
					return {"picks": picks2, "sym": sym, "where": "COLUMN %d" % (c + 1)}
	return {}


func _plan_overflow() -> Dictionary:
	var e: E = main.eng
	var rows: int = e.rows
	var cols: int = e.cols
	for axis in [0, 1]:
		var line_count: int = rows if axis == 0 else cols
		var line_len: int = cols if axis == 0 else rows
		var half: int = line_len / 2
		for line in range(line_count):
			for sym in [0, 1]:
				var given_s: int = 0
				var cands: Array = []
				var ok: bool = true
				for pos in range(line_len):
					var idx: int = line * cols + pos if axis == 0 else pos * cols + line
					var gv: int = int(e.givens[idx])
					if gv == -1:
						cands.append(idx)
					elif gv == sym:
						given_s += 1
					else:
						ok = false
						break
				if not ok:
					continue
				var need: int = half + 1 - given_s
				if need < 1 or need > cands.size():
					continue
				var total_masks: int = 1 << cands.size()
				for mask in range(total_masks):
					var bits: int = 0
					for ci in range(cands.size()):
						if (mask & (1 << ci)) != 0:
							bits += 1
					if bits != need:
						continue
					var vals: Array = e.values.duplicate()
					var picks: Array = []
					for ci2 in range(cands.size()):
						if (mask & (1 << ci2)) != 0:
							var idx2: int = int(cands[ci2])
							vals[idx2] = sym
							picks.append(idx2)
					if e.triple_violation(vals) != "":
						continue
					var cv: String = e.count_violation(vals)
					if cv == "":
						continue
					return {"picks": picks, "sym": sym, "where": ("ROW %d" % (line + 1)) if axis == 0 else ("COLUMN %d" % (line + 1)), "expect": cv}
	return {}


func _solve_remaining(step: float) -> int:
	var taps := 0
	var e: E = main.eng
	var sol: Array = e.solution.duplicate()
	var giv: Array = e.givens.duplicate()
	for idx in range(e.n):
		if int(giv[idx]) != -1:
			continue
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
	var abs_save := ProjectSettings.globalize_path("user://bit_loom_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2027-01-01"
	print("DEMO start screen=", main.screen)

	# 1. First-run coach card.
	await _wait(4.0)

	# 2. OPEN THE FIRST WARP -> Pattern 01 (6x6, nine givens, par 41, budget 51).
	main._on_button("coach_start")
	await _wait(3.0)
	print("DEMO pattern01 screen=", main.screen, " idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))

	# Place one correct 0 (one tap) and one correct 1 (two taps).
	var z_idx: int = _first_blank_for(0)
	var o_idx: int = _first_blank_for(1, z_idx)
	var z_taps: int = await _set_cell(z_idx, 0, 0.8)
	await _wait(1.2)
	print("DEMO placed zero idx=", z_idx, " taps=", z_taps, " message=", main.message, " total_taps=", main.eng.taps)
	var o_taps: int = await _set_cell(o_idx, 1, 0.8)
	await _wait(1.4)
	print("DEMO placed one idx=", o_idx, " taps=", o_taps, " message=", main.message, " total_taps=", main.eng.taps)

	# Restart to clean, then raise a live triple conflict.
	main._on_button("restart")
	await _wait(1.8)
	print("DEMO restart message=", main.message, " taps=", main.eng.taps)
	var tp: Dictionary = _plan_triple()
	print("DEMO triple plan=", tp)
	if not tp.is_empty():
		var tsym: int = int(tp["sym"])
		for pid in tp["picks"]:
			await _set_cell(int(pid), tsym, 0.55)
		await _wait(2.0)
		print("DEMO triple message=", main.message, " taps=", main.eng.taps, " conflicts=", main._conflict_cells().size())
	main._on_button("undo")
	await _wait(1.6)
	print("DEMO undo message=", main.message, " taps=", main.eng.taps)

	# Restart to clean, then raise a live overflow conflict without any triple.
	main._on_button("restart")
	await _wait(1.8)
	var op: Dictionary = _plan_overflow()
	print("DEMO overflow plan=", op)
	if not op.is_empty():
		var osym: int = int(op["sym"])
		for oid in op["picks"]:
			await _set_cell(int(oid), osym, 0.55)
		await _wait(2.2)
		print("DEMO overflow message=", main.message, " taps=", main.eng.taps, " conflicts=", main._conflict_cells().size())

	# Restart again, take a free hint, then solve Pattern 01 clean at par.
	main._on_button("restart")
	await _wait(1.8)
	main._on_button("hint")
	await _wait(2.2)
	print("DEMO pattern01 hint=", main.message, " taps=", main.eng.taps)
	var t1: int = await _solve_remaining(0.22)
	await _wait(3.0)
	print("DEMO pattern01 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t1)

	# 3. Index -> chapter II -> Pattern 16 (6x8): hint and clean par solve.
	main._on_button("pages")
	await _wait(2.2)
	print("DEMO index screen=", main.screen, " chapter=", main.chapter_view)
	main._on_button("ch:1")
	await _wait(1.6)
	main._on_button("lvl:15")
	await _wait(2.4)
	print("DEMO pattern16 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("hint")
	await _wait(2.0)
	print("DEMO pattern16 hint=", main.message)
	var t16: int = await _solve_remaining(0.20)
	await _wait(2.8)
	print("DEMO pattern16 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t16)

	# 4. Index -> chapter IV -> Pattern 46 (8x8): hint and clean par solve.
	main._on_button("pages")
	await _wait(2.2)
	main._on_button("ch:3")
	await _wait(1.6)
	main._on_button("lvl:45")
	await _wait(2.4)
	print("DEMO pattern46 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("hint")
	await _wait(2.0)
	print("DEMO pattern46 hint=", main.message)
	var t46: int = await _solve_remaining(0.19)
	await _wait(2.8)
	print("DEMO pattern46 solved=", main.solved, " rating=", main.run_rating, " taps=", main.eng.taps, " driver_taps=", t46)

	# 5. Index -> chapter VI -> final Pattern 90 (8x8) peek.
	main._on_button("pages")
	await _wait(2.2)
	main._on_button("ch:5")
	await _wait(1.6)
	main._on_button("lvl:89")
	await _wait(2.8)
	print("DEMO pattern90 idx=", main.level_index, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("to_index")
	await _wait(2.2)
	main._on_button("index_back")
	await _wait(2.0)

	# 6. PRESS NOTES and note detail (note n01 unlocked by Pattern 01).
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

	# 8. DAILY WEAVE for the fixed demo date: hint and two placed cells.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " n=", main.eng.n, " par=", main.level.get("par", 0), " budget=", main.level.get("budget", 0))
	main._on_button("hint")
	await _wait(2.2)
	print("DEMO daily hint=", main.message, " taps=", main.eng.taps)
	var dz: int = _first_blank_for(0)
	var do_: int = _first_blank_for(1, dz)
	await _set_cell(dz, 0, 0.6)
	await _wait(0.8)
	await _set_cell(do_, 1, 0.6)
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
