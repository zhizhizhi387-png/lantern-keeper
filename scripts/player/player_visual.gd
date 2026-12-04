class_name PlayerVisual
extends Node3D
## 主角的外觀與程式動畫（跑步擺腿、跳躍拉伸、落地壓扁、提燈擺動）。
## 暫時用簡單形狀組成，之後換成正式模型時只要替換這個檔案。

var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_lantern: Node3D
var _lantern: Node3D
var _hat: Node3D
var _scarf_tail: Node3D
var _turn := 1.0
var _phase := 0.0
var _squash := Vector3.ONE
var _lantern_swing := 0.0
var _lantern_vel := 0.0
var _prev_vx := 0.0
var lantern_light: OmniLight3D

const FACE_ANGLE := 55.0  ## 斜側面的角度（越大越正面）

# 動作覆蓋：攻擊、閃避等會暫時接管手臂與身體
enum Act { NONE, SWING, HEAVY, DODGE, DEAD }
var _act := Act.NONE
var _act_t := 0.0
var _act_len := 0.0
var _swing_from := 0.0
var _swing_to := 0.0
var _heavy_windup := 0.0
var _blink := 0.0
var _light_base := 2.2


func _ready() -> void:
	_build()


func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Palette.mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)

	# 腿（以髖部為軸心，方便擺動）
	for side in [-1, 1]:
		var hip := Node3D.new()
		hip.position = Vector3(0, 0.5, 0.12 * side)
		_body.add_child(hip)
		var leg := CapsuleMesh.new()
		leg.radius = 0.09
		leg.height = 0.5
		_part(hip, leg, Palette.COAT_DARK, Vector3(0, -0.22, 0))
		var boot := BoxMesh.new()
		boot.size = Vector3(0.24, 0.12, 0.15)
		_part(hip, boot, Palette.BOOTS, Vector3(0.04, -0.44, 0))
		if side < 0:
			_leg_l = hip
		else:
			_leg_r = hip

	# 身體：長大衣
	var coat := CylinderMesh.new()
	coat.top_radius = 0.2
	coat.bottom_radius = 0.3
	coat.height = 0.62
	_part(_body, coat, Palette.COAT, Vector3(0, 0.82, 0))
	var belt := CylinderMesh.new()
	belt.top_radius = 0.235
	belt.bottom_radius = 0.235
	belt.height = 0.06
	_part(_body, belt, Palette.HAT, Vector3(0, 0.78, 0))
	# 圍巾
	var scarf := TorusMesh.new()
	scarf.inner_radius = 0.1
	scarf.outer_radius = 0.2
	_part(_body, scarf, Palette.SCARF, Vector3(0, 1.12, 0))
	_scarf_tail = Node3D.new()
	_scarf_tail.position = Vector3(-0.16, 1.1, 0.05)
	_body.add_child(_scarf_tail)
	var tail := BoxMesh.new()
	tail.size = Vector3(0.3, 0.08, 0.06)
	_part(_scarf_tail, tail, Palette.SCARF, Vector3(-0.13, 0, 0))

	# 頭
	var head := SphereMesh.new()
	head.radius = 0.23
	head.height = 0.44
	_part(_body, head, Palette.SKIN, Vector3(0, 1.36, 0))
	# 眼睛（朝向前方 +X）
	for side in [-1, 1]:
		var eye := SphereMesh.new()
		eye.radius = 0.03
		eye.height = 0.06
		_part(_body, eye, Palette.SILHOUETTE, Vector3(0.2, 1.38, 0.08 * side))
	# 帽子
	_hat = Node3D.new()
	_hat.position = Vector3(0, 1.52, 0)
	_body.add_child(_hat)
	var brim := CylinderMesh.new()
	brim.top_radius = 0.34
	brim.bottom_radius = 0.34
	brim.height = 0.04
	_part(_hat, brim, Palette.HAT, Vector3.ZERO)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.05
	crown.bottom_radius = 0.2
	crown.height = 0.32
	_part(_hat, crown, Palette.HAT, Vector3(-0.03, 0.16, 0))

	# 手臂 + 提燈（在角色前側，朝鏡頭那一邊）
	_arm_lantern = Node3D.new()
	_arm_lantern.position = Vector3(0.05, 1.02, 0.27)
	_body.add_child(_arm_lantern)
	var arm := CapsuleMesh.new()
	arm.radius = 0.06
	arm.height = 0.42
	_part(_arm_lantern, arm, Palette.COAT, Vector3(0, -0.16, 0))
	_lantern = Node3D.new()
	_lantern.position = Vector3(0.02, -0.36, 0.02)
	_arm_lantern.add_child(_lantern)
	var handle := TorusMesh.new()
	handle.inner_radius = 0.04
	handle.outer_radius = 0.06
	var h := _part(_lantern, handle, Palette.BRASS, Vector3(0, -0.02, 0))
	h.rotation.x = PI / 2
	var cap := CylinderMesh.new()
	cap.top_radius = 0.04
	cap.bottom_radius = 0.1
	cap.height = 0.06
	_part(_lantern, cap, Palette.BRASS, Vector3(0, -0.08, 0))
	var glass := CylinderMesh.new()
	glass.top_radius = 0.08
	glass.bottom_radius = 0.08
	glass.height = 0.16
	_part(_lantern, glass, Palette.LANTERN_CORE, Vector3(0, -0.19, 0), 4.0)
	var base := CylinderMesh.new()
	base.top_radius = 0.1
	base.bottom_radius = 0.1
	base.height = 0.04
	_part(_lantern, base, Palette.BRASS, Vector3(0, -0.29, 0))

	lantern_light = OmniLight3D.new()
	lantern_light.light_color = Palette.LANTERN
	lantern_light.light_energy = 2.2
	lantern_light.omni_range = 6.5
	lantern_light.omni_attenuation = 1.4
	lantern_light.position = Vector3(0, -0.19, 0.15)
	_lantern.add_child(lantern_light)


