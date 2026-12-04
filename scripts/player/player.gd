class_name Player
extends CharacterBody3D
## 主角：見習守燈人。負責移動、跳躍與戰鬥的「手感」。
## 所有數值都集中在最上面，之後調手感只要改這裡。

signal jumped
signal landed(impact: float)
signal fell_out
signal died

enum State { NORMAL, ATTACK, HEAVY, DODGE, HURT, DEAD }

@export_group("移動")
@export var max_speed := 7.0
@export var ground_accel := 60.0
@export var ground_decel := 75.0
@export var air_accel := 38.0
@export var air_decel := 20.0

@export_group("跳躍")
@export var jump_height := 2.6
@export var time_to_apex := 0.38
@export var fall_gravity_mult := 1.75
@export var jump_cut_mult := 0.45  ## 提早放開跳躍鍵時，上升速度保留的比例（小跳）
@export var max_fall_speed := 26.0
@export var coyote_time := 0.1     ## 走出邊緣後仍可起跳的寬限時間
@export var jump_buffer := 0.13    ## 落地前先按跳，落地瞬間自動起跳
@export var kill_y := -10.0

@export_group("閃避")
@export var dodge_speed := 12.0
@export var dodge_time := 0.3
@export var dodge_cooldown := 0.35

## 連擊每一段：[起手, 判定, 收招, 傷害, 擊退X, 擊退Y, 前衝, 停頓, 震動]
const COMBO := [
	[0.05, 0.09, 0.17, 10, 4.0, 2.5, 3.2, 0.045, 0.0],
	[0.05, 0.09, 0.19, 12, 4.5, 2.5, 3.2, 0.05, 0.0],
	[0.09, 0.12, 0.30, 20, 9.0, 5.0, 5.5, 0.085, 0.22],
]
const AIR_ATTACK := [0.04, 0.11, 0.18, 12, 4.0, 3.5, 0.0, 0.05, 0.0]
const HEAVY := [0.26, 0.14, 0.36, 28, 12.0, 6.5, 6.0, 0.11, 0.38]

var state := State.NORMAL
var facing := 1.0
var move_input := 0.0
var respawn_point := Vector3.ZERO

var _gravity := 0.0
var _jump_velocity := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _was_on_floor := true
var _peak_fall := 0.0
var _state_time := 0.0
var _attack_buffer := 0.0
var _combo_step := 0
var _move: Array = []
var _move_phase := 0      # 0 起手 1 判定 2 收招
var _air_hang_used := false
var _dodge_cd := 0.0
var _dodge_dir := 1.0
var _air_dodge_used := false

@onready var visual: PlayerVisual = $Visual
@onready var health: Health = $Health
var hitbox: Hitbox
var hurtbox: Hurtbox


func _ready() -> void:
	_gravity = 2.0 * jump_height / (time_to_apex * time_to_apex)
	_jump_velocity = _gravity * time_to_apex
	respawn_point = global_position
	add_to_group(&"player")
	axis_lock_linear_z = true
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50)
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD

	hurtbox = Hurtbox.new()
	hurtbox.setup(health, Layers.PLAYER_HURT, Vector3(0.6, 1.5, 1.0), Vector3(0, 0.8, 0))
	add_child(hurtbox)
	hurtbox.hit_received.connect(_on_hurt)
	health.died.connect(_on_died)

	hitbox = Hitbox.new()
	hitbox.setup(Layers.ENEMY_HURT, Vector3(1.7, 1.5, 2.0))
	add_child(hitbox)
	hitbox.make_hit = _make_hit
	hitbox.landed_hit.connect(_on_landed_hit)


