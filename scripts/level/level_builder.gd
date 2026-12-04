class_name LevelBuilder
extends Node3D
## 第一段試玩關卡「漁村海岸」。
## 關卡用資料描述（地面區段、浮台、檢查點），程式自動蓋出地形與裝飾。
## 想改關卡，只要改下面的表格。

signal checkpoint_reached(pos: Vector3)
signal lighthouse_lit

## 地面區段：[起點 x, 終點 x, 地面高度]
const GROUND := [
	[-14.0, 18.0, 0.0],
	[21.5, 34.0, 0.0],
	[34.0, 44.0, 1.4],
	[48.5, 62.0, 0.0],
	[75.0, 100.0, 0.0],
]
## 浮台：[中心 x, 頂部高度, 寬度]
const PLATFORMS := [
	[27.5, 2.6, 3.0],
	[65.0, 1.6, 2.6],
	[70.0, 3.0, 2.6],
	[54.0, 2.8, 2.4],
]
## 檢查點（掉下去會回到最近踩過的）
const CHECKPOINTS := [0.0, 23.0, 50.0, 77.0]
const LIGHTHOUSE_X := 92.0
## 敵人：[種類, x, y]（y 只對飛行的霧螢有用）
const ENEMIES := [
	["crab", 10.0, 0.0],
	["wisp", 19.5, 3.2],
	["crab", 30.0, 0.0],
	["crab", 40.0, 1.4],
	["wisp", 55.0, 4.5],
	["crab", 58.0, 0.0],
	["wisp", 67.5, 5.0],
	["crab", 81.0, 0.0],
	["wisp", 85.0, 3.5],
]
const DEPTH := 4.0

var _rng := RandomNumberGenerator.new()
var _lamp_light: OmniLight3D
var _lamp_mat: StandardMaterial3D
var _beam: Node3D
var _lit := false


func _ready() -> void:
	_rng.seed = 20261204
	for g in GROUND:
		_ground(g[0], g[1], g[2])
	for p in PLATFORMS:
		_platform(p[0], p[1], p[2])
	for x in CHECKPOINTS:
		_checkpoint(x)
	_decorate()
	_background()
	_foreground()
	_lighthouse(LIGHTHOUSE_X)
	spawn_enemies()


func _process(delta: float) -> void:
	if _lit and _beam:
		_beam.rotation.y += delta * 0.9


## 重新放置所有敵人（主角倒下重來時呼叫）
func spawn_enemies() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
	for d in ENEMIES:
		var e: Enemy = FogCrab.new() if d[0] == "crab" else FogWisp.new()
		e.add_to_group(&"enemies")
		e.position = Vector3(d[1], (d[2] if d[0] == "wisp" else _ground_top(d[1]) + 0.05), 0)
		add_child(e)


