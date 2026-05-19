# GameManager — 游戏主控
# 职责：游戏状态机、场景切换
extends Node

var current_state: int = 0               # GameState enum
var current_dungeon_id: String = ""      # 当前秘境ID
var current_wave: int = 0               # 当前波次
var player_build: Array[Dictionary] = [] # 进入战斗前的Build快照

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

# 切换游戏状态
func change_state(new_state: int) -> void:
	var old = current_state
	current_state = new_state
	EventBus.game_state_changed.emit(old, new_state)

# 开始秘境
func start_dungeon(dungeon_id: String, build: Array[Dictionary]) -> void:
	current_dungeon_id = dungeon_id
	player_build = build.duplicate(true)
	current_wave = 0
	change_state(Constants.GameState.BATTLE)
	EventBus.battle_started.emit(dungeon_id)

# 秘境结束
func end_dungeon(won: bool, rewards: Dictionary = {}) -> void:
	if won:
		EventBus.battle_won.emit(rewards)
	else:
		EventBus.battle_lost.emit()
	change_state(Constants.GameState.BOARD_VIEW)
	current_dungeon_id = ""
	player_build.clear()
