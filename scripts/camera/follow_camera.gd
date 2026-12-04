class_name FollowCamera
extends Camera3D
## 側面跟隨鏡頭：像攝影師扛著攝影機跟拍。
## 會往角色面對的方向多看一點（前瞻），上下移動較慢以免畫面晃。

@export var target: Node3D
@export var distance := 13.0
@export var height := 3.3
@export var look_ahead := 2.6
@export var follow_speed_x := 5.0
@export var follow_speed_y := 3.0
@export var min_x := -6.0
@export var max_x := 200.0

var _ahead := 0.0
var _shake := 0.0


func _ready() -> void:
	fov = 38.0
	rotation_degrees = Vector3(-10.0, 0.0, 0.0)
	if target:
		global_position = _desired()


func _desired() -> Vector3:
	var p := target.get_global_transform_interpolated().origin
	return Vector3(clampf(p.x + _ahead, min_x, max_x), p.y + height, distance)


func _process(delta: float) -> void:
	if not target:
		return
	var facing: float = target.get(&"facing") if target.get(&"facing") != null else 1.0
	_ahead = lerpf(_ahead, facing * look_ahead, 1.0 - exp(-1.8 * delta))
	var want := _desired()
	var pos := global_position
	pos.x = lerpf(pos.x, want.x, 1.0 - exp(-follow_speed_x * delta))
	pos.y = lerpf(pos.y, want.y, 1.0 - exp(-follow_speed_y * delta))
	pos.z = want.z
	_shake = maxf(_shake - delta * 2.5, 0.0)
	var s := _shake * _shake
	h_offset = randf_range(-1.0, 1.0) * s * 0.25
	v_offset = randf_range(-1.0, 1.0) * s * 0.25
	global_position = pos


func shake(amount: float) -> void:
	_shake = clampf(maxf(_shake, amount), 0.0, 1.0)


func snap() -> void:
	global_position = _desired()
