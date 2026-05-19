# MergeBoard — 合成棋盘主控
# 纯逻辑层，不依赖任何UI节点
# 通过 EventBus 信号通知UI刷新
class_name MergeBoard
extends RefCounted

var rows: int
var cols: int
var cells: Array[Array] = []                     # cells[row][col] -> MergeCell
var generators: Array[MergeGenerator] = []       # 生成器列表
var skill_slots: Array[MergeCard] = []           # 神通槽 (已装备的卡牌)
var max_skill_slots: int = 3

var matcher: MergeMatcher                         # 合并规则匹配器
var rng: RandomNumberGenerator

var _data_manager: Node
var _event_bus: Node

# ============================================================
# 初始化
# ============================================================
func _init(data_manager: Node, event_bus: Node, p_rows: int = 5, p_cols: int = 6):
	_data_manager = data_manager
	_event_bus = event_bus
	rows = p_rows
	cols = p_cols
	max_skill_slots = 3

	rng = RandomNumberGenerator.new()
	rng.randomize()

	matcher = MergeMatcher.new(data_manager)

	_init_cells()
	_init_generators()
	_init_skill_slots()

func _init_cells() -> void:
	cells = []
	for r in range(rows):
		var row = []
		for c in range(cols):
			row.append(MergeCell.new(Vector2i(r, c)))
		cells.append(row)

func _init_generators() -> void:
	generators = []
	# 加载初始生成器
	var spring_data = _data_manager.get_generator("spirit_spring")
	if spring_data:
		generators.append(MergeGenerator.new(spring_data))

func _init_skill_slots() -> void:
	skill_slots = []
	skill_slots.resize(max_skill_slots)
	for i in range(max_skill_slots):
		skill_slots[i] = null

# ============================================================
# 生成器操作
# ============================================================
# 点击生成器产出卡牌
func use_generator(generator_index: int) -> MergeCard:
	if generator_index < 0 or generator_index >= generators.size():
		return null

	var gen = generators[generator_index]

	# 检查冷却
	if not gen.try_use():
		return null

	# 检查体力（由外部 GameManager 校验）

	# 检查棋盘空位
	if not has_empty_cell():
		_event_bus.board_full.emit()
		gen.uses_remaining += 1  # 退回使用次数
		return null

	# 随机产出
	var entry = gen.roll_card(rng)
	if entry == null:
		gen.uses_remaining += 1
		return null

	var card_level = entry.roll_level(rng)
	var card_data = _resolve_card_data(entry.card_id, entry.card_type)
	var card = MergeCard.new(entry.card_id, entry.card_type, card_level, card_data)

	# 放到随机空位
	var empty_pos = _get_random_empty_cell()
	place_card(card, empty_pos.x, empty_pos.y)

	_event_bus.generator_triggered.emit(gen.generator_id, gen.uses_remaining)

	if gen.on_cooldown:
		_event_bus.generator_cooldown_started.emit(gen.generator_id, gen.cooldown_total)

	return card

func _resolve_card_data(card_id: String, card_type: int) -> Resource:
	match card_type:
		Constants.CardType.TECHNIQUE:
			return _data_manager.get_technique(card_id)
		Constants.CardType.ARTIFACT:
			return _data_manager.get_artifact(card_id)
		Constants.CardType.ELIXIR:
			return _data_manager.get_elixir(card_id)
		Constants.CardType.BEAST:
			return _data_manager.get_beast(card_id)
	return null

# 更新所有生成器冷却 (每帧调用)
func update_cooldowns(delta: float) -> void:
	for gen in generators:
		var just_ended = gen.update_cooldown(delta)
		if just_ended:
			_event_bus.generator_cooldown_ended.emit(gen.generator_id)

# ============================================================
# 卡牌操作
# ============================================================
# 放置卡牌到指定格子
func place_card(card: MergeCard, row: int, col: int) -> bool:
	if not _is_valid_pos(row, col):
		return false
	var cell = cells[row][col]
	if not cell.can_accept_card():
		return false
	cell.set_card(card)
	_event_bus.card_spawned.emit(Vector2i(row, col), card.to_dict())
	return true

# 移动卡牌
func move_card(from_row: int, from_col: int, to_row: int, to_col: int) -> bool:
	if not _is_valid_pos(from_row, from_col) or not _is_valid_pos(to_row, to_col):
		return false
	var from_cell = cells[from_row][from_col]
	var to_cell = cells[to_row][to_col]

	if from_cell.is_empty():
		return false
	if from_cell.locked:
		return false
	if not to_cell.can_accept_card():
		return false

	var card = from_cell.remove_card()
	to_cell.set_card(card)
	_event_bus.card_moved.emit(Vector2i(from_row, from_col), Vector2i(to_row, to_col))
	return true

