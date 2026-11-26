extends RefCounted

signal changed
signal event_created(payload: Dictionary)

enum Screen { WAITING, HOME, ROUTINE, COMMUNICATION, ACTIVITY, PAUSED, CLOSED, MURAL, BREATH, DANCE, FROG, PROFILE, WELCOME, CHECKIN, AGENDA, LOBBY }

var screen: Screen = Screen.WAITING
var session_id: String = ""
var activities: Array[Dictionary] = []
var routine: Array[Dictionary] = []
var communication_options: Array[Dictionary] = []
var routine_index: int = 0
var selected_emotion_id: String = ""
var frog_count: int = 0
var selected_activity_id: String = ""
var audio_enabled: bool = true
var reduced_motion: bool = false
var breath_pace: String = "normal"
var paused_from: Screen = Screen.HOME
var child_profile: Dictionary = {}
var agenda_running: bool = false
var agenda_finished: bool = false
var agenda_seen: bool = false
var communication_from: Screen = Screen.MURAL
var agenda_from: Screen = Screen.MURAL
var _event_sequence: int = 0


func start_session(data: Dictionary) -> bool:
	var proposed_id := str(data.get("session_id", "")).strip_edges()
	var proposed_activities: Variant = data.get("activities", [])
	var proposed_routine: Variant = data.get("routine", [])
	var proposed_communication: Variant = data.get("communication", [])
	if proposed_id.is_empty() or typeof(proposed_activities) != TYPE_ARRAY or typeof(proposed_routine) != TYPE_ARRAY or typeof(proposed_communication) != TYPE_ARRAY:
		return false
	var accepted: Array[Dictionary] = []
	for raw: Variant in proposed_activities:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var activity: Dictionary = raw
		var activity_id := str(activity.get("id", "")).strip_edges()
		var kind := str(activity.get("type", "")).strip_edges()
		if activity_id.is_empty() or not kind in ["game", "movement", "calm"]:
			continue
		if accepted.any(func(item: Dictionary) -> bool: return item["id"] == activity_id):
			continue
		accepted.append({
			"id": activity_id,
			"type": kind,
			"title": str(activity.get("title", "Actividad")).substr(0, 32),
			"description": str(activity.get("description", "")).substr(0, 110),
			"instruction": str(activity.get("instruction", "")).substr(0, 100)
		})
		if accepted.size() == 2:
			break
	var accepted_routine: Array[Dictionary] = []
	for raw: Variant in proposed_routine:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var step: Dictionary = raw
		var step_id := str(step.get("id", "")).strip_edges()
		var step_title := str(step.get("title", "")).strip_edges()
		if step_id.is_empty() or step_title.is_empty():
			continue
		var route := str(step.get("route", "choice"))
		if route not in ["baile", "moverme", "respirar", "game", "choice"]:
			route = "choice"
		accepted_routine.append({"id": step_id.substr(0, 48), "title": step_title.substr(0, 42), "route": route})
		if accepted_routine.size() == 6:
			break
	var accepted_communication: Array[Dictionary] = []
	for raw: Variant in proposed_communication:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = raw
		var option_id := str(option.get("id", "")).strip_edges()
		var option_label := str(option.get("label", "")).strip_edges()
		if option_id.is_empty() or option_label.is_empty():
			continue
		accepted_communication.append({"id": option_id.substr(0, 48), "label": option_label.substr(0, 42)})
		if accepted_communication.size() == 6:
			break
	if accepted.is_empty() and accepted_routine.is_empty() and accepted_communication.is_empty():
		return false
	session_id = proposed_id
	activities = accepted
	routine = accepted_routine
	communication_options = accepted_communication
	routine_index = 0
	selected_emotion_id = ""
	frog_count = 0
	selected_activity_id = ""
	var sensory: Dictionary = data.get("sensory", {}) if typeof(data.get("sensory", {})) == TYPE_DICTIONARY else {}
	audio_enabled = sensory.get("audio_enabled", true) != false
	reduced_motion = sensory.get("reduced_motion", false) == true
	breath_pace = "slow" if sensory.get("breath_pace", "normal") == "slow" else "normal"
	_event_sequence = 0
	child_profile = {}
	var raw_profile: Variant = data.get("child_profile", {})
	if raw_profile is Dictionary:
		var child_name := str(raw_profile.get("name", "")).strip_edges().substr(0, 48)
		if not child_name.is_empty():
			child_profile = {"id": str(raw_profile.get("id", "demo")).substr(0, 64), "name": child_name,
				"support_mode": "text" if raw_profile.get("support_mode") == "text" else "visual"}
	agenda_running = false
	agenda_finished = false
	agenda_seen = false
	communication_from = Screen.MURAL
	agenda_from = Screen.MURAL
	screen = (Screen.PROFILE if data.get("require_activation", false) == true else Screen.WELCOME) if not child_profile.is_empty() else Screen.MURAL
	changed.emit()
	return true


