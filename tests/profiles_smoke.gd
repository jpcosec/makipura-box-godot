extends SceneTree

const Store = preload("res://scripts/profile_store.gd")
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
		var button := _find(child, title)
		if button != null:
			return button
	return null


func _press(node: Node, title: String) -> void:
	var button := _find(node, title)
	_check(button != null, "Button exists: " + title)
	if button != null:
		_check(not button.disabled, "Button enabled: " + title)
		button.pressed.emit()


func _run() -> void:
	var path := "user://profiles-test-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	ProjectSettings.set_setting("makipura/profile_store_path", path)
	var app: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	_check(app.session.screen == Session.Screen.LOBBY, "App opens with no active profile")
	_check(app.session.session_id.is_empty(), "Lobby has no session identity")
	_check(_find(app, "Crear mi perfil").disabled, "Empty names cannot create profiles")
	var lobby: Control = app._screen_root.get_child(0)
	lobby.name_input.text = "  Alejandro  "
	lobby.name_input.text_changed.emit(lobby.name_input.text)
	_press(app, "Crear mi perfil")
	_check(app.session.child_profile.name == "Alejandro" and app.session.screen == Session.Screen.PROFILE, "Typing a name generates a profile")
	var alejandro_id: String = app.session.child_profile.id
	var first_session: String = app.session.session_id
	app.session.child_profile.support_mode = "text"
	app.reduced_motion = true
	app.sound_enabled = false
	app.session.routine[0].route = "respirar"
	_press(app, "Activar perfil de Alejandro")
	_check(app.session.screen == Session.Screen.WELCOME, "Generated profile activates and welcomes by name")
	var reloaded := Store.new(path)
	_check(reloaded.profiles.size() == 2, "Created profile survives reloading storage")
	var saved: Dictionary = reloaded.profiles.filter(func(p: Dictionary) -> bool: return p.id == alejandro_id)[0]
	_check(saved.support_mode == "text" and saved.reduced_motion and not saved.audio_enabled and saved.movement == "respirar", "Preferences are saved per profile")
	_press(app, "Vamos a comenzar")
	_press(app, "Bien")
	_press(app, "Ver mi agenda")
	_press(app, "Comenzar · Un juego de movimiento")
	_check(app.session.screen == Session.Screen.BREATH, "Saved movement option launches")
	app._breath_elapsed = 2.0
	_press(app, "Salir")
	_check(app.session.screen == Session.Screen.LOBBY and app.session.child_profile.is_empty(), "Exit keeps app open at profile selection")
	_check(app.session.session_id.is_empty() and app.session.selected_emotion_id.is_empty() and app.session.activities.is_empty(), "Exit clears identity and answers")
	_check(app._breath_elapsed == 0.0 and app._dance_state.is_empty(), "Exit resets activity timers and patterns")
	_press(app, "Elegir perfil de Agustín")
	_check(app.session.child_profile.name == "Agustín" and app.session.selected_emotion_id.is_empty(), "Next person gets their own clean profile")
	_check(app.sound_enabled and not app.reduced_motion and app.session.child_profile.support_mode == "visual", "Preferences do not leak between people")
	_check(app.session.session_id != first_session, "Different people have different session identities")
	_press(app, "Salir")
	app.profiles = Store.new(path)
	app._render()
	_press(app, "Elegir perfil de Alejandro")
	_check(not app.sound_enabled and app.reduced_motion and app.session.child_profile.support_mode == "text", "Returning person restores their preferences")
	_check(app.session.session_id != first_session and app.session.routine_index == 0, "Returning person starts a fresh session")
	_press(app, "Activar perfil de Alejandro")
	_press(app, "Pausa")
	_press(app, "Salir")
	_check(app.session.screen == Session.Screen.LOBBY, "Exit works while paused")
	var duplicate: Dictionary = app.profiles.create_profile("alejandro")
	_check(duplicate.id == alejandro_id and app.profiles.profiles.size() == 2, "Repeated name selects existing profile")
	_check(app.profiles.create_profile("   ").is_empty(), "Whitespace names rejected")
	_check(not app.profiles.create_profile("Lucía").is_empty(), "A corrected name can be saved after invalid input")
	var capture := OS.get_environment("MAKIPURA_PROFILES_CAPTURE_PATH")
	if not capture.is_empty():
		app._render()
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png(capture)
	app.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not failed:
		print("MAKIPURA profiles checks passed")
	quit(1 if failed else 0)