func _physics_process(delta: float) -> void:
	move_input = Input.get_axis(&"move_left", &"move_right")
	var on_floor := is_on_floor()
	_state_time += delta
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	if on_floor:
		_air_hang_used = false
		_air_dodge_used = false

	# 輸入緩衝：在動作快結束前先按，會接著出下一招
	_coyote = coyote_time if on_floor else maxf(_coyote - delta, 0.0)
	_buffer = jump_buffer if Input.is_action_just_pressed(&"jump") else maxf(_buffer - delta, 0.0)
	_attack_buffer = 0.22 if Input.is_action_just_pressed(&"attack") else maxf(_attack_buffer - delta, 0.0)
	var heavy_pressed := Input.is_action_just_pressed(&"heavy")
	var dodge_pressed := Input.is_action_just_pressed(&"dodge")

	match state:
		State.NORMAL:
			_run(delta, on_floor, 1.0)
			_try_jump()
			if dodge_pressed and _can_dodge(on_floor):
				_start_dodge()
			elif heavy_pressed and on_floor:
				_start_move(State.HEAVY, HEAVY)
			elif _attack_buffer > 0.0:
				_attack_buffer = 0.0
				_combo_step = 0
				_start_move(State.ATTACK, COMBO[0] if on_floor else AIR_ATTACK)
		State.ATTACK, State.HEAVY:
			_update_move(delta, on_floor, dodge_pressed)
		State.DODGE:
			velocity.x = _dodge_dir * dodge_speed * (1.0 - 0.45 * _state_time / dodge_time)
			if _state_time >= dodge_time:
				health.invulnerable = false
				_dodge_cd = dodge_cooldown
				_set_state(State.NORMAL)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			if _state_time >= 0.32:
				_set_state(State.NORMAL)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)

	_apply_gravity(delta, on_floor)
	move_and_slide()
	global_position.z = 0.0

	var now_on_floor := is_on_floor()
	if now_on_floor and not _was_on_floor:
		landed.emit(_peak_fall)
		_peak_fall = 0.0
	_was_on_floor = now_on_floor

	hitbox.position = Vector3(facing * 0.95, 0.85, 0)
	visual.update_pose(delta, velocity, facing, now_on_floor, max_speed)

	if global_position.y < kill_y and state != State.DEAD:
		respawn()


func _set_state(s: State) -> void:
	state = s
	_state_time = 0.0


func _run(delta: float, on_floor: bool, mult: float) -> void:
	var target := move_input * max_speed * mult
	var accel: float
	if absf(move_input) > 0.01:
		accel = ground_accel if on_floor else air_accel
		if signf(target) != signf(velocity.x) and absf(velocity.x) > 0.5:
			accel *= 1.6  # 轉身更快
		facing = signf(move_input)
	else:
		accel = ground_decel if on_floor else air_decel
	velocity.x = move_toward(velocity.x, target, accel * delta)


func _try_jump() -> void:
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = _jump_velocity
		_buffer = 0.0
		_coyote = 0.0
		jumped.emit()
	if Input.is_action_just_released(&"jump") and velocity.y > 0.0:
		velocity.y *= jump_cut_mult


func _apply_gravity(delta: float, on_floor: bool) -> void:
	if on_floor and velocity.y <= 0.0:
		return
	var g := _gravity
	if velocity.y < 0.0:
		g *= fall_gravity_mult
	if state == State.ATTACK and _move == AIR_ATTACK and _move_phase < 2 and not _air_hang_used:
		g *= 0.15  # 空中攻擊時短暫滯空
	if state == State.DODGE and _air_dodge_used:
		g = 0.0
	velocity.y = maxf(velocity.y - g * delta, -max_fall_speed)
	_peak_fall = maxf(_peak_fall, -velocity.y)


# ---------- 攻擊 ----------

func _start_move(s: State, data: Array) -> void:
	_set_state(s)
	_move = data
	_move_phase = 0
	if absf(move_input) > 0.01:
		facing = signf(move_input)
	if data == AIR_ATTACK:
		if not _air_hang_used and velocity.y < 0.0:
			velocity.y = 0.0
	if s == State.HEAVY:
		visual.play_heavy(data[0], data[1] + data[2])
	else:
		visual.play_attack(_combo_step if data != AIR_ATTACK else 3, data[0] + data[1])


func _update_move(delta: float, on_floor: bool, dodge_pressed: bool) -> void:
	var windup: float = _move[0]
	var active: float = _move[1]
	var recovery: float = _move[2]
	# 收招時可以用閃避取消（保命用）
	if dodge_pressed and _move_phase >= 1 and _can_dodge(on_floor):
		hitbox.stop()
		_start_dodge()
		return
	match _move_phase:
		0:
			velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
			if _state_time >= windup:
				_move_phase = 1
				velocity.x = facing * float(_move[6])
				hitbox.set_size(Vector3(2.3, 1.9, 2.0) if state == State.HEAVY else Vector3(1.7, 1.5, 2.0))
				hitbox.start()
				_spawn_slash()
		1:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			if _state_time >= windup + active:
				_move_phase = 2
				hitbox.stop()
				if _move == AIR_ATTACK:
					_air_hang_used = true
		2:
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
			if not on_floor:
				_run(delta, on_floor, 0.6)
			var t_end := windup + active + recovery
			# 連擊：收招後半段若有預先輸入就接下一段
			if state == State.ATTACK and _attack_buffer > 0.0 and _state_time >= windup + active + recovery * 0.35:
				if _move != AIR_ATTACK and _combo_step < COMBO.size() - 1 and on_floor:
					_attack_buffer = 0.0
					_combo_step += 1
					_start_move(State.ATTACK, COMBO[_combo_step])
					return
				elif _move == AIR_ATTACK and not on_floor:
					_attack_buffer = 0.0
					_start_move(State.ATTACK, AIR_ATTACK)
					return
			if _state_time >= t_end:
				_combo_step = 0
				_set_state(State.NORMAL)


