class_name Player
extends CharacterBody3D
## 主角：見習守燈人。負責移動與跳躍的「手感」。
## 所有數值都集中在最上面，之後調手感只要改這裡。

signal jumped
signal landed(impact: float)
signal fell_out

@export_group("移動")
@export var max_speed := 7.0
@export var ground_accel := 60.0
@export var ground_decel := 75.0
@export var air_accel := 38.0
@export var air_decel := 20.0

@export_group("跳躍")
@export var jump_height := 2.6
@export var time_to_apex := 0.38
@export var fall_gravity_mult := 1.75
@export var jump_cut_mult := 0.45  ## 提早放開跳躍鍵時，上升速度保留的比例（小跳）
@export var max_fall_speed := 26.0
@export var coyote_time := 0.1     ## 走出邊緣後仍可起跳的寬限時間
@export var jump_buffer := 0.13    ## 落地前先按跳，落地瞬間自動起跳
@export var kill_y := -10.0

var facing := 1.0
var move_input := 0.0
var _gravity := 0.0
var _jump_velocity := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _was_on_floor := true
var _peak_fall := 0.0
var respawn_point := Vector3.ZERO

@onready var visual: PlayerVisual = $Visual


func _ready() -> void:
	_gravity = 2.0 * jump_height / (time_to_apex * time_to_apex)
	_jump_velocity = _gravity * time_to_apex
	respawn_point = global_position
	axis_lock_linear_z = true
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50)


func _physics_process(delta: float) -> void:
	move_input = Input.get_axis(&"move_left", &"move_right")
	var on_floor := is_on_floor()

	# 計時器：土狼時間與預按跳躍
	_coyote = coyote_time if on_floor else maxf(_coyote - delta, 0.0)
	if Input.is_action_just_pressed(&"jump"):
		_buffer = jump_buffer
	else:
		_buffer = maxf(_buffer - delta, 0.0)

	# 水平移動：加速與減速分開，起步俐落、停下穩定
	var target := move_input * max_speed
	var accel: float
	if absf(move_input) > 0.01:
		accel = ground_accel if on_floor else air_accel
		if signf(target) != signf(velocity.x) and absf(velocity.x) > 0.5:
			accel *= 1.6  # 轉身更快
		facing = signf(move_input)
	else:
		accel = ground_decel if on_floor else air_decel
	velocity.x = move_toward(velocity.x, target, accel * delta)

	# 重力：下落比上升重，跳起來輕快、落下紮實
	if not on_floor:
		var g := _gravity
		if velocity.y < 0.0:
			g *= fall_gravity_mult
		velocity.y = maxf(velocity.y - g * delta, -max_fall_speed)
		_peak_fall = maxf(_peak_fall, -velocity.y)

	# 起跳
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = _jump_velocity
		_buffer = 0.0
		_coyote = 0.0
		jumped.emit()
	# 提早放開 = 小跳
	if Input.is_action_just_released(&"jump") and velocity.y > 0.0:
		velocity.y *= jump_cut_mult

	move_and_slide()
	global_position.z = 0.0

	var now_on_floor := is_on_floor()
	if now_on_floor and not _was_on_floor:
		landed.emit(_peak_fall)
		_peak_fall = 0.0
	_was_on_floor = now_on_floor

	visual.update_pose(delta, velocity, facing, now_on_floor, max_speed)

	if global_position.y < kill_y:
		respawn()


func respawn() -> void:
	fell_out.emit()
	global_position = respawn_point
	velocity = Vector3.ZERO
	_peak_fall = 0.0
	reset_physics_interpolation()
