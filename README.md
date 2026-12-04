# Chinese Fighter Game

以中国经典儿童影视和名著为题材的 2.5D 多人乱斗游戏，玩法参考《小朋友齐打交》：自由走位、最多 8 人混战、组队、捡道具、按键组合出招。

当前阶段：**方块人原型**（见 [REQ-001](docs/requirements/REQ-001-prototype.md)、[DES-001](docs/design/DES-001-tech-path.md)）。

## 环境要求
- [Godot 4.3](https://godotengine.org/download/archive/4.3-stable/)（标准版，不需要 .NET 版）
- VS Code + godot-tools 扩展（可选，打开项目时会提示安装）

## 运行

### Windows（PowerShell）
```powershell
# 用 Godot 编辑器打开：在项目管理器里导入本文件夹的 project.godot，按 F5 运行
# 或者命令行直接运行（把路径换成你的 Godot 程序位置）：
& "C:\Tools\Godot_v4.3-stable_win64.exe" --path .
```

### Mac（zsh）
```zsh
# 用 Godot 编辑器打开：导入本文件夹的 project.godot，按 Cmd+B 运行
# 或者命令行直接运行：
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

## 操作

| | P1 | P2（按 Tab 切换键盘/电脑） |
| --- | --- | --- |
| 移动 | W A S D | 方向键 |
| 攻击 A | J | 小键盘 1 或 , |
| 跳 J | K | 小键盘 2 或 . |
| 防御 D | L | 小键盘 3 或 / |

- 双击方向键：跑步
- 防御 → 前 → 攻击（D→A）：气功弹，消耗 75 MP
- F1 显示/隐藏攻击框，F5 重新开始

## 测试

### Windows（PowerShell）
```powershell
& "C:\Tools\Godot_v4.3-stable_win64_console.exe" --headless --script res://tests/run_tests.gd
```

### Mac（zsh）
```zsh
/Applications/Godot.app/Contents/MacOS/Godot --headless --script res://tests/run_tests.gd
```

全部通过会打印 `ALL TESTS PASSED`。GitHub Actions 每次 push 都会在 Linux 和 Windows 上自动跑一遍。

## 目录
```
core/        通用逻辑：坐标判定、输入缓冲、帧数据、角色状态机、飞行道具、电脑 AI、键位
data/        角色帧数据 JSON（加新角色只需要加一份 JSON）
scenes/      主场景和状态栏
tests/       自动测试
docs/        需求、技术方案、复盘
```

## 美术与授权
- 美术规格见设计文档（精灵图 80×80、480×270 内部分辨率、16 色调色板）。
- 葫芦娃形象和西游记动画形象需取得版权方授权后才能使用；授权到位前使用占位或按原著重新设计的造型。

## 发布
合并到 main 后打 tag（`vX.Y.Z`）并更新 CHANGELOG.md。导出设置 `export_presets.cfg` 不提交。
