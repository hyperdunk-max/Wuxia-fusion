# BattleEnemy — 妖兽战斗单位
class_name BattleEnemy
extends BattleUnit

var enemy_data: EnemyData

func _init(p_data: EnemyData, p_level_mod: float = 1.0):
	enemy_data = p_data
	var hp = p_data.base_hp * p_level_mod
	var atk = p_data.base_attack * p_level_mod
	var def = p_data.base_defense * p_level_mod
	var interval = p_data.attack_cooldown
	super._init(p_data.id, p_data.display_name, hp, atk, def, interval)

	is_boss = p_data.is_boss
	size_multiplier = p_data.size_multiplier

	if not p_data.special_ability_id.is_empty():
		special_ability_id = p_data.special_ability_id

# 计算对目标造成的伤害
func get_damage_to(target: BattleUnit) -> float:
	var raw = attack
	# Boss 额外伤害倍率
	if is_boss:
		raw *= 1.25
	return raw
