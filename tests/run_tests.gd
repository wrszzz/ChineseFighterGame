extends SceneTree
## 无界面自动测试。运行：
##   godot --headless --script res://tests/run_tests.gd
## 全部通过时打印 ALL TESTS PASSED 并以 0 退出；有失败则以 1 退出。

const World = preload("res://core/world_25d.gd")
const InputBuffer = preload("res://core/input_buffer.gd")
const FrameData = preload("res://core/frame_data.gd")
const Fighter = preload("res://core/fighter.gd")

const CHAR_PATH := "res://data/characters/test_fighter.json"

var passed := 0
var failed := 0


func _init() -> void:
	_test_world()
	_test_input_buffer()
	_test_frame_data()
	_test_fighter()
	_test_scripts_load()
	_test_ai()
	print("passed %d, failed %d" % [passed, failed])
	if failed == 0:
		print("ALL TESTS PASSED")
	quit(0 if failed == 0 else 1)


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: " + msg)


func _box(x: float, y: float, z: float, w: float, h: float) -> Dictionary:
	return {"x": x, "y": y, "z": z, "w": w, "h": h}


func _test_world() -> void:
	check(World.to_screen(Vector3(10, 5, 100)) == Vector2(10, 95), "to_screen: 屏幕纵坐标 = z - y")
	check(World.to_screen(Vector3(0, 0, 0)) == Vector2.ZERO, "to_screen: 原点")

	var a := _box(100, 0, 200, 20, 40)
	check(World.boxes_overlap(a, _box(110, 10, 200, 20, 40)), "overlap: 同一深度重叠")
	check(World.boxes_overlap(a, _box(110, 10, 212, 20, 40)), "overlap: 深度差刚好 12 仍算打中")
	check(not World.boxes_overlap(a, _box(110, 10, 213, 20, 40)), "overlap: 深度差 13 打不中")
	check(not World.boxes_overlap(a, _box(120, 0, 200, 20, 40)), "overlap: 左右边缘刚好相接不算")
	check(not World.boxes_overlap(a, _box(100, 40, 200, 20, 40)), "overlap: 上下边缘刚好相接不算")
	check(not World.boxes_overlap(a, _box(100, 60, 200, 20, 40)), "overlap: 对方跳在头顶上方")

	var bounds := Rect2(16, 160, 448, 100)
	check(World.clamp_to_stage(Vector3(0, 5, 100), bounds) == Vector3(16, 5, 160), "clamp: 拉回左上边界")
	check(World.clamp_to_stage(Vector3(999, -3, 999), bounds) == Vector3(464, 0, 260), "clamp: 拉回右下边界，高度不小于 0")
	check(World.clamp_to_stage(Vector3(200, 0, 200), bounds) == Vector3(200, 0, 200), "clamp: 场内不变")


func _test_input_buffer() -> void:
	var b := InputBuffer.new()
	b.push("D", 1)
	b.push("R", 2)
	b.push("A", 3)
	check(b.matches(["D", "R", "A"], 3), "buffer: D→A 按顺序按完")
	check(not b.matches(["D", "R", "A"], 4), "buffer: 下一帧没有新按键，不应重复触发")

	b = InputBuffer.new()
	b.push("R", 1)
	b.push("D", 2)
	b.push("A", 3)
	check(not b.matches(["D", "R", "A"], 3), "buffer: 顺序错误不触发")

	b = InputBuffer.new()
	b.push("D", 1)
	b.push("U", 2)
	b.push("R", 3)
	b.push("A", 4)
	check(b.matches(["D", "R", "A"], 4), "buffer: 中间夹杂别的键也可以")

	b = InputBuffer.new()
	b.push("D", 1)
	b.push("R", 30)
	b.push("A", 31)
	check(not b.matches(["D", "R", "A"], 31), "buffer: 超过窗口时间不触发")

	b = InputBuffer.new()
	b.push("D", 1)
	b.push("R", 2)
	b.push("A", 1 + InputBuffer.WINDOW)
	check(b.matches(["D", "R", "A"], 1 + InputBuffer.WINDOW), "buffer: 刚好在窗口边界内仍触发")

	check(not InputBuffer.new().matches(["A"], 1), "buffer: 空缓冲不触发")
	b = InputBuffer.new()
	b.push("A", 1)
	check(not b.matches([], 1), "buffer: 空招式不触发")

	b = InputBuffer.new()
	b.push("R", 1)
	b.push("R", 10)
	check(b.double_tap("R", 10), "buffer: 12 帧内双击跑步")
	b = InputBuffer.new()
	b.push("R", 1)
	b.push("R", 20)
	check(not b.double_tap("R", 20), "buffer: 间隔太长不算双击")
	b = InputBuffer.new()
	b.push("L", 1)
	b.push("R", 5)
	check(not b.double_tap("R", 5), "buffer: 左右各按一次不算双击")