## 每個物理影格由 Player 呼叫，根據速度擺出姿勢。
func update_pose(delta: float, vel: Vector3, facing: float, on_floor: bool, max_speed: float) -> void:
	# 轉身：2.5D 常用的「斜側面」。轉身途中會經過正面朝向鏡頭。
	_turn = lerpf(_turn, facing, 1.0 - exp(-18.0 * delta))
	rotation.y = deg_to_rad(-90.0 + _turn * (90.0 - FACE_ANGLE))
	# 提燈永遠拿在靠鏡頭那一側，燈光才不會被身體擋住
	_arm_lantern.position.z = 0.27 * _turn

	var speed_ratio := clampf(absf(vel.x) / max_speed, 0.0, 1.0)

	# 跑步擺腿
	if on_floor:
		_phase += delta * lerpf(4.0, 13.0, speed_ratio) * (1.0 if speed_ratio > 0.05 else 0.0)
		var swing := sin(_phase) * 0.9 * speed_ratio
		_leg_l.rotation.z = swing
		_leg_r.rotation.z = -swing
		_body.position.y = absf(sin(_phase)) * 0.07 * speed_ratio
	else:
		# 空中：上升時收腿，下落時伸腿
		var tuck := 0.5 if vel.y > 0.0 else -0.2
		_leg_l.rotation.z = lerpf(_leg_l.rotation.z, tuck, 10.0 * delta)
		_leg_r.rotation.z = lerpf(_leg_r.rotation.z, -0.3, 10.0 * delta)
		_body.position.y = lerpf(_body.position.y, 0.0, 10.0 * delta)

	# 前傾
	var lean := -speed_ratio * 0.14
	_body.rotation.z = lerpf(_body.rotation.z, lean, 10.0 * delta)

	# 拉伸壓扁慢慢回到原狀
	_squash = _squash.lerp(Vector3.ONE, 1.0 - exp(-12.0 * delta))
	if not on_floor:
		var stretch := clampf(absf(vel.y) / 18.0, 0.0, 0.18)
		_body.scale = _squash * Vector3(1.0 - stretch * 0.5, 1.0 + stretch, 1.0 - stretch * 0.5)
	else:
		_body.scale = _squash

	# 提燈像鐘擺一樣晃動（受加速度影響）
	var accel_x := (vel.x - _prev_vx) / maxf(delta, 0.0001)
	_prev_vx = vel.x
	_lantern_vel += (-_lantern_swing * 60.0 - accel_x * facing * 0.012 - _lantern_vel * 5.0) * delta
	_lantern_swing = clampf(_lantern_swing + _lantern_vel * delta, -0.8, 0.8)
	_arm_lantern.rotation.z = _lantern_swing + speed_ratio * 0.25
	_lantern.rotation.z = -_lantern_swing * 0.6
	_update_action(delta)

	# 圍巾尾巴隨速度飄
	_scarf_tail.rotation.z = lerpf(_scarf_tail.rotation.z, -0.2 - speed_ratio * 0.5 + clampf(vel.y * 0.04, -0.4, 0.4), 8.0 * delta)
	_scarf_tail.rotation.y = sin(Time.get_ticks_msec() * 0.008) * 0.25 * (0.3 + speed_ratio)

	# 燈火微微閃爍
	lantern_light.light_energy = _light_base + sin(Time.get_ticks_msec() * 0.011) * 0.08 + sin(Time.get_ticks_msec() * 0.027) * 0.05