# ---------- 地形 ----------

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = Palette.mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _solid(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	add_child(body)
	return body


func _ground(x0: float, x1: float, top: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var depth_body := 8.0
	var body := _solid(Vector3(w, depth_body, DEPTH), Vector3(cx, top - depth_body * 0.5, 0))
	# 泥土與草皮（草皮略寬，邊緣有厚度感）
	_box(body, Vector3(w, depth_body - 0.3, DEPTH), Vector3(0, -0.15, 0), Palette.EARTH)
	_box(body, Vector3(w + 0.16, 0.34, DEPTH + 0.16), Vector3(0, depth_body * 0.5 - 0.12, 0), Palette.GRASS)
	# 泥土上的石塊紋理
	var n := int(w / 2.2)
	for i in n:
		var s := _rng.randf_range(0.35, 0.8)
		var rock := _box(body, Vector3(s * 1.4, s, 0.2), Vector3(_rng.randf_range(-w * 0.5 + 0.6, w * 0.5 - 0.6), _rng.randf_range(0.6, 2.8) - 1.0, DEPTH * 0.5 + 0.02), Palette.EARTH_DARK)
		rock.rotation.z = _rng.randf_range(-0.3, 0.3)


func _platform(cx: float, top: float, w: float) -> void:
	var h := 0.5
	var body := _solid(Vector3(w, h, 2.2), Vector3(cx, top - h * 0.5, 0))
	_box(body, Vector3(w, h - 0.12, 2.2), Vector3(0, -0.06, 0), Palette.WOOD)
	_box(body, Vector3(w + 0.1, 0.14, 2.3), Vector3(0, h * 0.5 - 0.07, 0), Palette.GRASS)
	# 木樁支撐
	for sx in [-1, 1]:
		_box(body, Vector3(0.18, 6.0, 0.18), Vector3(sx * (w * 0.5 - 0.3), -3.2, -0.6), Palette.WOOD.darkened(0.25))


func _checkpoint(x: float) -> void:
	var top := _ground_top(x)
	var area := Area3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 4, 4)
	cs.shape = shape
	area.add_child(cs)
	area.position = Vector3(x, top + 2, 0)
	add_child(area)
	var spawn := Vector3(x, top + 0.1, 0)
	area.body_entered.connect(func(b: Node3D) -> void:
		if b is Player:
			checkpoint_reached.emit(spawn))
	# 小燈台外觀（之後會變成存檔點）
	if x > 1.0:
		var post := _box(self, Vector3(0.14, 1.3, 0.14), Vector3(x, top + 0.65, -1.2), Palette.WOOD)
		post.name = "CheckpointPost"
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.28
		lamp.mesh = sm
		lamp.material_override = Palette.mat(Palette.LANTERN, 2.5)
		lamp.position = Vector3(x, top + 1.4, -1.2)
		add_child(lamp)


func _ground_top(x: float) -> float:
	for g in GROUND:
		if x >= g[0] and x <= g[1]:
			return g[2]
	return 0.0


# ---------- 裝飾 ----------

func _tree(pos: Vector3, scale_f: float, dark := false) -> void:
	var t := Node3D.new()
	t.position = pos
	t.scale = Vector3.ONE * scale_f
	add_child(t)
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.2
	cm.height = 1.6
	trunk.mesh = cm
	trunk.material_override = Palette.mat(Palette.WOOD.darkened(0.2))
	trunk.position.y = 0.8
	t.add_child(trunk)
	var col := Palette.FOLIAGE_DARK if dark else Palette.FOLIAGE
	for i in 3:
		var cone := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 1.1 - i * 0.25
		c.height = 1.3
		c.radial_segments = 7
		cone.mesh = c
		cone.material_override = Palette.mat(col.lightened(i * 0.05))
		cone.position.y = 1.5 + i * 0.65
		cone.rotation.y = _rng.randf() * TAU
		t.add_child(cone)


func _rock(pos: Vector3, s: float, color := Palette.ROCK) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = s
	sm.height = s * 1.3
	sm.radial_segments = 7
	sm.rings = 4
	mi.mesh = sm
	mi.material_override = Palette.mat(color)
	mi.position = pos
	mi.rotation = Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf() * 0.3)
	add_child(mi)


func _fence(x0: float, x1: float, y: float, z: float) -> void:
	var x := x0
	while x <= x1:
		_box(self, Vector3(0.12, 0.9, 0.12), Vector3(x, y + 0.45, z), Palette.WOOD)
		x += 1.4
	_box(self, Vector3(x1 - x0, 0.08, 0.06), Vector3((x0 + x1) * 0.5, y + 0.7, z), Palette.WOOD)
	_box(self, Vector3(x1 - x0, 0.08, 0.06), Vector3((x0 + x1) * 0.5, y + 0.4, z), Palette.WOOD)


func _decorate() -> void:
	for g in GROUND:
		var x: float = g[0] + 1.5
		while x < g[1] - 1.0:
			var r := _rng.randf()
			if r < 0.35:
				_tree(Vector3(x, g[2], _rng.randf_range(-1.9, -1.3)), _rng.randf_range(0.8, 1.25))
			elif r < 0.6:
				_rock(Vector3(x, g[2], _rng.randf_range(-1.8, -1.2)), _rng.randf_range(0.25, 0.5))
			# 草叢
			for k in 3:
				_grass_tuft(Vector3(x + _rng.randf_range(-1, 1), g[2], _rng.randf_range(-1.6, 1.6)), 0.5)
			x += _rng.randf_range(2.2, 4.0)
	_fence(-8.0, 6.0, 0.0, -1.0)
	_fence(78.0, 86.0, 0.0, -1.0)
	# 起點的小屋
	_cottage(Vector3(-6.5, 0, -1.6))


