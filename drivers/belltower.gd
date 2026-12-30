extends SceneTree

# Review demo driver for Compile Errors: The Bell Tower (Volume II, Book 08).
# Runs the real game in a real X window and walks a natural tower session:
# title -> Flight 01 clean solve -> Flight 02 one wrong height, UNDO, clean solve
# -> Flight 03 clean solve -> THE TOWER LEDGER chapter III and Flight 31 clean
# -> daily peal for 30 Dec 2026 clean -> BELFRY NOTES page 2/back/open first note
# -> HOW TO PLAY -> SETTINGS (sound off/on, erase armed once) -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve(pace: float = 0.26) -> void:
	var lv: Dictionary = main.level
	var n: int = int(lv.get("size", 4))
	var sol: Array = E.solution_grid(lv)
	for idx in range(n * n):
		if E.is_given(lv, idx):
			continue
		var target: int = int(sol[idx])
		if target == 0:
			continue
		var guard: int = 0
		while int(main.board_values[idx]) != target and not main.solved and guard < n + 1:
			main._tap_at(idx)
			guard += 1
			await _wait(pace)
	await _wait(2.2)


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://the_bell_tower_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2026-12-30"
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": false}, "current": 0}
	main._normalize_progress()
	main._write_save()
	main._go_title()
	await _wait(2.6)
	print("DEMO title screen=", main.screen)

	# 1. BEGIN opens Flight 01; fill the 4x4 windows to the unique answer for CLEAR PEAL.
	main._on_button("begin")
	await _wait(2.0)
	print("DEMO flight01 idx=", main.level_index, " size=", int(main.level.get("size", 4)), " par=", int(main.level.get("par", 0)))
	await _solve(0.17)
	print("DEMO flight01 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 2. NEXT opens Flight 02: set one cell to its right height, tap once more to show a wrong height, UNDO, then finish clean.
	main._on_button("next")
	await _wait(1.9)
	var lv2: Dictionary = main.level
	var n2: int = int(lv2.get("size", 4))
	var sol2: Array = E.solution_grid(lv2)
	var pick: int = -1
	for idx in range(n2 * n2):
		if not E.is_given(lv2, idx) and int(sol2[idx]) > 1:
			pick = idx
			break
	if pick < 0:
		for idx in range(n2 * n2):
			if not E.is_given(lv2, idx):
				pick = idx
				break
	print("DEMO flight02 idx=", main.level_index, " size=", n2, " par=", int(lv2.get("par", 0)), " pick=", pick, " target=", int(sol2[pick]))
	for k in range(int(sol2[pick])):
		main._tap_at(pick)
		await _wait(0.45)
	await _wait(1.0)
	main._tap_at(pick)
	await _wait(2.0)
	print("DEMO flight02 wrong_turn turns=", main.turns_used, " value=", int(main.board_values[pick]), " message=", main.message, " solved=", main.solved)
	main._on_button("undo")
	await _wait(2.2)
	print("DEMO flight02 undo turns=", main.turns_used, " value=", int(main.board_values[pick]), " message=", main.message)
	await _solve(0.16)
	print("DEMO flight02 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 3. NEXT opens Flight 03 and fills it for a clean peal.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO flight03 idx=", main.level_index, " size=", int(main.level.get("size", 4)), " par=", int(main.level.get("par", 0)))
	await _solve(0.16)
	print("DEMO flight03 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 4. LEDGER opens THE TOWER LEDGER; browse to chapter III and open Flight 31.
	main._on_button("pass_done")
	await _wait(2.8)
	print("DEMO ledger chapter=", main.chapter_view, " screen=", main.screen)
	main._on_button("ch_next")
	await _wait(1.3)
	main._on_button("ch_next")
	await _wait(1.6)
	main._on_button("lvl:30")
	await _wait(2.6)
	print("DEMO flight31 idx=", main.level_index, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(0.15)
	print("DEMO flight31 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 5. Back through THE TOWER LEDGER to the title.
	main._on_button("pass_done")
	await _wait(1.9)
	main._on_button("to_title")
	await _wait(2.6)
	print("DEMO screen=", main.screen)

	# 6. DAILY PEAL for 30 Dec 2026: solve the seeded board clean.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(0.15)
	print("DEMO daily solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)
	main._on_button("next")
	await _wait(2.6)
	print("DEMO screen=", main.screen)

	# 7. BELFRY NOTES pages and opens the first filed note.
	main._on_button("codex")
	await _wait(2.4)
	print("DEMO codex page=", main.codex_page, " seen=", main.progress["seen"].size())
	main._on_button("codex_next")
	await _wait(2.0)
	main._on_button("codex_prev")
	await _wait(1.5)
	main._on_button("lens:0")
	await _wait(2.6)
	print("DEMO detail screen=", main.screen, " detail=", main.codex_detail)
	main._on_button("detail_back2")
	await _wait(2.0)
	main._on_button("to_title")
	await _wait(2.4)

	# 8. HOW TO PLAY opens and returns.
	main._on_button("manual")
	await _wait(3.0)
	main._on_button("manual_back")
	await _wait(2.2)

	# 9. SETTINGS: toggle sound off and on; arm erase once without confirming.
	main._on_button("settings")
	await _wait(2.0)
	main._on_button("sound")
	await _wait(1.5)
	main._on_button("sound")
	await _wait(2.0)
	main._on_button("erase")
	await _wait(1.3)
	print("DEMO settings armed=", main.reset_armed_t > 0.0)
	await _wait(1.8)
	main._on_button("back_settings")
	await _wait(2.8)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size(), " seen=", main.progress["seen"].size())
	quit(0)