func _spawn_slash() -> void:
	var c := Palette.LANTERN_CORE
	if state == State.HEAVY:
		Fx.slash(self, Vector3(facing * 0.5, 0.9, 0.6), facing, 1.8, Palette.LANTERN, 140.0, -90.0, 0.7)
	elif _move == AIR_ATTACK:
		Fx.slash(self, Vector3(facing * 0.35, 0.8, 0.6), facing, 1.3, c, 120.0, -120.0, 0.45)
	elif _combo_step == 1:
		Fx.slash(self, Vector3(facing * 0.4, 0.8, 0.6), facing, 1.3, c, -70.0, 100.0, 0.4)
	else:
		Fx.slash(self, Vector3(facing * 0.4, 0.85, 0.6), facing, 1.4, c, 110.0, -70.0, 0.45 if _combo_step == 0 else 0.6)


func _make_hit(target: Hurtbox) -> HitData:
	var dir := signf(target.global_position.x - global_position.x)
	if dir == 0.0:
		dir = facing
	var kb := Vector3(dir * float(_move[4]), float(_move[5]), 0)
	return HitData.make(int(_move[3]), kb, global_position, state == State.HEAVY or _combo_step == 2, float(_move[7]))


func _on_landed_hit(target: Hurtbox, hit: HitData) -> void:
	Fx.hitstop(hit.hitstop)
	if float(_move[8]) > 0.0:
		Fx.shake(float(_move[8]))
	else:
		Fx.shake(0.12)
	var p := target.global_position + Vector3(0, 0.6, 0.4)
	Fx.spark(p, Palette.LANTERN_CORE, 14 if hit.heavy else 9, 7.0 if hit.heavy else 5.0)
	Fx.number(p + Vector3(0, 0.4, 0), hit.damage, Palette.LANTERN_CORE if hit.heavy else Palette.UI_TEXT, hit.heavy)
	# 空中打到東西會微微彈起，方便連續空中攻擊
	if not is_on_floor() and velocity.y < 3.0:
		velocity.y = 3.0


# ---------- 閃避 ----------

func _can_dodge(on_floor: bool) -> bool:
	return _dodge_cd <= 0.0 and (on_floor or not _air_dodge_used)


func _start_dodge() -> void:
	var on_floor := is_on_floor()
	_dodge_dir = signf(move_input) if absf(move_input) > 0.01 else facing
	facing = _dodge_dir
	if not on_floor:
		_air_dodge_used = true
		velocity.y = 0.0
	_set_state(State.DODGE)
	health.invulnerable = true
	visual.play_dodge(dodge_time)
	Fx.puff(global_position + Vector3(0, 0.3, 0), Color(Palette.EARTH.lightened(0.5), 0.5), 6)


# ---------- 受傷與死亡 ----------

func _on_hurt(hit: HitData) -> void:
	if health.is_dead():
		return
	hitbox.stop()
	_combo_step = 0
	velocity = hit.knockback
	if hit.knockback.x != 0.0:
		facing = -signf(hit.knockback.x)
	_set_state(State.HURT)
	visual.play_hurt(health.invuln_time)
	Fx.hitstop(0.07)
	Fx.shake(0.35)
	Fx.spark(global_position + Vector3(0, 1.0, 0.4), Palette.SCARF, 10, 5.0)


func _on_died() -> void:
	hitbox.stop()
	_set_state(State.DEAD)
	visual.play_dead()
	died.emit()


func revive(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	health.heal_full()
	health.invulnerable = false
	visual.play_revive()
	_set_state(State.NORMAL)
	reset_physics_interpolation()


func respawn() -> void:
	fell_out.emit()
	global_position = respawn_point
	velocity = Vector3.ZERO
	_peak_fall = 0.0
	_set_state(State.NORMAL)
	health.invulnerable = false
	reset_physics_interpolation()
