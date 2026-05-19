# MainBoardScreen — 棋盘主界面
class_name MainBoardScreen
extends Control

const BOARD_ORIGIN = Vector2(20, 120)
const CELL_SIZE = 64
const CELL_GAP = 4
const GEN_Y = 600
const SLOT_Y = 60
const TOP_BAR_H = 44

const COLOR_BG = Color(0.1, 0.08, 0.06)
const COLOR_CELL = Color(0.2, 0.15, 0.12)
const COLOR_CELL_HOVER = Color(0.3, 0.22, 0.16)
const COLOR_SLOT = Color(0.15, 0.12, 0.2)
const COLOR_GEN_READY = Color(0.2, 0.5, 0.2)
const COLOR_GEN_COOLDOWN = Color(0.3, 0.15, 0.15)

var board: MergeBoard = null
var dragging: MergeCard = null
var drag_from: Vector2i = Vector2i(-1, -1)
var drag_mouse: Vector2 = Vector2.ZERO
var hover_cell: Vector2i = Vector2i(-1, -1)
var font: Font
var font_size = 12
var font_small = 10

func _ready():
	font = ThemeDB.fallback_font
	DataManager.load_all_data()  # 保证数据就绪（子节点 _ready 先于父节点）
	board = MergeBoard.new(DataManager, EventBus, 5, 6)
	RealmSystem.set_board(board)
	for _i in range(8):
		board.use_generator(0)
	set_process(true)

func _process(delta):
	board.update_cooldowns(delta)
	queue_redraw()

# ============================================================
func _draw():
	_draw_bg()
	_draw_top_bar()
	_draw_slots()
	_draw_board()
	_draw_gens()
	if dragging: _draw_drag()

func _draw_bg():
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BG)