func _grass_tuft(pos: Vector3, s: float, color := Palette.GRASS_DARK) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.12 * s * 2
	c.height = 0.5 * s * 2
	c.radial_segments = 4
	mi.mesh = c
	mi.material_override = Palette.mat(color)
	mi.position = pos + Vector3(0, c.height * 0.5, 0)
	mi.rotation.z = _rng.randf_range(-0.3, 0.3)
	add_child(mi)


func _cottage(pos: Vector3) -> void:
	_box(self, Vector3(3.2, 2.2, 2.2), pos + Vector3(0, 1.1, -0.4), Palette.LIGHTHOUSE_WHITE.darkened(0.1))
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(3.8, 1.4, 2.8)
	roof.mesh = pm
	roof.material_override = Palette.mat(Palette.LIGHTHOUSE_RED.darkened(0.15))
	roof.position = pos + Vector3(0, 2.9, -0.4)
	add_child(roof)
	_box(self, Vector3(0.7, 1.3, 0.1), pos + Vector3(-0.6, 0.65, 0.72), Palette.WOOD)
	var win := _box(self, Vector3(0.6, 0.5, 0.1), pos + Vector3(0.7, 1.3, 0.72), Palette.LANTERN)
	win.material_override = Palette.mat(Palette.LANTERN, 1.8)


# ---------- 遠景 ----------

func _background() -> void:
	# 海面
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(500, 160)
	sea.mesh = pm
	var sm := Palette.mat(Palette.SEA)
	sm.roughness = 0.35
	sm.metallic_specular = 0.7
	sea.material_override = sm
	sea.position = Vector3(40, -2.5, -85)
	add_child(sea)
	# 中景山丘
	for i in 26:
		var x := -30.0 + i * 6.5 + _rng.randf_range(-2, 2)
		_hill(Vector3(x, -2.5, _rng.randf_range(-16, -11)), _rng.randf_range(3.5, 6.0), Palette.HILL_NEAR)
	# 遠景懸崖
	for i in 16:
		var x := -40.0 + i * 14.0 + _rng.randf_range(-3, 3)
		_hill(Vector3(x, -3.0, _rng.randf_range(-40, -32)), _rng.randf_range(7, 12), Palette.HILL_FAR)
	# 遠方熄滅的燈塔剪影（故事伏筆：還有很多燈塔要點亮）
	for x in [30.0, 120.0]:
		_distant_lighthouse(Vector3(x, 2.0, -48))


