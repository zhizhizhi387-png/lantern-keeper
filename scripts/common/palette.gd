class_name Palette
## 全遊戲共用的調色盤。所有顏色都從這裡拿，畫面風格才會統一。
## 想換整體氣氛，只要改這裡。

# 暖色：燈火
const LANTERN := Color(1.0, 0.72, 0.36)
const LANTERN_CORE := Color(1.0, 0.9, 0.62)
# 主角
const COAT := Color(0.18, 0.24, 0.42)
const COAT_DARK := Color(0.12, 0.15, 0.27)
const SKIN := Color(0.96, 0.8, 0.66)
const HAT := Color(0.24, 0.17, 0.14)
const SCARF := Color(0.86, 0.33, 0.28)
const BOOTS := Color(0.2, 0.14, 0.12)
const BRASS := Color(0.82, 0.62, 0.3)
# 地形
const GRASS := Color(0.43, 0.6, 0.42)
const GRASS_DARK := Color(0.29, 0.43, 0.36)
const EARTH := Color(0.38, 0.28, 0.24)
const EARTH_DARK := Color(0.28, 0.21, 0.2)
const ROCK := Color(0.5, 0.5, 0.55)
const WOOD := Color(0.45, 0.32, 0.25)
const FOLIAGE := Color(0.32, 0.5, 0.42)
const FOLIAGE_DARK := Color(0.2, 0.33, 0.33)
# 遠景與天空：冷色的霧
const SKY_TOP := Color(0.16, 0.18, 0.36)
const SKY_HORIZON := Color(0.95, 0.62, 0.5)
const FOG := Color(0.5, 0.48, 0.62)
const SEA := Color(0.17, 0.27, 0.38)
const HILL_NEAR := Color(0.27, 0.36, 0.42)
const HILL_FAR := Color(0.38, 0.4, 0.52)
const SILHOUETTE := Color(0.1, 0.11, 0.17)
const LIGHTHOUSE_WHITE := Color(0.92, 0.9, 0.86)
const LIGHTHOUSE_RED := Color(0.75, 0.27, 0.25)
# 介面
const UI_TEXT := Color(0.98, 0.95, 0.88)
const UI_SHADOW := Color(0.05, 0.05, 0.1, 0.7)


## 建立一個統一風格的材質（柔和、不反光的卡通質感）。
static func mat(color: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.92
	m.metallic_specular = 0.2
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m
