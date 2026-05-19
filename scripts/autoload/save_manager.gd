# SaveManager — 存档管理
# 职责：序列化/反序列化玩家数据，JSON格式存档
extends Node

const SAVE_BASE_PATH: String = "user://save_{slot}.json"
const TEMP_BOARD_PATH: String = "user://temp_board.json"

# 当前存档数据
var data: PlayerSave = null

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	data = PlayerSave.new()

# ============================================================
# 公共接口
# ============================================================
func save(slot: int) -> void:
	var path = SAVE_BASE_PATH.format({"slot": slot})
	data.last_save_time = Time.get_unix_time_from_system()
	var json_str = JSON.stringify(data.to_dict(), "\t")
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(json_str)
		file.close()
		EventBus.game_saved.emit(slot)

func load_save(slot: int) -> bool:
	var path = SAVE_BASE_PATH.format({"slot": slot})
	if not FileAccess.file_exists(path):
		return false

	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return false

	var json_str = file.get_as_text()
	file.close()
	var dict = JSON.parse_string(json_str)
	if dict == null:
		return false

	data.from_dict(dict)
	EventBus.game_loaded.emit(slot)
	return true

func delete(slot: int) -> void:
	var path = SAVE_BASE_PATH.format({"slot": slot})
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func has_save(slot: int) -> bool:
	var path = SAVE_BASE_PATH.format({"slot": slot})
	return FileAccess.file_exists(path)

# 临时棋盘存档（防闪退）
func save_temp_board(board_dict: Dictionary) -> void:
	var wrapper = {
		"board": board_dict,
		"timestamp": Time.get_unix_time_from_system()
	}
	var file = FileAccess.open(TEMP_BOARD_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(wrapper, "\t"))
		file.close()

func load_temp_board() -> Dictionary:
	if not FileAccess.file_exists(TEMP_BOARD_PATH):
		return {}
	var file = FileAccess.open(TEMP_BOARD_PATH, FileAccess.READ)
	if not file:
		return {}
	var dict = JSON.parse_string(file.get_as_text())
	file.close()
	if dict == null:
		return {}
	return dict.get("board", {})

func clear_temp_board() -> void:
	if FileAccess.file_exists(TEMP_BOARD_PATH):
		DirAccess.remove_absolute(TEMP_BOARD_PATH)


# ============================================================
# 玩家存档数据类
# ============================================================
class PlayerSave:
	var realm_level: int = 0                   # 境界 (Realm enum)
	var cultivation_points: int = 0            # 修炼值
	var spirit_stones: int = 0                # 灵石
	var stamina: int = 100                    # 体力当前值
	var max_stamina: int = 100                # 体力上限
	var board_rows: int = 5                   # 棋盘行数
	var board_cols: int = 6                   # 棋盘列数
	var unlocked_systems: Array = [0]          # 已解锁道法体系
	var unlocked_generators: Array = []       # 已解锁生成器
	var tome_progress: Dictionary = {}         # 图鉴: technique_id -> bool
	var fusion_discovered: Dictionary = {}     # 融合配方发现: recipe_id -> bool
	var sect_buildings: Dictionary = {}        # 建筑等级: building_type -> int
	var sect_karma: int = 0                   # 宗门气运
	var completed_dungeons: Array = []         # 已通关秘境
	var last_save_time: int = 0               # 最后存档时间戳

	func to_dict() -> Dictionary:
		return {
			"realm_level": realm_level,
			"cultivation_points": cultivation_points,
			"spirit_stones": spirit_stones,
			"stamina": stamina,
			"max_stamina": max_stamina,
			"board_rows": board_rows,
			"board_cols": board_cols,
			"unlocked_systems": unlocked_systems,
			"unlocked_generators": unlocked_generators,
			"tome_progress": tome_progress,
			"fusion_discovered": fusion_discovered,
			"sect_buildings": sect_buildings,
			"sect_karma": sect_karma,
			"completed_dungeons": completed_dungeons,
			"last_save_time": last_save_time,
		}

	func from_dict(d: Dictionary) -> void:
		if d.is_empty():
			return
		realm_level = d.get("realm_level", 0)
		cultivation_points = d.get("cultivation_points", 0)
		spirit_stones = d.get("spirit_stones", 0)
		stamina = d.get("stamina", 100)
		max_stamina = d.get("max_stamina", 100)
		board_rows = d.get("board_rows", 5)
		board_cols = d.get("board_cols", 6)
		unlocked_systems = d.get("unlocked_systems", [0])
		unlocked_generators = d.get("unlocked_generators", [])
		tome_progress = d.get("tome_progress", {})
		fusion_discovered = d.get("fusion_discovered", {})
		sect_buildings = d.get("sect_buildings", {})
		sect_karma = d.get("sect_karma", 0)
		completed_dungeons = d.get("completed_dungeons", [])
		last_save_time = d.get("last_save_time", 0)
