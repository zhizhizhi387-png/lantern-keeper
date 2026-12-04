class_name FogCrab
extends Enemy
## 霧蟹：在海邊巡邏的螃蟹。看到你會舉起鉗子（預告），接著橫衝過來。
## 衝完會喘一下——那就是反擊的好時機。

enum S { PATROL, TELEGRAPH, CHARGE, RECOVER }

const EYE := Color(0.72, 0.86, 1.0)

var s := S.PATROL
var t := 0.0
var dir := 1.0
var _claws: Array[Node3D] = []
var _eye_mats: Array[StandardMaterial3D] = []
var _legs: Array[Node3D] = []
var _walk := 0.0


func _init() -> void:
	max_hp = 40
	contact_damage = 12
	weight = 1.0


func _body_size() -> Vector2:
	return Vector2(1.5, 0.95)


func _build() -> void:
	var shell := SphereMesh.new()
	shell.radius = 0.62
	shell.height = 0.7
	shell.radial_segments = 12
	shell.rings = 6
	var body := _mesh(visual, shell, Palette.mat(Color(0.33, 0.3, 0.42)), Vector3(0, 0.5, 0))
	body.scale = Vector3(1.15, 1.0, 0.9)
	var top := SphereMesh.new()
	top.radius = 0.42
	top.height = 0.4
	_mesh(visual, top, Palette.mat(Color(0.42, 0.37, 0.5)), Vector3(-0.05, 0.75, 0))
	# 眼睛（冷色發光，和主角暖色提燈對比）
	for z in [-0.18, 0.18]:
		var stalk := CylinderMesh.new()
		stalk.top_radius = 0.035
		stalk.bottom_radius = 0.05
		stalk.height = 0.28
		_mesh(visual, stalk, Palette.mat(Color(0.3, 0.27, 0.38)), Vector3(0.35, 0.92, z))
		var eye := SphereMesh.new()
		eye.radius = 0.08
		eye.height = 0.16
		var em := Enemy.glow(Palette.mat(EYE), EYE, 2.0)
		_eye_mats.append(em)
		_mesh(visual, eye, em, Vector3(0.36, 1.08, z))
	# 鉗子
	for z in [-0.42, 0.42]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.45, 0.55, z)
		visual.add_child(pivot)
		var arm := CapsuleMesh.new()
		arm.radius = 0.08
		arm.height = 0.45
		var a := _mesh(pivot, arm, Palette.mat(Color(0.36, 0.32, 0.46)), Vector3(0.18, 0.0, 0))
		a.rotation.z = -1.1
		var claw := SphereMesh.new()
		claw.radius = 0.2
		claw.height = 0.3
		var c := _mesh(pivot, claw, Palette.mat(Color(0.55, 0.42, 0.58)), Vector3(0.42, 0.12, 0))
		c.scale = Vector3(1.3, 0.8, 0.7)
		_claws.append(pivot)
	# 腳
	for i in 3:
		for z in [-0.45, 0.45]:
			var leg_pivot := Node3D.new()
			leg_pivot.position = Vector3(-0.3 + i * 0.25, 0.35, z)
			visual.add_child(leg_pivot)
			var leg := CylinderMesh.new()
			leg.top_radius = 0.04
			leg.bottom_radius = 0.03
			leg.height = 0.45
			var l := _mesh(leg_pivot, leg, Palette.mat(Color(0.28, 0.25, 0.35)), Vector3(0, -0.18, 0.08 * signf(z)))
			l.rotation.x = 0.4 * signf(z)
			_legs.append(leg_pivot)


func _behave(delta: float) -> void:
	t += delta
	match s:
		S.PATROL:
			if absf(global_position.x - home.x) > 3.0:
				dir = -signf(global_position.x - home.x)
			if not _floor_ahead(dir):
				dir = -dir
			velocity.x = move_toward(velocity.x, dir * 1.4, 10.0 * delta)
			_face(dir, delta)
			_animate_walk(delta, 1.0)
			if dist_to_player() < 7.0 and absf(player.global_position.y - global_position.y) < 2.5:
				_go(S.TELEGRAPH)
				dir = dir_to_player()
		S.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			_face(dir, delta * 3.0)
			# 舉鉗子、發抖、眼睛變亮 = 「我要衝了！」
			var k := clampf(t / 0.55, 0.0, 1.0)
			for c in _claws:
				c.rotation.z = lerpf(0.0, 1.1, k)
			visual.position.x = sin(t * 70.0) * 0.04 * k
			for m in _eye_mats:
				m.set_meta(&"glow_energy", lerpf(2.0, 7.0, k))
			if t >= 0.55:
				visual.position.x = 0.0
				_go(S.CHARGE)
				Fx.puff(global_position + Vector3(-dir * 0.6, 0.2, 0), Color(Palette.EARTH.lightened(0.5), 0.5), 6)
		S.CHARGE:
			velocity.x = dir * 8.5
			_animate_walk(delta, 3.0)
			for c in _claws:
				c.rotation.z = lerpf(c.rotation.z, -0.2, 10.0 * delta)
			if t >= 0.7 or not _floor_ahead(dir) or is_on_wall():
				_go(S.RECOVER)
				_squash = Vector3(1.2, 0.8, 1.2)
		S.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 25.0 * delta)
			for c in _claws:
				c.rotation.z = lerpf(c.rotation.z, -0.5, 6.0 * delta)
			for m in _eye_mats:
				m.set_meta(&"glow_energy", 0.6)
			visual.rotation.z = sin(t * 8.0) * 0.06
			if t >= 0.95:
				visual.rotation.z = 0.0
				for m in _eye_mats:
					m.set_meta(&"glow_energy", 2.0)
				_go(S.PATROL)


func _go(n: S) -> void:
	s = n
	t = 0.0


func _contact_damage_now() -> int:
	return 20 if s == S.CHARGE else contact_damage


func _face(d: float, delta: float) -> void:
	# 螃蟹面向移動方向，稍微轉向鏡頭
	var want := -0.5 if d > 0.0 else PI + 0.5
	visual.rotation.y = lerp_angle(visual.rotation.y, want, 1.0 - exp(-10.0 * delta))


func _animate_walk(delta: float, speed: float) -> void:
	_walk += delta * 12.0 * speed
	for i in _legs.size():
		_legs[i].rotation.z = sin(_walk + i * 1.7) * 0.5


func _floor_ahead(d: float) -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(d * 0.9, 0.5, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -1.6, 0), Layers.WORLD)
	return not space.intersect_ray(q).is_empty()


func _on_hurt_reaction(_hit: HitData) -> void:
	if s == S.TELEGRAPH and not _hit.heavy:
		return  # 預告時被輕攻擊打不會中斷（要用重擊或閃開）
	visual.position.x = 0.0
	_go(S.RECOVER)
	t = 0.5
