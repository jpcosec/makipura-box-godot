extends Control

const Avatar = preload("res://scripts/dance_avatar.gd")
const PATTERN_NAMES := ["Brazos", "Pecho y palmas", "Boca", "Cabeza", "Combinado"]
const SEQUENCES := [
	[{"pose": "right_hand", "title": "Levanta tu brazo derecho", "short": "Brazo derecho"},
	 {"pose": "left_hand", "title": "Levanta tu brazo izquierdo", "short": "Brazo izquierdo"},
	 {"pose": "both_hands", "title": "Levanta ambos brazos", "short": "Ambos arriba"}],
	[{"pose": "both_hands", "title": "Levanta ambos brazos", "short": "Ambos arriba"},
	 {"pose": "chest", "title": "Lleva las manos al pecho", "short": "Al pecho"},
	 {"pose": "clap", "title": "Da un aplauso", "short": "Un aplauso"}],
	[{"pose": "mouth_open", "title": "Abre la boca suavemente", "short": "Abre la boca"},
	 {"pose": "mouth_closed", "title": "Cierra la boca", "short": "Cierra la boca"},
	 {"pose": "smile", "title": "Sonríe", "short": "Sonríe"}],
	[{"pose": "head_right", "title": "Inclina la cabeza a tu derecha", "short": "A tu derecha"},
	 {"pose": "rest", "title": "Vuelve al centro", "short": "Al centro"},
	 {"pose": "head_left", "title": "Inclina la cabeza a tu izquierda", "short": "A tu izquierda"}],
	[{"pose": "chest", "title": "Lleva las manos al pecho", "short": "Al pecho"},
	 {"pose": "mouth_open", "title": "Abre la boca suavemente", "short": "Abre la boca"},
	 {"pose": "head_right", "title": "Inclina la cabeza a tu derecha", "short": "Cabeza derecha"}]
]

var host: Control
var state: Dictionary
var avatar: Control
var instruction: Label
var detail: Label
var status: Label
var play: Button
var sound: Button
var beat_labels: Array[Label] = []
var step_buttons: Array[Button] = []
var sequence_buttons: Array[Button] = []
var tempo_buttons: Array[Button] = []
var repeat_button: Button
var player: AudioStreamPlayer


func setup(app: Control, shared_state: Dictionary) -> void:
	host = app
	state = shared_state
	if state.is_empty():
		state.merge({"sequence": 0, "step": 0, "beat": 0, "elapsed": 0.0,
			"playing": false, "finished": false, "bpm": 40, "loop": true, "cycles": 0})
	player = AudioStreamPlayer.new()
	player.stream = host._make_tone(330.0, 0.10)
	player.volume_db = -17.0
	add_child(player)
	_build()
	_refresh()


func _build() -> void:
	host._mural_background(self)
	var margins := MarginContainer.new()
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	for key: String in ["margin_left", "margin_right"]:
		margins.add_theme_constant_override(key, 92)
	margins.add_theme_constant_override("margin_top", 26)
	margins.add_theme_constant_override("margin_bottom", 26)
	add_child(margins)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margins.add_child(layout)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	layout.add_child(nav)
	_add_button(nav, "←  Volver", host._back_mural)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(gap)
	host._session_navigation(nav)
	sound = _add_button(nav, "Sonido", _toggle_sound)
	_add_button(nav, "Pausa", host._pause)
	_add_button(nav, "Ayuda", host._request_help)
	host._exit_button(nav)
	_center_label(layout, "Baila conmigo", 40, host.INK)
	_center_label(layout, "Tres tiempos: 1 · 2 · 3. Un movimiento en cada pulso.", 21, host.TEAL)
	var sequences := HBoxContainer.new()
	sequences.add_theme_constant_override("separation", 12)
	layout.add_child(sequences)
	for index: int in PATTERN_NAMES.size():
		var button := _add_button(sequences, PATTERN_NAMES[index], _select_sequence.bind(index))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sequence_buttons.append(button)
	var stage := HBoxContainer.new()
	stage.add_theme_constant_override("separation", 24)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(stage)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.add_child(center)
	avatar = Avatar.new()
	avatar.reduced_motion = host.reduced_motion
	center.add_child(avatar)
	var guidance := VBoxContainer.new()
	guidance.custom_minimum_size.x = 440
	guidance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guidance.alignment = BoxContainer.ALIGNMENT_CENTER
	guidance.add_theme_constant_override("separation", 18)
	stage.add_child(guidance)
	status = _center_label(guidance, "", 18, host.MUTED)
	instruction = _center_label(guidance, "", 31, host.TEAL)
	instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail = _center_label(guidance, "", 19, host.MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var beats := HBoxContainer.new()
	beats.alignment = BoxContainer.ALIGNMENT_CENTER
	beats.add_theme_constant_override("separation", 12)
	guidance.add_child(beats)
	for index: int in 3:
		var beat: Label = host._label(str(index + 1), 25, host.TEAL)
		beat.custom_minimum_size = Vector2(55, 55)
		beat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		beat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		beats.add_child(beat)
		beat_labels.append(beat)
	_center_label(layout, "Tu izquierda  ←                         →  Tu derecha", 18, host.TEAL)
	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 10)
	layout.add_child(steps)
	for index: int in 3:
		var button := _add_button(steps, "", _select_step.bind(index))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 18)
		step_buttons.append(button)
	var tempos := HBoxContainer.new()
	tempos.alignment = BoxContainer.ALIGNMENT_CENTER
	tempos.add_theme_constant_override("separation", 12)
	layout.add_child(tempos)
	for bpm: int in [40, 60]:
		tempo_buttons.append(_add_button(tempos, "Suave · 40 pulsos/min" if bpm == 40 else "Medio · 60 pulsos/min", _set_tempo.bind(bpm)))
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 12)
	layout.add_child(controls)
	play = _add_button(controls, "Comenzar", _toggle_play)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	repeat_button = _add_button(controls, "Repetición: sí", _toggle_loop)
	_add_button(controls, "Reiniciar", _repeat)
	_add_button(controls, "Terminé", host._complete_guided_action)
	_center_label(layout, "Puedes hacerlo sentado, a tu ritmo, o tomar una pausa cuando quieras.", 17, host.WHITE)