# 合并两张卡牌
func merge_cards(from_row: int, from_col: int, to_row: int, to_col: int, realm_level: int) -> MergeMatcher.MergeResult:
	if not _is_valid_pos(from_row, from_col) or not _is_valid_pos(to_row, to_col):
		return MergeMatcher.MergeResult.none()

	var from_cell = cells[from_row][from_col]
	var to_cell = cells[to_row][to_col]

	if from_cell.is_empty() or to_cell.is_empty():
		return MergeMatcher.MergeResult.none()
	if from_cell.locked or to_cell.locked:
		return MergeMatcher.MergeResult.none()

	var card_a = from_cell.card
	var card_b = to_cell.card

	var result = matcher.check_merge(card_a, card_b, realm_level)
	if result.result_type == MergeMatcher.MergeResult.Type.NONE:
		return result

	# 合并成功：两张源卡牌消失
	from_cell.remove_card()
	to_cell.remove_card()

	# 结果放到目标格子
	to_cell.set_card(result.result_card)

	# 发送信号
	match result.result_type:
		MergeMatcher.MergeResult.Type.NORMAL:
			_event_bus.card_merged.emit(result.result_card.card_id, card_a.level, result.result_card.level)
		MergeMatcher.MergeResult.Type.FUSION:
			_event_bus.card_fused.emit(result.recipe_id, result.result_card.card_id)

	return result

# 回收卡牌
func recycle_card(row: int, col: int) -> int:
	if not _is_valid_pos(row, col):
		return 0
	var cell = cells[row][col]
	if cell.is_empty():
		return 0
	if cell.locked:
		return 0

	var card = cell.remove_card()
	var value = card.get_recycle_value()
	_event_bus.card_recycled.emit(card.card_id, card.level, value)
	return value

# 双击自动寻找合并对象
func auto_merge(row: int, col: int, realm_level: int) -> MergeMatcher.MergeResult:
	if not _is_valid_pos(row, col):
		return MergeMatcher.MergeResult.none()
	var cell = cells[row][col]
	if cell.is_empty():
		return MergeMatcher.MergeResult.none()

	var source_card = cell.card

	# 先找普通二合
	var nearest_normal = _find_nearest_normal_merge(row, col)
	if nearest_normal != null:
		return merge_cards(row, col, nearest_normal.x, nearest_normal.y, realm_level)

	# 再找融合
	var fusion_partner_pos = _find_fusion_partner(row, col, realm_level)
	if fusion_partner_pos != null:
		return merge_cards(row, col, fusion_partner_pos.x, fusion_partner_pos.y, realm_level)

	return MergeMatcher.MergeResult.none()

func _find_nearest_normal_merge(row: int, col: int) -> Vector2i:
	var source = cells[row][col]
	if source.is_empty():
		return _make_invalid_pos()

	var card = source.card
	var best_dist = INF
	var best_pos = _make_invalid_pos()

	for r in range(rows):
		for c in range(cols):
			if r == row and c == col:
				continue
			var target = cells[r][c]
			if target.is_empty():
				continue
			if target.locked:
				continue
			if card.can_normal_merge_with(target.card):
				var dist = abs(r - row) + abs(c - col)
				if dist < best_dist:
					best_dist = dist
					best_pos = Vector2i(r, c)

	return best_pos

func _find_fusion_partner(row: int, col: int, realm_level: int) -> Vector2i:
	var source = cells[row][col]
	if source.is_empty():
		return _make_invalid_pos()

	# 收集所有其他卡
	var other_cards: Array[MergeCard] = []
	var pos_map: Dictionary = {}
	for r in range(rows):
		for c in range(cols):
			if r == row and c == col:
				continue
			var target = cells[r][c]
			if target.is_empty() or target.locked:
				continue
			other_cards.append(target.card)
			pos_map[target.card] = Vector2i(r, c)

	var partner = matcher.find_fusion_partner(source.card, other_cards, realm_level)
	if partner and pos_map.has(partner):
		return pos_map[partner]

	return _make_invalid_pos()

func _make_invalid_pos() -> Vector2i:
	return Vector2i(-1, -1)

# ============================================================
# 神通槽操作
# ============================================================
func equip_to_slot(row: int, col: int, slot_index: int) -> MergeCard:
	if slot_index < 0 or slot_index >= max_skill_slots:
		return null
	if not _is_valid_pos(row, col):
		return null

	var cell = cells[row][col]
	if cell.is_empty():
		return null

	var card = cell.remove_card()
	var old_card = skill_slots[slot_index]
	skill_slots[slot_index] = card

	# 旧卡回到棋盘原位置
	if old_card:
		cell.set_card(old_card)

	_event_bus.slot_equipped.emit(slot_index, card.to_dict())
	return card

