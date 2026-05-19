# BattleOverlay — 战斗画面（纯渲染，逻辑在 BattleManager）
class_name BattleOverlay
extends Control

var font: Font
var font_size = 14
var font_small = 10

func _ready():
	font = ThemeDB.fallback_font
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)
	EventBus.battle_started.connect(_on_start)
	EventBus.battle_won.connect(_on_end)
	EventBus.battle_lost.connect(_on_end)

func _on_start(_d): visible = true
func _on_end(_r = null): visible = false

func _process(_delta):
	if visible: queue_redraw()

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.78))
	var s = BattleManager.get_status()
	if not s.active and s.state <= 0: return

	var hp_ratio = float(s.player_hp) / max(s.player_max_hp, 1.0)
	var hp_color = Color.GREEN if hp_ratio > 0.5 else (Color.YELLOW if hp_ratio > 0.25 else Color.RED)
	draw_string(font, Vector2(10, 30),
		"第%d/%d波  HP:%.0f/%.0f  敌:%d" % [s.wave, s.total_waves, s.player_hp, s.player_max_hp, s.enemies_alive],
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 0.45, 0.2))
	var bar_w = size.x - 20
	draw_rect(Rect2(10, 42, bar_w, 8), Color(0.3, 0.1, 0.1))
	draw_rect(Rect2(10, 42, bar_w * hp_ratio, 8), hp_color)

	var log = BattleManager.get_battle_log()
	var y = 64.0
	var start = max(0, log.size() - 18)
	for i in range(start, log.size()):
		var msg = log[i]
		var c = Color(0.85, 0.85, 0.85)
		if "修士释放" in msg: c = Color(0.5, 0.8, 1.0)
		elif "被击败" in msg: c = Color(1.0, 0.4, 0.3)
		elif "波次清除" in msg: c = Color(1.0, 0.8, 0.2)
		elif "战败" in msg or "通关" in msg: c = Color(1.0, 0.5, 0.0)
		draw_string(font, Vector2(10, y), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, font_small, c)
		y += 15
