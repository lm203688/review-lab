extends SceneTree

# Review demo driver for Compile Errors: The Paper Mill (Volume II, Book 10).
# Runs the real game in an X window: title -> Sheet 01 clean solve -> Sheet 02 refused cut,
# RESTART, clean solve -> Sheet 03 clean solve -> Sheet Ledger Gallery III and Sheet 31 clean
# -> daily sheet for 30 Dec 2026 clean -> Mill Notes paging and open first note
# -> How to Play -> Settings sound toggle and erase armed once -> title.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve(pace: float = 0.23) -> void:
	var lv: Dictionary = main.level
	var n: int = int(lv.get("size", 4))
	for p in main._solution_placements(lv):
		if main.solved or main.failed:
			break
		var r: int = int(p[0])
		var c: int = int(p[1])
		var w: int = int(p[2])
		var h: int = int(p[3])
		var a: int = r * n + c
		var b: int = (r + h - 1) * n + (c + w - 1)
		main._tap_at(a)
		await _wait(pace)
		main._tap_at(b)
		await _wait(pace)
	await _wait(2.0)


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://the_paper_mill_save.json")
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
	await _wait(2.8)
	print("DEMO title screen=", main.screen)

	# 1. BEGIN opens Sheet 01; cut every panel at par, including the 1x1 stamp tap-twice.
	main._on_button("begin")
	await _wait(2.0)
	print("DEMO sheet01 idx=", main.level_index, " size=", int(main.level.get("size", 4)), " par=", int(main.level.get("par", 0)))
	await _solve(0.20)
	print("DEMO sheet01 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 2. NEXT opens Sheet 02: a rectangle spanning two stamps is refused, then RESTART and solve clean.
	main._on_button("next")
	await _wait(1.9)
	var lv2: Dictionary = main.level
	var n2: int = int(lv2.get("size", 4))
	main._tap_at(0)
	await _wait(0.55)
	main._tap_at(2)
	await _wait(1.8)
	print("DEMO sheet02 refused turns=", main.turns_used, " mistakes=", main.mistakes_used, " message=", main.message, " placements=", main.placements.size(), " solved=", main.solved)
	main._on_button("restart")
	await _wait(1.7)
	print("DEMO sheet02 restart turns=", main.turns_used, " size=", n2, " par=", int(lv2.get("par", 0)))
	await _solve(0.19)
	print("DEMO sheet02 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 3. NEXT opens Sheet 03 and solves clean.
	main._on_button("next")
	await _wait(2.2)
	print("DEMO sheet03 idx=", main.level_index, " size=", int(main.level.get("size", 4)), " par=", int(main.level.get("par", 0)))
	await _solve(0.18)
	print("DEMO sheet03 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 4. Ledger; browse to Gallery III and open Sheet 31.
	main._on_button("pass_done")
	await _wait(2.6)
	print("DEMO ledger chapter=", main.chapter_view, " screen=", main.screen)
	main._on_button("ch_next")
	await _wait(1.2)
	main._on_button("ch_next")
	await _wait(1.5)
	main._on_button("lvl:30")
	await _wait(2.5)
	print("DEMO sheet31 idx=", main.level_index, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(0.17)
	print("DEMO sheet31 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 5. Back through ledger to title.
	main._on_button("pass_done")
	await _wait(1.8)
	main._on_button("to_title")
	await _wait(2.4)
	print("DEMO screen=", main.screen)

	# 6. Daily sheet for 30 Dec 2026: solve the seeded sheet clean.
	main._on_button("daily")
	await _wait(2.6)
	print("DEMO daily date=", main.daily_date, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(0.17)
	print("DEMO daily solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)
	main._on_button("next")
	await _wait(2.4)
	print("DEMO screen=", main.screen)

	# 7. Mill Notes pages and opens first filed note.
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