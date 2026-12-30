extends SceneTree

# Review demo driver for Compile Errors: The Crooked Beam (Volume II, Book 07).
# Runs the real game in a real X window and walks a natural lamp-room session:
# title -> room 01 solved with a single clean turn -> room 02 with a wrong turn,
# UNDO, then a clean solve -> room 03 clean solve -> THE PASS ledger to gallery III
# and room 31 clean -> DAILY LAMP for 30 Dec 2026 clean -> OPTICS CODEX and optic file
# -> HOW TO PLAY -> SETTINGS (sound off/on, erase armed once) -> title.
# Screen is grabbed by ffmpeg (x11grab).

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _mirror_cell(lv: Dictionary, mi: int) -> int:
	var n: int = int(lv.get("size", 5))
	var p: Array = (lv.get("mirrors", []) as Array)[mi]
	return int(p[0]) * n + int(p[1])


func _solve(pace: float = 1.1) -> void:
	var lv: Dictionary = main.level
	var sol := str(lv.get("solution", ""))
	for mi in range(sol.length()):
		if str(main.mirror_chars[mi]) != sol.substr(mi, 1):
			main._tap_at(_mirror_cell(lv, mi))
			await _wait(pace)
	await _wait(2.8)


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://the_crooked_beam_save.json")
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
	await _wait(3.5)
	print("DEMO title screen=", main.screen)

	# 1. BEGIN opens room 01 and turns the one bent face for a clean beam.
	main._on_button("begin")
	await _wait(2.8)
	print("DEMO room01 idx=", main.level_index, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(1.5)
	print("DEMO room01 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 2. NEXT ROOM opens room 02: one wrong turn shows a dark lamp, UNDO lifts it, then solve.
	main._on_button("next")
	await _wait(2.5)
	var lv2: Dictionary = main.level
	var sol2 := str(lv2.get("solution", ""))
	print("DEMO room02 idx=", main.level_index, " size=", int(lv2.get("size", 5)), " par=", int(lv2.get("par", 0)))
	var wrong_mi := -1
	for mi in range(sol2.length()):
		if str(main.mirror_chars[mi]) == sol2.substr(mi, 1):
			wrong_mi = mi
			break
	if wrong_mi >= 0:
		main._tap_at(_mirror_cell(lv2, wrong_mi))
		await _wait(1.8)
		print("DEMO room02 wrong_turn turns=", main.turns_used, " message=", main.message, " solved=", main.solved)
		main._on_button("undo")
		await _wait(1.9)
		print("DEMO room02 undo turns=", main.turns_used, " message=", main.message)
	await _solve(1.2)
	print("DEMO room02 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 3. NEXT ROOM opens room 03 and solves it clean.
	main._on_button("next")
	await _wait(2.4)
	print("DEMO room03 idx=", main.level_index, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(1.2)
	print("DEMO room03 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 4. PASS opens THE PASS ledger; browse to gallery III and open room 31.
	main._on_button("pass_done")
	await _wait(2.8)
	print("DEMO ledger chapter=", main.chapter_view, " screen=", main.screen)
	main._on_button("ch_next")
	await _wait(1.3)
	main._on_button("ch_next")
	await _wait(1.6)
	main._on_button("lvl:30")
	await _wait(2.6)
	print("DEMO room31 idx=", main.level_index, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(1.1)
	print("DEMO room31 solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)

	# 5. Back through THE PASS to the title.
	main._on_button("pass_done")
	await _wait(2.5)
	main._on_button("to_title")
	await _wait(2.6)
	print("DEMO screen=", main.screen)

	# 6. DAILY LAMP for 30 Dec 2026: solve clean on a larger board.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " size=", int(main.level.get("size", 5)), " par=", int(main.level.get("par", 0)))
	await _solve(1.1)
	print("DEMO daily solved=", main.solved, " rating=", main.run_rating, " turns=", main.turns_used)
	main._on_button("next")
	await _wait(2.6)
	print("DEMO screen=", main.screen)

	# 7. OPTICS CODEX pages and opens the first filed optic note.
	main._on_button("codex")
	await _wait(3.0)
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
	await _wait(2.5)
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