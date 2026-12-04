extends Node2D
## 飞行道具（例如 D→A 的气功弹）。原型先画成一个火球。

const World = preload("res://core/world_25d.gd")

var owner_fighter  # 发射者（fighter.gd）
var team := 0
var spec: Dictionary = {}
var pos := Vector3.ZERO
var facing := 1
var life := 0
var dead := false
var stage_bounds := Rect2(16, 160, 448, 100)


func setup(from_fighter, projectile_spec: Dictionary, origin: Vector3, dir: int) -> void:
	owner_fighter = from_fighter
	team = from_fighter.team
	spec = projectile_spec
	facing = dir
	pos = Vector3(origin.x + dir * 16.0, origin.y + float(spec["y"]), origin.z)
	life = int(spec["life"])


func tick() -> void:
	pos.x += facing * float(spec["speed"])
	life -= 1
	if life <= 0 or pos.x < stage_bounds.position.x - 20.0 or pos.x > stage_bounds.end.x + 20.0:
		dead = true


func box() -> Dictionary:
	var h := float(spec["h"])
	return {"x": pos.x, "y": pos.y - h / 2.0, "z": pos.z, "w": float(spec["w"]), "h": h}


## 打中时传给 take_hit 的攻击方位置：放在飞行方向的后面，保证对手往前飞。
func source_x() -> float:
	return pos.x - facing * 10.0


func refresh() -> void:
	position = World.to_screen(pos)
	z_index = int(pos.z) + 1
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, pos.y), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, 7.0, Color("#f08a24"))
	draw_circle(Vector2(facing * 2.0, 0), 4.0, Color("#f5d042"))