func current_activity() -> Dictionary:
	for activity: Dictionary in activities:
		if activity["id"] == selected_activity_id:
			return activity
	return {}


func current_step() -> Dictionary:
	if routine_index >= 0 and routine_index < routine.size():
		return routine[routine_index]
	return {}


func enter_picker() -> bool:
	if screen != Screen.MURAL:
		return false
	screen = Screen.HOME
	changed.emit()
	return true


func enter_mural() -> bool:
	if screen in [Screen.WAITING, Screen.CLOSED, Screen.PAUSED, Screen.PROFILE, Screen.WELCOME, Screen.CHECKIN, Screen.LOBBY]:
		return false
	screen = Screen.MURAL
	changed.emit()
	return true


func select_emotion(emotion_id: String) -> bool:
	if screen not in [Screen.MURAL, Screen.CHECKIN] or emotion_id not in ["bien", "tranquilo", "triste", "enojado", "no_se", "prefiero_no_decir"]:
		return false
	selected_emotion_id = emotion_id
	_create_event("emotion_selected", "", {"emotion_id": emotion_id})
	changed.emit()
	return true


func begin_guided_action(action_id: String) -> bool:
	if screen != Screen.MURAL or action_id not in ["respirar", "baile", "moverme"]:
		return false
	screen = Screen.BREATH if action_id == "respirar" else (Screen.FROG if action_id == "moverme" else Screen.DANCE)
	frog_count = 0
	_create_event("guided_action_started", "", {"guided_action_id": action_id})
	changed.emit()
	return true


func complete_guided_action() -> bool:
	if screen not in [Screen.BREATH, Screen.DANCE, Screen.FROG]:
		return false
	var action_id := "respirar" if screen == Screen.BREATH else ("moverme" if screen == Screen.FROG else "baile")
	_create_event("guided_action_completed", "", {"guided_action_id": action_id})
	_finish_agenda_step()
	changed.emit()
	return true


func register_frog_action(mode: String) -> bool:
	if screen != Screen.FROG or mode not in ["saltar", "estirar", "sacudir"]:
		return false
	frog_count += 1
	_create_event("guided_action_input", "", {"guided_action_id": "moverme", "gesture": mode, "count": frog_count})
	changed.emit()
	return true


func enter_routine() -> bool:
	if screen not in [Screen.HOME, Screen.MURAL] or routine.is_empty():
		return false
	screen = Screen.ROUTINE
	changed.emit()
	return true


func enter_communication() -> bool:
	if screen in [Screen.WAITING, Screen.CLOSED, Screen.PROFILE, Screen.COMMUNICATION, Screen.LOBBY] or communication_options.is_empty():
		return false
	communication_from = screen
	screen = Screen.COMMUNICATION
	changed.emit()
	return true


func return_home() -> bool:
	if screen not in [Screen.ROUTINE, Screen.COMMUNICATION, Screen.HOME]:
		return false
	screen = communication_from if screen == Screen.COMMUNICATION else Screen.MURAL
	changed.emit()
	return true


func choose_communication(option_id: String) -> bool:
	if screen != Screen.COMMUNICATION:
		return false
	for option: Dictionary in communication_options:
		if option["id"] == option_id:
			_create_event("communication_selected", "", {"choice_id": option_id})
			return true
	return false


func request_next_step() -> bool:
	if screen != Screen.ROUTINE or current_step().is_empty():
		return false
	_create_event("step_ready", "", {"step_id": current_step()["id"]})
	return true


func set_routine_index_from_therapist(index: int) -> bool:
	if index < 0 or index >= routine.size() or screen in [Screen.WAITING, Screen.CLOSED]:
		return false
	routine_index = index
	agenda_finished = false
	changed.emit()
	return true


func advance_routine_demo() -> bool:
	if screen != Screen.ROUTINE or routine_index + 1 >= routine.size():
		return false
	routine_index += 1
	changed.emit()
	return true


func choose_activity(activity_id: String) -> bool:
	if screen != Screen.HOME:
		return false
	for activity: Dictionary in activities:
		if activity["id"] == activity_id:
			selected_activity_id = activity_id
			screen = Screen.ACTIVITY
			_create_event("activity_selected", activity_id)
			changed.emit()
			return true
	return false


func complete_activity() -> bool:
	if screen != Screen.ACTIVITY:
		return false
	_create_event("activity_completed", selected_activity_id)
	selected_activity_id = ""
	_finish_agenda_step()
	changed.emit()
	return true


func request_help() -> bool:
	if screen not in [Screen.HOME, Screen.MURAL, Screen.ROUTINE, Screen.COMMUNICATION, Screen.ACTIVITY, Screen.BREATH, Screen.DANCE, Screen.FROG, Screen.PAUSED, Screen.WELCOME, Screen.CHECKIN, Screen.AGENDA]:
		return false
	_create_event("help_requested", selected_activity_id)
	return true


