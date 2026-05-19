# ElixirData — 丹药数据 Resource
class_name ElixirData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var rarity: int = 0           # Rarity enum
@export var max_level: int = 3

# 效果类型
enum ElixirEffect {
	HEAL = 0,             # 回血
	CLEAR_DEBUFF = 1,     # 清除负面状态
	BURST = 2,            # 临时增伤
	REVIVE = 3,           # 复活 (濒死触发)
	SHIELD = 4,           # 护盾
	ENERGY = 5,           # 回复灵力 (减CD)
}

@export var effect_type: int = 0       # ElixirEffect enum
@export var effect_value: float = 0.0  # 效果数值
@export var auto_trigger_hp_ratio: float = -1.0  # 自动触发血线，-1=手动

@export var icon: Texture2D
@export var icon_color: Color = Color.GREEN

func get_effect_at_level(level: int) -> float:
	return effect_value * level

func is_max_level(level: int) -> bool:
	return level >= max_level
