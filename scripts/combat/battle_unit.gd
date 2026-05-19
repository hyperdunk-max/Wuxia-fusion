# BattleUnit — 战斗单位基类
# 玩家和妖兽共用
class_name BattleUnit
extends RefCounted

var unit_id: String              # 单位ID (technique/enemy id)
var display_name: String

# 战斗属性
var max_hp: float
var current_hp: float
var attack: float
var defense: float
var speed: float                 # 影响攻击间隔

# 攻击间隔
var attack_interval: float       # 基础攻击间隔（秒）
var attack_timer: float = 0.0    # 当前计时器

# 状态
var is_alive: bool = true
var is_stunned: bool = false     # 晕眩
var debuffs: Array[Dictionary] = []  # [{id, duration, value}]
var buffs: Array[Dictionary] = []    # [{id, duration, value}]

# 特殊能力
var special_ability_id: String = ""
var is_boss: bool = false
var size_multiplier: float = 1.0


func _init(p_id: String, p_name: String, p_hp: float, p_atk: float, p_def: float, p_interval: float):
	unit_id = p_id
	display_name = p_name
	max_hp = p_hp
	current_hp = p_hp
	attack = p_atk
	defense = p_def
	speed = 1.0
	attack_interval = p_interval
	attack_timer = attack_interval  # 开局就绪

# 准备攻击（计时器归零时调用）
func wants_to_attack() -> bool:
	return is_alive and not is_stunned and attack_timer <= 0.0

# 更新计时器
func update_timer(delta: float) -> void:
	if not is_alive:
		return
	if attack_timer > 0.0:
		attack_timer -= (delta * speed)
	if is_stunned:
		# 检查 debuff 是否结束
		_process_debuffs(delta)

# 受到伤害
func take_damage(damage: float) -> float:
	var actual = max(damage - defense, 1.0)
	actual *= _get_debuff_multiplier("vulnerable")
	current_hp -= actual
	if current_hp <= 0:
		current_hp = 0
		is_alive = false
	return actual

# 添加buff
func add_buff(buff_id: String, duration: float, value: float) -> void:
	buffs.append({"id": buff_id, "duration": duration, "value": value, "elapsed": 0.0})

# 添加debuff
func add_debuff(debuff_id: String, duration: float, value: float) -> void:
	debuffs.append({"id": debuff_id, "duration": duration, "value": value, "elapsed": 0.0})

func _process_debuffs(delta: float) -> void:
	var expired = []
	for i in debuffs.size():
		debuffs[i]["elapsed"] += delta
		if debuffs[i]["elapsed"] >= debuffs[i]["duration"]:
			expired.append(i)
	for i in expired:
		debuffs.remove_at(i)

	if debuffs.is_empty():
		is_stunned = false

func _get_debuff_multiplier(debuff_id: String) -> float:
	for d in debuffs:
		if d["id"] == debuff_id:
			return d["value"]
	return 1.0

func get_hp_ratio() -> float:
	return current_hp / max_hp if max_hp > 0 else 0.0

func reset() -> void:
	current_hp = max_hp
	is_alive = true
	is_stunned = false
	debuffs.clear()
	buffs.clear()
	attack_timer = attack_interval
