# RealmData — 境界定义 Resource
class_name RealmData
extends Resource

@export var realm_level: int = 0             # Realm enum 值
@export var display_name: String = ""
@export var required_cultivation: int = 0    # 突破所需修炼值
@export var tribulation_rate: float = 0.0    # 渡劫失败率 (0.0~1.0)

# 突破后解锁
@export var unlock_systems: Array = []              # 解锁的道法体系 (TaoSystem)
@export var unlock_generators: Array = []          # 解锁的生成器ID
@export var skill_slot_count: int = 3               # 解锁的神通槽数
@export var board_rows: int = 5                     # 棋盘行数
@export var board_cols: int = 6                     # 棋盘列数
@export var fusion_grade_unlock: int = -1           # 解锁的融合等级 (FusionGrade, -1=不新解锁)

@export var description: String = ""