func _draw_top_bar():
	draw_rect(Rect2(Vector2(0,0), Vector2(size.x, TOP_BAR_H)), Color(0.08,0.06,0.04))
	var texts = [
		"体力:%d/%d" % [SaveManager.data.stamina, SaveManager.data.max_stamina],
		"灵石:%d" % SaveManager.data.spirit_stones,
		RealmSystem.get_status_text(),
		"气运:%d" % SaveManager.data.sect_karma,
	]
	var x = 10.0
	for txt in texts:
		draw_string(font, Vector2(x, 18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
		x += font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 14
	var btn = Rect2(Vector2(size.x - 90, 6), Vector2(80, 32))
	draw_rect(btn, Color(0.6, 0.3, 0.1))
	draw_string(font, btn.position + Vector2(10, 20), "进入秘境", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

func _draw_slots():
	var n = board.max_skill_slots
	var sx = (size.x - n * (CELL_SIZE + 12)) / 2.0
	for i in range(n):
		var pos = Vector2(sx + i * (CELL_SIZE + 12), SLOT_Y)
		draw_rect(Rect2(pos, Vector2(CELL_SIZE, CELL_SIZE * 0.7)), COLOR_SLOT)
		if board.skill_slots[i]:
			_draw_card(pos, Vector2(CELL_SIZE, CELL_SIZE * 0.7), board.skill_slots[i])

func _draw_board():
	for r in range(board.rows):
		for c in range(board.cols):
			var pos = BOARD_ORIGIN + Vector2(c * (CELL_SIZE + CELL_GAP), r * (CELL_SIZE + CELL_GAP))
			var is_h = (hover_cell.x == r and hover_cell.y == c)
			draw_rect(Rect2(pos, Vector2(CELL_SIZE, CELL_SIZE)), COLOR_CELL_HOVER if is_h else COLOR_CELL)
			var card = board.get_card(r, c)
			if card and not (dragging and drag_from == Vector2i(r, c)):
				_draw_card(pos, Vector2(CELL_SIZE, CELL_SIZE), card)

func _draw_card(pos: Vector2, sz: Vector2, card: MergeCard):
	var c = card.data_ref.icon_color if card.data_ref else Color.GRAY
	c = c.lightened(0.15)
	var rect = Rect2(pos + Vector2(2,2), sz - Vector2(4,4))
	draw_rect(rect, c)
	var bc = Color.WHITE; bc.a = 0.2 + card.level * 0.08
	draw_rect(rect, bc, false, 1.5)
	draw_string(font, pos + Vector2(4, 16), card.get_short_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
	draw_string(font, pos + Vector2(4, 32), "Lv.%d" % card.level, HORIZONTAL_ALIGNMENT_LEFT, -1, font_small, Color(1,1,0.6))

func _draw_drag():
	var card = dragging
	var sz = Vector2(CELL_SIZE - 4, CELL_SIZE - 4)
	var pos = drag_mouse - sz / 2.0
	var c = card.data_ref.icon_color if card.data_ref else Color.GRAY
	c.a = 0.85
	draw_rect(Rect2(pos, sz), c)
	draw_string(font, pos + Vector2(4, 16), card.get_short_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
	draw_string(font, pos + Vector2(4, 32), "Lv.%d" % card.level, HORIZONTAL_ALIGNMENT_LEFT, -1, font_small, Color(1,1,0.6))

func _draw_gens():
	var gw = 100; var gap = 10
	var gens = board.generators
	var tw = gens.size() * gw + (gens.size() - 1) * gap
	var sx = (size.x - tw) / 2.0
	for i in range(gens.size()):
		var gen = gens[i]
		var pos = Vector2(sx + i * (gw + gap), GEN_Y)
		var rect = Rect2(pos, Vector2(gw, 56))
		draw_rect(rect, COLOR_GEN_COOLDOWN if gen.on_cooldown else COLOR_GEN_READY)
		draw_string(font, pos + Vector2(6, 18), gen.data_ref.display_name if gen.data_ref else gen.generator_id, HORIZONTAL_ALIGNMENT_LEFT, -1, font_small, Color.WHITE)
		var stat = "CD:%.0fs" % gen.cooldown_remaining if gen.on_cooldown else "%d/%d" % [gen.uses_remaining, gen.total_uses]
		draw_string(font, pos + Vector2(6, 36), stat, HORIZONTAL_ALIGNMENT_LEFT, -1, font_small, Color(0.8,0.8,0.8))

# ============================================================
func _input(event):
	if get_parent().get_node("BattleOverlay").visible: return
	if event is InputEventMouseButton:
		_btn(event)
	elif event is InputEventMouseMotion:
		_motion(event)

func _btn(event: InputEventMouseButton):
	var pos = event.position
	if dragging and not event.pressed:
		_board_click(pos, event); return

	if pos.y < TOP_BAR_H:
		if pos.x > size.x - 90 and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var build = board.pack_build()
			if build.size() > 0:
				BattleManager.start_battle(build, "test_cave_01")
				UIManager.enter_battle()
		return
	if pos.y > GEN_Y and pos.y < GEN_Y + 60:
		_gen_click(pos, event); return
	if pos.y > SLOT_Y and pos.y < SLOT_Y + CELL_SIZE * 0.7:
		_slot_click(pos, event); return
	_board_click(pos, event)

func _gen_click(pos: Vector2, event: InputEventMouseButton):
	if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT: return
	var gw = 100; var gap = 10
	var gens = board.generators
	var tw = gens.size() * gw + (gens.size() - 1) * gap
	var sx = (size.x - tw) / 2.0
	for i in range(gens.size()):
		var gx = sx + i * (gw + gap)
		if pos.x >= gx and pos.x <= gx + gw:
			board.use_generator(i); return

func _slot_click(pos: Vector2, event: InputEventMouseButton):
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var n = board.max_skill_slots
		var sx = (size.x - n * (CELL_SIZE + 12)) / 2.0
		for i in range(n):
			var x = sx + i * (CELL_SIZE + 12)
			if pos.x >= x and pos.x <= x + CELL_SIZE and board.skill_slots[i]:
				board.unequip_slot(i); return

func _board_click(pos: Vector2, event: InputEventMouseButton):
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cell = _pos_to_cell(pos)
		if cell == Vector2i(-1, -1): return
		var card = board.get_card(cell.x, cell.y)
		if card: dragging = card; drag_from = cell; drag_mouse = pos
	elif not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not dragging: return
		var slot = _pos_to_slot(pos)
		if slot >= 0 and slot < board.max_skill_slots:
			board.equip_to_slot(drag_from.x, drag_from.y, slot)
			dragging = null; drag_from = Vector2i(-1, -1); return
		var target = _pos_to_cell(pos)
		if target == Vector2i(-1, -1) or target == drag_from:
			dragging = null; drag_from = Vector2i(-1, -1); return
		if board.get_card(target.x, target.y):
			var result = board.merge_cards(drag_from.x, drag_from.y, target.x, target.y, RealmSystem.get_current_realm())
			if result.result_type == 0:
				board.move_card(drag_from.x, drag_from.y, target.x, target.y)
		else:
			board.move_card(drag_from.x, drag_from.y, target.x, target.y)
		dragging = null; drag_from = Vector2i(-1, -1)
	if event.double_click:
		var cell = _pos_to_cell(pos)
		if cell != Vector2i(-1, -1):
			var card = board.get_card(cell.x, cell.y)
			if card: board.auto_merge(cell.x, cell.y, RealmSystem.get_current_realm())

func _motion(event: InputEventMouseMotion):
	drag_mouse = event.position
	hover_cell = _pos_to_cell(event.position) if not dragging else hover_cell

func _pos_to_cell(pos: Vector2) -> Vector2i:
	var c = int((pos.x - BOARD_ORIGIN.x) / (CELL_SIZE + CELL_GAP))
	var r = int((pos.y - BOARD_ORIGIN.y) / (CELL_SIZE + CELL_GAP))
	if r >= 0 and r < board.rows and c >= 0 and c < board.cols: return Vector2i(r, c)
	return Vector2i(-1, -1)

func _pos_to_slot(pos: Vector2) -> int:
	if pos.y < SLOT_Y or pos.y > SLOT_Y + CELL_SIZE * 0.7: return -1
	var n = board.max_skill_slots
	var sx = (size.x - n * (CELL_SIZE + 12)) / 2.0
	var idx = int((pos.x - sx) / (CELL_SIZE + 12))
	return idx if idx >= 0 and idx < n else -1
