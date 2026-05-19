# MergeCell — 棋盘单个格子
# 纯数据对象，不继承 Node
class_name MergeCell
extends RefCounted

var card: MergeCard = null
var locked: bool = false             # 锁定后不可拖走
var pos: Vector2i                    # 棋盘坐标 (row, col)

func _init(p_pos: Vector2i):
	pos = p_pos

func is_empty() -> bool:
	return card == null

func is_occupied() -> bool:
	return card != null

func can_accept_card() -> bool:
	# 空位且未锁定
	return card == null and not locked

func set_card(p_card: MergeCard) -> void:
	card = p_card

func remove_card() -> MergeCard:
	var c = card
	card = null
	return c

func to_dict() -> Dictionary:
	if card == null:
		return {"empty": true}
	return {"empty": false, "card": card.to_dict()}

static func from_dict(d: Dictionary, data_manager) -> MergeCell:
	var cell = MergeCell.new(Vector2i())
	if d.get("empty", true):
		return cell
	cell.card = MergeCard.from_dict(d["card"], data_manager)
	return cell