func pause() -> bool:
	if screen not in [Screen.HOME, Screen.MURAL, Screen.ROUTINE, Screen.COMMUNICATION, Screen.ACTIVITY, Screen.BREATH, Screen.DANCE, Screen.FROG, Screen.WELCOME, Screen.CHECKIN, Screen.AGENDA]:
		return false
	paused_from = screen
	screen = Screen.PAUSED
	_create_event("pause_requested", selected_activity_id)
	changed.emit()
	return true


func resume_from_therapist() -> bool:
	if screen != Screen.PAUSED:
		return false
	screen = paused_from
	changed.emit()
	return true


func pause_from_therapist() -> bool:
	if screen not in [Screen.HOME, Screen.MURAL, Screen.ROUTINE, Screen.COMMUNICATION, Screen.ACTIVITY, Screen.BREATH, Screen.DANCE, Screen.FROG, Screen.WELCOME, Screen.CHECKIN, Screen.AGENDA]:
		return false
	paused_from = screen
	screen = Screen.PAUSED
	changed.emit()
	return true


func end_from_therapist() -> bool:
	if screen in [Screen.WAITING, Screen.CLOSED, Screen.LOBBY]:
		return false
	screen = Screen.CLOSED
	changed.emit()
	return true


func leave_session(local: bool = true) -> void:
	if not session_id.is_empty() and screen not in [Screen.LOBBY, Screen.WAITING]:
		_create_event("session_left", "")
	session_id = ""
	child_profile = {}
	activities.clear()
	routine.clear()
	communication_options.clear()
	routine_index = 0
	selected_emotion_id = ""
	selected_activity_id = ""
	frog_count = 0
	agenda_running = false
	agenda_finished = false
	agenda_seen = false
	communication_from = Screen.MURAL
	agenda_from = Screen.MURAL
	paused_from = Screen.MURAL
	audio_enabled = true
	reduced_motion = false
	breath_pace = "normal"
	_event_sequence = 0
	screen = Screen.LOBBY if local else Screen.WAITING
	changed.emit()


func activate_profile() -> bool:
	if screen != Screen.PROFILE or child_profile.is_empty():
		return false
	screen = Screen.WELCOME
	_create_event("profile_activated", "", {"profile_id": child_profile.id})
	changed.emit()
	return true


func begin_checkin() -> bool:
	if screen != Screen.WELCOME:
		return false
	screen = Screen.CHECKIN
	changed.emit()
	return true


func finish_checkin(deferred: bool = false) -> bool:
	if screen != Screen.CHECKIN or (selected_emotion_id.is_empty() and not deferred):
		return false
	if deferred:
		_create_event("checkin_deferred", "")
	screen = Screen.AGENDA if not routine.is_empty() else Screen.MURAL
	agenda_seen = true
	changed.emit()
	return true


func open_agenda() -> bool:
	if child_profile.is_empty() or routine.is_empty() or not agenda_seen or screen in [Screen.WAITING, Screen.CLOSED, Screen.PROFILE, Screen.WELCOME, Screen.CHECKIN, Screen.AGENDA, Screen.PAUSED]:
		return false
	agenda_from = screen
	screen = Screen.AGENDA
	changed.emit()
	return true


func resume_agenda_activity() -> bool:
	if screen != Screen.AGENDA or not agenda_running:
		return false
	screen = agenda_from
	changed.emit()
	return true


func start_agenda_step() -> bool:
	if screen != Screen.AGENDA or agenda_running or agenda_finished or current_step().is_empty():
		return false
	var route := str(current_step().get("route", "choice"))
	if route == "game" and not activities.any(func(item: Dictionary) -> bool: return item.type == "game"):
		return false
	_create_event("step_ready", "", {"step_id": current_step().id})
	agenda_running = true
	if route in ["baile", "moverme", "respirar"]:
		screen = Screen.MURAL
		begin_guided_action(route)
	else:
		screen = Screen.HOME
		if route == "game":
			for activity: Dictionary in activities:
				if activity.type == "game":
					choose_activity(activity.id)
					break
		else:
			changed.emit()
	agenda_from = screen
	return true


func _finish_agenda_step() -> void:
	if not agenda_running:
		screen = Screen.MURAL
		return
	_create_event("step_completed", "", {"step_id": current_step().id})
	agenda_running = false
	if routine_index + 1 < routine.size():
		routine_index += 1
	else:
		agenda_finished = true
	screen = Screen.AGENDA


func _create_event(action: String, activity_id: String, details: Dictionary = {}) -> void:
	_event_sequence += 1
	var payload := {
		"event": "CHILD_INPUT",
		"schema_version": 1,
		"event_id": "%s-%s" % [session_id, Crypto.new().generate_random_bytes(16).hex_encode()],
		"session_id": session_id,
		"timestamp_ms": int(Time.get_unix_time_from_system() * 1000.0),
		"action": action
	}
	if not activity_id.is_empty():
		payload["activity_id"] = activity_id
	for key: Variant in details:
		payload[key] = details[key]
	event_created.emit(payload)
