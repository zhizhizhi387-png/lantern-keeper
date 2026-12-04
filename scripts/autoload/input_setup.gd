extends Node
## 在遊戲啟動時建立所有按鍵設定（像是把每個按鈕貼上標籤）。
## 之後所有程式只認「動作名稱」，不直接看是哪顆鍵，這樣鍵盤、手把、觸控都能共用。

const ACTIONS := {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"jump": [KEY_SPACE, KEY_W, KEY_UP],
	&"pause": [KEY_ESCAPE],
	&"attack": [KEY_J],
	&"heavy": [KEY_K],
	&"dodge": [KEY_SHIFT, KEY_L],
}

## 玩家最近一次使用的是觸控還是鍵盤（介面提示會跟著切換）。
signal input_mode_changed(is_touch: bool)
var is_touch := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action: StringName in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key: Key in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	_add_joy(&"move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy(&"move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy(&"jump", JOY_BUTTON_A)
	_add_joy(&"pause", JOY_BUTTON_START)
	_add_joy(&"attack", JOY_BUTTON_X)
	_add_joy(&"heavy", JOY_BUTTON_Y)
	_add_joy(&"dodge", JOY_BUTTON_B)
	_add_mouse(&"attack", MOUSE_BUTTON_LEFT)
	_add_mouse(&"heavy", MOUSE_BUTTON_RIGHT)
	_add_axis(&"move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis(&"move_right", JOY_AXIS_LEFT_X, 1.0)
	is_touch = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")


func _add_joy(action: StringName, button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _add_mouse(action: StringName, button: MouseButton) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _add_axis(action: StringName, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


func _input(event: InputEvent) -> void:
	var touch := event is InputEventScreenTouch or event is InputEventScreenDrag
	var other := event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton
	if touch and not is_touch:
		is_touch = true
		input_mode_changed.emit(true)
	elif other and is_touch:
		is_touch = false
		input_mode_changed.emit(false)
