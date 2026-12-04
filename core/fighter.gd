extends Node2D
## 所有角色共用的状态机。
##
## 外形先用方块代替；正式美术到位后，把 _draw() 换成按帧播放精灵图即可，逻辑不用动。
## 输入不在这里读：键盘或电脑每帧把 in_dir / in_pressed / in_defend 填好，再调用 tick()。

const World = preload("res://core/world_25d.gd")
const InputBuffer = preload("res://core/input_buffer.gd")
const FrameData = preload("res://core/frame_data.gd")

enum State { IDLE, WALK, RUN, JUMP, ATTACK, DEFEND, HURT, FALL, LIE, KO }

const GRAVITY := 0.35
const HURT_FRAMES := 12
const LIE_FRAMES := 40
const DEFEND_FRAMES := 12
const GUARD_DAMAGE_RATE := 0.1

signal spawn_projectile(owner_fighter, spec, origin, facing)

var data: Dictionary = {}
var display_name := ""
var team := 0
var team_color := Color.WHITE
var controls := ""  # 键盘前缀，例如 "p1_"；空字符串表示电脑控制
var stage_bounds := Rect2(16, 160, 448, 100)
var show_hitboxes := true  # F1 切换，调手感时看攻击框

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var facing := 1
var hp := 0.0
var mp := 0.0
var state: int = State.IDLE
var state_frame := 0
var frame := 0
var current_attack := ""
var queued_attack := ""
var hit_victims: Array = []
var buffer := InputBuffer.new()

# 每帧输入
var in_dir := Vector2.ZERO
var in_pressed: Array = []  # 这一帧刚按下的键：L R U Dn A J D
var in_defend := false


func setup(char_path: String, label: String, team_id: int, color: Color, control_prefix: String, start_pos: Vector3) -> void:
	data = FrameData.load_character(char_path)
	assert(not data.is_empty(), "角色数据加载失败: %s" % char_path)
	display_name = label
	team = team_id
	team_color = color
	controls = control_prefix
	pos = start_pos
	hp = float(data["hp"])
	mp = float(data["mp"])


func is_alive() -> bool:
	return state != State.KO


func can_be_hit() -> bool:
	return state != State.KO and state != State.LIE


func tick() -> void:
	frame += 1
	state_frame += 1
	mp = minf(mp + float(data.get("mp_regen", 0.5)), float(data["mp"]))
	for k in in_pressed:
		buffer.push(k, frame)

	match state:
		State.IDLE, State.WALK, State.RUN:
			_tick_ground()
		State.JUMP:
			_tick_jump()
		State.ATTACK:
			_tick_attack()
		State.DEFEND:
			_tick_defend()
		State.HURT:
			vel.x *= 0.8
			if state_frame >= HURT_FRAMES:
				_enter(State.IDLE)
		State.LIE:
			if state_frame >= LIE_FRAMES:
				_enter(State.IDLE)

	_apply_physics()


# ---------- 各状态 ----------

func _tick_ground() -> void:
	if _try_special():
		return
	if in_pressed.has("J"):
		vel.y = float(data["jump_power"])
		if state == State.RUN:
			vel.x = facing * float(data["run_speed"])
		else:
			vel.x = in_dir.x * float(data["walk_speed"])
		vel.z = in_dir.y * float(data["walk_depth_speed"]) * 0.6
		_enter(State.JUMP)
		return
	if in_pressed.has("A"):
		_start_attack("run_attack" if state == State.RUN else "punch1")
		return
	if in_pressed.has("D") and state != State.RUN:
		vel = Vector3.ZERO
		_enter(State.DEFEND)
		return

	if state == State.RUN:
		if in_dir.x * facing < 0:
			vel.x = 0.0
			_enter(State.IDLE)
		else:
			vel.x = facing * float(data["run_speed"])
			vel.z = in_dir.y * float(data["walk_depth_speed"])
		return

	for dir_key in ["R", "L"]:
		if in_pressed.has(dir_key) and buffer.double_tap(dir_key, frame):
			facing = 1 if dir_key == "R" else -1
			_enter(State.RUN)
			return

	if in_dir != Vector2.ZERO:
		if in_dir.x != 0.0:
			facing = 1 if in_dir.x > 0.0 else -1
		vel.x = in_dir.x * float(data["walk_speed"])
		vel.z = in_dir.y * float(data["walk_depth_speed"])
		if state != State.WALK:
			_enter(State.WALK)
	else:
		vel.x = 0.0
		vel.z = 0.0
		if state != State.IDLE:
			_enter(State.IDLE)


func _tick_jump() -> void:
	if in_pressed.has("A"):
		_start_attack("jump_attack", false)


func _tick_attack() -> void:
	var atk: Dictionary = current_attack_data()
	if in_pressed.has("A") and atk.has("next"):
		queued_attack = atk["next"]
	if atk.has("projectile") and state_frame == int(atk["startup"]):
		spawn_projectile.emit(self, atk["projectile"], pos, facing)
	if pos.y <= 0.0:
		vel.x *= 0.8
		vel.z = 0.0
	if state_frame >= FrameData.total_frames(atk):
		if queued_attack != "":
			_start_attack(queued_attack)
		elif pos.y > 0.0:
			_enter(State.JUMP)
		else:
			_enter(State.IDLE)


func _tick_defend() -> void:
	if _try_special():
		return
	if state_frame >= DEFEND_FRAMES and not in_defend:
		_enter(State.IDLE)


