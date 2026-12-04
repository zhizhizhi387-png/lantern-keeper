class_name TouchControls
extends Control
## 手機觸控操作：左半邊任意位置按住拖曳 = 虛擬搖桿；右下角大圓鈕 = 跳。
## 搖桿會出現在手指按下的位置，不用找按鈕在哪。

const STICK_RADIUS := 70.0
const DEADZONE := 0.25

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _jump_finger := -1
var _jump_center := Vector2.ZERO
var _jump_radius := 70.0
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()


func _layout() -> void:
	var s := size
	var unit := clampf(minf(s.x, s.y) / 720.0, 0.75, 1.4)
	_jump_radius = 72.0 * unit
	_jump_center = Vector2(s.x - 140.0 * unit, s.y - 140.0 * unit)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	_layout()
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if t.position.distance_to(_jump_center) < _jump_radius * 1.35 and _jump_finger == -1:
				_jump_finger = t.index
				Input.action_press(&"jump")
			elif t.position.x < size.x * 0.5 and _stick_finger == -1:
				_stick_finger = t.index
				_stick_origin = t.position
				_stick_pos = t.position
		else:
			if t.index == _jump_finger:
				_jump_finger = -1
				Input.action_release(&"jump")
			elif t.index == _stick_finger:
				_stick_finger = -1
				_apply_stick(Vector2.ZERO)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_finger:
			_stick_pos = d.position
			var v := (_stick_pos - _stick_origin) / STICK_RADIUS
			if v.length() > 1.0:
				_stick_origin = _stick_pos - v.normalized() * STICK_RADIUS  # 搖桿底座跟著手指走
				v = v.normalized()
			_apply_stick(v)
			queue_redraw()


func _apply_stick(v: Vector2) -> void:
	var x := v.x if absf(v.x) > DEADZONE else 0.0
	if x < 0.0:
		Input.action_press(&"move_left", minf(-x * 1.4, 1.0))
		Input.action_release(&"move_right")
	elif x > 0.0:
		Input.action_press(&"move_right", minf(x * 1.4, 1.0))
		Input.action_release(&"move_left")
	else:
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")


func release_all() -> void:
	_stick_finger = -1
	_jump_finger = -1
	_apply_stick(Vector2.ZERO)
	Input.action_release(&"jump")
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
		queue_redraw()


func _draw() -> void:
	_layout()
	var ring := Color(1, 1, 1, 0.28)
	var fill := Color(1, 1, 1, 0.12)
	# 搖桿
	if _stick_finger != -1:
		draw_circle(_stick_origin, STICK_RADIUS, fill)
		draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 48, ring, 3.0, true)
		draw_circle(_stick_pos, 30.0, Color(1, 1, 1, 0.45))
	else:
		var hint := Vector2(150, size.y - 140)
		draw_arc(hint, STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.12), 2.0, true)
		draw_string(_font, hint + Vector2(-60, 8), "◀  移動  ▶", HORIZONTAL_ALIGNMENT_CENTER, 120, 20, Color(1, 1, 1, 0.35))
	# 跳躍鈕
	var pressed := _jump_finger != -1
	draw_circle(_jump_center, _jump_radius, Color(Palette.LANTERN, 0.45 if pressed else 0.22))
	draw_arc(_jump_center, _jump_radius, 0, TAU, 48, Color(Palette.LANTERN_CORE, 0.7), 3.0, true)
	draw_string(_font, _jump_center + Vector2(-_jump_radius, 10), "跳", HORIZONTAL_ALIGNMENT_CENTER, _jump_radius * 2, 30, Color(1, 1, 1, 0.9))
