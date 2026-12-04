class_name HitData
extends RefCounted
## 一次攻擊的內容：傷害多少、往哪裡擊退、是不是重擊。

var damage := 0
var knockback := Vector3.ZERO
var source := Vector3.ZERO
var heavy := false
var hitstop := 0.05


static func make(dmg: int, kb: Vector3, src: Vector3, is_heavy := false, stop := 0.05) -> HitData:
	var h := HitData.new()
	h.damage = dmg
	h.knockback = kb
	h.source = src
	h.heavy = is_heavy
	h.hitstop = stop
	return h
