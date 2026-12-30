extends SceneTree

# Review demo driver for Compile Errors: The Dish (Volume II, Book 06).
# Runs the real game in a real X window and walks a natural kitchen-bench session:
# title -> plate 01 solved drop by drop -> plate 02 with undo then solve ->
# ledger chapter 3 -> plate 31 solved -> daily dish -> strain codex + strain file
# -> how to play -> settings -> title. Screen is grabbed by ffmpeg.

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve(pace: float = 0.9) -> void:
	for mv in main.level.get("solution", []):
		main._drop_at(int(mv))
		await _wait(pace)
	await _wait(2.4)


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://the_dish_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2026-12-30"
	main._go_title()
	await _wait(3.5)
	print("DEMO title screen=", main.screen)

	# 1. BEGIN opens plate 01: drop the house culture until the plate is cleared.
	main._on_button("begin")
	await _wait(2.8)
	print("DEMO plate01 idx=", main.level_index, " solution=", str(main.level.get("solution")))
	await _solve(1.0)
	print("DEMO plate01 solved=", main.solved, " rating=", main.run_rating)

	# 2. NEXT -> plate 02: drop once, undo to show the reversible move, then solve.
	main._on_button("next")
	await _wait(2.5)
	print("DEMO plate02 idx=", main.level_index, " solution=", str(main.level.get("solution")))
	var sol: Array = main.level.get("solution", [])
	if sol.size() > 0:
		main._drop_at(int(sol[0]))
		await _wait(1.6)
		main._on_button("undo")
		await _wait(1.6)
	await _solve(0.95)
	print("DEMO plate02 solved=", main.solved, " rating=", main.run_rating)

	# 3. Ledger: browse to chapter III and open plate 31.
	main._on_button("ledger")
	await _wait(2.6)
	print("DEMO ledger chapter=", main.chapter_view)
	main._on_button("ch_next")
	await _wait(1.0)
	main._on_button("ch_next")
	await _wait(1.4)
	main._on_button("lvl:30")
	await _wait(2.5)
	print("DEMO plate31 idx=", main.level_index, " solution=", str(main.level.get("solution")))
	await _solve(0.85)
	print("DEMO plate31 solved=", main.solved, " rating=", main.run_rating)
	main._on_button("title")
	await _wait(2.5)

	# 4. Daily dish for 2026-12-30.
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily date=", main.daily_date, " solution=", str(main.level.get("solution")))
	await _solve(0.85)
	print("DEMO daily solved=", main.solved, " rating=", main.run_rating)
	main._on_button("next")
	await _wait(2.6)

	# 5. Strain Codex and one strain file opened from a cleared culture.
	main._on_button("codex")
	await _wait(3.0)
	main._on_button("codex_next")
	await _wait(2.0)
	main._on_button("strain:0")
	await _wait(2.6)
	print("DEMO detail screen=", main.screen)
	main._on_button("detail_back")
	await _wait(2.0)
	main._on_button("title")
	await _wait(2.4)

	# 6. How to play.
	main._on_button("manual")
	await _wait(3.0)
	main._on_button("manual_back")
	await _wait(2.2)

	# 7. Settings: toggle sound off and on; arm erase once (no confirm).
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
	main._on_button("title")
	await _wait(2.8)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size(), " seen=", main.progress["seen"].size())
	quit(0)