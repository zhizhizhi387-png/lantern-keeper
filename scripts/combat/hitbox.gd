class_name Hitbox
extends Area3D
## 「攻擊範圍」。開啟時，碰到的 Hurtbox 會被打中；同一次揮擊每個目標只會中一次。

signal landed_hit(target: Hurtbox, hit: HitData)

var active := false
var continuous := false       ## 持續傷害（例如碰到敵人身體），不記錄已打中的目標
var make_hit: Callable          ## (target: Hurtbox) -> HitData
var _already: Array[Hurtbox] = []
var _shape: BoxShape3D
var _cs: CollisionShape3D


func setup(mask: int, size: Vector3) -> void:
	collision_layer = 0
	collision_mask = mask
	monitoring = true
	monitorable = false
	_cs = CollisionShape3D.new()
	_shape = BoxShape3D.new()
	_shape.size = size
	_cs.shape = _shape
	add_child(_cs)


func set_size(size: Vector3) -> void:
	_shape.size = size


func start() -> void:
	active = true
	_already.clear()


func stop() -> void:
	active = false


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for a in get_overlapping_areas():
		var hb := a as Hurtbox
		if hb == null or (not continuous and hb in _already):
			continue
		var hit: HitData = make_hit.call(hb)
		if hit and hb.receive(hit):
			_already.append(hb)
			landed_hit.emit(hb, hit)