func _test_frame_data() -> void:
	var data := FrameData.load_character(CHAR_PATH)
	check(not data.is_empty(), "frame_data: 测试角色能读取")
	check(FrameData.validate(data).is_empty(), "frame_data: 测试角色数据无错误")
	check(FrameData.total_frames(data["attacks"]["punch1"]) == 13, "frame_data: punch1 总帧数 3+3+7")

	var broken := {"name": "坏数据", "attacks": {"x": {"startup": 0, "active": 1, "recovery": 1, "damage": 1, "knockback": [0, 0], "hitbox": {}, "next": "nope"}}}
	var errors := FrameData.validate(broken)
	check(errors.size() >= 3, "frame_data: 能发现缺字段、错误的 next、不合理的帧数")


func _new_fighter(x: float, team: int) -> Node2D:
	var f = Fighter.new()
	f.setup(CHAR_PATH, "T", team, Color.WHITE, "", Vector3(x, 0, 200))
	return f


func _step(f, pressed: Array = [], dir := Vector2.ZERO, defend := false) -> void:
	f.in_pressed = pressed
	f.in_dir = dir
	f.in_defend = defend
	f.tick()


func _test_fighter() -> void:
	var f = _new_fighter(100, 0)
	_step(f, ["D"])
	_step(f, ["R"])
	_step(f, ["A"])
	check(f.state == Fighter.State.ATTACK and f.current_attack == "energy_ball", "fighter: D→A 放出气功弹")
	check(f.mp < 500.0 - 70.0, "fighter: 气功弹消耗 MP")
	f.free()

	f = _new_fighter(100, 0)
	f.mp = 10.0
	_step(f, ["D"])
	_step(f, ["R"])
	_step(f, ["A"])
	check(f.current_attack != "energy_ball", "fighter: MP 不够时放不出气功弹")
	f.free()

	var v = _new_fighter(120, 1)
	v.facing = -1
	_step(v, ["D"], Vector2.ZERO, true)
	var result: String = v.take_hit(100.0, {"damage": 100, "knockback": [1.0, 0.0]})
	check(result == "guard" and is_equal_approx(v.hp, 490.0), "fighter: 面向攻击者防御只受 10% 伤害")
	v.free()

	v = _new_fighter(120, 1)
	v.facing = 1
	_step(v, ["D"], Vector2.ZERO, true)
	result = v.take_hit(100.0, {"damage": 100, "knockback": [1.0, 0.0]})
	check(result == "hit" and is_equal_approx(v.hp, 400.0), "fighter: 背对攻击者防御无效")
	v.free()

	v = _new_fighter(120, 1)
	v.take_hit(100.0, {"damage": 35, "knockback": [3.0, 3.5], "launch": true})
	check(v.state == Fighter.State.FALL and v.vel.x > 0.0, "fighter: 第三击把人往后打飞")
	for i in 120:
		_step(v)
	check(v.state == Fighter.State.LIE or v.state == Fighter.State.IDLE, "fighter: 落地后倒地再起身")
	check(v.pos.y == 0.0, "fighter: 落地后高度为 0")
	v.free()

	v = _new_fighter(120, 1)
	v.take_hit(100.0, {"damage": 9999, "knockback": [1.0, 0.0]})
	for i in 120:
		_step(v)
	check(v.hp == 0.0 and v.state == Fighter.State.KO, "fighter: HP 归零后倒下不再起来")
	check(not v.can_be_hit(), "fighter: 倒下后不能再被打")
	v.free()

	f = _new_fighter(100, 0)
	_step(f, ["A"])
	var landed_combo := false
	for i in 40:
		_step(f, ["A"] if i % 4 == 0 else [])
		if f.current_attack == "punch3":
			landed_combo = true
	check(landed_combo, "fighter: 连按攻击能打出三连击")
	f.free()


## 没有被其他测试覆盖的脚本，至少保证能编译。
func _test_scripts_load() -> void:
	for path in [
		"res://core/ai.gd", "res://core/projectile.gd", "res://core/input_config.gd",
		"res://scenes/main.gd", "res://scenes/hud.gd",
	]:
		var s = load(path)
		check(s != null and s.can_instantiate(), "脚本能编译: " + path)
	check(load("res://scenes/main.tscn") != null, "主场景能加载")


func _test_ai() -> void:
	var AI = load("res://core/ai.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1

	var me = _new_fighter(100, 0)
	var foe = _new_fighter(300, 1)
	foe.pos.z = 240.0
	AI.think(me, [me, foe], rng)
	check(me.in_dir.x > 0.0 and me.in_dir.y > 0.0, "ai: 走向远处的敌人（右、下）")

	foe.pos = Vector3(80, 0, 200)
	var attacked := false
	for i in 100:
		AI.think(me, [me, foe], rng)
		if me.in_pressed.has("A"):
			attacked = true
	check(attacked and me.facing == -1, "ai: 贴身时转向敌人并出拳")

	foe.hp = 0.0
	foe.take_hit(0.0, {"damage": 1, "knockback": [0.0, 0.0]})
	for i in 120:
		_step(foe)
	AI.think(me, [me, foe], rng)
	check(me.in_dir == Vector2.ZERO and me.in_pressed.is_empty(), "ai: 没有活着的敌人就待着不动")
	me.free()
	foe.free()
