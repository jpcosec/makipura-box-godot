extends Control

const Avatar = preload("res://scripts/dance_avatar.gd")
var host: Control
var model: RefCounted
var layout: VBoxContainer


func setup(app: Control) -> void:
	host = app
	model = app.session
	host._mural_background(self)
	var margins := MarginContainer.new()
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margins.add_theme_constant_override("margin_" + side, 72)
	margins.add_theme_constant_override("margin_top", 28)
	margins.add_theme_constant_override("margin_bottom", 28)
	add_child(margins)
	layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	margins.add_child(layout)
	_header()
	match model.screen:
		model.Screen.PROFILE: _profile()
		model.Screen.WELCOME: _welcome()
		model.Screen.CHECKIN: _checkin()
		model.Screen.AGENDA: _agenda()
	_footer()


func _text(parent: Node, words: String, font_size: int = 22, color: Color = Color("#1E4E4B")) -> Label:
	var label: Label = host._label(words, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _button(parent: Node, words: String, callback: Callable, primary: bool = false) -> Button:
	var button: Button = host._button(words, host.TEAL if primary else host.WHITE, host.WHITE if primary else host.TEAL, host.GREEN_LINE)
	button.custom_minimum_size.y = 68
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _spacer(parent: Node) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(spacer)


func _header() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	layout.add_child(row)
	var brand := _text(row, "Makipura", 32)
	brand.autowrap_mode = TextServer.AUTOWRAP_OFF
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := _text(row, "Perfil local · %s" % model.child_profile.name if host.demo_enabled else str(model.child_profile.name), 18)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.tooltip_text = str(model.child_profile.name)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_button(row, "Sonido: sí" if host.sound_enabled else "Sonido: no", host._toggle_sound)
	host._exit_button(row)
	var stages := ["Preparar", "Hola", "Cómo estoy", "Mi agenda"]
	var position := [model.Screen.PROFILE, model.Screen.WELCOME, model.Screen.CHECKIN, model.Screen.AGENDA].find(model.screen)
	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 12)
	layout.add_child(steps)
	for index: int in 4:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", host._style(host.MINT if index == position else host.WHITE, host.TEAL if index == position else host.GREEN_LINE, 2))
		steps.add_child(panel)
		_text(panel, "%d · %s" % [index + 1, stages[index]], 18)


func _profile() -> void:
	_text(layout, "Antes de comenzar", 42, host.INK)
	_text(layout, "El terapeuta prepara y activa la sesión de hoy.", 21)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 36)
	layout.add_child(body)
	var portrait := VBoxContainer.new()
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(portrait)
	_add_avatar(portrait)
	_text(portrait, model.child_profile.name, 34)
	_text(portrait, "Perfil guardado en este equipo" if host.demo_enabled else "Perfil activado por el terapeuta", 18)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 18)
	options.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(options)
	_text(options, "Apoyos para comunicarnos", 25)
	var support := OptionButton.new()
	support.add_item("Imágenes y palabras")
	support.add_item("Solo palabras")
	support.custom_minimum_size.y = 64
	_style_option(support)
	support.selected = 1 if model.child_profile.support_mode == "text" else 0
	support.item_selected.connect(func(index: int) -> void: model.child_profile.support_mode = "text" if index == 1 else "visual")
	options.add_child(support)
	_text(options, "Primero: movimiento", 25)
	var movement := OptionButton.new()
	for name: String in ["Baile · patrones de tres tiempos", "Moverme · la ranita", "Respirar · calma"]:
		movement.add_item(name)
	movement.custom_minimum_size.y = 64
	_style_option(movement)
	if not model.routine.is_empty():
		movement.selected = max(0, ["baile", "moverme", "respirar"].find(model.routine[0].route))
	movement.item_selected.connect(func(index: int) -> void:
		if not model.routine.is_empty():
			model.routine[0].route = ["baile", "moverme", "respirar"][index]
	)
	options.add_child(movement)
	_text(options, "Después: jugar con figuras\nAl final: una actividad que tú eliges", 21)
	var motion := CheckButton.new()
	motion.text = "Reducir animaciones"
	motion.add_theme_color_override("font_color", host.TEAL)
	motion.add_theme_color_override("font_hover_color", host.TEAL)
	motion.add_theme_color_override("font_pressed_color", host.TEAL)
	motion.custom_minimum_size.y = 60
	motion.button_pressed = host.reduced_motion
	motion.toggled.connect(func(enabled: bool) -> void:
		host.reduced_motion = enabled
		model.reduced_motion = enabled
	)
	options.add_child(motion)
	var activate := _button(layout, "Activar perfil de %s" % model.child_profile.name, _activate, true)
	activate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _add_avatar(parent: Node) -> void:
	var center := CenterContainer.new()
	parent.add_child(center)
	var avatar := Avatar.new()
	avatar.reduced_motion = host.reduced_motion
	avatar.pose = "rest"
	center.add_child(avatar)


func _welcome() -> void:
	_spacer(layout)
	_add_avatar(layout)
	_text(layout, "¡Hola, %s!" % model.child_profile.name, 48, host.INK)
	_text(layout, "Qué bueno encontrarnos.\nTu terapeuta está aquí para acompañarte.", 25)
	_text(layout, "Primero vamos a contarnos cómo estamos.\nDespués veremos qué haremos hoy.", 21)
	_spacer(layout)
	_button(layout, "Vamos a comenzar", model.begin_checkin, true)


