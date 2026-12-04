class_name FogWisp
extends Enemy
## 霧螢：在空中飄的霧之精靈。會慢慢靠近，縮成一團發亮（預告），然後直線撲過來。
## 撲空後會飄回高處——追上去打。

enum S { IDLE, APPROACH, TELEGRAPH, LUNGE, RETREAT }

const CORE := Color(0.13, 0.1, 0.2)
const GLOW := Color(0.78, 0.7, 1.0)

var s := S.IDLE
var t := 0.0
var _lunge_dir := Vector3.ZERO
var _aura: MeshInstance3D
var _aura_mat: StandardMaterial3D
var _eye_mats: Array[StandardMaterial3D] = []
var _bits: Array[Node3D] = []
var _clock := 0.0


func _init() -> void:
	max_hp = 22
	contact_damage = 10
	weight = 0.7
	gravity_scale = 0.0


func _body_size() -> Vector2:
	return Vector2(0.9, 0.9)


func _build() -> void:
	var core := SphereMesh.new()
	core.radius = 0.36
	core.height = 0.72
	_mesh(visual, core, Palette.mat(CORE), Vector3(0, 0.45, 0))
	var aura := SphereMesh.new()
	aura.radius = 0.55
	aura.height = 1.1
	_aura_mat = StandardMaterial3D.new()
	_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aura_mat.albedo_color = Color(Palette.FOG, 0.28)
	_aura = _mesh(visual, aura, _aura_mat, Vector3(0, 0.45, 0))
	for z in [-0.13, 0.13]:
		var eye := SphereMesh.new()
		eye.radius = 0.07
		eye.height = 0.1
		var em := Enemy.glow(Palette.mat(GLOW), GLOW, 3.0)
		_eye_mats.append(em)
		_mesh(visual, eye, em, Vector3(0.3, 0.5, z))
	# 環繞的小霧團
	for i in 4:
		var b := Node3D.new()
		visual.add_child(b)
		var bm := SphereMesh.new()
		bm.radius = 0.09
		bm.height = 0.18
		_mesh(b, bm, Palette.mat(Palette.FOG.darkened(0.2)), Vector3(0.6, 0, 0))
		b.position.y = 0.45
		b.rotation.y = i * TAU / 4.0
		_bits.append(b)


func _physics_process(delta: float) -> void:
	_clock += delta
	for i in _bits.size():
		_bits[i].rotation.y += delta * 2.5
		_bits[i].position.y = 0.45 + sin(_clock * 3.0 + i) * 0.15
	super(delta)


func _behave(delta: float) -> void:
	t += delta
	var d := dist_to_player()
	match s:
		S.IDLE:
			var target := home + Vector3(sin(_clock * 0.7) * 1.2, sin(_clock * 1.6) * 0.35, 0)
			velocity = velocity.lerp((target - global_position) * 2.0, 1.0 - exp(-3.0 * delta))
			_face(signf(velocity.x), delta)
			if d < 8.5:
				_go(S.APPROACH)
		S.APPROACH:
			var side := -dir_to_player()
			var target := player.global_position + Vector3(side * 3.0, 2.0, 0)
			var to := target - global_position
			velocity = velocity.lerp(to.limit_length(3.2), 1.0 - exp(-3.0 * delta))
			_face(dir_to_player(), delta)
			if d > 13.0:
				_go(S.IDLE)
			elif to.length() < 1.2 or (t > 2.5 and d < 5.5):
				_go(S.TELEGRAPH)
		S.TELEGRAPH:
			velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
			_face(dir_to_player(), delta)
			var k := clampf(t / 0.6, 0.0, 1.0)
			_squash = Vector3.ONE * lerpf(1.0, 0.7, k)
			_aura_mat.albedo_color = Color(GLOW, lerpf(0.28, 0.6, k))
			for m in _eye_mats:
				m.set_meta(&"glow_energy", lerpf(3.0, 9.0, k))
			if t >= 0.6:
				var aim := player.global_position + Vector3(0, 0.8, 0) - (global_position + Vector3(0, 0.45, 0))
				_lunge_dir = aim.normalized()
				_go(S.LUNGE)
		S.LUNGE:
			velocity = _lunge_dir * 11.0
			if t >= 0.38 or is_on_floor() or is_on_wall():
				_go(S.RETREAT)
		S.RETREAT:
			velocity = velocity.lerp(Vector3(-_lunge_dir.x * 2.0, 3.0, 0), 1.0 - exp(-4.0 * delta))
			_aura_mat.albedo_color = Color(Palette.FOG, 0.28)
			for m in _eye_mats:
				m.set_meta(&"glow_energy", 3.0)
			if t >= 1.1:
				_go(S.APPROACH if d < 10.0 else S.IDLE)


func _go(n: S) -> void:
	s = n
	t = 0.0


func _contact_damage_now() -> int:
	return 16 if s == S.LUNGE else contact_damage


func _face(d: float, delta: float) -> void:
	if d == 0.0:
		return
	var want := -0.6 if d > 0.0 else PI + 0.6
	visual.rotation.y = lerp_angle(visual.rotation.y, want, 1.0 - exp(-8.0 * delta))


func _on_hurt_reaction(_hit: HitData) -> void:
	_aura_mat.albedo_color = Color(Palette.FOG, 0.28)
	_go(S.RETREAT)
	t = 0.4
