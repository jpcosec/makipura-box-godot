extends Control

var host: Control
var name_input: LineEdit
var message: Label
var create: Button


func setup(app: Control) -> void:
	host = app
	host._mural_background(self)
	var margins := MarginContainer.new()
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margins.add_theme_constant_override("margin_" + side, 120)
	margins.add_theme_constant_override("margin_top", 38)
	margins.add_theme_constant_override("margin_bottom", 30)
	add_child(margins)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	margins.add_child(layout)
	_label(layout, "Makipura", 28)
	var center := CenterContainer.new()
	layout.add_child(center)
	var image: TextureRect = host._image(host.RABBIT_ICON, Vector2(100, 100))
	center.add_child(image)
	_label(layout, "¡Hola! ¿Cómo te llamas?", 44)
	_label(layout, "Escribe tu nombre o elige tu perfil para comenzar.", 22)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	layout.add_child(row)
	name_input = LineEdit.new()
	name_input.name = "ProfileName"
	name_input.placeholder_text = "Tu nombre, por ejemplo Alejandro"
	name_input.accessibility_name = "Tu nombre"
	name_input.max_length = 48
	name_input.custom_minimum_size.y = 76
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.add_theme_font_size_override("font_size", 25)
	name_input.add_theme_stylebox_override("normal", host._style(host.WHITE, host.TEAL, 2))
	name_input.add_theme_stylebox_override("focus", host._style(host.WHITE, host.TEAL, 4))
	name_input.add_theme_color_override("font_color", host.TEAL)
	name_input.add_theme_color_override("font_placeholder_color", host.MUTED)
	name_input.add_theme_color_override("caret_color", host.TEAL)
	name_input.text_submitted.connect(func(_value: String) -> void: _create())
	row.add_child(name_input)
	create = host._button("Crear mi perfil", host.TEAL, host.WHITE, host.GREEN_LINE)
	create.custom_minimum_size.y = 76
	create.disabled = true
	create.pressed.connect(_create)
	row.add_child(create)
	name_input.text_changed.connect(func(value: String) -> void: create.disabled = host.profiles.clean_name(value).is_empty())
	message = _label(layout, host.profiles.error if not host.profiles.error.is_empty() else "Si ya tienes perfil, puedes elegirlo aquí abajo.", 19)
	message.custom_minimum_size.y = 30
	_label(layout, "¿Ya nos conocemos? Elige tu perfil", 27)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)
	for profile: Dictionary in host.profiles.profiles:
		var button: Button = host._button(str(profile.name) + "  →", host.WHITE, host.TEAL, host.GREEN_LINE)
		button.accessibility_name = "Elegir perfil de " + str(profile.name)
		button.custom_minimum_size = Vector2(0, 104)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = str(profile.name)
		button.pressed.connect(host._select_local_profile.bind(profile.id))
		grid.add_child(button)
	_label(layout, "Los perfiles se guardan solo en este equipo.\nAl salir, la aplicación queda lista para la siguiente persona.", 18, host.WHITE)


func _label(parent: Node, words: String, font_size: int, color: Color = Color("#1E4E4B")) -> Label:
	var label: Label = host._label(words, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _create() -> void:
	if host.profiles.clean_name(name_input.text).is_empty():
		message.text = "Escribe tu nombre para comenzar."
		return
	host._create_local_profile(name_input.text)
	if not host.profiles.error.is_empty():
		message.text = host.profiles.error
