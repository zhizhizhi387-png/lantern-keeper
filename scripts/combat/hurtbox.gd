class_name Hurtbox
extends Area3D
## 「會被打到的範圍」。被攻擊範圍碰到時，把攻擊交給血量元件處理。

signal hit_received(hit: HitData)

var health: Health


func setup(h: Health, layer: int, size: Vector3, offset: Vector3) -> void:
	health = h
	collision_layer = layer
	collision_mask = 0
	monitoring = false
	monitorable = true
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = offset
	add_child(cs)


func receive(hit: HitData) -> bool:
	if health == null or not health.apply_hit(hit):
		return false
	hit_received.emit(hit)
	return true
