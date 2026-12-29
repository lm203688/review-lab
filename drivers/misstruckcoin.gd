extends SceneTree

# Review demo driver for The Misstruck Coin (Compile Errors: Volume II, third game).
# Runs the real game in a real X window and walks a natural session:
# title -> plate 1 (two wrong strikes, lamp, find the odd coin) -> plate 2 (flip face, solve)
# -> mints card -> Venice mint plate -> next plate with lamp -> London mint dense plate
# -> daily assay (three wrong strikes light the lamp, then solve) -> die book -> settings -> title.
# Screen is grabbed by ffmpeg (x11grab).

const E = preload("res://scripts/engine.gd")

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _wrong_tap(main_node, ordinal: int) -> bool:
	var odd := int(main_node.level["odd"])
	var n := int(main_node.level["count"])
	var used: Array = main_node.state.get("wrong_indices", [])
	var seen := 0
	for i in range(n):
		if i == odd or used.has(i):
			continue
		if seen == ordinal:
			main_node._tap_coin(i)
			return true
		seen += 1
	return false


func _run() -> void:
	var abs_save := ProjectSettings.globalize_path("user://misstruck_coin_save.json")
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

	# 2. BEGIN -> plate 1 (Florence, 3x3)
	main._on_button("begin")
	await _wait(2.8)
	print("DEMO plate01 idx=", main.level_index, " odd=", int(main.level["odd"]), " count=", int(main.level["count"]), " defect=", str(main.level["defect"]))

	# 3. Two wrong strikes: red flash and strike dots
	var w1: bool = await _wrong_tap(main, 0)
	await _wait(1.5)
	print("DEMO wrong1=", w1, " wrong=", int(main.state["wrong"]))
	var w2: bool = await _wrong_tap(main, 0)
	await _wait(1.6)
	print("DEMO wrong2=", w2, " wrong=", int(main.state["wrong"]))

	# 4. LAMP lights the warm rim of the odd coin, then tap it
	main._on_button("lamp")
	await _wait(2.3)
	main._tap_coin(int(main.level["odd"]))
	await _wait(3.0)
	print("DEMO plate01 solved=", main.solved_now, " rating=", E.rating(main.state))

	# 5. NEXT PLATE -> plate 2 (reverse defect), FLIP FACE twice, solve
	main._on_button("next")
	await _wait(2.7)
	print("DEMO plate02 idx=", main.level_index, " defect=", str(main.level["defect"]), " face=", int(main.state["face"]))
	main._on_button("flip")
	await _wait(2.0)
	print("DEMO flipped face=", int(main.state["face"]))
	main._on_button("flip")
	await _wait(2.0)
	main._tap_coin(int(main.level["odd"]))
	await _wait(2.9)
	print("DEMO plate02 solved=", main.solved_now, " rating=", E.rating(main.state))

	# 6. Back to the five mints card
	main._on_button("back")
	await _wait(2.9)
	print("DEMO screen=", main.screen)

	# 7. Venice mint (mint:2), first plate 5x5: one wrong strike, then solve
	main._on_button("mint:2")
	await _wait(3.0)
	print("DEMO venice idx=", main.level_index, " odd=", int(main.level["odd"]), " count=", int(main.level["count"]), " defect=", str(main.level["defect"]))
	var wv: bool = await _wrong_tap(main, 0)
	await _wait(1.6)
	print("DEMO wrongV=", wv, " wrong=", int(main.state["wrong"]))
	main._tap_coin(int(main.level["odd"]))
	await _wait(3.0)
	print("DEMO venice solved=", main.solved_now, " rating=", E.rating(main.state))

	# 8. NEXT PLATE -> another Venice plate, lamp then solve
	main._on_button("next")
	await _wait(2.8)
	print("DEMO next idx=", main.level_index, " count=", int(main.level["count"]))
	main._on_button("lamp")
	await _wait(2.2)
	main._tap_coin(int(main.level["odd"]))
	await _wait(2.9)
	print("DEMO next solved=", main.solved_now, " rating=", E.rating(main.state))

	# 9. Back to mints, then London mint (mint:4) dense 30-coin plate
	main._on_button("back")
	await _wait(2.6)
	main._on_button("mint:4")
	await _wait(3.0)
	print("DEMO london idx=", main.level_index, " count=", int(main.level["count"]), " odd=", int(main.level["odd"]), " defect=", str(main.level["defect"]))
	main._tap_coin(int(main.level["odd"]))
	await _wait(3.0)
	print("DEMO london solved=", main.solved_now, " rating=", E.rating(main.state))

	# 10. Back to mints, then title
	main._on_button("back")
	await _wait(2.6)
	main._on_button("back")
	await _wait(2.8)
	print("DEMO screen=", main.screen)

	# 11. DAILY ASSAY: three wrong strikes light the lamp, then solve
	main._on_button("daily")
	await _wait(2.9)
	print("DEMO daily date=", main.daily_date, " count=", int(main.level["count"]), " odd=", int(main.level["odd"]))
	for k in range(3):
		var wk: bool = await _wrong_tap(main, 0)
		await _wait(1.5 if k < 2 else 2.2)
		print("DEMO daily wrong", k + 1, "=", wk, " wrong=", int(main.state["wrong"]), " hinted=", bool(main.state["hinted"]))
	main._tap_coin(int(main.level["odd"]))
	await _wait(2.9)
	print("DEMO daily solved=", main.solved_now, " rating=", E.rating(main.state))
	main._on_button("next")
	await _wait(2.7)

	# 12. Die Book: all 14 strike faults
	main._on_button("diebook")
	await _wait(3.0)
	main._on_button("back")
	await _wait(2.5)

	# 13. Settings: toggle sound off and on
	main._on_button("settings")
	await _wait(2.6)
	main._on_button("sound")
	await _wait(1.5)
	main._on_button("sound")
	await _wait(2.4)

	# 14. Closing title
	main._on_button("back")
	await _wait(2.8)

	print("DEMO DONE solved=", main.progress["solved"].size(), " daily=", main.progress["daily"].size(), " seen=", main.progress["seen"].size())
	quit(0)
