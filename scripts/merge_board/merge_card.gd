# MergeCard — 棋盘上的卡牌运行时数据
# 纯数据对象，不继承 Node
class_name MergeCard
extends RefCounted

var card_id: String
var card_type: int              # CardType enum
var level: int
var data_ref: Resource          # 指向 TechniqueData / ArtifactData / ElixirData / BeastData

func _init(p_id: String, p_type: int, p_level: int, p_data: Resource = null):
	card_id = p_id
	card_type = p_type
	level = p_level
	data_ref = p_data

# 是否可与此卡普通二合
func can_normal_merge_with(other: MergeCard) -> bool:
	if card_type != other.card_type:
		return false
	if card_id != other.card_id:
		return false
	if level != other.level:
		return false
	if level >= _get_max_level():
		return false
	return true

# 获取此卡类型的最大等级
func _get_max_level() -> int:
	match card_type:
		Constants.CardType.TECHNIQUE:
			return Constants.TECHNIQUE_MAX_LEVEL
		Constants.CardType.ARTIFACT:
			return Constants.ARTIFACT_MAX_LEVEL
		Constants.CardType.ELIXIR:
			return Constants.ELIXIR_MAX_LEVEL
		Constants.CardType.BEAST:
			return Constants.BEAST_MAX_LEVEL
	return 10

func is_max_level() -> bool:
	return level >= _get_max_level()

# 回收价值
func get_recycle_value() -> int:
	var base = 5
	return base * level

# 简短描述
func get_short_name() -> String:
	if data_ref and data_ref.get("display_name") != null:
		return str(data_ref.display_name)
	return card_id

func get_display_name() -> String:
	return get_short_name() + " Lv." + str(level)

func to_dict() -> Dictionary:
	return {
		"card_id": card_id,
		"card_type": card_type,
		"level": level,
	}

static func from_dict(d: Dictionary, data_manager) -> MergeCard:
	var p_type = d.get("card_type", 0)
	var p_id = d.get("card_id", "")
	var p_level = d.get("level", 1)
	var p_data = null
	match p_type:
		Constants.CardType.TECHNIQUE:
			p_data = data_manager.get_technique(p_id)
		Constants.CardType.ARTIFACT:
			p_data = data_manager.get_artifact(p_id)
		Constants.CardType.ELIXIR:
			p_data = data_manager.get_elixir(p_id)
		Constants.CardType.BEAST:
			p_data = data_manager.get_beast(p_id)
	return MergeCard.new(p_id, p_type, p_level, p_data)
