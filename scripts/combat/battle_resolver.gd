# BattleResolver — 战斗结算器
# 处理伤害计算、属性修正
class_name BattleResolver
extends RefCounted

# 系统克制倍率表
const COUNTER_MULTIPLIER: float = 1.3

# 计算功法对妖兽的实际伤害
func calc_technique_damage(tech_data: TechniqueData, tech_level: int, player: BattlePlayer, target: BattleEnemy) -> float:
	var base = player.get_technique_damage(tech_data, tech_level)

	# 系统克制加成
	var counter_mult = get_counter_multiplier(tech_data.system, target)

	# 随机浮动 ±10%
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var variance = rng.randf_range(0.9, 1.1)

	return base * counter_mult * variance

# 获取克制倍率
func get_counter_multiplier(tech_system: int, enemy: BattleEnemy) -> float:
	# 简化: 检查技术体系是否克制目标
	# TODO: 敌人应该有 system 属性来确定克制关系
	return 1.0

# 计算伤害减免（防御力）
func calc_damage_reduction(defense: float) -> float:
	# 公式: 减伤率 = defense / (defense + 50)
	return defense / (defense + 50.0)

# 实际受到伤害
func calc_actual_damage(raw_damage: float, target_defense: float) -> float:
	var reduction = calc_damage_reduction(target_defense)
	return max(raw_damage * (1.0 - reduction), 1.0)

# 检查暴击
func check_critical(crit_rate: float = 0.05) -> bool:
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	return rng.randf() < crit_rate

# 暴击倍率
func crit_multiplier() -> float:
	return 2.0
