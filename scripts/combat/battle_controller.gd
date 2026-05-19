# BattleController — 回合制战斗主控
class_name BattleController
extends RefCounted

enum ActionType { TECHNIQUE, ENEMY_ATTACK, BEAST_ACT, ELIXIR_TRIGGER, ROUND_START, ROUND_END }
enum BattleState { INIT, PRE_BATTLE, FIGHTING, WAVE_CLEAR, VICTORY, DEFEAT }

var state: int = BattleState.INIT
var round_number: int = 0

var player: BattlePlayer
var dungeon: DungeonData
var current_wave_index: int = 0
var total_waves: int = 0
var current_wave_enemies: Array[BattleEnemy] = []
var current_wave_config: WaveConfig = null
var resolver: BattleResolver

var action_queue: Array[Dictionary] = []
var action_index: int = 0

var battle_log: Array[String] = []
var log_enabled: bool = false

var DataManager = null
var EventBus = null

func _init(dm, eb):
	DataManager = dm; EventBus = eb
	resolver = BattleResolver.new()

# ============================================================
func init_battle(build: Array, dungeon_id: String) -> bool:
	player = BattlePlayer.new(100.0, 10.0, 5.0, 3)
	player.load_build(build, DataManager)
	dungeon = DataManager.get_dungeon(dungeon_id)
	if dungeon == null: return false
	total_waves = dungeon.waves.size()
	current_wave_index = 0; current_wave_enemies = []
	state = BattleState.PRE_BATTLE; round_number = 0
	battle_log.clear(); action_queue.clear(); action_index = 0
	EventBus.battle_started.emit(dungeon_id)
	return true

func start_next_wave() -> int:
	if current_wave_index >= total_waves: _start_boss_wave(); return -2
	var wave: WaveConfig = dungeon.waves[current_wave_index]
	current_wave_config = wave; _spawn_wave(wave); current_wave_index += 1
	state = BattleState.FIGHTING; player.reset_for_new_battle()
	round_number = 0; _init_round()
	EventBus.wave_started.emit(current_wave_index, total_waves)
	return current_wave_index

func _start_boss_wave():
	if dungeon.boss == null: end_battle(true); return
	current_wave_config = dungeon.boss; _spawn_wave(dungeon.boss)
	state = BattleState.FIGHTING; player.reset_for_new_battle()
	round_number = 0; _init_round()

func _spawn_wave(wave: WaveConfig):
	current_wave_enemies.clear()
	for entry in wave.enemies:
		var ed = DataManager.get_enemy(entry.enemy_id)
		if ed == null: continue
		for _j in entry.count:
			var e = BattleEnemy.new(ed, entry.level_modifier)
			current_wave_enemies.append(e)
			if log_enabled: _add_log("%s 出现 (HP:%.0f ATK:%.0f 间隔:%.1fs)" % [e.display_name, e.max_hp, e.attack, e.attack_interval])

# ============================================================
# 回合系统
# ============================================================
func _init_round():
	action_queue.clear(); action_index = 0; round_number += 1
	if log_enabled:
		var enemy_hps = ""
		for e in current_wave_enemies:
			if e.is_alive: enemy_hps += " %s[%.0f/%.0f]" % [e.display_name, e.current_hp, e.max_hp]
		_add_log("── 第%d回合 修士[%.0f/%.0f]%s" % [round_number, player.current_hp, player.max_hp, enemy_hps])

	# 收集所有行动（玩家+敌人混合）
	var raw_actions = []

	# 玩家功法
	for i in range(player.equipped_techniques.size()):
		if player.technique_cooldowns[i] <= 0.0:
			var tech = player.equipped_techniques[i]
			var target = _random_alive_enemy()
			if target:
				var spd = tech["data"].cooldown  # CD 越短 = 出手越快
				raw_actions.append({"speed": spd, "type": ActionType.TECHNIQUE, "tech_index": i, "tech_data": tech["data"], "tech_level": tech["level"], "target": target})

	# 灵兽
	var beast_dmg = player.get_beast_attack_contribution()
	if beast_dmg > 0:
		var target = _random_alive_enemy()
		if target: raw_actions.append({"speed": 2.0, "type": ActionType.BEAST_ACT, "damage": beast_dmg, "target": target})

	# 敌人攻击
	for enemy in current_wave_enemies:
		if enemy.is_alive:
			raw_actions.append({"speed": enemy.attack_interval, "type": ActionType.ENEMY_ATTACK, "enemy": enemy, "target": player})

	# 按出手速度排序（快的先动）
	raw_actions.sort_custom(func(a, b): return a.speed < b.speed)

	action_queue = raw_actions
	action_queue.append({"type": ActionType.ROUND_END, "speed": 999})

