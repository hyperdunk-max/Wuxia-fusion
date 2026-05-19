# UIManager — 统一界面管理
# 职责：屏幕切换、弹窗堆栈、全局UI状态
extends Node

enum Screen { MAIN_BOARD, BATTLE, SECT, TOME, SETTINGS }

var current_screen: int = Screen.MAIN_BOARD
var screen_stack: Array[int] = []
var _screen_nodes: Dictionary = {}  # Screen enum -> Node

# 便捷引用
var main_board = null
var battle_overlay = null

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

# 注册屏幕节点
func register_screen(screen: int, node: Node) -> void:
	_screen_nodes[screen] = node
	match screen:
		Screen.MAIN_BOARD:  main_board = node
		Screen.BATTLE:      battle_overlay = node

# 显示屏幕（覆盖当前）
func show_screen(screen: int) -> void:
	_hide_all()
	screen_stack.append(current_screen)
	current_screen = screen
	if _screen_nodes.has(screen):
		_screen_nodes[screen].visible = true

# 返回上一个屏幕
func go_back() -> void:
	if screen_stack.is_empty():
		return
	var prev = screen_stack.pop_back()
	_hide_all()
	current_screen = prev
	if _screen_nodes.has(prev):
		_screen_nodes[prev].visible = true

# 在当前屏幕上叠加弹窗
func show_overlay(node: Node) -> void:
	if node.get_parent() == null:
		get_tree().root.add_child(node)

# 隐藏弹窗
func hide_overlay(node: Node) -> void:
	if node.get_parent():
		node.get_parent().remove_child(node)

# 进入战斗（特殊处理：战斗覆盖在主界面上）
func enter_battle() -> void:
	if battle_overlay:
		battle_overlay.visible = true
		current_screen = Screen.BATTLE

# 退出战斗
func exit_battle() -> void:
	if battle_overlay:
		battle_overlay.visible = false
	current_screen = Screen.MAIN_BOARD

func _hide_all() -> void:
	for node in _screen_nodes.values():
		node.visible = false
