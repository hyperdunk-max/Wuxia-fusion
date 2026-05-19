# DataManager — 从 CSV 配置文件加载游戏数据
extends Node

const CSV = preload("res://scripts/utils/csv_loader.gd")

# 缓存
var techniques: Dictionary = {}         # id -> TechniqueData
var artifacts: Dictionary = {}
var elixirs: Dictionary = {}
var beasts: Dictionary = {}
var fusion_recipes: Dictionary = {}     # key -> FusionRecipe
var fusion_recipes_by_result: Dictionary = {}
var dungeons: Dictionary = {}           # id -> DungeonData
var realms: Dictionary = {}             # level(int) -> RealmData
var generators: Dictionary = {}         # id -> GeneratorData
var enemies: Dictionary = {}            # id -> EnemyData
var choices: Dictionary = {}

var _loaded: bool = false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

func load_all_data() -> void:
	if _loaded: return

	_load_techniques()
	_load_enemies()
	_load_realms()
	_load_generators()
	_load_dungeons()

	_loaded = true
	print("DataManager: 加载完成 - %d功法 %d生成器 %d妖兽 %d秘境 %d境界" % [
		techniques.size(), generators.size(), enemies.size(), dungeons.size(), realms.size()
	])

# ============================================================
# 查询接口
# ============================================================
func get_technique(id: String): return techniques.get(id, null)
func get_artifact(id: String):   return artifacts.get(id, null)
func get_elixir(id: String):     return elixirs.get(id, null)
func get_beast(id: String):      return beasts.get(id, null)
func get_generator(id: String):  return generators.get(id, null)
func get_enemy(id: String):      return enemies.get(id, null)
func get_dungeon(id: String):    return dungeons.get(id, null)
func get_realm(level: int):      return realms.get(level, null)
func get_choice(id: String):     return choices.get(id, null)

func get_fusion_recipe_by_materials(a: String, b: String):
	return fusion_recipes.get(FusionRecipe.make_key(a, b), null)

func get_fusion_recipes_by_result(id: String) -> Array:
	return fusion_recipes_by_result.get(id, [])

func get_all_fusion_keys() -> Array:
	return fusion_recipes.keys()

# ============================================================
# CSV 加载
# ============================================================
func _load_techniques() -> void:
	var rows = CSV.load("res://config/techniques.csv")
	for row in rows:
		var t = TechniqueData.new()
		t.id = row["id"]
		t.display_name = row["display_name"]
		t.description = row.get("description", "")
		t.system = CSV.get_int(row, "system")
		t.rarity = CSV.get_int(row, "rarity")
		t.base_damage = CSV.get_float(row, "base_damage")
		t.cooldown = CSV.get_float(row, "cooldown")
		t.aoe_radius = CSV.get_int(row, "aoe_radius")
		t.icon_color = CSV.get_color(row, "icon_color")
		techniques[t.id] = t

func _load_enemies() -> void:
	var rows = CSV.load("res://config/enemies.csv")
	for row in rows:
		var e = EnemyData.new()
		e.id = row["id"]
		e.display_name = row["display_name"]
		e.description = row.get("description", "")
		e.base_hp = CSV.get_float(row, "base_hp")
		e.base_attack = CSV.get_float(row, "base_attack")
		e.base_defense = CSV.get_float(row, "base_defense")
		e.attack_cooldown = CSV.get_float(row, "attack_cooldown")
		e.is_boss = CSV.get_bool(row, "is_boss")
		e.size_multiplier = CSV.get_float(row, "size_multiplier", 1.0)
		e.icon_color = CSV.get_color(row, "icon_color")
		enemies[e.id] = e

func _load_realms() -> void:
	var rows = CSV.load("res://config/realms.csv")
	for row in rows:
		var r = RealmData.new()
		r.realm_level = CSV.get_int(row, "realm_level")
		r.display_name = row["display_name"]
		r.required_cultivation = CSV.get_int(row, "required_cultivation")
		r.tribulation_rate = CSV.get_float(row, "tribulation_rate")
		r.unlock_systems = CSV.get_int_array(row, "unlock_systems")
		r.unlock_generators = CSV.get_str_array(row, "unlock_generators")
		r.skill_slot_count = CSV.get_int(row, "skill_slot_count", 3)
		r.board_rows = CSV.get_int(row, "board_rows", 5)
		r.board_cols = CSV.get_int(row, "board_cols", 6)
		r.fusion_grade_unlock = CSV.get_int(row, "fusion_grade_unlock", -1)
		realms[r.realm_level] = r

func _load_generators() -> void:
	# 加载生成器定义
	var gen_rows = CSV.load("res://config/generators.csv")
	for row in gen_rows:
		var g = GeneratorData.new()
		g.id = row["id"]
		g.display_name = row["display_name"]
		g.description = row.get("description", "")
		g.system = CSV.get_int(row, "system")
		g.uses_before_cooldown = CSV.get_int(row, "uses_before_cooldown", 6)
		g.cooldown_seconds = CSV.get_float(row, "cooldown_seconds", 30.0)
		g.spawn_table = []
		generators[g.id] = g

	# 加载生成器产出表
	var spawn_rows = CSV.load("res://config/generator_spawn.csv")
	for row in spawn_rows:
		var gen_id = row["generator_id"]
		if not generators.has(gen_id):
			continue
		var gen = generators[gen_id] as GeneratorData
		var entry = GeneratorData.GeneratorSpawnEntry.new(
			row["card_id"],
			CSV.get_int(row, "card_type"),
			CSV.get_float(row, "weight"),
			CSV.get_int(row, "min_level"),
			CSV.get_int(row, "max_level")
		)
		gen.spawn_table.append(entry)

func _load_dungeons() -> void:
	# 加载秘境定义
	var d_rows = CSV.load("res://config/dungeons.csv")
	for row in d_rows:
		var d = DungeonData.new()
		d.id = row["id"]
		d.display_name = row["display_name"]
		d.chapter = CSV.get_int(row, "chapter", 1)
		d.realm_required = CSV.get_int(row, "realm_required")
		d.stamina_cost = CSV.get_int(row, "stamina_cost", 5)
		d.choice_pool_id = row.get("choice_pool_id", "")
		d.reward_spirit_stones = CSV.get_int(row, "reward_spirit_stones")
		d.reward_cultivation = CSV.get_int(row, "reward_cultivation")
		d.description = row.get("description", "")
		d.waves = []
		dungeons[d.id] = d

	# 加载波次配置
	var w_rows = CSV.load("res://config/dungeon_waves.csv")
	for row in w_rows:
		var d_id = row["dungeon_id"]
		if not dungeons.has(d_id):
			continue
		var dungeon = dungeons[d_id] as DungeonData
		var is_boss = CSV.get_bool(row, "boss_wave")

		var wc = WaveConfig.new()
		wc.wave_name = row["wave_name"]
		wc.choice_count = CSV.get_int(row, "choice_count", 1)

		# 解析敌人 JSON
		var enemies_json_str = row.get("enemies_json", "[]")
		var json = JSON.new()
		if json.parse(enemies_json_str) == OK:
			var enemy_list = json.get_data()
			for e_data in enemy_list:
				var entry = load("res://scripts/data/enemy_spawn_entry.gd").new(
					e_data.get("enemy_id", ""),
					e_data.get("count", 1),
					e_data.get("level_mod", 1.0)
				)
				wc.enemies.append(entry)

		if is_boss:
			dungeon.boss = wc
		else:
			dungeon.waves.append(wc)
