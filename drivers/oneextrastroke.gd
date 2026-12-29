extends SceneTree

# Review demo driver for One Extra Stroke (Compile Errors: Volume II, first game).
# Runs the real game in a real X window and walks a natural session:
# title -> tablet 1 (hint, solve) -> tablet 2 (wrong tap, reset, solve) -> chapters
# -> chapter III two-digit addition (solve) -> chapter VI multiplication (solve, next, hint)
# -> daily tablet (solve) -> settings -> title. Screen is grabbed by ffmpeg (x11grab).

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solve_start(main_node) -> void:
	var sols: Array = E.solutions(main_node.start_tokens)
	if sols.size() == 0:
		print("NO_SOLUTION")
		return
	main_node._apply_toggle(int(sols[0]["index"]), int(sols[0]["bit"]))


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://one_extra_stroke_save.json")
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

	# 2. BEGIN THE TABLETS -> tablet 01 (4+4=9)
	main._on_button("begin")
	await _wait(2.6)
	print("DEMO tablet1", main.screen, " idx=", main.level_index, " board=", E.board_string(main.tokens))

	# 3. HINT glows the sign that holds the error
	main._on_button("hint")
	await _wait(2.0)

	# 4. Tap the wrong wedge -> THE TABLET IS TRUE
	_solve_start(main)
	await _wait(3.0)
	print("DEMO tablet1 solved=", main.solved_now, " board=", E.board_string(main.tokens))

	# 5. NEXT TABLET -> tablet 02 (9+1=9)
	main._on_button("next")
	await _wait(2.6)
	print("DEMO tablet2", main.screen, " idx=", main.level_index, " board=", E.board_string(main.tokens))

	# 6. A wrong tap: valid sign, still false
	var picked := false
	for i in range(main.start_tokens.size()):
		if main.start_tokens[i]["kind"] != "digit":
			continue
		for bit in range(7):
			var t2: Array = E.toggle(main.start_tokens, i, bit)
			if E.digits_valid(t2) and not E.is_true(t2):
				main._apply_toggle(i, bit)
				picked = true
				break
		if picked:
			break
	await _wait(2.4)
	print("DEMO wrong tap picked=", picked, " msg=", main.msg)

	# 7. RESET restores the tablet, then solve it
	main._on_button("reset")
	await _wait(2.0)
	_solve_start(main)
	await _wait(3.0)

	# 8. Back to THE SIX CHAPTERS (2 / 60 TRUE)
	main._on_button("back")
	await _wait(2.8)
	print("DEMO chapters screen=", main.screen)

	# 9. Chapter III: The Courthouse Ledger (two-digit addition)
	main._on_button("chapter:2")
	await _wait(2.8)
	print("DEMO chapterIII", main.level_index, " board=", E.board_string(main.tokens))
	_solve_start(main)
	await _wait(3.0)
	main._on_button("next")
	await _wait(2.4)

	# 10. Back to chapters, then Chapter VI: The Clay Market (multiplication)
	main._on_button("back")
	await _wait(2.4)
	main._on_button("chapter:5")
	await _wait(2.8)
	print("DEMO chapterVI", main.level_index, " board=", E.board_string(main.tokens))
	_solve_start(main)
	await _wait(3.0)
	main._on_button("next")
	await _wait(2.6)
	main._on_button("hint")
	await _wait(2.2)

	# 11. Back to the title
	main._on_button("back")
	await _wait(2.0)
	main._on_button("back")
	await _wait(2.6)

	# 12. DAILY tabllet for 29 DEC 2026
	main._on_button("daily")
	await _wait(2.8)
	print("DEMO daily", main.daily_date, " board=", E.board_string(main.tokens))
	_solve_start(main)
	await _wait(3.0)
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