func execute_next_action() -> Dictionary:
	if state == BattleState.VICTORY or state == BattleState.DEFEAT:
		return {"done": true, "text": "", "wave_cleared": false, "battle_ended": true, "victory": state == BattleState.VICTORY}

	if action_queue.is_empty():
		if _all_enemies_dead(): _on_wave_cleared(); return {"done": true, "text": "波次清除", "wave_cleared": true, "battle_ended": false, "victory": false}
		_init_round()
		if action_queue.is_empty(): return {"done": true, "text": "", "wave_cleared": false, "battle_ended": false, "victory": false}

	var action = action_queue.pop_front(); action_index += 1

	match action["type"]:
		ActionType.TECHNIQUE:   return _do_technique(action)
		ActionType.ENEMY_ATTACK: return _do_enemy_attack(action)
		ActionType.BEAST_ACT:   return _do_beast(action)
		ActionType.ROUND_END:   return _do_round_end()
		_: return {"done": true, "text": "", "wave_cleared": false, "battle_ended": false, "victory": false}

# ============================================================
# 行动执行
# ============================================================
func _do_technique(action: Dictionary) -> Dictionary:
	var tech_data = action["tech_data"]; var tech_level = action["tech_level"]
	var idx = action["tech_index"]; var target = action["target"]

	# 目标已死则换目标
	if not target.is_alive:
		target = _random_alive_enemy()
		if target == null: return {"done": true, "text": "", "wave_cleared": false, "battle_ended": false, "victory": false}

	var raw = player.get_technique_damage(tech_data, tech_level)
	var dmg = target.take_damage(raw)
	player.mark_technique_used(idx)

	var text = "修士释放 %s Lv.%d → %s %.0f伤害 [敌HP:%.0f/%.0f]" % [tech_data.display_name, tech_level, target.display_name, dmg, target.current_hp, target.max_hp]
	if not target.is_alive:
		text += " 击杀！"; EventBus.enemy_killed.emit(target.unit_id)
	if log_enabled: _add_log(text)
	return {"done": true, "text": text, "wave_cleared": false, "battle_ended": false, "victory": false}

func _do_enemy_attack(action: Dictionary) -> Dictionary:
	var enemy: BattleEnemy = action["enemy"]
	if not enemy.is_alive:
		if log_enabled: _add_log("%s 已死，跳过" % enemy.display_name)
		return {"done": true, "text": "", "wave_cleared": false, "battle_ended": false, "victory": false}

	var raw = enemy.get_damage_to(player)
	var dmg = player.take_damage(raw)

	var text = "%s 攻击 → 修士 %.0f伤害 [修士HP:%.0f/%.0f]" % [enemy.display_name, dmg, player.current_hp, player.max_hp]
	if log_enabled: _add_log(text)

	if not player.is_alive:
		_add_log("修士倒下！")
		end_battle(false)
		return {"done": true, "text": text + " 修士倒下！", "wave_cleared": false, "battle_ended": true, "victory": false}

	return {"done": true, "text": text, "wave_cleared": false, "battle_ended": false, "victory": false}

