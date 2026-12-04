extends Node2D
## 原型主场景：2 对 2 方块人混战。
## P1（红队）键盘 + 电脑队友；P2（蓝队）默认由电脑控制，按 Tab 切换成键盘。

const Fighter = preload("res://core/fighter.gd")
const Projectile = preload("res://core/projectile.gd")
const World = preload("res://core/world_25d.gd")
const AI = preload("res://core/ai.gd")
const Hud = preload("res://scenes/hud.gd")

const CHAR_PATH := "res://data/characters/test_fighter.json"
const STAGE := Rect2(16, 160, 448, 100)  # x 16–464，z 160–260
const RED := Color("#c8322a")
const BLUE := Color("#2a6ac8")

const KEY_TOKENS := [
	["left", "L"], ["right", "R"], ["up", "U"], ["down", "Dn"],
	["defend", "D"], ["jump", "J"], ["attack", "A"],
]

var fighters: Array = []
var projectiles: Array = []
var rng := RandomNumberGenerator.new()
var p2_is_ai := true
var show_hitboxes := true
var hud


func _ready() -> void:
	_spawn_all()


func _spawn_all() -> void:
	for f in fighters:
		f.queue_free()
	for p in projectiles:
		p.queue_free()
	if hud:
		hud.queue_free()
	fighters = []
	projectiles = []

	_add_fighter("P1", 0, RED, "p1_", Vector3(110, 0, 190))
	_add_fighter("COM", 0, RED, "", Vector3(90, 0, 240))
	_add_fighter("P2", 1, BLUE, "p2_", Vector3(370, 0, 190))
	_add_fighter("COM", 1, BLUE, "", Vector3(390, 0, 240))
	for f in fighters:
		if f.pos.x > 240:
			f.facing = -1

	hud = Hud.new()
	hud.fighters = fighters
	hud.z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	add_child(hud)


func _add_fighter(label: String, team: int, color: Color, prefix: String, start: Vector3) -> void:
	var f = Fighter.new()
	f.setup(CHAR_PATH, label, team, color, prefix, start)
	f.stage_bounds = STAGE
	f.show_hitboxes = show_hitboxes
	f.spawn_projectile.connect(_on_spawn_projectile)
	add_child(f)
	fighters.append(f)


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		_spawn_all()
		return
	if Input.is_action_just_pressed("toggle_p2_ai"):
		p2_is_ai = not p2_is_ai
	if Input.is_action_just_pressed("toggle_hitboxes"):
		show_hitboxes = not show_hitboxes
		for f in fighters:
			f.show_hitboxes = show_hitboxes

	for f in fighters:
		if f.controls == "" or (f.controls == "p2_" and p2_is_ai):
			AI.think(f, fighters, rng)
		else:
			_read_keyboard(f)
		f.tick()

	_resolve_melee()

	for p in projectiles:
		p.tick()
	_resolve_projectiles()
	for p in projectiles.duplicate():
		if p.dead:
			projectiles.erase(p)
			p.queue_free()

	for f in fighters:
		f.refresh()
	for p in projectiles:
		p.refresh()
	hud.p2_is_ai = p2_is_ai
	hud.queue_redraw()


func _read_keyboard(f) -> void:
	var p: String = f.controls
	f.in_dir = Vector2(Input.get_axis(p + "left", p + "right"), Input.get_axis(p + "up", p + "down"))
	f.in_defend = Input.is_action_pressed(p + "defend")
	var pressed: Array = []
	for pair in KEY_TOKENS:
		if Input.is_action_just_pressed(p + pair[0]):
			pressed.append(pair[1])
	f.in_pressed = pressed


func _resolve_melee() -> void:
	for a in fighters:
		if not a.is_attack_active():
			continue
		var box: Dictionary = a.attack_box()
		var spec: Dictionary = a.current_attack_data()
		for v in fighters:
			if v == a or v.team == a.team or not v.can_be_hit() or a.hit_victims.has(v):
				continue
			if World.boxes_overlap(box, v.hurt_box()):
				a.hit_victims.append(v)
				v.take_hit(a.pos.x, spec)


func _resolve_projectiles() -> void:
	for p in projectiles:
		if p.dead:
			continue
		for v in fighters:
			if v.team == p.team or not v.can_be_hit():
				continue
			if World.boxes_overlap(p.box(), v.hurt_box()):
				v.take_hit(p.source_x(), p.spec)
				p.dead = true
				break


func _on_spawn_projectile(owner_fighter, spec: Dictionary, origin: Vector3, facing: int) -> void:
	var p = Projectile.new()
	p.setup(owner_fighter, spec, origin, facing)
	p.stage_bounds = STAGE
	add_child(p)
	projectiles.append(p)


func _draw() -> void:
	# 背景占位：天空几层色带 + 一块地面，正式场景美术到位后替换
	draw_rect(Rect2(0, 0, 480, 60), Color("#2a0f1a"))
	draw_rect(Rect2(0, 60, 480, 40), Color("#4a1622"))
	draw_rect(Rect2(0, 100, 480, 30), Color("#7a2424"))
	draw_rect(Rect2(0, 130, 480, 20), Color("#b8402a"))
	draw_rect(Rect2(0, STAGE.position.y - 10, 480, 270), Color("#5a2418"))
	draw_rect(Rect2(0, STAGE.position.y - 10, 480, 3), Color("#8a3a22"))
	for z in [190, 220, 250]:
		draw_rect(Rect2(0, z, 480, 1), Color("#4a1c14"))