func _center_label(parent: Node, words: String, font_size: int, color: Color) -> Label:
	var label: Label = host._label(words, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _add_button(parent: Node, words: String, callback: Callable) -> Button:
	var button: Button = host._button(words, host.WHITE, host.TEAL, host.GREEN_LINE)
	button.custom_minimum_size.y = 60
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _process(delta: float) -> void:
	if state == null or state.is_empty() or not state.playing:
		return
	state.elapsed += delta
	var interval := 60.0 / float(state.bpm)
	while state.elapsed >= interval and state.playing:
		state.elapsed -= interval
		_advance_beat()
	avatar.pulse = clampf(float(state.elapsed) / interval, 0.0, 1.0)


func _advance_beat() -> void:
	if not state.playing:
		return
	state.beat = (int(state.beat) + 1) % 3
	state.step = state.beat
	if state.beat == 0:
		state.cycles += 1
		if not state.loop:
			state.step = 2
			state.playing = false
			state.finished = true
	_pulse_sound()
	_refresh()


func _pulse_sound() -> void:
	if state.playing and host.sound_enabled:
		player.pitch_scale = 1.35 if state.beat == 0 else 1.0
		player.play()


func _refresh() -> void:
	var current: Dictionary = SEQUENCES[state.sequence][state.step]
	avatar.pose = "rest" if state.finished else current.pose
	avatar.motion = 1.0 if state.playing else 0.0
	avatar.reduced_motion = host.reduced_motion
	instruction.text = "¡Completaste el patrón!" if state.finished else current.title
	status.text = "%s · %d repeticiones completadas" % [PATTERN_NAMES[state.sequence], state.cycles]
	detail.text = "Puedes repetir este patrón o elegir otro." if state.finished else ("Toca Comenzar y sigue: 1 · 2 · 3." if not state.playing else ("Un aplauso en este tiempo." if current.pose == "clap" else ("Inclina suavemente, sin forzar." if current.pose.begins_with("head_") else "Un movimiento en cada tiempo: 1 · 2 · 3.")))
	if not host._toast.is_empty():
		detail.text = host._toast + "\n" + detail.text
	repeat_button.text = "Repetición: sí" if state.loop else "Repetición: no"
	play.text = "Volver a bailar" if state.finished else ("Detener" if state.playing else "Comenzar" if state.beat == 0 and state.step == 0 else "Continuar")
	sound.text = "Sonido: sí" if host.sound_enabled else "Sonido: no"
	for index: int in 3:
		var active: bool = index == state.beat and state.playing
		beat_labels[index].add_theme_color_override("font_color", host.WHITE if active else host.TEAL)
		beat_labels[index].add_theme_stylebox_override("normal", host._style(host.TEAL if active else host.WHITE, host.GREEN_LINE, 2))
		step_buttons[index].visible = index < SEQUENCES[state.sequence].size()
		if step_buttons[index].visible:
			step_buttons[index].text = "%d · %s" % [index + 1, SEQUENCES[state.sequence][index].short]
			_mark(step_buttons[index], index == state.step)
	for index: int in PATTERN_NAMES.size():
		_mark(sequence_buttons[index], index == state.sequence)
	for index: int in 2:
		_mark(tempo_buttons[index], state.bpm == [40, 60][index])


func _mark(button: Button, selected: bool) -> void:
	button.add_theme_stylebox_override("normal", host._style(host.MINT if selected else host.WHITE, host.TEAL if selected else host.GREEN_LINE, 3 if selected else 1))
	button.button_pressed = selected


func _toggle_play() -> void:
	if state.finished:
		state.step = 0
		state.beat = 0
		state.finished = false
		state.elapsed = 0.0
	state.playing = not state.playing
	if state.playing:
		_pulse_sound()
	else:
		player.stop()
	_refresh()


func _select_sequence(index: int) -> void:
	state.sequence = index
	state.cycles = 0
	_repeat()


func _select_step(index: int) -> void:
	state.step = index
	state.beat = index
	state.elapsed = 0.0
	state.finished = false
	_pulse_sound()
	_refresh()


func _repeat() -> void:
	state.step = 0
	state.beat = 0
	state.elapsed = 0.0
	state.finished = false
	_pulse_sound()
	_refresh()


func _toggle_loop() -> void:
	state.loop = not state.loop
	_refresh()


func _set_tempo(bpm: int) -> void:
	state.bpm = bpm
	state.elapsed = 0.0
	_refresh()


func _toggle_sound() -> void:
	host.sound_enabled = not host.sound_enabled
	if not host.sound_enabled:
		player.stop()
	_refresh()