func _do_beast(action: Dictionary) -> Dictionary:
	var target = action["target"]
	if not target.is_alive:
		target = _random_alive_enemy()
		if target == null: return {"done": true, "text": "", "wave_cleared": false, "battle_ended": false, "victory": false}
	var dmg = target.take_damage(action["damage"])

	var text = "灵兽攻击 → %s %.0f伤害 [敌HP:%.0f/%.0f]" % [target.display_name, dmg, target.current_hp, target.max_hp]
	if not target.is_alive: text += " 击杀！"; EventBus.enemy_killed.emit(target.unit_id)
	if log_enabled: _add_log(text)
	return {"done": true, "text": text, "wave_cleared": false, "battle_ended": false, "victory": false}

func _do_round_end() -> Dictionary:
	# 丹药检查
	for entry in player.equipped_elixirs:
		var data = entry["data"]
		if data.auto_trigger_hp_ratio > 0 and player.get_hp_ratio() <= data.auto_trigger_hp_ratio:
			var heal = data.get_effect_at_level(entry["level"])
			player.current_hp = min(player.current_hp + heal, player.max_hp)
			if log_enabled: _add_log("丹药触发: 回复 %.0f" % heal)
			return {"done": true, "text": "丹药回复%.0f" % heal, "wave_cleared": false, "battle_ended": false, "victory": false}

	_cleanup_dead()

	if not player.is_alive:
		if log_enabled: _add_log("战斗败北")
		end_battle(false)
		return {"done": true, "text": "战斗败北", "wave_cleared": false, "battle_ended": true, "victory": false}

	if _all_enemies_dead():
		return {"done": true, "text": "波次清除", "wave_cleared": true, "battle_ended": false, "victory": false}

	# 回合冷却推进
	player.update_cooldowns(1.0)
	for enemy in current_wave_enemies:
		if enemy.is_alive: enemy.update_timer(1.0)

	_init_round()
	return {"done": true, "text": "第%d回合" % round_number, "wave_cleared": false, "battle_ended": false, "victory": false}

# ============================================================
func _on_wave_cleared():
	EventBus.wave_cleared.emit(current_wave_index)
	if state == BattleState.FIGHTING: state = BattleState.WAVE_CLEAR

func end_battle(won: bool):
	state = BattleState.VICTORY if won else BattleState.DEFEAT
	if won:
		var rewards = {"spirit_stones": dungeon.reward_spirit_stones, "cultivation": dungeon.reward_cultivation}
		EventBus.battle_won.emit(rewards)
	else:
		EventBus.battle_lost.emit()

func get_rewards() -> Dictionary:
	return {"spirit_stones": dungeon.reward_spirit_stones, "cultivation": dungeon.reward_cultivation}

func needs_choice() -> bool: return state == BattleState.WAVE_CLEAR
func get_choice_count() -> int: return current_wave_config.choice_count if current_wave_config else 0
func skip_choice() -> void: state = BattleState.FIGHTING

func get_status() -> Dictionary:
	return {"state": state, "wave": current_wave_index, "total_waves": total_waves, "player_hp": player.current_hp, "player_max_hp": player.max_hp, "enemies_alive": _count_alive(), "enemies_total": current_wave_enemies.size(), "round": round_number}

# ============================================================
func _random_alive_enemy():
	var a = []
	for e in current_wave_enemies:
		if e.is_alive: a.append(e)
	if a.is_empty(): return null
	a.shuffle(); return a[0]

func _all_enemies_dead() -> bool: return _count_alive() == 0

func _count_alive() -> int:
	var c = 0
	for e in current_wave_enemies:
		if e.is_alive: c += 1
	return c

func _cleanup_dead():
	var rm = []
	for i in current_wave_enemies.size():
		if not current_wave_enemies[i].is_alive: rm.append(i)
	for i in range(rm.size() - 1, -1, -1):
		current_wave_enemies.remove_at(rm[i])

func _add_log(msg: String):
	battle_log.append(msg)
	print("[战斗] " + msg)
