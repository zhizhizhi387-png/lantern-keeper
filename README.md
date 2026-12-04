# 燈守 Lantern Keeper

2.5D 橫向卷軸動作 RPG，使用 Godot 4.7 製作。

**▶ 試玩：** https://zhizhizhi387-png.github.io/lantern-keeper/

## 操作
| 動作 | 電腦 | 手機 |
| --- | --- | --- |
| 移動 | A / D 或 ← → | 左半邊畫面拖曳 |
| 跳躍（按久跳更高） | 空白鍵 / W / ↑ | 「跳」 |
| 攻擊（連按三連擊） | J / 滑鼠左鍵 | 「攻」 |
| 重擊 | K / 滑鼠右鍵 | 「重」 |
| 閃避（翻滾時無敵） | Shift / L | 「閃」 |

## 專案結構
- `scenes/` 場景（主場景、主角、介面）
- `scripts/` 程式：`player/` 主角、`enemies/` 敵人、`combat/` 戰鬥元件（血量、攻擊範圍）、`level/` 關卡、`camera/` 鏡頭、`ui/` 介面、`autoload/fx.gd` 打擊特效、`common/palette.gd` 全遊戲調色盤
- `assets/fonts/` 思源黑體繁中子集（SIL OFL 授權）

每次推送到 `main`，GitHub Actions 會自動匯出網頁版並發佈到試玩網址。
