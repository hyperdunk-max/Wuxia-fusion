# RealmSystem — 境界系统（Autoload 单例）
extends Node

var board: MergeBoard = null

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

func set_board(b: MergeBoard) -> void:
	board = b

func get_current_realm() -> int:
	return SaveManager.data.realm_level

func get_current_realm_name() -> String:
	var idx = SaveManager.data.realm_level
	return Constants.REALM_NAMES[idx] if idx < Constants.REALM_NAMES.size() else "未知"

func get_cultivation() -> int:
	return SaveManager.data.cultivation_points

func get_next_realm_required() -> int:
	var next = SaveManager.data.realm_level + 1
	var rd = DataManager.get_realm(next)
	return rd.required_cultivation if rd else 999999

func add_cultivation(amount: int) -> void:
	SaveManager.data.cultivation_points += amount
	EventBus.cultivation_gained.emit(amount)

	var next = SaveManager.data.realm_level + 1
	var rd = DataManager.get_realm(next)
	if rd and SaveManager.data.cultivation_points >= rd.required_cultivation:
		EventBus.realm_breakable.emit(next)

func attempt_breakthrough() -> Dictionary:
	var next = SaveManager.data.realm_level + 1
	var rd = DataManager.get_realm(next)
	if rd == null:
		return {"success": false, "new_realm": -1, "message": "已达最高境界"}

	if SaveManager.data.cultivation_points < rd.required_cultivation:
		return {"success": false, "new_realm": -1, "message": "修炼值不足"}

	if rd.tribulation_rate > 0.0:
		if randf() < rd.tribulation_rate:
			EventBus.realm_breakthrough_attempted.emit(next, false)
			return {"success": false, "new_realm": -1, "message": "渡劫失败！可再次尝试"}

	SaveManager.data.realm_level = next
	_apply_unlocks(rd)
	EventBus.realm_breakthrough_attempted.emit(next, true)
	EventBus.realm_breakthrough.emit(next)
	return {"success": true, "new_realm": next, "message": "晋升 " + Constants.REALM_NAMES[next]}

func _apply_unlocks(rd: RealmData) -> void:
	for sys in rd.unlock_systems:
		if sys not in SaveManager.data.unlocked_systems:
			SaveManager.data.unlocked_systems.append(sys)
	for gen_id in rd.unlock_generators:
		if gen_id not in SaveManager.data.unlocked_generators:
			SaveManager.data.unlocked_generators.append(gen_id)
	if rd.board_rows > 0 and rd.board_cols > 0:
		SaveManager.data.board_rows = rd.board_rows
		SaveManager.data.board_cols = rd.board_cols
		if board:
			board.resize_board(rd.board_rows, rd.board_cols)

func get_realm_progress() -> float:
	var target = get_next_realm_required()
	if target <= 0: return 1.0
	return min(float(SaveManager.data.cultivation_points) / float(target), 1.0)

func get_status_text() -> String:
	var name = get_current_realm_name()
	var target = get_next_realm_required()
	if target >= 999999: return name + " (满级)"
	return "%s (%d/%d)" % [name, SaveManager.data.cultivation_points, target]
