extends RefCounted
## 输入缓冲：记录最近按下的键，用来识别 D→A 这类组合招，以及双击方向键跑步。
##
## 记录的是"绝对"按键：L 左、R 右、U 上、Dn 下、A 攻击、J 跳、D 防御。
## 出招表里的"前/后"由角色按当前朝向换算成 L 或 R 再来匹配。

const WINDOW := 20  # 组合招要在多少帧内按完

var _entries: Array = []  # 每项 {"k": 按键, "t": 第几帧}


func push(token: String, frame: int) -> void:
	_entries.append({"k": token, "t": frame})
	_prune(frame)


func clear() -> void:
	_entries.clear()


func size() -> int:
	return _entries.size()


func _prune(frame: int) -> void:
	while _entries.size() > 0 and frame - int(_entries[0]["t"]) > WINDOW:
		_entries.pop_front()


## seq 的按键要在窗口内按顺序出现（中间夹杂别的键也可以），
## 并且最后一个键必须是这一帧刚按下的。
func matches(seq: Array, frame: int) -> bool:
	_prune(frame)
	if seq.is_empty() or _entries.is_empty():
		return false
	var last: Dictionary = _entries[-1]
	if int(last["t"]) != frame or last["k"] != seq[-1]:
		return false
	var i := seq.size() - 2
	var j := _entries.size() - 2
	while i >= 0 and j >= 0:
		if _entries[j]["k"] == seq[i]:
			i -= 1
		j -= 1
	return i < 0


## 这一帧刚按下 token，且上一个按键也是 token，两次间隔不超过 window 帧。
func double_tap(token: String, frame: int, window: int = 12) -> bool:
	var n := _entries.size()
	if n < 2:
		return false
	var last: Dictionary = _entries[n - 1]
	var prev: Dictionary = _entries[n - 2]
	return (
		int(last["t"]) == frame
		and last["k"] == token
		and prev["k"] == token
		and int(last["t"]) - int(prev["t"]) <= window
	)
