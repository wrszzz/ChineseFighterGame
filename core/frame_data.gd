extends RefCounted
## 读取并检查角色帧数据（data/characters/*.json）。
## 加新角色只需要写一份 JSON，不用改代码。

const REQUIRED_TOP := ["name", "hp", "mp", "walk_speed", "walk_depth_speed", "run_speed", "jump_power", "body", "attacks"]
const REQUIRED_ATTACK := ["startup", "active", "recovery", "damage", "knockback", "hitbox"]


static func load_character(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("打不开角色文件: %s" % path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("角色文件不是有效的 JSON 对象: %s" % path)
		return {}
	var errors := validate(parsed)
	for e in errors:
		push_error("%s: %s" % [path, e])
	return parsed if errors.is_empty() else {}


## 返回错误列表，空列表表示数据没问题。
static func validate(data: Dictionary) -> Array:
	var errors: Array = []
	for key in REQUIRED_TOP:
		if not data.has(key):
			errors.append("缺少字段 %s" % key)
	if not data.has("attacks") or typeof(data["attacks"]) != TYPE_DICTIONARY:
		return errors
	var attacks: Dictionary = data["attacks"]
	for atk_name in attacks:
		var atk = attacks[atk_name]
		if typeof(atk) != TYPE_DICTIONARY:
			errors.append("招式 %s 不是对象" % atk_name)
			continue
		for key in REQUIRED_ATTACK:
			if not atk.has(key):
				errors.append("招式 %s 缺少字段 %s" % [atk_name, key])
		if atk.has("next") and not attacks.has(atk["next"]):
			errors.append("招式 %s 的 next 指向不存在的招式 %s" % [atk_name, atk["next"]])
		if atk.has("startup") and atk.has("active") and atk.has("recovery"):
			if int(atk["startup"]) < 1 or int(atk["active"]) < 1 or int(atk["recovery"]) < 0:
				errors.append("招式 %s 的帧数不合理" % atk_name)
	for sp in data.get("specials", []):
		if not sp.has("command") or not sp.has("attack"):
			errors.append("特殊技缺少 command 或 attack")
		elif not attacks.has(sp["attack"]):
			errors.append("特殊技指向不存在的招式 %s" % sp["attack"])
	return errors


static func total_frames(atk: Dictionary) -> int:
	return int(atk["startup"]) + int(atk["active"]) + int(atk["recovery"])
