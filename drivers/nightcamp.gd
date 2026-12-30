extends SceneTree

# Review demo driver for Compile Errors: The Night Camp (Volume II, Book 09).
# Runs the real game in an X window: title -> Camp 01 clean solve -> Camp 02 wrong tent,
# UNDO, clean solve -> Camp 03 clean solve -> Camp Ledger chapter III and Camp 31 clean
# -> daily camp for 30 Dec 2026 clean -> Camp Notes pages/open first note
# -> How to Play -> Settings sound toggle and erase armed once -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve(pace: float = 0.24) -> void:
	var lv: Dictionary = main.level
	var n: int = int(lv.get("size", 4))
	var sol: Array = E.solution_grid(lv)
	for idx in range(n * n):
		if E.is_given(lv, idx):
			continue
		if int(sol[idx]) != E.TENT:
			continue
		var guard: int = 0
		while int(main.board_values[idx]) != E.TENT and not main.solved and guard < n + 1:
			main._tap_at(idx)
			guard += 1
			await _wait(pace)
	await _wait(2.0)


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://the_night_camp_save.json")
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
	await _wait(2.5)
	print("DEMO title screen=", main.screen)

	# 1. BEGIN opens Camp 01; place tents for CLEAR PITCH.
	main._on_button("begin")
	await _wait(2.0)
	print("DEMO camp01 idx=", main.level_index, " size=", int(main.level.get("size", 4)), " par=", int(main.level.get("par", 0)))
	await _solve(0.17)
	print("DEMO camp01 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 2. NEXT opens Camp 02: pitch one tent on invalid open ground, show conflict, UNDO, finish clean.
	main._on_button("next")
	await _wait(1.9)
	var lv2: Dictionary = main.level
	var n2: int = int(lv2.get("size", 4))
	var sol2: Array = E.solution_grid(lv2)
	var pick: int = -1
	for idx in range(n2 * n2):
		if not E.is_given(lv2, idx) and int(sol2[idx]) == E.OPEN:
			pick = idx
			break
	if pick < 0:
		for idx in range(n2 * n2):
			if not E.is_given(lv2, idx):
				pick = idx
				break
	print("DEMO camp02 idx=", main.level_index, " size=", n2, " par=", int(lv2.get("par", 0)), " pick=", pick, " target=", int(sol2[pick]))
	main._tap_at(pick)
	await _wait(1.8)
	print("DEMO camp02 wrong_turn turns=", main.turns_used, " value=", int(main.board_values[pick]), " conflicts=", E.conflicts(lv2, main.board_values).size(), " message=", main.message, " solved=", main.solved)
	main._on_button("undo")
	await _wait(2.0)
	print("DEMO camp02 undo turns=", main.turns_used, " value=", int(main.board_values[pick]), " message=", main.message)
	await _solve(0.16)
	print("DEMO camp02 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 3. NEXT opens Camp 03 and solves clean.
	main._on_button("next")
	await _wait(2.3)
	print("DEMO camp03 idx=", main.level_index, " size=", int(main.level.get("size", 4)), " par=", int(main.level.get("par", 0)))
	await _solve(0.16)
	print("DEMO camp03 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 4. Ledger; browse to chapter III and open Camp 31.
	main._on_button("pass_done")
	await _wait(2.6)
	print("DEMO ledger chapter=", main.chapter_view, " screen=", main.screen)
	main._on_button("ch_next")
	await _wait(1.2)
	main._on_button("ch_next")
	await _wait(1.5)
	main._on_button("lvl:30")
	await _wait(2.5)
	print("DEMO camp31 idx=", main.level_index, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(0.15)
	print("DEMO camp31 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 5. Back through ledger to title.
	main._on_button("pass_done")
	await _wait(1.8)
	main._on_button("to_title")
	await _wait(2.4)
	print("DEMO screen=", main.screen)

	# 6. Daily Camp for 30 Dec 2026: solve seeded camp clean.
	main._on_button("daily")
	await _wait(2.6)
	print("DEMO daily date=", main.daily_date, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(0.15)
	print("DEMO daily solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)
	main._on_button("next")
	await _wait(2.4)
	print("DEMO screen=", main.screen)

	# 7. Camp Notes pages and opens first filed note.
	main._on_button("codex")
	await _wait(2.2)
	print("DEMO codex page=", main.codex_page, " seen=", main.progress["seen"].size())
	main._on_button("codex_next")
	await _wait(1.8)
	main._on_button("codex_prev")
	await _wait(1.4)
	main._on_button("lens:0")
	await _wait(2.4)
	print("DEMO detail screen=", main.screen, " detail=", main.codex_detail)
	main._on_button("detail_back2")
	await _wait(1.8)
	main._on_button("to_title")
	await _wait(2.2)

	# 8. How to Play opens and returns.
	main._on_button("manual")
	await _wait(2.8)
	main._on_button("manual_back")
	await _wait(2.0)

	# 9. Settings: sound off/on; arm erase once without confirming.
	main._on_button("settings")
	await _wait(1.8)
	main._on_button("sound")
	await _wait(1.3)
	main._on_button("sound")
	await _wait(1.8)
	main._on_button("erase")
	await _wait(1.3)
	print("DEMO settings armed=", main.reset_armed_t > 0.0)
	await _wait(1.6)
	main._on_button("back_settings")
	await _wait(2.4)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size(), " seen=", main.progress["seen"].size())
	quit(0)