func _checkin() -> void:
	_text(layout, "¿Cómo estás, %s?" % model.child_profile.name, 40, host.INK)
	_text(layout, "Tú eliges qué contar. Todas las respuestas están bien.", 21)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	layout.add_child(grid)
	var moods := [
		["bien", "Bien", host.MOOD_BIEN], ["tranquilo", "Tranquilo", host.MOOD_TRANQUILO],
		["triste", "Triste", host.MOOD_TRISTE], ["enojado", "Enojado", host.MOOD_ENOJADO],
		["no_se", "No sé", null], ["prefiero_no_decir", "Prefiero no decir", null]
	]
	for mood: Array in moods:
		var selected: bool = model.selected_emotion_id == mood[0]
		var card := _button(grid, "", _select_mood.bind(str(mood[0])))
		card.accessibility_name = mood[1]
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("normal", host._style(host.MINT if selected else host.WHITE, host.TEAL if selected else host.GREEN_LINE, 3 if selected else 1))
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 8)
		card.add_child(content)
		if model.child_profile.support_mode == "visual":
			if mood[2] != null:
				var image: TextureRect = host._image(mood[2], Vector2(100, 100))
				content.add_child(image)
			else:
				var symbol := _text(content, "?" if mood[0] == "no_se" else "…", 60)
				symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := _text(content, ("✓ " if selected else "") + str(mood[1]), 25)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var thanks := _text(layout, "Gracias por contarme. Vamos a ver tu agenda." if not model.selected_emotion_id.is_empty() else "También puedes responder después.", 20)
	thanks.custom_minimum_size.y = 30
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	layout.add_child(row)
	var next := _button(row, "Ver mi agenda", _finish_checkin.bind(false), true)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.disabled = model.selected_emotion_id.is_empty()
	_button(row, "Responder después", _finish_checkin.bind(true))


func _agenda() -> void:
	_text(layout, "Así será tu sesión, %s" % model.child_profile.name if not model.agenda_finished else "¡Terminaste tu agenda, %s!" % model.child_profile.name, 38, host.INK)
	_text(layout, "Vamos paso a paso. Puedes pedir ayuda o una pausa.", 21)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 16)
	scroll.add_child(list)
	for index: int in model.routine.size():
		var step: Dictionary = model.routine[index]
		var completed: bool = model.agenda_finished or index < model.routine_index
		var active: bool = not model.agenda_finished and index == model.routine_index
		var tile := PanelContainer.new()
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size.y = 140
		tile.add_theme_stylebox_override("panel", host._style(host.MINT if active else host.WHITE, host.TEAL if active else host.GREEN_LINE, 3 if active else 1))
		list.add_child(tile)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		tile.add_child(row)
		if model.child_profile.support_mode == "visual":
			var picture: TextureRect = host._image(_route_icon(step.route), Vector2(100, 100))
			row.add_child(picture)
		var words := VBoxContainer.new()
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var title := _text(words, str(step.title), 28, host.INK)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var caption := _text(words, _route_description(step.route), 18)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var badge := _text(row, "✓ Listo" if completed else ("Ahora" if active else "Al final" if index == model.routine.size() - 1 else "Después"), 22)
		badge.custom_minimum_size.x = 120
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if model.agenda_running:
		_button(layout, "Seguir en mi actividad", model.resume_agenda_activity, true)
	elif not model.agenda_finished:
		_button(layout, "Elegir mi actividad" if model.current_step().route == "choice" else "Comenzar · " + str(model.current_step().title), _start_step, true)
	else:
		_text(layout, "Gracias por compartir este momento con tu terapeuta.", 23)
	_button(layout, "Ir al panel de actividades", host._back_mural)


func _route_icon(route: String) -> Texture2D:
	match route:
		"baile", "moverme": return host.MOVEMENT_ICON
		"respirar": return host.AIR_ICON
		"game": return host.PUZZLE_ICON
		_: return host.RABBIT_ICON


func _route_description(route: String) -> String:
	match route:
		"baile": return "Baile con el avatar · tres tiempos"
		"moverme": return "Movimiento con la ranita"
		"respirar": return "Un momento para respirar"
		"game": return "Aprender jugando con figuras"
		_: return "Tú eliges entre las actividades disponibles"


func _footer() -> void:
	if model.screen == model.Screen.PROFILE:
		_text(layout, host._toast if not host._toast.is_empty() else "El perfil guarda tus preferencias en este equipo.", 17, host.WHITE)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	layout.add_child(row)
	_button(row, "Pausa", host._pause)
	var message := _text(row, host._toast if not host._toast.is_empty() else "Tu terapeuta te acompaña", 18, host.WHITE)
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_button(row, "Quiero decir", host._show_communication)
	_button(row, "Ayuda", host._request_help)


func _activate() -> void:
	host._toast = ""
	host._activate_local_profile()


func _select_mood(id: String) -> void:
	host._sound_feedback()
	model.select_emotion(id)


func _finish_checkin(deferred: bool) -> void:
	host._toast = ""
	model.finish_checkin(deferred)


func _start_step() -> void:
	host._game_taps.clear()
	host._dance_state.clear()
	host._breath_phase = 0
	host._breath_elapsed = 0.0
	host._toast = ""
	model.start_agenda_step()


func _style_option(option: OptionButton) -> void:
	option.add_theme_stylebox_override("normal", host._style(host.WHITE, host.GREEN_LINE, 2))
	option.add_theme_stylebox_override("hover", host._style(host.MINT, host.TEAL, 2))
	option.add_theme_stylebox_override("focus", host._style(Color.TRANSPARENT, host.TEAL, 3))
	option.add_theme_color_override("font_color", host.TEAL)
	option.add_theme_color_override("font_hover_color", host.TEAL)
	option.add_theme_font_size_override("font_size", 21)