func _hill(pos: Vector3, r: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.4
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = Palette.mat(color)
	mi.position = pos
	mi.scale = Vector3(1.6, 1.0, 0.7)
	add_child(mi)


func _distant_lighthouse(pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 1.0
	cm.height = 8.0
	mi.mesh = cm
	mi.material_override = Palette.mat(Palette.HILL_FAR.darkened(0.35))
	mi.position = pos + Vector3(0, 4, 0)
	add_child(mi)
	var top := _box(self, Vector3(1.4, 1.2, 1.4), pos + Vector3(0, 8.6, 0), Palette.HILL_FAR.darkened(0.45))
	top.name = "DistantLamp"


func _foreground() -> void:
	# 鏡頭前的深色圓形灌木叢，增加景深（只露出頂端，不會擋住角色）
	var x := -14.0
	var col := Palette.SILHOUETTE.lightened(0.1)
	while x < 100.0:
		if _is_ground(x) and _ground_top(x) == 0.0:
			_bush(Vector3(x, -0.55, _rng.randf_range(3.4, 4.2)), _rng.randf_range(0.55, 0.85), col)
		x += _rng.randf_range(2.5, 5.5)


func _bush(pos: Vector3, s: float, color: Color) -> void:
	for i in 3:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := s * (1.0 - i * 0.22)
		sm.radius = r
		sm.height = r * 1.7
		sm.radial_segments = 10
		sm.rings = 5
		mi.mesh = sm
		mi.material_override = Palette.mat(color.lightened(i * 0.03))
		mi.position = pos + Vector3((i - 1) * s * 0.8, -i * 0.05 * s, _rng.randf_range(-0.2, 0.2))
		add_child(mi)


func _is_ground(x: float) -> bool:
	for g in GROUND:
		if x >= g[0] and x <= g[1]:
			return true
	return false


# ---------- 終點燈塔 ----------

func _lighthouse(x: float) -> void:
	var base := Vector3(x, 0, -1.4)
	var stripes := 6
	for i in stripes:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		var t0 := float(i) / stripes
		var t1 := float(i + 1) / stripes
		cm.bottom_radius = lerpf(1.3, 0.8, t0)
		cm.top_radius = lerpf(1.3, 0.8, t1)
		cm.height = 1.4
		mi.mesh = cm
		mi.material_override = Palette.mat(Palette.LIGHTHOUSE_RED if i % 2 == 1 else Palette.LIGHTHOUSE_WHITE)
		mi.position = base + Vector3(0, 0.7 + i * 1.4, 0)
		add_child(mi)
	var top_y := stripes * 1.4
	var deck := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.2
	dm.bottom_radius = 1.2
	dm.height = 0.2
	deck.mesh = dm
	deck.material_override = Palette.mat(Palette.SILHOUETTE.lightened(0.15))
	deck.position = base + Vector3(0, top_y + 0.1, 0)
	add_child(deck)
	# 燈室
	var lamp := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.6
	lm.bottom_radius = 0.6
	lm.height = 1.0
	lamp.mesh = lm
	_lamp_mat = Palette.mat(Palette.HILL_FAR.darkened(0.2))
	lamp.material_override = _lamp_mat
	lamp.position = base + Vector3(0, top_y + 0.7, 0)
	add_child(lamp)
	var roof := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.0
	rm.bottom_radius = 0.85
	rm.height = 0.8
	roof.mesh = rm
	roof.material_override = Palette.mat(Palette.LIGHTHOUSE_RED.darkened(0.2))
	roof.position = base + Vector3(0, top_y + 1.6, 0)
	add_child(roof)
	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = Palette.LANTERN
	_lamp_light.light_energy = 0.0
	_lamp_light.omni_range = 22.0
	_lamp_light.position = base + Vector3(0, top_y + 0.7, 1.5)
	add_child(_lamp_light)
	# 光束（點亮後旋轉）
	_beam = Node3D.new()
	_beam.position = base + Vector3(0, top_y + 0.7, 0)
	_beam.visible = false
	add_child(_beam)
	var beam_mesh := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.25
	bm.bottom_radius = 2.2
	bm.height = 22.0
	beam_mesh.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.albedo_color = Color(Palette.LANTERN, 0.18)
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mesh.material_override = bmat
	beam_mesh.rotation.z = PI / 2
	beam_mesh.position.x = 11.0
	_beam.add_child(beam_mesh)
	# 觸發區
	var area := Area3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3, 4, 4)
	cs.shape = shape
	area.add_child(cs)
	area.position = Vector3(x - 1.5, 2, 0)
	add_child(area)
	area.body_entered.connect(func(b: Node3D) -> void:
		if b is Player and not _lit:
			_light_up())


func _light_up() -> void:
	_lit = true
	_beam.visible = true
	_beam.scale = Vector3(0.01, 1, 1)
	var tw := create_tween().set_parallel()
	tw.tween_property(_lamp_light, "light_energy", 5.0, 1.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_beam, "scale", Vector3.ONE, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Palette.LANTERN
	_lamp_mat.albedo_color = Palette.LANTERN_CORE
	_lamp_mat.emission_energy_multiplier = 0.0
	tw.tween_property(_lamp_mat, "emission_energy_multiplier", 4.0, 1.0)
	lighthouse_lit.emit()