func on_jump() -> void:
	_squash = Vector3(0.75, 1.3, 0.75)
	_lantern_vel += 3.0


func on_land(impact: float) -> void:
	var k := clampf(impact / 20.0, 0.15, 0.45)
	_squash = Vector3(1.0 + k, 1.0 - k, 1.0 + k)
	_lantern_vel -= impact * 0.25


func _update_action(delta: float) -> void:
	# 受傷閃爍
	if _blink > 0.0:
		_blink -= delta
		visible = _blink <= 0.0 or int(_blink * 16.0) % 2 == 0
	if _act == Act.NONE:
		return
	_act_t += delta
	var t := clampf(_act_t / maxf(_act_len, 0.001), 0.0, 1.0)
	match _act:
		Act.SWING:
			var e := 1.0 - pow(1.0 - t, 3.0)
			_arm_lantern.rotation.z = lerpf(_swing_from, _swing_to, e)
			_body.rotation.z = lerpf(0.15, -0.25, e)
			if _act_t >= _act_len + 0.12:
				_act = Act.NONE
		Act.HEAVY:
			if _act_t < _heavy_windup:
				var w := _act_t / _heavy_windup
				_arm_lantern.rotation.z = lerpf(1.0, 3.4, w)
				_body.rotation.z = lerpf(0.0, 0.35, w)
				_light_base = lerpf(2.2, 4.5, w)
			else:
				var k := clampf((_act_t - _heavy_windup) / 0.12, 0.0, 1.0)
				var e := 1.0 - pow(1.0 - k, 4.0)
				_arm_lantern.rotation.z = lerpf(3.4, 0.1, e)
				_body.rotation.z = lerpf(0.35, -0.45, e)
				_light_base = lerpf(4.5, 2.2, k)
			if _act_t >= _act_len:
				_act = Act.NONE
				_light_base = 2.2
		Act.DODGE:
			var ang := -TAU * (1.0 - pow(1.0 - t, 2.0))
			var c := Vector3(0, 0.6, 0)
			_body.rotation.z = ang
			_body.position = c - c.rotated(Vector3.BACK, ang)
			_body.scale = Vector3(0.85, 0.8, 0.85)
			if t >= 1.0:
				_act = Act.NONE
				_body.rotation.z = 0.0
				_body.position = Vector3.ZERO
		Act.DEAD:
			_body.rotation.z = lerpf(_body.rotation.z, 1.45, 6.0 * delta)
			_body.position.y = lerpf(_body.position.y, -0.35, 6.0 * delta)
			_light_base = lerpf(_light_base, 0.35, 3.0 * delta)


func play_attack(step: int, length: float) -> void:
	_act = Act.SWING
	_act_t = 0.0
	_act_len = length
	match step:
		0:
			_swing_from = 2.6; _swing_to = 0.2
		1:
			_swing_from = -0.4; _swing_to = 2.5
		2:
			_swing_from = 3.1; _swing_to = -0.3
			_squash = Vector3(1.15, 0.9, 1.15)
		_:
			_swing_from = 2.9; _swing_to = -0.6


func play_heavy(windup: float, rest: float) -> void:
	_act = Act.HEAVY
	_act_t = 0.0
	_heavy_windup = windup
	_act_len = windup + rest


func play_dodge(length: float) -> void:
	_act = Act.DODGE
	_act_t = 0.0
	_act_len = length


func play_hurt(length: float) -> void:
	_act = Act.NONE
	_blink = length
	_squash = Vector3(0.8, 1.15, 0.8)


func play_dead() -> void:
	_act = Act.DEAD
	_blink = 0.0
	visible = true


func play_revive() -> void:
	_act = Act.NONE
	_body.rotation.z = 0.0
	_body.position = Vector3.ZERO
	_light_base = 2.2
	_blink = 1.0
