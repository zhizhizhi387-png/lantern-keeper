class_name HealthBar
extends Control
## 左上角的血條：受傷時，失去的部分會先變白、再慢慢縮短，看得清楚扣了多少。

var hp := 100
var max_hp := 100
var _shown := 1.0
var _trail := 1.0
var _trail_wait := 0.0
var _shake := 0.0
var _font: Font


func _ready() -> void:
	custom_minimum_size = Vector2(300, 44)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()


func set_value(v: int, m: int) -> void:
	if v < hp:
		_trail_wait = 0.45
		_shake = 1.0
	hp = v
	max_hp = m


func _process(delta: float) -> void:
	var target := float(hp) / float(maxi(max_hp, 1))
	_shown = lerpf(_shown, target, 1.0 - exp(-20.0 * delta))
	if _trail_wait > 0.0:
		_trail_wait -= delta
	else:
		_trail = lerpf(_trail, _shown, 1.0 - exp(-5.0 * delta))
	if _trail < _shown:
		_trail = _shown
	_shake = maxf(_shake - delta * 4.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 4.0
	var x0 := 46.0
	var w := size.x - x0
	var h := 18.0
	var y := 14.0
	# 提燈圖示
	var c := Vector2(20, 23) + off
	draw_circle(c, 15.0, Color(Palette.LANTERN, 0.25))
	draw_rect(Rect2(c + Vector2(-7, -9), Vector2(14, 18)), Palette.LANTERN_CORE)
	draw_rect(Rect2(c + Vector2(-9, -12), Vector2(18, 4)), Palette.BRASS)
	draw_rect(Rect2(c + Vector2(-9, 8), Vector2(18, 4)), Palette.BRASS)
	# 血條
	var r := Rect2(Vector2(x0, y) + off, Vector2(w, h))
	_round(r.grow(3), Color(0.05, 0.05, 0.1, 0.75))
	_round(Rect2(r.position, Vector2(w * _trail, h)), Color(1, 0.95, 0.85, 0.9))
	var col := Palette.LANTERN if _shown > 0.3 else Palette.SCARF
	_round(Rect2(r.position, Vector2(w * _shown, h)), col)
	_round(Rect2(r.position, Vector2(w * _shown, h * 0.4)), Color(1, 1, 1, 0.18))
	draw_string(_font, Vector2(x0 + 8, y + h + 22) + off, "%d / %d" % [hp, max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(Palette.UI_TEXT, 0.85))


func _round(r: Rect2, col: Color) -> void:
	if r.size.x <= 0.5:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(minf(r.size.y * 0.5, r.size.x * 0.5)))
	draw_style_box(sb, r)
