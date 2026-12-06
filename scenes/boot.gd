extends Node
## boot.gd —— iOS 外壳启动器（Godot 4.7.2）
##
## 为什么这么设计：ipa 里不塞 7.5 GB 的游戏数据。
## 手机装好后用 Finder「文件共享」把原版 pck 拷进本 App 的 Documents，
## 启动时挂进 Godot 虚拟文件系统，再把 pck 里的 autoload 手动补起来，最后切主场景。
##
## 顺便把全回想解锁档写进 user://gallery.json —— 就是原版 1-install.bat 干的那件事，
## 只是 iOS 上没有 %APPDATA%，让游戏自己写最稳。

const MARKER        := "user://.gallery_mod_version"
const MOD_VERSION   := "1"
const DEFAULT_PCK   := "user://game.pck"
const SCENE_HINT    := "user://main_scene.txt"   ## 手动指定主场景时写这里

## 读不到 project.binary 时的兜底猜测（按命中率排）
const SCENE_FALLBACK := [
	"res://scenes/main.tscn",
	"res://main.tscn",
	"res://scenes/title.tscn",
	"res://scenes/game.tscn",
	"res://title.tscn",
]

func _ready() -> void:
	_inject_gallery()

	var pck := _find_pck()
	if pck == "":
		_fail("没找到游戏数据。\n\n用 Finder（Windows 用 iTunes/爱思）\n"
			+ "「文件共享」把 Alien Tenant Wants Horny Energy.pck\n"
			+ "拷进本 App 的 Documents，改名 game.pck，然后重开。")
		return

	if not ProjectSettings.load_resource_pack(pck, true):
		_fail("挂载失败：%s\n\n多半是 Godot 版本不一致，\n这个 pck 需要 4.7.2 的导出模板。" % pck)
		return
	print("boot: 已挂载 ", pck)

	var cfg := _load_pack_settings()
	_start_autoloads(cfg)

	var main_scene := _pick_main_scene(cfg)
	if main_scene == "":
		_fail("挂载成功，但找不到主场景。\n\n"
			+ "在「文件」App 里新建一个文本文件\nmain_scene.txt，写一行：\n"
			+ "res://你看到的场景路径.tscn\n然后再开一次。")
		return

	print("boot: 进入 ", main_scene)
	var err := get_tree().change_scene_to_file(main_scene)
	if err != OK:
		_fail("主场景打不开：%s（错误 %d）" % [main_scene, err])

## ---------------------------------------------------------------- 解锁档

func _inject_gallery() -> void:
	var src := FileAccess.open("res://mod/gallery.json", FileAccess.READ)
	if src == null:
		push_warning("boot: 包里没有 mod/gallery.json")
		return
	var blob := src.get_buffer(src.get_length())
	src.close()

	if FileAccess.file_exists(MARKER):
		var m := FileAccess.open(MARKER, FileAccess.READ)
		if m != null:
			var done := m.get_as_text().strip_edges() == MOD_VERSION
			m.close()
			if done:
				return

	var dst := FileAccess.open("user://gallery.json", FileAccess.WRITE)
	if dst == null:
		push_error("boot: 写不了 user://gallery.json")
		return
	dst.store_buffer(blob)
	dst.close()

	var mv := FileAccess.open(MARKER, FileAccess.WRITE)
	if mv != null:
		mv.store_string(MOD_VERSION)
		mv.close()
	print("boot: 全回想档 -> user://gallery.json (", blob.size(), " bytes)")

## ---------------------------------------------------------------- 找 pck

func _find_pck() -> String:
	if FileAccess.file_exists(DEFAULT_PCK):
		return DEFAULT_PCK
	var dir := DirAccess.open("user://")
	if dir == null:
		return ""
	for f in dir.get_files():
		if f.to_lower().ends_with(".pck"):
			print("boot: 找到 ", f)
			return "user://" + f
	return ""

## ------------------------------------------------- 读 pck 里的工程设置

func _load_pack_settings() -> ConfigFile:
	var cfg := ConfigFile.new()
	# 导出后的工程设置以二进制 ConfigFile 形式存在 pck 内的 res://project.binary
	for p in ["res://project.binary", "res://project.godot"]:
		if not FileAccess.file_exists(p):
			continue
		if cfg.load(p) == OK:
			print("boot: 读到工程设置 ", p)
			return cfg
	push_warning("boot: 读不到 project.binary，autoload 需要兜底")
	return null

## ------------------------------------------ 把 pck 声明的 autoload 补起来

## 注意：load_resource_pack 只挂了资源，不会重建 ProjectSettings 的 autoload 表，
## 所以这里手动实例化并挂到 /root，行为等价于引擎自己的做法。
func _start_autoloads(cfg: ConfigFile) -> void:
	if cfg == null or not cfg.has_section("autoload"):
		return
	for key in cfg.get_section_keys("autoload"):
		if get_node_or_null("/root/" + key) != null:
			continue
		var path := str(cfg.get_value("autoload", key, "")).trim_prefix("*")
		if path == "":
			continue
		var inst: Node = null
		if path.ends_with(".tscn") or path.ends_with(".scn"):
			var ps := load(path)
			if ps is PackedScene:
				inst = (ps as PackedScene).instantiate()
		else:
			var s := load(path)
			if s is GDScript:
				inst = (s as GDScript).new()
		if inst == null:
			push_warning("boot: autoload 未加载 " + key + " <- " + path)
			continue
		inst.name = key
		get_tree().root.add_child.call_deferred(inst)
		print("boot: autoload ", key, " <- ", path)

## ---------------------------------------------------------------- 主场景

func _pick_main_scene(cfg: ConfigFile) -> String:
	if FileAccess.file_exists(SCENE_HINT):
		var h := FileAccess.open(SCENE_HINT, FileAccess.READ)
		if h != null:
			var t := h.get_as_text().strip_edges()
			h.close()
			if t != "" and ResourceLoader.exists(t):
				print("boot: 用 main_scene.txt 指定的 ", t)
				return t

	if cfg != null:
		var s := str(cfg.get_value("application", "run/main_scene", "")).trim_prefix("*")
		if s != "" and ResourceLoader.exists(s):
			return s

	for s in SCENE_FALLBACK:
		if ResourceLoader.exists(s):
			print("boot: 兜底命中 ", s)
			return s

	return ""

## ---------------------------------------------------------------- 报错界面

func _fail(msg: String) -> void:
	push_error("boot: " + msg)
	var layer := CanvasLayer.new()
	var label := Label.new()
	label.text = msg
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 26)
	label.position = Vector2(40, 90)
	label.size = Vector2(maxf(320.0, float(DisplayServer.window_get_size().x) - 80.0), 0.0)
	layer.add_child(label)
	get_tree().root.add_child.call_deferred(layer)
