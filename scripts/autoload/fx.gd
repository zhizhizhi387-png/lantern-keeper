extends Node
## 打擊感特效中心：停頓、震動、火花、傷害數字。
## 任何地方想要「打中的感覺」，都來這裡叫一聲。

signal shake_requested(amount: float)

const BOLD := preload("res://assets/fonts/NotoSansTC-ExtraBold.ttf")

var _stop_until := 0
var _spark_mesh: SphereMesh
var _spark_mat: StandardMaterial3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_spark_mesh = SphereMesh.new()
	_spark_mesh.radius = 0.06
	_spark_mesh.height = 0.12
	_spark_mesh.radial_segments = 6
	_spark_mesh.rings = 3


func _process(_delta: float) -> void:
	if _stop_until > 0 and Time.get_ticks_msec() >= _stop_until:
		_stop_until = 0
		Engine.time_scale = 1.0


## 打中瞬間讓時間幾乎停住一下下，像漫畫裡的「定格」，打擊會更有重量。
func hitstop(seconds: float) -> void:
	if seconds <= 0.0:
		return
	Engine.time_scale = 0.04
	_stop_until = maxi(_stop_until, Time.get_ticks_msec() + int(seconds * 1000.0))


func shake(amount: float) -> void:
	shake_requested.emit(amount)


func _scene() -> Node:
	return get_tree().current_scene


func spark(pos: Vector3, color: Color, amount := 12, speed := 5.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.mesh = _spark_mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	p.material_override = m
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9, 0)
	p.damping_min = 4.0
	p.damping_max = 6.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	_scene().add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


func puff(pos: Vector3, color: Color, amount := 18) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.9
	p.explosiveness = 0.9
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	mesh.radial_segments = 8
	mesh.rings = 4
	p.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = m
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, 1.2, 0)
	p.damping_min = 2.0
	p.damping_max = 3.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	_scene().add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


func number(pos: Vector3, value: int, color := Color.WHITE, big := false) -> void:
	var l := Label3D.new()
	l.text = str(value)
	l.font = BOLD
	l.font_size = 96 if big else 72
	l.pixel_size = 0.004
	l.outline_size = 18
	l.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	_scene().add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.2, 0.2), 0, 0.5)
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * (1.25 if big else 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "global_position:y", l.global_position.y + 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


## 揮擊的弧形光痕（月牙形，中間厚兩端尖）
func slash(parent: Node3D, offset: Vector3, facing: float, radius: float, color: Color, from_deg := 110.0, to_deg := -70.0, thick := 0.45) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _crescent(radius, from_deg, to_deg, thick)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	parent.add_child(mi)
	mi.position = offset
	mi.scale = Vector3(facing, 1.0, 1.0) * 0.85
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(facing * 1.1, 1.1, 1.0), 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


func _crescent(radius: float, from_deg: float, to_deg: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var steps := 20
	for i in steps + 1:
		var t := float(i) / steps
		var ang := deg_to_rad(lerpf(from_deg, to_deg, t))
		var w := sin(t * PI) * thick
		var dir := Vector3(cos(ang), sin(ang), 0)
		st.set_color(Color(1, 1, 1, 0.25 + 0.75 * t))
		st.add_vertex(dir * (radius - w))
		st.set_color(Color(1, 1, 1, 0.9 * t + 0.1))
		st.add_vertex(dir * radius)
	return st.commit()
