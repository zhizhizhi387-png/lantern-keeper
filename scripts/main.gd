extends Node3D
## 遊戲主場景：把環境、關卡、主角、鏡頭、介面組裝在一起。

const PlayerScene := preload("res://scenes/player.tscn")

var player: Player
var camera: FollowCamera
var level: LevelBuilder
var hud: Hud
var _dust: CPUParticles3D


func _ready() -> void:
	_setup_environment()
	level = LevelBuilder.new()
	level.name = "Level"
	add_child(level)

	player = PlayerScene.instantiate()
	player.position = Vector3(-3.0, 0.2, 0)
	add_child(player)

	camera = FollowCamera.new()
	camera.target = player
	camera.min_x = -4.0
	camera.max_x = 92.0
	add_child(camera)
	camera.make_current()

	_dust = _make_dust()
	add_child(_dust)

	hud = preload("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)

	player.jumped.connect(_on_player_jumped)
	player.landed.connect(_on_player_landed)
	player.fell_out.connect(_on_player_fell)
	player.died.connect(_on_player_died)
	player.health.changed.connect(hud.set_health)
	hud.set_health(player.health.hp, player.health.max_hp)
	Fx.shake_requested.connect(camera.shake)
	level.checkpoint_reached.connect(func(p: Vector3) -> void: player.respawn_point = p)
	level.lighthouse_lit.connect(_on_lighthouse_lit)


func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Palette.SKY_TOP
	sky_mat.sky_horizon_color = Palette.SKY_HORIZON
	sky_mat.ground_horizon_color = Palette.SKY_HORIZON.darkened(0.2)
	sky_mat.ground_bottom_color = Palette.SEA.darkened(0.4)
	sky_mat.sky_curve = 0.12
	sky_mat.sun_angle_max = 12.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.72)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Palette.FOG
	env.fog_density = 0.0065
	env.fog_sky_affect = 0.1
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# 傍晚斜陽，從左後方照過來
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.78, 0.62)
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-32, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _make_dust() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 14
	p.lifetime = 0.5
	p.explosiveness = 0.95
	var m := SphereMesh.new()
	m.radius = 0.07
	m.height = 0.14
	m.radial_segments = 6
	m.rings = 3
	var mat := Palette.mat(Palette.EARTH.lightened(0.45))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.direction = Vector3(0, 1, 0)
	p.spread = 80.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -3, 0)
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	return p


func _puff(amount: int) -> void:
	_dust.global_position = player.global_position + Vector3(0, 0.05, 0)
	_dust.amount = amount
	_dust.restart()


func _on_player_jumped() -> void:
	player.visual.on_jump()
	_puff(8)


func _on_player_landed(impact: float) -> void:
	player.visual.on_land(impact)
	if impact > 6.0:
		_puff(14)
	if impact > 18.0:
		camera.shake(0.35)


func _on_player_fell() -> void:
	hud.flash_fade()
	camera.call_deferred(&"snap")


func _on_player_died() -> void:
	hud.show_death()
	await get_tree().create_timer(1.8).timeout
	hud.flash_fade(0.8)
	await get_tree().create_timer(0.25).timeout
	player.revive(player.respawn_point)
	level.spawn_enemies()
	camera.snap()


func _on_lighthouse_lit() -> void:
	camera.shake(0.25)
	hud.show_banner("點亮了第一座燈塔！", "第 3 階段試玩到此結束，謝謝遊玩")
