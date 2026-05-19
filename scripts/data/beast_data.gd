# BeastData — 灵兽数据 Resource
class_name BeastData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var rarity: int = 0            # Rarity enum
@export var max_level: int = 8

# 灵兽行为类型
enum BeastBehavior {
	ATTACK = 0,    # 攻击型 (协助输出)
	TANK = 1,      # 防御型 (承伤)
	SUPPORT = 2,   # 辅助型 (光环/治疗)
}

@export var behavior: int = 0          # BeastBehavior enum

# 战斗属性
@export var base_attack: float = 5.0
@export var base_hp: float = 50.0
@export var base_defense: float = 5.0
@export var attack_cooldown: float = 3.0

# 光环效果 (SUPPORT型)
@export var aura_effect_id: String = ""  # 光环效果ID

@export var icon: Texture2D
@export var icon_color: Color = Color.ORANGE

func get_attack_at_level(level: int) -> float:
	return base_attack * pow(1.2, level - 1)

func get_hp_at_level(level: int) -> float:
	return base_hp * pow(1.2, level - 1)

func is_max_level(level: int) -> bool:
	return level >= max_level
