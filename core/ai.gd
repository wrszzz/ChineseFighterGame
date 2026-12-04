extends RefCounted
## 最简单的电脑对手：走向最近的敌人，对齐前后位置后出拳，偶尔防御，远距离放气功弹。
## 只负责填输入，不直接改角色状态（朝向除外）。

const ALIGN_Z := 6.0
const PUNCH_RANGE := 26.0
const BALL_RANGE := 120.0


static func think(me, everyone: Array, rng: RandomNumberGenerator) -> void:
	me.in_dir = Vector2.ZERO
	me.in_pressed = []
	me.in_defend = false
	if not me.is_alive():
		return

	var target = null
	var best := INF
	for o in everyone:
		if o == me or o.team == me.team or not o.is_alive():
			continue
		var d: float = me.pos.distance_to(o.pos)
		if d < best:
			best = d
			target = o
	if target == null:
		return

	var dx: float = target.pos.x - me.pos.x
	var dz: float = target.pos.z - me.pos.z
	var toward := "R" if dx > 0.0 else "L"

	if absf(dz) > ALIGN_Z:
		me.in_dir.y = signf(dz)
	if absf(dx) > PUNCH_RANGE:
		me.in_dir.x = signf(dx)

	var aligned := absf(dz) <= ALIGN_Z + 2.0
	if aligned and absf(dx) <= PUNCH_RANGE:
		me.facing = 1 if dx > 0.0 else -1
		var roll := rng.randf()
		if roll < 0.12:
			me.in_pressed.append("A")
		elif roll < 0.14:
			me.in_pressed.append("D")
	elif aligned and absf(dx) >= BALL_RANGE and me.mp >= 75.0 and rng.randf() < 0.02:
		me.facing = 1 if dx > 0.0 else -1
		me.in_pressed.append_array(["D", toward, "A"])
