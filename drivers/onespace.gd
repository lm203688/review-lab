extends SceneTree

# Review demo driver for Compile Errors: One Space (Volume II, fourth game).
# Runs the real game in a real X window and walks a natural midnight shift:
# title -> archive 01 (clean ONE-LINE FIX) -> archive 02 (validator, wrong repair,
# RESTORED) -> archive 03 (clean) -> six shifts card -> Monitoring chapter archive
# -> daily alert (clean) -> error codex -> settings -> closing title.
# Screen is grabbed by ffmpeg (x11grab).

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _clean_solve(main_node) -> void:
	var lvl: Dictionary = main_node.level
	main_node._tap_token(int(lvl["bad_line"]), int(lvl["bad_tok"]))
	await _wait(1.4)
	main_node._choose_option(int(lvl["answer"]))
	await _wait(2.9)


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://one_space_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2026-12-29"
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {}, "settings": {"sound": false}, "current": 0}
	main._normalize_progress()
	main._write_save()
	print("DEMO start screen=", main.screen)

	# 1. Title
	main._go_title()
	await _wait(3.5)

	# 2. BEGIN opens archive 01, solve clean on first try
	main._on_button("begin")
	await _wait(2.8)
	print("DEMO arc01 idx=", main.level_index, " file=", str(main.level["file"]), " etype=", str(main.level["etype"]))
	await _clean_solve(main)
	print("DEMO arc01 solved=", bool(main.state["solved"]), " rating=", E.rating(main.state))

	# 3. NEXT -> archive 02: run validator, choose a wrong repair, then solve
	main._on_button("next")
	await _wait(2.5)
	print("DEMO arc02 idx=", main.level_index, " file=", str(main.level["file"]), " etype=", str(main.level["etype"]))
	main._on_button("validator")
	await _wait(2.2)
	print("DEMO validator used=", bool(main.state["validator_used"]))
	main._tap_token(int(main.level["bad_line"]), int(main.level["bad_tok"]))
	await _wait(1.5)
	var wrong_idx: int = (int(main.level["answer"]) + 1) % 3
	main._choose_option(wrong_idx)
	await _wait(1.8)
	print("DEMO wrong repair wrong=", int(main.state["wrong"]), " selected=", int(main.state["selected_tok"]))
	main._tap_token(int(main.level["bad_line"]), int(main.level["bad_tok"]))
	await _wait(1.3)
	main._choose_option(int(main.level["answer"]))
	await _wait(3.0)
	print("DEMO arc02 solved=", bool(main.state["solved"]), " rating=", E.rating(main.state))

	# 4. NEXT -> archive 03, solve clean
	main._on_button("next")
	await _wait(2.4)
	print("DEMO arc03 idx=", main.level_index, " file=", str(main.level["file"]), " etype=", str(main.level["etype"]))
	await _clean_solve(main)
	print("DEMO arc03 solved=", bool(main.state["solved"]), " rating=", E.rating(main.state))

	# 5. Six shifts card
	main._on_button("shifts")
	await _wait(2.8)
	print("DEMO screen=", main.screen)

	# 6. Monitoring chapter (shift:2) first archive, solve clean, then next archive
	main._on_button("shift:2")
	await _wait(2.8)
	print("DEMO monitoring idx=", main.level_index, " file=", str(main.level["file"]), " etype=", str(main.level["etype"]))
	await _clean_solve(main)
	print("DEMO monitoring solved=", bool(main.state["solved"]), " rating=", E.rating(main.state))
	main._on_button("next")
	await _wait(2.5)
	print("DEMO monitoring next idx=", main.level_index, " file=", str(main.level["file"]))

	# 7. Back to shifts, then title
	main._on_button("shifts")
	await _wait(2.6)
	main._on_button("title")
	await _wait(2.4)
	print("DEMO screen=", main.screen)

	# 8. Daily alert: solve clean
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " file=", str(main.level["file"]), " etype=", str(main.level["etype"]))
	await _clean_solve(main)
	print("DEMO daily solved=", bool(main.state["solved"]), " rating=", E.rating(main.state))
	main._on_button("title")
	await _wait(2.5)

	# 9. Error codex: entries seen so far
	main._on_button("codex")
	await _wait(3.0)
	print("DEMO codex seen=", main.progress["seen"].size())
	main._on_button("title")
	await _wait(2.5)

	# 10. Settings: toggle sound off, then on; arm erase once (no confirm)
	main._on_button("settings")
	await _wait(2.6)
	main._on_button("sound")
	await _wait(1.5)
	main._on_button("sound")
	await _wait(2.2)
	main._on_button("erase")
	await _wait(1.2)
	print("DEMO settings armed=", main.reset_armed_t > 0.0)
	await _wait(2.0)
	main._on_button("title")
	await _wait(2.8)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size(), " seen=", main.progress["seen"].size())
	quit(0)
