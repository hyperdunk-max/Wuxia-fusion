# main.gd — 启动引导（全部 manager 已是 Autoload 单例）
extends Node

func _ready():
	# 界面注册（MainBoardScreen._ready 已负责加载数据）
	var board_screen = get_node("MainBoardScreen")
	UIManager.register_screen(UIManager.Screen.MAIN_BOARD, board_screen)

	var battle_overlay = get_node("BattleOverlay")
	UIManager.register_screen(UIManager.Screen.BATTLE, battle_overlay)

	# BattleManager 注入 RealmSystem（二者都是 Autoload，但仍需关联 Board 引用）
	BattleManager.set_realm(RealmSystem)

	print("启动完成")
