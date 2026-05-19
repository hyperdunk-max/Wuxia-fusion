# BattleManager — 回合制战斗管理器（Autoload 单例）
# 每 ACTION_INTERVAL 秒从 BattleController 取出一个动作执行
extends Node

const BC = preload("res://scripts/combat/battle_controller.gd")

var battle: BattleController = null
var active: bool = false
var action_timer: float = 0.0
const ACTION_INTERVAL: float = 0.6   # 每个动作间隔（秒），控制播放速度
const MAX_ACTIONS_PER_FRAME: int = 2

var _realm = null

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func set_realm(realm_sys) -> void: _realm = realm_sys

# ============================================================
func start_battle(build: Array, dungeon_id: String = "test_cave_01") -> void:
	if active: return

	battle = BC.new(DataManager, EventBus)
	battle.log_enabled = true

	if not battle.init_battle(build, dungeon_id):
		EventBus.battle_lost.emit(); return

	active = true
	action_timer = 0.0
	set_process(true)

	battle.start_next_wave()
	EventBus.battle_started.emit(dungeon_id)

func get_status() -> Dictionary:
	if battle == null: return {"state": -1, "wave": 0, "total_waves": 0, "player_hp": 0, "player_max_hp": 0, "enemies_alive": 0, "enemies_total": 0, "round": 0, "active": false}
	var s = battle.get_status(); s["active"] = active; return s

func get_battle_log() -> Array:
	return battle.battle_log if battle else []

func is_active() -> bool: return active

# ============================================================
func _process(delta):
	if not active or battle == null:
		set_process(false); return

	action_timer += delta

	for _step in range(MAX_ACTIONS_PER_FRAME):
		if action_timer < ACTION_INTERVAL: break
		action_timer -= ACTION_INTERVAL
		_step_action()

func _step_action():
	if battle == null: return

	# 先检查抉择点
	if battle.needs_choice():
		EventBus.choice_presented.emit([])
		battle.skip_choice()
		battle.start_next_wave()
		EventBus.wave_started.emit(battle.current_wave_index, battle.total_waves)
		return

	# 执行下一个动作
	var result = battle.execute_next_action()
	if not result.done: return

	# HP 变化
	EventBus.player_hp_changed.emit(battle.player.current_hp, battle.player.max_hp)

	# 波次清除
	if result.wave_cleared:
		return  # choices 会在下一帧处理

	# 战斗结束
	if result.battle_ended:
		var won = result.victory
		if won:
			var rewards = battle.get_rewards()
			SaveManager.data.spirit_stones += rewards.spirit_stones
			if _realm: _realm.add_cultivation(rewards.cultivation)
			EventBus.battle_won.emit(rewards)
		else:
			EventBus.battle_lost.emit()
		_end_battle()

func _end_battle():
	active = false; set_process(false)
