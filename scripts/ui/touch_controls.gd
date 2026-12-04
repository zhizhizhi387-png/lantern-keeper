class_name TouchControls
extends Control
## 手機觸控操作：左半邊任意位置按住拖曳 = 虛擬搖桿；右邊四顆按鈕 = 跳、攻擊、重擊、閃避。
## 搖桿會出現在手指按下的位置，不用找按鈕在哪。

const STICK_RADIUS := 70.0
const DEADZONE := 0.25
## 按鈕：[動作, 文字, 距離右下角的位置(以 100 為單位), 半徑]
const BUTTONS := [
	[&"jump", "跳", Vector2(1.25, 1.25), 70.0],
	[&"attack", "攻", Vector2(2.85, 1.05), 62.0],
	[&"heavy", "重", Vector2(3.05, 2.55), 46.0],
	[&"dodge", "閃", Vector2(1.35, 2.85), 46.0],
]

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _btn_finger: Array[int] = [-1, -1, -1, -1]
var _btn_center: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _btn_radius: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()


func _layout() -> void:
	var s := size
	var unit := clampf(minf(s.x, s.y) / 720.0, 0.75, 1.4)
	for i in BUTTONS.size():
		var off: Vector2 = BUTTONS[i][2]
		_btn_center[i] = Vector2(s.x - off.x * 100.0 * unit, s.y - off.y * 100.0 * unit)
		_btn_radius[i] = float(BUTTONS[i][3]) * unit


func _button_at(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in BUTTONS.size():
		var d := p.distance_to(_btn_center[i])
		if d < _btn_radius[i] * 1.3 and d < best_d:
			best = i
			best_d = d
	return best


func _input(event: InputEvent) -> void:
	if not visible:
		return
	_layout()
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			var b := _button_at(t.position)
			if b != -1 and _btn_finger[b] == -1:
				_btn_finger[b] = t.index
				Input.action_press(BUTTONS[b][0])
			elif t.position.x < size.x * 0.5 and _stick_finger == -1:
				_stick_finger = t.index
				_stick_origin = t.position
				_stick_pos = t.position
		else:
			for i in BUTTONS.size():
				if _btn_finger[i] == t.index:
					_btn_finger[i] = -1
					Input.action_release(BUTTONS[i][0])
			if t.index == _stick_finger:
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
	_apply_stick(Vector2.ZERO)
	for i in BUTTONS.size():
		_btn_finger[i] = -1
		Input.action_release(BUTTONS[i][0])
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
	# 按鈕
	for i in BUTTONS.size():
		var c := _btn_center[i]
		var r := _btn_radius[i]
		var pressed := _btn_finger[i] != -1
		var main := i < 2
		var base := Palette.LANTERN if main else Color(0.75, 0.8, 1.0)
		draw_circle(c, r, Color(base, (0.45 if pressed else 0.2)))
		draw_arc(c, r, 0, TAU, 48, Color(base.lightened(0.3), 0.7), 3.0, true)
		var fs := int(r * 0.45)
		draw_string(_font, c + Vector2(-r, fs * 0.35), BUTTONS[i][1], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color(1, 1, 1, 0.9))
