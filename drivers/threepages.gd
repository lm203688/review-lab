extends SceneTree

# Review demo driver for Compile Errors: Three Pages (Volume II, fifth game).
# Runs the real game in a real X window and walks a natural cafe-table session:
# title -> intercept 01 clean -> intercept 02 bombe (assisted) -> retry clean ->
# ledger chapter 3 -> intercept 31 clean -> daily telegram clean -> rotor museum
# -> how to read -> settings -> closing title. Screen is grabbed by ffmpeg.

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _dial_to(idx: int, target: String, pace: float = 0.11) -> void:
	var want: int = E.char_index(target)
	var diff: int = (want - int(main.starts[idx]) + 26) % 26
	for _n in range(diff):
		main._step_rotor(idx, 1)
		await _wait(pace)


func _solve_clean(lv_solution: String, pace: float = 0.11) -> void:
	for i in range(3):
		await _dial_to(i, lv_solution.substr(i, 1), pace)
		if i < 2:
			await _wait(1.3)
	await _wait(3.0)


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://three_pages_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2026-12-29"
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {}, "settings": {"sound": true}, "current": 0}
	main._normalize_progress()
	main._write_save()
	print("DEMO start screen=", main.screen)

	# 1. Title
	main._go_title()
	await _wait(3.5)

	# 2. BEGIN opens intercept 01: rotate each brass wheel until all three pages read clean
	main._on_button("begin")
	await _wait(2.8)
	print("DEMO int01 idx=", main.level_index, " solution=", str(main.level["solution"]))
	await _solve_clean(str(main.level["solution"]), 0.10)
	print("DEMO int01 solved=", main.solved, " rating=", E.rating(main.clean))

	# 3. NEXT -> intercept 02: use BOMBE twice, finish the last wheel -> ASSISTED READ
	main._on_button("next")
	await _wait(2.5)
	print("DEMO int02 idx=", main.level_index, " solution=", str(main.level["solution"]))
	main._on_button("bombe")
	await _wait(1.8)
	main._on_button("bombe")
	await _wait(1.8)
	print("DEMO int02 hints=", main.hints_used, " starts=", str(main.starts))
	await _dial_to(2, str(main.level["solution"]).substr(2, 1), 0.11)
	await _wait(3.0)
	print("DEMO int02 solved=", main.solved, " rating=", E.rating(main.clean))

	# 4. RETRY CLEAN resets the dials, then solve clean to upgrade the wax seal
	main._on_button("retry_clean")
	await _wait(1.8)
	print("DEMO int02 retry solved=", main.solved, " hints=", main.hints_used)
	await _solve_clean(str(main.level["solution"]), 0.09)
	print("DEMO int02 upgraded rating=", E.rating(main.clean))

	# 5. Ledger: chapter I shows both seals; browse to chapter IV and open intercept 31
	main._on_button("ledger")
	await _wait(2.6)
	print("DEMO ledger screen=", main.screen, " chapter=", main.chapter_view, " solved=", main.progress["solved"].size())
	main._on_button("ch_next")
	await _wait(1.0)
	main._on_button("ch_next")
	await _wait(1.4)
	print("DEMO ledger chapter=", main.chapter_view)
	main._on_button("lvl:30")
	await _wait(2.5)
	print("DEMO int31 idx=", main.level_index, " solution=", str(main.level["solution"]))
	await _solve_clean(str(main.level["solution"]), 0.09)
	print("DEMO int31 solved=", main.solved, " rating=", E.rating(main.clean))
	main._on_button("title")
	await _wait(2.5)

	# 6. Daily telegram for 2026-12-29, solve clean
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " solution=", str(main.level["solution"]))
	await _solve_clean(str(main.level["solution"]), 0.09)
	print("DEMO daily solved=", main.solved, " rating=", E.rating(main.clean))
	main._on_button("next")
	await _wait(2.6)

	# 7. Rotor Museum: unlocked rotor cards and one detail file
	main._on_button("museum")
	await _wait(3.0)
	print("DEMO museum seen=", main.progress["seen"].size())
	main._on_button("rotor:0")
	await _wait(2.5)
	print("DEMO museum detail=", main.museum_detail)
	main._on_button("museum_list")
	await _wait(2.2)
	main._on_button("title")
	await _wait(2.4)

	# 8. How to read manual
	main._on_button("manual")
	await _wait(3.0)
	main._on_button("manual_back")
	await _wait(2.2)

	# 9. Settings: toggle sound off and on; arm erase once (no confirm)
	main._on_button("settings")
	await _wait(2.5)
	main._on_button("sound")
	await _wait(1.5)
	main._on_button("sound")
	await _wait(2.1)
	main._on_button("erase")
	await _wait(1.3)
	print("DEMO settings armed=", main.reset_armed_t > 0.0)
	await _wait(1.8)
	main._on_button("title")
	await _wait(2.8)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size(), " seen=", main.progress["seen"].size())
	quit(0)