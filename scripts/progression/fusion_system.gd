# FusionSystem — 功法融合作系统（Autoload 单例）
extends Node

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

func record_fusion(recipe_id: String, result_card_id: String) -> void:
	if SaveManager.data.fusion_discovered.has(recipe_id):
		return
	SaveManager.data.fusion_discovered[recipe_id] = true
	EventBus.fusion_recipe_discovered.emit(recipe_id)
	if not SaveManager.data.tome_progress.has(result_card_id):
		SaveManager.data.tome_progress[result_card_id] = true
		EventBus.tome_entry_unlocked.emit(result_card_id)

func record_technique(card_id: String) -> void:
	if SaveManager.data.tome_progress.has(card_id):
		return
	SaveManager.data.tome_progress[card_id] = true
	EventBus.tome_entry_unlocked.emit(card_id)

func is_fusion_discovered(recipe_id: String) -> bool:
	return SaveManager.data.fusion_discovered.get(recipe_id, false)

func is_technique_recorded(card_id: String) -> bool:
	return SaveManager.data.tome_progress.get(card_id, false)

func get_tome_stats() -> Dictionary:
	var discovered_tech = 0
	for id in DataManager.techniques.keys():
		if SaveManager.data.tome_progress.get(id, false):
			discovered_tech += 1
	return {
		"techniques_discovered": discovered_tech,
		"techniques_total": DataManager.techniques.size(),
		"fusions_discovered": SaveManager.data.fusion_discovered.size(),
		"fusions_total": DataManager.fusion_recipes.size(),
	}
