extends RefCounted
## 2.5D 坐标工具。
##
## 世界坐标 pos = Vector3(x, y, z)：
##   x = 左右，y = 离地高度（向上为正），z = 场地前后（越大越靠近镜头）。
## 判定盒 box 是字典：{"x": 中心x, "y": 底部高度, "z": 前后位置, "w": 宽, "h": 高}。

const DEPTH_TOLERANCE := 12.0


## 世界坐标转屏幕坐标：屏幕纵坐标 = z - y。
static func to_screen(pos: Vector3) -> Vector2:
	return Vector2(pos.x, pos.z - pos.y)


## 两个判定盒是否重叠。前后距离不超过 depth_tol 才算在同一条线上。
## 边缘刚好相接不算重叠。
static func boxes_overlap(a: Dictionary, b: Dictionary, depth_tol: float = DEPTH_TOLERANCE) -> bool:
	if absf(float(a["z"]) - float(b["z"])) > depth_tol:
		return false
	if absf(float(a["x"]) - float(b["x"])) * 2.0 >= float(a["w"]) + float(b["w"]):
		return false
	var a_top := float(a["y"]) + float(a["h"])
	var b_top := float(b["y"]) + float(b["h"])
	return float(a["y"]) < b_top and float(b["y"]) < a_top


## 把位置限制在场地内。bounds = Rect2(x最小, z最小, 宽, 深)。
static func clamp_to_stage(pos: Vector3, bounds: Rect2) -> Vector3:
	return Vector3(
		clampf(pos.x, bounds.position.x, bounds.end.x),
		maxf(pos.y, 0.0),
		clampf(pos.z, bounds.position.y, bounds.end.y)
	)
