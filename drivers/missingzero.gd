extends SceneTree

# Review demo driver for The Missing Zero (Compile Errors: Volume II, second game).
# Runs the real game in a real X window and walks a natural session:
# title -> Batch 01 (hint, tap zeros home) -> Batch 02 (one wrong tap, reset, solve)
# -> ledgers -> III The Grid Log -> VI Midnight -> daily telex -> settings -> title.
# Screen is grabbed by ffmpeg (x11grab).

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve_with_taps(main_node) -> int:
	var sol: Array = E.solution_states(main_node.level)
	var rows: Array = main_node.level["rows"]
	var taps := 0
	for r in range(rows.size()):
		for f in range(2):
			var disp := str(rows[r][1 + f])
			if not E.is_short(disp):
				continue
			var guard := 0
			while int(main_node.state[r][f]) != int(sol[r][f]) and guard < 6:
				main_node._tap_field(r, f)
				taps += 1
				guard += 1
				await _wait(0.75)
	if taps > 0:
		await _wait(1.2)
	return taps


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://missing_zero_save.json")
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)

	main = load("res://scenes/Main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(1.5)
	main.today_override = "2026-12-29"
	main.progress = {"solved": {}, "daily": {}, "settings": {"sound": false}, "current": 0}
	main._write_save()
	print("DEMO start screen=", main.screen)

	# 1. Title
	main._go_title()
	await _wait(3.5)

	# 2. BEGIN THE WATCH -> Batch 01 (00-1-15 .. 00-1-21, step 2)
	main._on_button("begin")
	await _wait(2.8)
	print("DEMO batch01", main.screen, " idx=", main.level_index, " rows=", main.level["rows"].size())

	# 3. HINT places one zero, glowing its field
	main._on_button("hint")
	await _wait(2.4)

	# 4. Tap the remaining amber fields home -> RUN RESTORED
	var t1: int = await _solve_with_taps(main)
	await _wait(2.8)
	print("DEMO batch01 solved=", main.solved_now, " taps=", t1)

	# 5. NEXT BATCH -> Batch 02
	main._on_button("next")
	await _wait(2.6)
	print("DEMO batch02", main.screen, " idx=", main.level_index)

	# 6. One wrong tap: a field moved away from its one true placement
	var sol: Array = E.solution_states(main.level)
	var rows: Array = main.level["rows"]
	var picked := false
	for r in range(rows.size()):
		for f in range(2):
			var disp := str(rows[r][1 + f])
			if not E.is_short(disp) or picked:
				continue
			var is_month := f == 0
			var cur := int(main.state[r][f])
			var nxt := E.next_state(disp, is_month, cur)
			if nxt != int(sol[r][f]):
				main._tap_field(r, f)
				picked = true
	await _wait(2.4)
	print("DEMO wrong tap picked=", picked, " reason=", main.eval_now.get("reason", ""))

	# 7. RESET restores the batch, then solve it
	main._on_button("reset")
	await _wait(2.0)
	var t2: int = await _solve_with_taps(main)
	await _wait(2.8)
	print("DEMO batch02 solved=", main.solved_now, " taps=", t2)

	# 8. Back to the ledgers (CHAPTERS)
	main._on_button("back")
	await _wait(2.8)
	print("DEMO chapters screen=", main.screen)

	# 9. Ledger III: The Grid Log (five rows)
	main._on_button("chapter:2")
	await _wait(2.8)
	print("DEMO ledgerIII", main.level_index)
	var t3: int = await _solve_with_taps(main)
	await _wait(2.6)
	print("DEMO ledgerIII solved=", main.solved_now, " taps=", t3)
	main._on_button("next")
	await _wait(2.4)

	# 10. Back to ledgers, then VI: Midnight (crosses into 2000)
	main._on_button("back")
	await _wait(2.4)
	main._on_button("chapter:5")
	await _wait(2.8)
	print("DEMO ledgerVI", main.level_index)
	var t4: int = await _solve_with_taps(main)
	await _wait(2.6)
	print("DEMO ledgerVI solved=", main.solved_now, " taps=", t4)
	main._on_button("next")
	await _wait(2.6)
	main._on_button("hint")
	await _wait(2.4)

	# 11. Back to the title
	main._on_button("back")
	await _wait(2.0)
	main._on_button("back")
	await _wait(2.6)

	# 12. DAILY telex for 29 DEC 2026
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily", main.daily_date)
	var t5: int = await _solve_with_taps(main)
	await _wait(2.8)
	print("DEMO daily solved=", main.solved_now, " taps=", t5)
	main._on_button("next")
	await _wait(2.6)

	# 13. Settings
	main._on_button("settings")
	await _wait(2.6)
	main._on_button("sound")
	await _wait(1.4)
	main._on_button("sound")
	await _wait(2.4)

	# 14. Closing title
	main._on_button("back")
	await _wait(2.8)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size())
	quit(0)