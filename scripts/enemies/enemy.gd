class_name Enemy
extends CharacterBody3D
## 所有敵人的共同基礎：血量、被打到的反應（閃白、擊退、停頓）、死亡化成霧散去。
## 各種敵人只要繼承它，寫自己的行為就好。

signal defeated(enemy: Enemy)

@export var max_hp := 40
@export var contact_damage := 12
@export var weight := 1.0           ## 越重越不容易被打飛
@export var gravity_scale := 1.0

var health: Health
var hurtbox: Hurtbox
var contact: Hitbox
var visual: Node3D
var player: Player
var home := Vector3.ZERO
var stun := 0.0
var _flash := 0.0
var _mats: Array[StandardMaterial3D] = []
var _squash := Vector3.ONE

const GRAVITY := 36.0


func _ready() -> void:
	home = global_position
	axis_lock_linear_z = true
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD
	health = Health.new()
	health.max_hp = max_hp
	add_child(health)
	health.died.connect(_on_died)
	visual = Node3D.new()
	add_child(visual)
	_build()
	_collect_mats(visual)
	var size := _body_size()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x * 0.8, size.y * 0.9, 1.0)
	col.shape = shape
	col.position = Vector3(0, size.y * 0.45, 0)
	add_child(col)
	hurtbox = Hurtbox.new()
	hurtbox.setup(health, Layers.ENEMY_HURT, Vector3(size.x, size.y, 1.4), Vector3(0, size.y * 0.5, 0))
	add_child(hurtbox)
	hurtbox.hit_received.connect(_on_hit)
	contact = Hitbox.new()
	contact.continuous = true
	contact.setup(Layers.PLAYER_HURT, Vector3(size.x * 0.75, size.y * 0.75, 1.2))
	contact.position = Vector3(0, size.y * 0.5, 0)
	contact.make_hit = _make_contact_hit
	add_child(contact)
	contact.start()


## 子類別覆寫：蓋出外觀
func _build() -> void:
	pass


## 子類別覆寫：身體大小（寬、高）
func _body_size() -> Vector2:
	return Vector2(1.0, 1.0)


## 子類別覆寫：每個物理影格的行為
func _behave(_delta: float) -> void:
	pass


func _collect_mats(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			_mats.append(c.material_override)
		_collect_mats(c)


func _physics_process(delta: float) -> void:
	if health.is_dead():
		return
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Player
	if stun > 0.0:
		stun -= delta
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		if gravity_scale <= 0.0:
			velocity.y = move_toward(velocity.y, 0.0, 14.0 * delta)
	else:
		_behave(delta)
	if gravity_scale > 0.0 and not is_on_floor():
		velocity.y -= GRAVITY * gravity_scale * delta
	move_and_slide()
	global_position.z = 0.0
	# 被打時閃白、壓扁後彈回
	_flash = maxf(_flash - delta, 0.0)
	for m in _mats:
		m.emission_enabled = _flash > 0.0 or m.get_meta(&"glow", false)
		if _flash > 0.0:
			m.emission = Color.WHITE
			m.emission_energy_multiplier = 2.5
		elif m.get_meta(&"glow", false):
			m.emission = m.get_meta(&"glow_color")
			m.emission_energy_multiplier = m.get_meta(&"glow_energy")
	_squash = _squash.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
	visual.scale = _squash


func face_dir() -> float:
	return -1.0 if visual.rotation.y > 0.0 else 1.0


func dir_to_player() -> float:
	if player == null:
		return 0.0
	return signf(player.global_position.x - global_position.x)


func dist_to_player() -> float:
	if player == null or player.health.is_dead():
		return INF
	return global_position.distance_to(player.global_position)


func _make_contact_hit(_t: Hurtbox) -> HitData:
	if stun > 0.0 or health.is_dead():
		return null
	var dir := signf(_t.global_position.x - global_position.x)
	if dir == 0.0:
		dir = 1.0
	return HitData.make(_contact_damage_now(), Vector3(dir * 7.0, 6.0, 0), global_position)


func _contact_damage_now() -> int:
	return contact_damage


func _on_hit(hit: HitData) -> void:
	_flash = 0.09
	_squash = Vector3(1.25, 0.8, 1.25)
	velocity = hit.knockback / weight
	stun = 0.35 if hit.heavy else 0.22
	_on_hurt_reaction(hit)


func _on_hurt_reaction(_hit: HitData) -> void:
	pass


func _on_died() -> void:
	contact.stop()
	hurtbox.set_deferred(&"monitorable", false)
	Fx.puff(global_position + Vector3(0, _body_size().y * 0.5, 0), Color(Palette.FOG.darkened(0.3), 0.85), 22)
	Fx.spark(global_position + Vector3(0, _body_size().y * 0.5, 0.3), Palette.LANTERN, 16, 6.0)
	defeated.emit(self)
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.4, 0.2, 1.4), 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


## 讓一個材質會自己發光（例如眼睛），被打閃白後會恢復
static func glow(m: StandardMaterial3D, color: Color, energy: float) -> StandardMaterial3D:
	m.set_meta(&"glow", true)
	m.set_meta(&"glow_color", color)
	m.set_meta(&"glow_energy", energy)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: StandardMaterial3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
