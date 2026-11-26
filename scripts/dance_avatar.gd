extends Control

var pose: String = "rest"
var motion: float = 0.0
var pulse: float = 0.0
var reduced_motion: bool = false
var _right := Vector2(112, 235)
var _left := Vector2(-112, 235)
var _tilt: float = 0.0
var _mouth: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(420, 330)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	accessibility_name = "Avatar que muestra el movimiento en espejo"


func _process(delta: float) -> void:
	var right := Vector2(112, 235)
	var left := Vector2(-112, 235)
	var tilt := 0.0
	match pose:
		"right_hand": right = Vector2(112, 55)
		"left_hand": left = Vector2(-112, 55)
		"both_hands":
			right = Vector2(112, 55)
			left = Vector2(-112, 55)
		"chest":
			right = Vector2(19, 167)
			left = Vector2(-19, 167)
		"clap":
			right = Vector2(8, 175)
			left = Vector2(-8, 175)
		"head_right": tilt = 0.24
		"head_left": tilt = -0.24
	var weight := 1.0 if reduced_motion else 1.0 - exp(-delta * 9.0)
	_right = _right.lerp(right, weight)
	_left = _left.lerp(left, weight)
	_tilt = lerpf(_tilt, tilt, weight)
	_mouth = lerpf(_mouth, 1.0 if pose == "mouth_open" else 0.0, weight)
	queue_redraw()


func _draw() -> void:
	var origin := Vector2(size.x / 2.0, 0)
	var teal := Color("#1E4E4B")
	var skin := Color("#F3C8A5")
	var bounce := 0.0 if reduced_motion else sin(pulse * PI) * 5.0 * motion
	origin.y -= bounce
	draw_circle(Vector2(size.x / 2.0, 170), 150, Color("#E4F5EC"))
	draw_arc(Vector2(size.x / 2.0, 170), 155 + (0 if reduced_motion else pulse * 8), 0, TAU, 64, Color(0.37, 0.69, 0.65, 0.3), 3, true)
	# Screen-right is the child's right: the avatar is a mirror.
	for side: float in [-1.0, 1.0]:
		draw_line(origin + Vector2(side * 27, 248), origin + Vector2(side * 38, 301), teal, 19, true)
		draw_line(origin + Vector2(side * 38, 301), origin + Vector2(side * 56, 301), teal, 18, true)
	draw_style_box(_body_style(), Rect2(origin + Vector2(-53, 143), Vector2(106, 112)))
	for hand: Vector2 in [_left, _right]:
		var side := -1.0 if hand == _left else 1.0
		var shoulder := origin + Vector2(side * 46, 160)
		var elbow := origin + Vector2(side * 83, (hand.y + 160) / 2.0)
		draw_polyline(PackedVector2Array([shoulder, elbow, origin + hand]), teal, 15, true)
		draw_circle(origin + hand, 15, skin)
	var neck := origin + Vector2(0, 139)
	var head := neck + Vector2(0, -48).rotated(_tilt)
	draw_line(neck, head, skin, 22, true)
	draw_circle(head, 45, skin)
	draw_arc(head + Vector2(0, -3), 40, PI, TAU, 32, teal, 13, true)
	for x: float in [-15.0, 15.0]:
		draw_circle(head + Vector2(x, -2).rotated(_tilt), 4, teal)
	var mouth_center := head + Vector2(0, 15).rotated(_tilt)
	if _mouth > 0.05:
		draw_circle(mouth_center, 4.0 + 9.0 * _mouth, teal)
		draw_circle(mouth_center + Vector2(0, 5), 3.0 * _mouth, Color("#ED9B9B"))
	elif pose == "mouth_closed":
		draw_line(mouth_center + Vector2(-10, 0), mouth_center + Vector2(10, 0), teal, 3, true)
	else:
		draw_arc(head + Vector2(0, 9).rotated(_tilt), 16 if pose == "smile" else 13, 0.2, PI - 0.2, 16, teal, 3, true)
	if pose == "clap":
		for x: float in [-1.0, 1.0]:
			draw_line(origin + Vector2(x * 25, 171), origin + Vector2(x * 37, 160), Color("#B16B18"), 3, true)


func _body_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#5EB1A6")
	style.set_corner_radius_all(25)
	return style
