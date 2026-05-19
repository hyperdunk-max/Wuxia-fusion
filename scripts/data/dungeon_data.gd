# DungeonData — 秘境数据 Resource
class_name DungeonData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var chapter: int = 1
@export var realm_required: int = 0        # Realm enum
@export var stamina_cost: int = 5

@export var waves: Array = []               # 普通波次 Array[WaveConfig]
@export var boss: Resource = null             # Boss波 WaveConfig
@export var choice_pool_id: String = ""     # 使用哪个抉择池
@export var reward_spirit_stones: int = 0
@export var reward_cultivation: int = 0

@export var background_id: String = ""      # 背景资源路径
@export var description: String = ""
