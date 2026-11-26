extends RefCounted

var path: String
var profiles: Array[Dictionary] = []
var error: String = ""
var readable: bool = true


func _init(storage_path: String = "user://profiles.json") -> void:
	path = storage_path
	if not FileAccess.file_exists(path):
		profiles.append(_profile("agustin-demo", "Agustín"))
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		readable = false
		error = "No se pudieron abrir los perfiles guardados."
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Array:
		readable = false
		error = "No se pudieron leer los perfiles guardados."
		return
	for item: Variant in data:
		if item is Dictionary and not str(item.get("id", "")).is_empty() and not clean_name(str(item.get("name", ""))).is_empty():
			var profile := _profile(str(item.id), clean_name(str(item.name)))
			profile.support_mode = "text" if item.get("support_mode") == "text" else "visual"
			profile.audio_enabled = item.get("audio_enabled", true) != false
			profile.reduced_motion = item.get("reduced_motion", false) == true
			profile.movement = str(item.get("movement", "baile")) if item.get("movement", "baile") in ["baile", "moverme", "respirar"] else "baile"
			profiles.append(profile)


func clean_name(value: String) -> String:
	return " ".join(value.replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges().split(" ", false)).substr(0, 48)


func _profile(id: String, name: String) -> Dictionary:
	return {"id": id, "name": name, "support_mode": "visual", "audio_enabled": true, "reduced_motion": false, "movement": "baile"}


func create_profile(value: String) -> Dictionary:
	if not readable:
		return {}
	error = ""
	var name := clean_name(value)
	if name.is_empty():
		error = "Escribe tu nombre para comenzar."
		return {}
	for profile: Dictionary in profiles:
		if str(profile.name).nocasecmp_to(name) == 0:
			return profile.duplicate(true)
	var profile := _profile(Crypto.new().generate_random_bytes(16).hex_encode(), name)
	profiles.append(profile)
	if not _save():
		profiles.pop_back()
		return {}
	return profile.duplicate(true)


func update_profile(profile: Dictionary) -> bool:
	if not readable:
		return false
	error = ""
	for index: int in profiles.size():
		if profiles[index].id == profile.id:
			var previous := profiles[index]
			profiles[index] = profile.duplicate(true)
			if not _save():
				profiles[index] = previous
				return false
			return true
	return false


func _save() -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		error = "No se pudo guardar el perfil. Inténtalo de nuevo."
		return false
	file.store_string(JSON.stringify(profiles))
	file.flush()
	file.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path)) != OK:
		error = "No se pudo confirmar el perfil guardado."
		return false
	return true
