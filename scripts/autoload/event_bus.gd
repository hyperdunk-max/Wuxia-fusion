# EventBus — 全局事件总线
# 系统间通过信号通信，不直接引用，实现解耦
extends Node

# ============================================================
# 合成事件
# ============================================================
signal card_spawned(cell_pos: Vector2i, card_data: Dictionary)
signal card_moved(from_pos: Vector2i, to_pos: Vector2i)
signal card_merged(card_id: String, old_level: int, new_level: int)
signal card_fused(recipe_id: String, result_card_id: String)
signal card_recycled(card_id: String, level: int, refund_amount: int)
signal generator_triggered(generator_id: String, uses_remaining: int)
signal generator_cooldown_started(generator_id: String, duration: float)
signal generator_cooldown_ended(generator_id: String)
signal board_full()

# ============================================================
# 神通槽事件
# ============================================================
signal slot_equipped(slot_index: int, card_data: Dictionary)
signal slot_unequipped(slot_index: int)
signal build_ready(build: Array[Dictionary])

# ============================================================
# 战斗事件
# ============================================================
signal battle_started(dungeon_id: String)
signal wave_started(wave_num: int, total_waves: int)
signal wave_cleared(wave_num: int)
signal enemy_killed(enemy_id: String)
signal player_hp_changed(current_hp: float, max_hp: float)
signal battle_won(rewards: Dictionary)
signal battle_lost()

# ============================================================
# 肉鸽抉择事件
# ============================================================
signal choice_presented(choices: Array[Dictionary])
signal choice_selected(choice_id: String)

# ============================================================
# 境界事件
# ============================================================
signal cultivation_gained(amount: int)
signal realm_breakable(next_realm: int)
signal realm_breakthrough_attempted(realm: int, success: bool)
signal realm_breakthrough(new_realm: int)

# ============================================================
# 宗门事件
# ============================================================
signal building_upgraded(building_id: int, new_level: int)
signal karma_changed(new_karma: int)

# ============================================================
# 资源事件
# ============================================================
signal stamina_changed(current: int, max_stamina: int)
signal spirit_stones_changed(amount: int)

# ============================================================
# 图鉴事件
# ============================================================
signal tome_entry_unlocked(card_id: String)
signal fusion_recipe_discovered(recipe_id: String)

# ============================================================
# 游戏状态事件
# ============================================================
signal game_state_changed(old_state: int, new_state: int)
signal game_saved(slot: int)
signal game_loaded(slot: int)
