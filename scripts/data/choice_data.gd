# ChoiceData — 肉鸽抉择数据 Resource
class_name ChoiceData
extends Resource

@export var id: String = ""
@export var display_text: String = ""       # 选项文本
@export var choice_type: int = 0            # ChoiceType enum

# 根据类型不同，使用不同的字段
@export var card_id: String = ""            # type=TECHNIQUE/ARTIFACT/BEAST 时使用
@export var card_level: int = 1             # 获得的卡牌等级
@export var passive_id: String = ""         # type=INSIGHT 时使用
@export var passive_value: float = 0.0      # 被动数值
@export var encounter_id: String = ""       # type=ENCOUNTER 时使用
@export var target_card_id: String = ""     # 用于"将已有功法升级"的效果
@export var target_card_level_boost: int = 0

@export var rarity: int = 0                 # Rarity, 影响出现概率
@export var pool_tags: Array[String] = []   # 用于抉择池筛选标签
@export var realm_min: int = 0              # 最低境界要求
