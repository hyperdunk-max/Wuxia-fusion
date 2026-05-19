# GeneratorData — 生成器数据 Resource
class_name GeneratorData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var system: int = 0            # TaoSystem (产出所属体系)

# 冷却与次数
@export var uses_before_cooldown: int = 5   # 点击多少次后开始冷却
@export var cooldown_seconds: float = 30.0   # 冷却时间（秒）

# 产出池
@export var spawn_table: Array = []      # Array[GeneratorSpawnEntry]

@export var unlock_realm: int = 0      # 解锁所需境界
@export var upgradeable: bool = true   # 是否可升级

@export var icon: Texture2D

# 根据权重随机抽一张卡
func roll_card(rng: RandomNumberGenerator = null) -> GeneratorSpawnEntry:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var total_weight: float = 0.0
	for entry in spawn_table:
		total_weight += entry.weight

	var roll = rng.randf() * total_weight
	var cumulative: float = 0.0
	for entry in spawn_table:
		cumulative += entry.weight
		if roll <= cumulative:
			return entry

	return spawn_table[-1] if spawn_table.size() > 0 else null


# ============================================================
# 单条产出条目
# ============================================================
class GeneratorSpawnEntry:
	var card_id: String = ""
	var card_type: int = 0          # CardType enum
	var weight: float = 1.0         # 产出权重
	var min_level: int = 1          # 产出等级下限
	var max_level: int = 1          # 产出等级上限

	func _init(p_card_id: String, p_card_type: int, p_weight: float = 1.0, p_min_level: int = 1, p_max_level: int = 1):
		card_id = p_card_id
		card_type = p_card_type
		weight = p_weight
		min_level = p_min_level
		max_level = p_max_level

	func roll_level(rng: RandomNumberGenerator) -> int:
		if min_level == max_level:
			return min_level
		if rng == null:
			return min_level
		return rng.randi_range(min_level, max_level)
