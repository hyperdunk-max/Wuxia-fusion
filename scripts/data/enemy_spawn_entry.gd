# EnemySpawnEntry — 妖兽出生条目
class_name EnemySpawnEntry
extends RefCounted

var enemy_id: String = ""
var count: int = 1
var level_modifier: float = 1.0

func _init(p_enemy_id: String = "", p_count: int = 1, p_level_mod: float = 1.0):
	enemy_id = p_enemy_id
	count = p_count
	level_modifier = p_level_mod
