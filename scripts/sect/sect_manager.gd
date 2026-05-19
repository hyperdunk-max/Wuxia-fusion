# SectManager — 宗门经营（Autoload 单例）
extends Node

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_defaults()

func _ensure_defaults() -> void:
	var defaults = {
		Constants.BuildingType.SPIRIT_HALL: 1,
		Constants.BuildingType.LIBRARY: 0,
		Constants.BuildingType.ALCHEMY: 0,
		Constants.BuildingType.ARENA: 0,
		Constants.BuildingType.BEAST_GARDEN: 0,
		Constants.BuildingType.GUARD_ARRAY: 0,
	}
	for type_key in defaults:
		if not SaveManager.data.sect_buildings.has(type_key):
			SaveManager.data.sect_buildings[type_key] = defaults[type_key]

func get_building_level(type: int) -> int:
	return SaveManager.data.sect_buildings.get(type, 0)

func get_upgrade_cost(type: int) -> Dictionary:
	var level = get_building_level(type)
	return {
		"spirit_stones": 50 * (level + 1),
		"realm_required": level,
		"next_level": level + 1,
	}

func upgrade_building(type: int) -> Dictionary:
	var level = get_building_level(type)
	var cost = get_upgrade_cost(type)

	if SaveManager.data.spirit_stones < cost.spirit_stones:
		return {"success": false, "message": "灵石不足", "new_level": level}
	if SaveManager.data.realm_level < cost.realm_required:
		return {"success": false, "message": "境界不足", "new_level": level}

	SaveManager.data.spirit_stones -= cost.spirit_stones
	SaveManager.data.sect_buildings[type] = level + 1
	EventBus.building_upgraded.emit(type, level + 1)
	return {"success": true, "message": "升级成功", "new_level": level + 1}

func calculate_karma() -> int:
	var karma = 0
	karma += SaveManager.data.completed_dungeons.size() * 10
	if DataManager.techniques.size() > 0:
		var discovered = 0
		for id in DataManager.techniques.keys():
			if SaveManager.data.tome_progress.get(id, false):
				discovered += 1
		karma += int(float(discovered) / float(DataManager.techniques.size()) * 100)
	for level in SaveManager.data.sect_buildings.values():
		karma += level * 5
	karma += SaveManager.data.realm_level * 20
	SaveManager.data.sect_karma = karma
	EventBus.karma_changed.emit(karma)
	return karma

func get_building_summary() -> Array[Dictionary]:
	var names = {0: "灵脉殿", 1: "藏经阁", 2: "丹房", 3: "演道场", 4: "灵兽园", 5: "护山大阵"}
	var result: Array[Dictionary] = []
	for type_key in names:
		var level = get_building_level(type_key)
		var cost = get_upgrade_cost(type_key)
		result.append({"type": type_key, "name": names[type_key], "level": level, "cost_stones": cost.spirit_stones, "realm_required": cost.realm_required})
	return result
