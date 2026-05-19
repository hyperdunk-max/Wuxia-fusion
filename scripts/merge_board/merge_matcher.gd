# MergeMatcher — 合并规则匹配器
# 纯逻辑，无状态，不依赖任何 Node
class_name MergeMatcher
extends RefCounted

# 合并结果
class MergeResult:
	enum Type { NONE, NORMAL, FUSION }

	var result_type: int = Type.NONE
	var result_card: MergeCard = null    # 合并后的新卡（null = 不可合并）
	var recipe_id: String = ""           # 融合作时记录配方ID

	static func none() -> MergeResult:
		var r = MergeResult.new()
		r.result_type = Type.NONE
		return r

	static func normal(card: MergeCard) -> MergeResult:
		var r = MergeResult.new()
		r.result_type = Type.NORMAL
		r.result_card = card
		return r

	static func fusion(card: MergeCard, recipe_id: String) -> MergeResult:
		var r = MergeResult.new()
		r.result_type = Type.FUSION
		r.result_card = card
		r.recipe_id = recipe_id
		return r


var _data_manager: Node   # DataManager 引用

func _init(data_manager: Node):
	_data_manager = data_manager

# 检查两张卡是否可以合并（先普通后融合）
func check_merge(card_a: MergeCard, card_b: MergeCard, realm_level: int) -> MergeResult:
	# 1. 检查普通二合（同id + 同等级 + 同类型）
	if card_a.can_normal_merge_with(card_b):
		var new_card = MergeCard.new(
			card_a.card_id,
			card_a.card_type,
			card_a.level + 1,
			card_a.data_ref
		)
		return MergeResult.normal(new_card)

	# 2. 只有功法之间可以融合
	if card_a.card_type != Constants.CardType.TECHNIQUE:
		return MergeResult.none()
	if card_b.card_type != Constants.CardType.TECHNIQUE:
		return MergeResult.none()

	# 3. 检查融合配方
	return _check_fusion(card_a, card_b, realm_level)

# 检查融合配方
func _check_fusion(card_a: MergeCard, card_b: MergeCard, realm_level: int) -> MergeResult:
	var recipe = _data_manager.get_fusion_recipe_by_materials(card_a.card_id, card_b.card_id)
	if recipe == null:
		return MergeResult.none()

	# 验证配方条件
	if not recipe.matches(card_a.card_id, card_b.card_id, card_a.level, card_b.level, realm_level):
		return MergeResult.none()

	# 获取结果功法数据
	var result_tech = _data_manager.get_technique(recipe.result_id)
	if result_tech == null:
		return MergeResult.none()

	var new_card = MergeCard.new(
		recipe.result_id,
		Constants.CardType.TECHNIQUE,
		recipe.result_level,
		result_tech
	)
	return MergeResult.fusion(new_card, recipe.id)

# 单独检查是否满足融合条件（不尝试普通二合）
func can_fusion(card_a: MergeCard, card_b: MergeCard, realm_level: int) -> bool:
	if card_a.card_type != Constants.CardType.TECHNIQUE:
		return false
	if card_b.card_type != Constants.CardType.TECHNIQUE:
		return false
	var recipe = _data_manager.get_fusion_recipe_by_materials(card_a.card_id, card_b.card_id)
	if recipe == null:
		return false
	return recipe.matches(card_a.card_id, card_b.card_id, card_a.level, card_b.level, realm_level)

# 查找棋盘中与给定卡牌匹配的融合对象
func find_fusion_partner(card: MergeCard, all_cards: Array[MergeCard], realm_level: int) -> MergeCard:
	if card.card_type != Constants.CardType.TECHNIQUE:
		return null

	for other in all_cards:
		if other == card:
			continue
		if other.card_type != Constants.CardType.TECHNIQUE:
			continue
		if can_fusion(card, other, realm_level):
			return other
	return null