func _try_special() -> bool:
	for sp in data.get("specials", []):
		var seq: Array = []
		for k in sp["command"]:
			seq.append(_to_absolute(k))
		if buffer.matches(seq, frame):
			var atk: Dictionary = data["attacks"][sp["attack"]]
			var cost := float(atk.get("mp", 0))
			if mp >= cost:
				mp -= cost
				buffer.clear()
				_start_attack(sp["attack"])
				return true
	return false


## 出招表里的 F（前）/ B（后）按当前朝向换成 R 或 L。
func _to_absolute(k: String) -> String:
	if k == "F":
		return "R" if facing == 1 else "L"
	if k == "B":
		return "L" if facing == 1 else "R"
	return k


func _start_attack(attack_name: String, stop: bool = true) -> void:
	current_attack = attack_name
	queued_attack = ""
	hit_victims = []
	if stop and attack_name != "run_attack":
		vel.x = 0.0
	vel.z = 0.0
	_enter(State.ATTACK)


func _enter(new_state: int) -> void:
	state = new_state
	state_frame = 0


func _apply_physics() -> void:
	pos += vel
	if pos.y > 0.0 or vel.y > 0.0:
		vel.y -= GRAVITY
	if pos.y <= 0.0:
		pos.y = 0.0
		if vel.y < 0.0:
			vel.y = 0.0
			_on_land()
	pos = World.clamp_to_stage(pos, stage_bounds)


func _on_land() -> void:
	match state:
		State.JUMP:
			vel = Vector3.ZERO
			_enter(State.IDLE)
		State.ATTACK:
			if current_attack == "jump_attack":
				vel = Vector3.ZERO
				_enter(State.IDLE)
		State.FALL:
			vel = Vector3.ZERO
			_enter(State.KO if hp <= 0.0 else State.LIE)


# ---------- 判定 ----------

func current_attack_data() -> Dictionary:
	return data["attacks"].get(current_attack, {})


func is_attack_active() -> bool:
	if state != State.ATTACK:
		return false
	var atk := current_attack_data()
	var hb: Dictionary = atk["hitbox"]
	if float(hb["w"]) <= 0.0:
		return false
	var start := int(atk["startup"])
	return state_frame > start and state_frame <= start + int(atk["active"])


func attack_box() -> Dictionary:
	var hb: Dictionary = current_attack_data()["hitbox"]
	return {
		"x": pos.x + facing * float(hb["x"]),
		"y": pos.y + float(hb["y"]) - float(hb["h"]) / 2.0,
		"z": pos.z,
		"w": float(hb["w"]),
		"h": float(hb["h"]),
	}


func hurt_box() -> Dictionary:
	var body: Dictionary = data["body"]
	var h := float(body["h"])
	if state == State.FALL:
		h *= 0.6
	return {"x": pos.x, "y": pos.y, "z": pos.z, "w": float(body["w"]), "h": h}


## 被打中。spec 里有 damage、knockback [横向, 向上]、launch（是否打飞）。
## 返回 "guard"（防住了）或 "hit"。
func take_hit(attacker_x: float, spec: Dictionary) -> String:
	var push_dir := 1 if attacker_x < pos.x else -1
	var dmg := float(spec.get("damage", 0))
	var kb: Array = spec.get("knockback", [0.0, 0.0])

	if state == State.DEFEND and facing == -push_dir:
		hp = maxf(hp - dmg * GUARD_DAMAGE_RATE, 0.0)
		vel.x = push_dir * 1.0
		return "guard"

	hp = maxf(hp - dmg, 0.0)
	current_attack = ""
	if hp <= 0.0 or bool(spec.get("launch", false)) or pos.y > 0.0:
		vel = Vector3(push_dir * float(kb[0]), maxf(float(kb[1]), 2.5), 0.0)
		_enter(State.FALL)
	else:
		vel = Vector3(push_dir * float(kb[0]), 0.0, 0.0)
		facing = -push_dir
		_enter(State.HURT)
	return "hit"


# ---------- 画面 ----------

func refresh() -> void:
	position = World.to_screen(pos)
	z_index = int(pos.z)
	queue_redraw()


func _draw() -> void:
	var body: Dictionary = data["body"]
	var w := float(body["w"])
	var h := float(body["h"])

	# 影子画在地面上：节点在 (x, z - y)，地面在本地坐标 +y 处
	draw_set_transform(Vector2(0, pos.y), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var col := team_color
	if state == State.HURT:
		col = col.lightened(0.5)

	if state == State.LIE or state == State.KO:
		var lie_rect := Rect2(-h / 2.0, -10.0, h, 10.0)
		draw_rect(lie_rect, col.darkened(0.3 if state == State.LIE else 0.6))
		draw_rect(lie_rect, Color.BLACK, false, 1.0)
		return

	var rect := Rect2(-w / 2.0, -h, w, h)
	draw_rect(rect, col)
	draw_rect(rect, Color.BLACK, false, 1.0)
	# 眼睛表示朝向
	draw_rect(Rect2(facing * 6.0 - 2.0, -h + 8.0, 4.0, 4.0), Color.WHITE)

	if state == State.DEFEND:
		var shield_x := w / 2.0 if facing == 1 else -w / 2.0 - 4.0
		draw_rect(Rect2(shield_x, -h + 6.0, 4.0, h - 12.0), Color("#8fd0ff"))

	if show_hitboxes and is_attack_active():
		var hb: Dictionary = current_attack_data()["hitbox"]
		var hw := float(hb["w"])
		var hh := float(hb["h"])
		draw_rect(Rect2(facing * float(hb["x"]) - hw / 2.0, -(float(hb["y"]) + hh / 2.0), hw, hh), Color(1, 0.2, 0.2, 0.5))

	draw_string(ThemeDB.fallback_font, Vector2(-20.0, -h - 4.0), display_name, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 8, Color.WHITE)
