class_name Hud
extends CanvasLayer
## 畫面上的介面：標題畫面、操作提示、手機按鈕、轉場淡出、提示橫幅。

const BOLD := preload("res://assets/fonts/NotoSansTC-ExtraBold.ttf")

var touch: TouchControls
var health_bar: HealthBar
var _hurt_vignette: ColorRect
var _hint: Label
var _title: Control
var _fade: ColorRect
var _banner: VBoxContainer
var _banner_title: Label
var _banner_sub: Label
var _started := false
var _hint_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_hurt_vignette = ColorRect.new()
	_hurt_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt_vignette.color = Color(0.8, 0.12, 0.1, 0.0)
	root.add_child(_hurt_vignette)

	touch = TouchControls.new()
	root.add_child(touch)

	health_bar = HealthBar.new()
	health_bar.position = Vector2(20, 16)
	health_bar.size = Vector2(300, 60)
	root.add_child(health_bar)

	_hint = _label(22)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_top = -100
	_hint.offset_bottom = -30
	_hint.offset_left = -400
	_hint.offset_right = 400
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)

	_banner = VBoxContainer.new()
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_top = 90
	_banner.offset_left = -500
	_banner.offset_right = 500
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	root.add_child(_banner)
	_banner_title = _label(46, BOLD)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_color_override("font_color", Palette.LANTERN_CORE)
	_banner.add_child(_banner_title)
	_banner_sub = _label(22)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_child(_banner_sub)

	var fs := Button.new()
	fs.text = "⛶ 全螢幕"
	fs.focus_mode = Control.FOCUS_NONE
	fs.flat = true
	fs.add_theme_font_size_override("font_size", 18)
	fs.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	fs.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fs.offset_left = -150
	fs.offset_top = 12
	fs.offset_right = -16
	fs.pressed.connect(_toggle_fullscreen)
	root.add_child(fs)

	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.05, 0.1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	root.add_child(_fade)

	_build_title(root)
	InputSetup.input_mode_changed.connect(func(_t: bool) -> void: _refresh_mode())
	_refresh_mode()
	get_tree().paused = true


func _label(size: int, font: Font = null) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Palette.UI_TEXT)
	l.add_theme_color_override("font_shadow_color", Palette.UI_SHADOW)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 8)
	if font:
		l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_title(root: Control) -> void:
	_title = Control.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_title)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.06, 0.12, 0.55)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -400
	box.offset_right = 400
	box.offset_top = -150
	box.offset_bottom = 150
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(box)
	var name_l := _label(120, BOLD)
	name_l.text = "燈守"
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_color_override("font_color", Palette.LANTERN_CORE)
	box.add_child(name_l)
	var sub := _label(26)
	sub.text = "LANTERN  KEEPER"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color(Palette.UI_TEXT, 0.7))
	box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size.y = 40
	box.add_child(gap)
	var start := _label(28)
	start.name = "StartLabel"
	start.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(start)
	var tw := start.create_tween().set_loops()
	tw.tween_property(start, "modulate:a", 0.35, 0.9)
	tw.tween_property(start, "modulate:a", 1.0, 0.9)


func _refresh_mode() -> void:
	var is_touch := InputSetup.is_touch
	touch.visible = is_touch and _started
	if not is_touch:
		touch.release_all()
	var start := _title.find_child("StartLabel", true, false) as Label
	if start:
		start.text = "輕觸畫面開始" if is_touch else "按任意鍵或點擊開始"
	if is_touch:
		_hint.text = "左半邊拖曳移動　·　右邊按鈕：跳、攻擊、重擊、閃避"
	else:
		_hint.text = "A/D 移動　空白鍵 跳　J 或滑鼠左鍵 攻擊（連按三連擊）\nK 或滑鼠右鍵 重擊　Shift 閃避（翻滾時不會受傷）"


func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	var go: bool = (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed) or (event is InputEventJoypadButton and event.pressed)
	if go:
		get_viewport().set_input_as_handled()
		_start()



func _input(event: InputEvent) -> void:
	# 標題畫面會吃掉滑鼠／觸控，這裡直接攔截
	if not _started and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		get_viewport().set_input_as_handled()
		_start()


func _start() -> void:
	_started = true
	get_tree().paused = false
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_title.queue_free)
	_refresh_mode()
	_hint_timer = 0.0
	_hint.modulate.a = 0.0
	create_tween().tween_property(_hint, "modulate:a", 1.0, 0.6).set_delay(0.4)
	# 啟動後清掉剛剛的按鍵，避免開場自動跳一下
	Input.action_release(&"jump")


func _process(delta: float) -> void:
	if not _started:
		return
	_hint_timer += delta
	if _hint_timer > 16.0 and _hint.modulate.a > 0.99:
		create_tween().tween_property(_hint, "modulate:a", 0.0, 1.2)


func flash_fade(hold := 0.1) -> void:
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.6).set_delay(hold)


func set_health(hp: int, max_hp: int) -> void:
	if hp < health_bar.hp:
		_hurt_vignette.color.a = 0.28
		create_tween().tween_property(_hurt_vignette, "color:a", 0.0, 0.4)
	health_bar.set_value(hp, max_hp)


func show_death() -> void:
	_banner_title.text = "燈火熄滅了……"
	_banner_sub.text = "回到最近的燈柱重新出發"
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.6)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.5)


func show_banner(title: String, sub: String) -> void:
	_banner_title.text = title
	_banner_sub.text = sub
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.8).set_delay(0.6)
	tw.tween_interval(5.0)
	tw.tween_property(_banner, "modulate:a", 0.0, 1.2)


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
