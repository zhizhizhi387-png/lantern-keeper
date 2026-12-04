class_name Layers
## 碰撞圖層（像是把物件分成不同「頻道」，誰能撞到誰、誰能打到誰都靠它決定）。

const WORLD := 1          # 地形
const PLAYER := 2         # 主角身體
const ENEMY := 4          # 敵人身體
const PLAYER_HURT := 8    # 主角「會被打到」的範圍
const ENEMY_HURT := 16    # 敵人「會被打到」的範圍