func unequip_slot(slot_index: int) -> MergeCard:
	if slot_index < 0 or slot_index >= max_skill_slots:
		return null

	var card = skill_slots[slot_index]
	if card == null:
		return null

	# 需要棋盘有空位
	if not has_empty_cell():
		_event_bus.board_full.emit()
		return null

	var empty_pos = _get_random_empty_cell()
	skill_slots[slot_index] = null
	place_card(card, empty_pos.x, empty_pos.y)
	_event_bus.slot_unequipped.emit(slot_index)
	return card

# ============================================================
# 打包与恢复
# ============================================================

# 导出当前棋盘完整状态（存档/进入战斗用）
func pack_board_state() -> Dictionary:
	var board_dict = {
		"rows": rows,
		"cols": cols,
		"cells": [],
		"generators": [],
		"skill_slots": [],
	}

	for r in range(rows):
		var row_dicts = []
		for c in range(cols):
			row_dicts.append(cells[r][c].to_dict())
		board_dict["cells"].append(row_dicts)

	for gen in generators:
		board_dict["generators"].append(gen.to_dict())

	for slot in skill_slots:
		if slot:
			board_dict["skill_slots"].append(slot.to_dict())
		else:
			board_dict["skill_slots"].append({"empty": true})

	return board_dict

# 导出神通槽Build（进入战斗用）
func pack_build() -> Array[Dictionary]:
	var build: Array[Dictionary] = []
	for slot in skill_slots:
		if slot != null:
			build.append(slot.to_dict())
	return build

# 从存档恢复
func restore_from_dict(d: Dictionary) -> void:
	rows = d.get("rows", 5)
	cols = d.get("cols", 6)
	cells = []

	var cell_data = d.get("cells", [])
	for r in range(cell_data.size()):
		var row = []
		var row_data = cell_data[r]
		for c in range(row_data.size()):
			var cell = MergeCell.from_dict(row_data[c], _data_manager)
			cell.pos = Vector2i(r, c)
			row.append(cell)
		cells.append(row)

	var gen_data = d.get("generators", [])
	for i in range(min(gen_data.size(), generators.size())):
		generators[i].from_dict(gen_data[i])

	var slot_data = d.get("skill_slots", [])
	skill_slots = []
	skill_slots.resize(max_skill_slots)
	for i in range(min(slot_data.size(), max_skill_slots)):
		var sd = slot_data[i]
		if sd.get("empty", true):
			skill_slots[i] = null
		else:
			skill_slots[i] = MergeCard.from_dict(sd, _data_manager)

# ============================================================
# 查询与工具
# ============================================================
func get_card(row: int, col: int) -> MergeCard:
	if not _is_valid_pos(row, col):
		return null
	return cells[row][col].card

func get_cell(row: int, col: int) -> MergeCell:
	if not _is_valid_pos(row, col):
		return null
	return cells[row][col]

func has_empty_cell() -> bool:
	for r in range(rows):
		for c in range(cols):
			if cells[r][c].is_empty():
				return true
	return false

func get_empty_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for r in range(rows):
		for c in range(cols):
			if cells[r][c].is_empty():
				result.append(Vector2i(r, c))
	return result

func get_all_cards() -> Array[MergeCard]:
	var result: Array[MergeCard] = []
	for r in range(rows):
		for c in range(cols):
			if cells[r][c].is_occupied():
				result.append(cells[r][c].card)
	return result

func get_occupied_count() -> int:
	var count = 0
	for r in range(rows):
		for c in range(cols):
			if cells[r][c].is_occupied():
				count += 1
	return count

func get_board_size() -> Vector2i:
	return Vector2i(rows, cols)

# 扩展棋盘（境界突破时调用）
func resize_board(new_rows: int, new_cols: int) -> void:
	if new_rows == rows and new_cols == cols:
		return

	var new_cells: Array[Array] = []
	for r in range(new_rows):
		var row = []
		for c in range(new_cols):
			if r < rows and c < cols:
				row.append(cells[r][c])
			else:
				row.append(MergeCell.new(Vector2i(r, c)))
		new_cells.append(row)

	cells = new_cells
	rows = new_rows
	cols = new_cols

func _get_random_empty_cell() -> Vector2i:
	var empties = get_empty_cells()
	if empties.is_empty():
		return _make_invalid_pos()
	return empties[rng.randi_range(0, empties.size() - 1)]

func _is_valid_pos(row: int, col: int) -> bool:
	return row >= 0 and row < rows and col >= 0 and col < cols
