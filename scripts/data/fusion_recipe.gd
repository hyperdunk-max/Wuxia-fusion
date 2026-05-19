# FusionRecipe — 融合作配方 Resource
class_name FusionRecipe
extends Resource

@export var id: String = ""
@export var grade: int = 0              # FusionGrade enum

# 素材
@export var material_a_id: String = ""
@export var material_b_id: String = ""
@export var min_level_a: int = 1
@export var min_level_b: int = 1

# 条件
@export var realm_required: int = 0    # Realm enum, 最低境界要求

# 结果
@export var result_id: String = ""
@export var result_level: int = 1

# 生成查询 key（排序后拼接）
static func make_key(a: String, b: String) -> String:
	if a < b:
		return a + "|" + b
	return b + "|" + a

# 检查该配方是否匹配给定的两张卡
func matches(card_a_id: String, card_b_id: String, level_a: int, level_b: int, realm: int) -> bool:
	var key = make_key(card_a_id, card_b_id)
	if key != make_key(material_a_id, material_b_id):
		return false

	# 确定谁是a材料谁是b材料
	if card_a_id == material_a_id:
		return level_a >= min_level_a and level_b >= min_level_b and realm >= realm_required
	else:
		return level_b >= min_level_a and level_a >= min_level_b and realm >= realm_required
