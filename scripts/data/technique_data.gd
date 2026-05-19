# TechniqueData — 功法数据 Resource
class_name TechniqueData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var system: int = 0           # TaoSystem enum
@export var rarity: int = 0           # Rarity enum
@export var max_level: int = 10

# 战斗属性
@export var base_damage: float = 10.0
@export var cooldown: float = 2.0     # 冷却时间（秒）
@export var aoe_radius: int = 0       # 0 = 单体
@export var special_effects: Array[String] = []

# 升级伤害倍率 (每级相乘, 默认 1.0)
@export var level_damage_scale: float = 1.25

@export var icon: Texture2D
@export var icon_color: Color = Color.WHITE

# 计算指定等级的伤害
func get_damage_at_level(level: int) -> float:
	return base_damage * pow(level_damage_scale, level - 1)

# 是否为满级
func is_max_level(level: int) -> bool:
	return level >= max_level
