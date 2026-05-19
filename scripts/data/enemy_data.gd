# EnemyData — 妖兽数据 Resource
class_name EnemyData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""

# 基础战斗属性
@export var base_hp: float = 50.0
@export var base_attack: float = 8.0
@export var base_defense: float = 3.0
@export var attack_cooldown: float = 2.5

# 特殊能力
@export var special_ability_id: String = ""
@export var is_boss: bool = false
@export var size_multiplier: float = 1.0   # 体型倍率 (Boss 1.5+)

@export var icon: Texture2D
@export var icon_color: Color = Color.RED
