extends Node2D
## 顶部状态栏：每人一格，红色 HP、蓝色 MP。底部是操作提示。
## 原型只用英文和数字，默认字体没有中文字形；正式版换成像素中文字体。

const PANEL_W := 112.0
const BAR_W := 76.0

var fighters: Array = []
var p2_is_ai := true


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in fighters.size():
		var f = fighters[i]
		var x := 4.0 + i * (PANEL_W + 6.0)
		var y := 4.0
		draw_rect(Rect2(x, y, PANEL_W, 26), Color(0.06, 0.04, 0.1, 0.85))
		draw_rect(Rect2(x, y, 4, 26), f.team_color)
		var label: String = f.display_name
		if f.controls == "p2_" and p2_is_ai:
			label += "(AI)"
		draw_string(font, Vector2(x + 8, y + 10), label, HORIZONTAL_ALIGNMENT_LEFT, 40, 8, Color.WHITE)
		var hp_ratio: float = f.hp / float(f.data["hp"])
		var mp_ratio: float = f.mp / float(f.data["mp"])
		draw_rect(Rect2(x + 30, y + 4, BAR_W, 7), Color("#1a1420"))
		draw_rect(Rect2(x + 30, y + 4, BAR_W * hp_ratio, 7), Color("#e03a2e"))
		draw_rect(Rect2(x + 30, y + 14, BAR_W, 5), Color("#1a1420"))
		draw_rect(Rect2(x + 30, y + 14, BAR_W * mp_ratio, 5), Color("#3a8ae8"))

	var winner := _winning_team()
	if winner >= 0:
		var text := "RED TEAM WINS - F5 TO RESTART" if winner == 0 else "BLUE TEAM WINS - F5 TO RESTART"
		draw_string(font, Vector2(0, 120), text, HORIZONTAL_ALIGNMENT_CENTER, 480, 16, Color("#f2c230"))

	var help := "P1 WASD move  J atk  K jump  L def  |  P2 arrows , . /  |  D>A ball  |  Tab P2 AI  F1 boxes  F5 restart"
	draw_string(font, Vector2(4, 266), help, HORIZONTAL_ALIGNMENT_LEFT, 472, 6, Color(1, 1, 1, 0.8))


## 只剩一支队伍有人站着时返回该队编号，否则返回 -1。
func _winning_team() -> int:
	var alive_teams := {}
	for f in fighters:
		if f.is_alive():
			alive_teams[f.team] = true
	if alive_teams.size() == 1:
		return alive_teams.keys()[0]
	return -1
