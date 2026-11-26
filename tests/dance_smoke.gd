extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	var profile_test_path := "user://test-profiles-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	ProjectSettings.set_setting("makipura/profile_store_path", profile_test_path)
	var app: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app._select_local_profile("agustin-demo")
	app.session.activate_profile()
	app.session.begin_checkin()
	app.session.finish_checkin(true)
	app.session.enter_mural()
	await process_frame
	app.sound_enabled = false
	app._choose_mural_action("baile")
	var dance: Control = app._screen_root.get_child(0)
	dance.set_process(false)
	_check(not dance.state.playing, "Dance waits for user to start")
	_check(dance.avatar.pose == "right_hand", "First pose raises child's right hand in mirror")
	dance._toggle_play()
	_check(dance.state.playing, "Dance starts")
	dance._advance_beat()
	_check(dance.avatar.pose == "left_hand" and dance.state.beat == 1, "Second beat raises left arm")
	dance._advance_beat()
	_check(dance.avatar.pose == "both_hands" and dance.state.beat == 2, "Third beat raises both arms")
	dance._advance_beat()
	_check(dance.avatar.pose == "right_hand" and dance.state.cycles == 1, "Pattern repeats after three beats")
	dance._select_sequence(1)
	dance._advance_beat()
	_check(dance.avatar.pose == "chest", "Chest pattern puts hands on chest")
	dance._advance_beat()
	_check(dance.avatar.pose == "clap", "Chest pattern ends with clap")
	dance._select_sequence(2)
	_check(dance.avatar.pose == "mouth_open", "Mouth pattern opens mouth")
	dance._advance_beat()
	_check(dance.avatar.pose == "mouth_closed", "Mouth closes on second beat")
	dance._advance_beat()
	_check(dance.avatar.pose == "smile", "Mouth pattern smiles on third beat")
	dance._select_sequence(3)
	dance._toggle_play()
	var elapsed: float = dance.state.elapsed
	dance._process(20.0)
	_check(dance.state.elapsed == elapsed, "Stopped dance does not advance")
	dance._toggle_play()
	dance._advance_beat()
	app._pause()
	await process_frame
	_check(app._dance_state.sequence == 3 and app._dance_state.beat == 1, "Session pause retains pattern position")
	app._resume_demo()
	dance = app._screen_root.get_child(0)
	dance.set_process(false)
	_check(dance.state.beat == 1 and dance.state.playing, "Session resume restores beat")
	dance._toggle_loop()
	for beat: int in 2:
		dance._advance_beat()
	_check(dance.state.finished and not dance.state.playing, "Single pattern stops after three beats")
	_check(dance.avatar.pose == "rest", "Avatar ends in neutral pose")
	var cycles: int = dance.state.cycles
	dance._advance_beat()
	_check(dance.state.cycles == cycles, "Stopped pattern does not advance")
	dance._toggle_play()
	_check(dance.state.sequence == 3 and dance.state.step == 0 and dance.state.playing, "Replay retains selected pattern")
	dance._set_tempo(60)
	dance._process(1.0)
	_check(dance.state.beat == 1, "60 BPM advances one gesture in one second even when silent")
	dance._select_sequence(4)
	dance._select_step(2)
	_check(dance.avatar.pose == "head_right" and dance.state.beat == 2, "Combined pattern synchronizes manual step with beat")
	app.reduced_motion = true
	dance._refresh()
	_check(dance.avatar.reduced_motion, "Avatar respects reduced-motion preference")
	var capture := OS.get_environment("MAKIPURA_DANCE_CAPTURE_PATH")
	if not capture.is_empty():
		dance.state.playing = false
		dance._refresh()
		await process_frame
		await process_frame
		await create_timer(0.2).timeout
		root.get_texture().get_image().save_png(capture)
	app._complete_guided_action()
	_check(app.session.screen == app.BoxSessionModel.Screen.MURAL, "Finish returns to panel")
	if FileAccess.file_exists(profile_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_test_path))
	app.queue_free()
	await process_frame
	if not failed:
		print("MAKIPURA dance checks passed")
	quit(1 if failed else 0)
