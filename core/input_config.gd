extends Node
## 键位设置。启动时写入 InputMap，以后可以改成从设置文件读取。
## P2 同时绑定小键盘和 , . /，方便没有小键盘的 Mac 笔记本。

const BINDINGS := {
	"p1_": {
		"up": [KEY_W], "down": [KEY_S], "left": [KEY_A], "right": [KEY_D],
		"attack": [KEY_J], "jump": [KEY_K], "defend": [KEY_L],
	},
	"p2_": {
		"up": [KEY_UP], "down": [KEY_DOWN], "left": [KEY_LEFT], "right": [KEY_RIGHT],
		"attack": [KEY_KP_1, KEY_COMMA], "jump": [KEY_KP_2, KEY_PERIOD], "defend": [KEY_KP_3, KEY_SLASH],
	},
}

const SYSTEM := {
	"toggle_p2_ai": [KEY_TAB],
	"restart": [KEY_F5],
	"toggle_hitboxes": [KEY_F1],
}


func _ready() -> void:
	for prefix in BINDINGS:
		for action in BINDINGS[prefix]:
			_bind(prefix + action, BINDINGS[prefix][action])
	for action in SYSTEM:
		_bind(action, SYSTEM[action])


func _bind(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
