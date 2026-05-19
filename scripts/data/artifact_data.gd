# ArtifactData — 法宝数据 Resource
class_name ArtifactData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var rarity: int = 0           # Rarity enum
@export var max_level: int = 10

# 基础属性加成（每级叠加）
@export var base_atk_bonus: float = 0.0
@export var base_def_bonus: float = 0.0
@export var base_hp_bonus: float = 0.0

# 特殊效果
@export var special_effect_id: String = ""

@export var icon: Texture2D
@export var icon_color: Color = Color.GRAY

func get_atk_at_level(level: int) -> float:
	return base_atk_bonus * level

func get_def_at_level(level: int) -> float:
	return base_def_bonus * level

func get_hp_at_level(level: int) -> float:
	return base_hp_bonus * level

func is_max_level(level: int) -> bool:
	return level >= max_level
