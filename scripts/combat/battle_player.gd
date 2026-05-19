# BattlePlayer — 玩家战斗单位
class_name BattlePlayer
extends BattleUnit

# 装备列表（从棋盘Build加载）
var equipped_techniques: Array[Dictionary] = []    # [{card_id, level, data_ref}]
var equipped_artifacts: Array[Dictionary] = []
var equipped_elixirs: Array[Dictionary] = []
var equipped_beasts: Array[Dictionary] = []

# 战斗运行时
var technique_index: int = 0          # 当前轮到哪个功法
var technique_cooldowns: Array[float] = []  # 每个功法的剩余CD

# 被动效果（从肉鸽选择获得）
var passives: Array[Dictionary] = []  # [{passive_id, value}]

# 神通槽数量
var max_slots: int = 3

func _init(p_max_hp: float = 100.0, p_atk: float = 10.0, p_def: float = 5.0, p_slots: int = 3):
	super._init("player", "修士", p_max_hp, p_atk, p_def, 1.0)
	max_slots = p_slots
	equipped_techniques = []
	equipped_artifacts = []
	equipped_elixirs = []
	equipped_beasts = []
	technique_cooldowns = []
	technique_index = 0

# 从棋盘Build加载装备
func load_build(build: Array[Dictionary], data_manager: Node) -> void:
	for entry in build:
		var card_type = entry.get("card_type", 0)
		var card_id = entry.get("card_id", "")
		var level = entry.get("level", 1)

		match card_type:
			Constants.CardType.TECHNIQUE:
				var data = data_manager.get_technique(card_id)
				if data:
					equipped_techniques.append({"card_id": card_id, "level": level, "data": data})
			Constants.CardType.ARTIFACT:
				var data = data_manager.get_artifact(card_id)
				if data:
					equipped_artifacts.append({"card_id": card_id, "level": level, "data": data})
					_apply_artifact_stats(data, level)
			Constants.CardType.ELIXIR:
				var data = data_manager.get_elixir(card_id)
				if data:
					equipped_elixirs.append({"card_id": card_id, "level": level, "data": data})
			Constants.CardType.BEAST:
				var data = data_manager.get_beast(card_id)
				if data:
					equipped_beasts.append({"card_id": card_id, "level": level, "data": data})

	# 初始化功法冷却队列
	technique_cooldowns = []
	technique_cooldowns.resize(equipped_techniques.size())
	for i in equipped_techniques.size():
		var tech = equipped_techniques[i]
		technique_cooldowns[i] = tech["data"].cooldown  # 开局就绪

func _apply_artifact_stats(data: ArtifactData, level: int) -> void:
	attack += data.get_atk_at_level(level)
	defense += data.get_def_at_level(level)
	max_hp += data.get_hp_at_level(level)
	current_hp = max_hp  # 加载时满血

# 获取当前可释放的功法（CD就绪的）
func get_ready_technique() -> Dictionary:
	if equipped_techniques.is_empty():
		return {}

	# 从当前索引开始循环查找就绪功法
	var start = technique_index
	for _i in equipped_techniques.size():
		var idx = (start + _i) % equipped_techniques.size()
		if technique_cooldowns[idx] <= 0.0:
			return {
				"index": idx,
				"card_id": equipped_techniques[idx]["card_id"],
				"level": equipped_techniques[idx]["level"],
				"data": equipped_techniques[idx]["data"]
			}
	return {}

# 释放功法后设置冷却，移到下一个功法
func mark_technique_used(index: int) -> void:
	var tech = equipped_techniques[index]
	technique_cooldowns[index] = tech["data"].cooldown
	technique_index = (index + 1) % equipped_techniques.size()

func update_cooldowns(delta: float) -> void:
	for i in technique_cooldowns.size():
		if technique_cooldowns[i] > 0.0:
			technique_cooldowns[i] -= delta

# 检查丹药自动触发
func check_elixir_triggers() -> Dictionary:
	for entry in equipped_elixirs:
		var data: ElixirData = entry["data"]
		if data.auto_trigger_hp_ratio > 0 and get_hp_ratio() <= data.auto_trigger_hp_ratio:
			var level = entry["level"]
			return {"card_id": entry["card_id"], "level": level, "data": data}
	return {}

# 获取灵兽的总攻击贡献
func get_beast_attack_contribution() -> float:
	var total: float = 0.0
	for entry in equipped_beasts:
		var data: BeastData = entry["data"]
		var level = entry["level"]
		if data.behavior == BeastData.BeastBehavior.ATTACK:
			total += data.get_attack_at_level(level)
	return total

# 检查灵兽光环效果
func get_beast_aura_effects() -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	for entry in equipped_beasts:
		var data: BeastData = entry["data"]
		if data.behavior == BeastData.BeastBehavior.SUPPORT and not data.aura_effect_id.is_empty():
			effects.append({"aura_id": data.aura_effect_id, "level": entry["level"]})
	return effects

# 计算实际攻击力（含功法等级倍率）
func get_technique_damage(tech_data: TechniqueData, level: int) -> float:
	var base = tech_data.get_damage_at_level(level)
	# 应用法宝加成
	return base + attack

# 添加被动效果
func add_passive(passive_id: String, value: float) -> void:
	passives.append({"passive_id": passive_id, "value": value})
	_apply_passive_effect(passive_id, value)

func _apply_passive_effect(passive_id: String, value: float) -> void:
	match passive_id:
		"atk_boost":
			attack *= (1.0 + value)
		"def_boost":
			defense *= (1.0 + value)
		"hp_boost":
			max_hp *= (1.0 + value)
			current_hp = min(current_hp * (1.0 + value), max_hp)
		"speed_boost":
			speed += value

# 重置（用于新一局）
func reset_for_new_battle() -> void:
	reset()
	passives.clear()
	technique_cooldowns = []
	technique_cooldowns.resize(equipped_techniques.size())
	for i in equipped_techniques.size():
		var tech = equipped_techniques[i]
		technique_cooldowns[i] = tech["data"].cooldown
	technique_index = 0
