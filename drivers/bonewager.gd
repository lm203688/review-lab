extends SceneTree

# Review demo driver for Bonewager: Crown of Dice.
# Runs the real build in a real X window and walks a natural session:
# title -> gambler select -> a run (hold dice, reroll, pick a stance, play the
# hand, resolve, take a reward) -> pause menu -> vault -> codex -> daily ->
# how to play -> settings -> title. Screen is grabbed by ffmpeg (x11grab).
# Every step goes through main._handle_button(), the exact function a tap calls.

var main


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _tap(id: String) -> void:
	if main == null:
		return
	main._handle_button(id)
	print("t=%.1f tap %s" % [Time.get_ticks_msec() / 1000.0, id])


func _run() -> void:
	var sp := "/tmp/bonewager_demo_save.json"
	if FileAccess.file_exists(sp):
		DirAccess.remove_absolute(sp)

	main = load("res://scenes/Bonewager.tscn").instantiate()
	main.save_path_override = sp
	root.add_child(main)
	await _wait(1.5)

	main.save.data["tutorial_done"] = true
	main.save.data["crowns"] = 240
	main.save.data["unlocked_gamblers"] = ["vesper", "maddox", "lumen"]
	main.save.save()
	main.selected_gambler = "vesper"

	# 1. Title
	main._goto("title")
	await _wait(3.5)

	# 2. Pick a gambler, start the run
	_tap("title_begin")
	await _wait(2.8)
	_tap("gambler:maddox")
	await _wait(1.3)
	_tap("gambler:vesper")
	await _wait(1.0)
	_tap("prepare_start")
	await _wait(2.6)

	# 3. Play a few hands
	var turns := 0
	var guard := 0
	while turns < 4 and guard < 40:
		guard += 1
		var e = main.engine
		if e == null or main.screen == "result":
			break
		if main.screen == "reward":
			await _wait(1.6)
			_tap("reward:0")
			await _wait(2.0)
			turns += 1
			continue
		if e.phase == "roll":
			_tap("die:0")
			await _wait(0.7)
			_tap("die:1")
			await _wait(0.9)
			if e.rerolls_left > 0:
				_tap("roll")
				await _wait(1.6)
				_tap("die:2")
				await _wait(0.8)
			_tap("stance:strike")
			await _wait(1.2)
			_tap("play")
			await _wait(2.8)
		elif e.phase == "resolve":
			await _wait(1.6)
			_tap("next_turn")
			await _wait(2.0)
			turns += 1
		else:
			await _wait(1.0)

	# 4. Pause menu, then how to play from the pause sheet
	if main.screen == "run":
		_tap("pause_open")
		await _wait(2.2)
		_tap("pause_help")
		await _wait(2.6)
		_tap("help_next")
		await _wait(2.2)
		_tap("help_back")
		await _wait(1.8)
		if main.screen == "run":
			_tap("pause_open")
			await _wait(1.8)
			_tap("pause_title")
			await _wait(2.2)
	else:
		# the run ended in a result screen
		await _wait(3.0)
		_tap("result_title")
		await _wait(2.2)

	# 5. Vault
	_tap("title_vault")
	await _wait(3.0)
	_tap("vault_back")
	await _wait(1.6)

	# 6. Codex, bestiary tab
	_tap("title_codex")
	await _wait(2.8)
	_tap("codex_tab:bestiary")
	await _wait(2.2)
	_tap("codex_tab:gamblers")
	await _wait(2.2)
	_tap("codex_back")
	await _wait(1.6)

	# 7. Daily wager
	_tap("title_daily")
	await _wait(2.6)
	_tap("daily_back")
	await _wait(1.6)

	# 8. Help, then settings
	_tap("title_help")
	await _wait(2.6)
	_tap("help_next")
	await _wait(2.2)
	_tap("help_back")
	await _wait(1.6)
	_tap("title_settings")
	await _wait(2.6)
	_tap("settings_back")
	await _wait(2.0)

	print("t=%.1f DEMO DONE screen=%s" % [Time.get_ticks_msec() / 1000.0, main.screen])
	await _wait(3.0)
	quit(0)