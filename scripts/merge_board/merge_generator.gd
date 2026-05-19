# MergeGenerator — 生成器运行时对象
# 管理生成器的冷却、使用次数、升级状态
class_name MergeGenerator
extends RefCounted

var generator_id: String             # 对应 GeneratorData.id
var data_ref: GeneratorData          # GeneratorData 引用
var level: int = 1                   # 生成器等级

# 运行时冷却状态
var uses_remaining: int              # 当前剩余可用次数（冷却前）
var total_uses: int                  # 总次数（升级后增加）
var on_cooldown: bool = false
var cooldown_remaining: float = 0.0  # 剩余冷却时间（秒）
var cooldown_total: float            # 总冷却时间

func _init(p_data: GeneratorData):
	data_ref = p_data
	generator_id = p_data.id
	recalculate()

# 升级后重新计算参数
func recalculate() -> void:
	total_uses = data_ref.uses_before_cooldown + level - 1
	uses_remaining = total_uses
	cooldown_total = max(data_ref.cooldown_seconds - (level - 1) * 3.0, 10.0)
	on_cooldown = false
	cooldown_remaining = 0.0

# 尝试使用生成器，返回是否成功
func try_use() -> bool:
	if on_cooldown:
		return false
	if uses_remaining <= 0:
		return false

	uses_remaining -= 1
	if uses_remaining <= 0:
		start_cooldown()
	return true

func start_cooldown() -> void:
	on_cooldown = true
	cooldown_remaining = cooldown_total

# 每帧更新冷却（由 MergeBoard 驱动）
func update_cooldown(delta: float) -> bool:
	# 返回 true 表示冷却刚刚结束
	if not on_cooldown:
		return false

	cooldown_remaining -= delta
	if cooldown_remaining <= 0.0:
		on_cooldown = false
		cooldown_remaining = 0.0
		uses_remaining = total_uses
		return true
	return false

# 升级生成器
func upgrade() -> void:
	level += 1
	recalculate()

# 获取产出池（已根据等级调整）
func roll_card(rng: RandomNumberGenerator = null) -> GeneratorData.GeneratorSpawnEntry:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	return data_ref.roll_card(rng)

func get_cooldown_ratio() -> float:
	if not on_cooldown or cooldown_total <= 0.0:
		return 0.0
	return cooldown_remaining / cooldown_total

func get_uses_ratio() -> float:
	if total_uses <= 0:
		return 0.0
	return float(uses_remaining) / float(total_uses)

func to_dict() -> Dictionary:
	return {
		"generator_id": generator_id,
		"level": level,
		"uses_remaining": uses_remaining,
		"on_cooldown": on_cooldown,
		"cooldown_remaining": cooldown_remaining,
	}

func from_dict(d: Dictionary) -> void:
	level = d.get("level", 1)
	uses_remaining = d.get("uses_remaining", total_uses)
	on_cooldown = d.get("on_cooldown", false)
	cooldown_remaining = d.get("cooldown_remaining", 0.0)
