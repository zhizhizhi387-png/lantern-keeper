class_name Health
extends Node
## 血量元件：誰身上掛著它，誰就有血量。
## 只有它能改血量；其他人透過 apply_hit() 請它扣血，再聽它發出的訊號。

signal changed(hp: int, max_hp: int)
signal damaged(hit: HitData)
signal died

@export var max_hp := 100
@export var invuln_time := 0.0   ## 受傷後的無敵時間（秒）

var hp := 100
var invulnerable := false        ## 例如翻滾中，由外部設定
var _invuln_timer := 0.0


func _ready() -> void:
	hp = max_hp


func _physics_process(delta: float) -> void:
	_invuln_timer = maxf(_invuln_timer - delta, 0.0)


func is_dead() -> bool:
	return hp <= 0


func can_be_hit() -> bool:
	return not is_dead() and not invulnerable and _invuln_timer <= 0.0


func apply_hit(hit: HitData) -> bool:
	if not can_be_hit():
		return false
	hp = maxi(hp - hit.damage, 0)
	_invuln_timer = invuln_time
	changed.emit(hp, max_hp)
	damaged.emit(hit)
	if hp == 0:
		died.emit()
	return true


func heal_full() -> void:
	hp = max_hp
	_invuln_timer = 0.0
	changed.emit(hp, max_hp)
