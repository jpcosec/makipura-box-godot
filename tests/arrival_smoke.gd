extends SceneTree

const Session = preload("res://scripts/box_session.gd")
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _find(node: Node, title: String) -> Button:
	if node is Button and (node.text == title or node.accessibility_name == title):
		return node
	for child: Node in node.get_children():
		var result := _find(child, title)
		if result != null:
			return result
	return null


func _press(node: Node, title: String) -> void:
	var button := _find(node, title)
	_check(button != null, "Button exists: " + title)
	if button != null:
		_check(not button.disabled, "Button enabled: " + title)
		button.pressed.emit()


func _run() -> void:
	var profile_test_path := "user://test-profiles-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	ProjectSettings.set_setting("makipura/profile_store_path", profile_test_path)
	var app: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app._select_local_profile("agustin-demo")
	await process_frame
	app.sound_enabled = false
	var model: RefCounted = app.session
	var events: Array[Dictionary] = []
	model.event_created.connect(func(event: Dictionary) -> void: events.append(event))
	_check(model.screen == Session.Screen.PROFILE, "Demo waits for therapist activation")
	_check(not model.enter_mural() and not model.begin_checkin(), "Cannot bypass profile activation")
	_press(app, "Activar perfil de Agustín")
	_check(model.screen == Session.Screen.WELCOME, "Activation opens personalized welcome")
	_press(app, "Pausa")
	_check(model.screen == Session.Screen.PAUSED, "Welcome can pause")
	_press(app, "Continuar")
	_check(model.screen == Session.Screen.WELCOME, "Resume restores welcome")
	_press(app, "Vamos a comenzar")
	_check(model.screen == Session.Screen.CHECKIN, "Welcome leads to self-report")
	_check(_find(app, "Ver mi agenda").disabled, "No answer is assumed")
	_press(app, "Quiero decir")
	_check(model.screen == Session.Screen.COMMUNICATION, "Communication available in check-in")
	_press(app, "Necesito ayuda")
	_press(app, "←  Volver a elegir")
	_check(model.screen == Session.Screen.CHECKIN, "Communication returns to exact arrival screen")
	_press(app, "No sé")
	_check(model.selected_emotion_id == "no_se", "Uncertainty is accepted as a self-report")
	_press(app, "Ver mi agenda")
	_check(model.screen == Session.Screen.AGENDA and model.routine_index == 0, "Agenda starts at first step")
	_check(model.current_step().route == "baile", "Therapist plan selects dance")
	_press(app, "Comenzar · Un juego de movimiento")
	_check(model.screen == Session.Screen.DANCE, "Agenda launches dance inside existing panel")
	var dance: Control = app._screen_root.get_child(0)
	dance.set_process(false)
	dance._toggle_play()
	dance._advance_beat()
	_press(app, "Mi agenda")
	_check(model.screen == Session.Screen.AGENDA and model.routine_index == 0, "Consulting agenda does not complete an activity")
	_press(app, "Seguir en mi actividad")
	_check(model.screen == Session.Screen.DANCE and app._dance_state.beat == 1, "Returning preserves dance pattern position")
	_press(app, "Terminé")
	_check(model.screen == Session.Screen.AGENDA and model.routine_index == 1, "Only completion advances agenda")
	_press(app, "Comenzar · Aprender jugando")
	_check(model.screen == Session.Screen.ACTIVITY, "Learning step launches figures game")
	for symbol: String in ["●", "▲", "■"]:
		_press(app, symbol)
	_press(app, "Volver a elegir")
	_check(model.screen == Session.Screen.AGENDA and model.routine_index == 2, "Game completion reveals child choice")
	_press(app, "Elegir mi actividad")
	_check(model.screen == Session.Screen.HOME, "Final step opens available choices")
	_press(app, "Movimiento")
	_press(app, "Terminé")
	_check(model.screen == Session.Screen.AGENDA and model.agenda_finished, "Final completion finishes visual agenda")
	_check(not model.start_agenda_step(), "Completed agenda cannot be advanced twice")
	_check(events.filter(func(event: Dictionary) -> bool: return event.action == "step_completed").size() == 3, "Each agenda step creates exactly one completion event")
	_press(app, "Ir al panel de actividades")
	_check(model.screen == Session.Screen.MURAL, "Completed agenda leaves existing activities available")

	var remote := Session.new()
	_check(remote.start_session({"session_id": "remote", "activities": [{"id": "game", "type": "game"}], "child_profile": {"name": "Alex", "support_mode": "text"}}), "Remote profile accepted")
	_check(remote.screen == Session.Screen.WELCOME and remote.child_profile.support_mode == "text", "Remote therapist activation starts at welcome with selected supports")
	remote.begin_checkin()
	_check(not remote.finish_checkin(), "Empty response cannot be reported as a mood")
	_check(remote.finish_checkin(true) and remote.selected_emotion_id.is_empty(), "Child may defer without inventing emotion")
	_check(remote.screen == Session.Screen.MURAL, "Session without a routine remains usable")
	_check(remote.start_session({"session_id": "legacy", "activities": [{"id": "game", "type": "game"}], "child_profile": "invalid"}), "Malformed optional profile preserves legacy session")
	_check(remote.screen == Session.Screen.MURAL and remote.child_profile.is_empty(), "Legacy server protocol remains compatible")
	if FileAccess.file_exists(profile_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_test_path))
	app.queue_free()
	await process_frame
	await process_frame
	if not failed:
		print("MAKIPURA arrival checks passed")
	quit(1 if failed else 0)
