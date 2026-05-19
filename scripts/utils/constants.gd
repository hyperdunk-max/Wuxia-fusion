# constants.gd — 全局枚举与常量
class_name Constants
extends RefCounted

# ============================================================
# 卡牌类型
# ============================================================
enum CardType {
	TECHNIQUE = 0,    # 功法卡
	ARTIFACT = 1,     # 法宝卡
	ELIXIR = 2,       # 丹药卡
	BEAST = 3,        # 灵兽卡
}

# ============================================================
# 道法体系
# ============================================================
enum TaoSystem {
	WU_XING = 0,      # 五行
	SWORD = 1,        # 剑诀
	THUNDER = 2,      # 雷法
	POISON = 3,       # 毒蛊
	ARRAY = 4,        # 阵法
	BEAST_SYS = 5,    # 灵兽
}

const TAO_SYSTEM_NAMES: Dictionary = {
	0: "五行", 1: "剑诀", 2: "雷法",
	3: "毒蛊", 4: "阵法", 5: "灵兽",
}

const TAO_COLORS: Dictionary = {
	0: Color.RED,         # 五行 — 赤
	1: Color.CORNFLOWER_BLUE,   # 剑诀 — 青
	2: Color.YELLOW,       # 雷法 — 金
	3: Color.GREEN,        # 毒蛊 — 绿
	4: Color.PURPLE,       # 阵法 — 紫
	5: Color.ORANGE,       # 灵兽 — 橙
}

# 流派克制表: system -> system_weak_against
const SYSTEM_COUNTER: Dictionary = {
	0: 3,  # 五行 克 毒蛊
	1: 4,  # 剑诀 克 阵法
	2: 5,  # 雷法 克 灵兽
	3: 1,  # 毒蛊 克 剑诀
	4: 2,  # 阵法 克 雷法
	5: 0,  # 灵兽 克 五行
}

# ============================================================
# 稀有度
# ============================================================
enum Rarity {
	MORTAL = 0,       # 凡品 — 白
	SPIRIT = 1,       # 灵品 — 蓝
	IMMORTAL = 2,     # 仙品 — 紫
	CHAOS = 3,        # 混沌 — 金
}

const RARITY_NAMES: Dictionary = {
	0: "凡品", 1: "灵品", 2: "仙品", 3: "混沌",
}

const RARITY_COLORS: Dictionary = {
	0: Color.WHITE,
	1: Color.CORNFLOWER_BLUE,
	2: Color.PURPLE,
	3: Color.GOLD,
}

# ============================================================
# 融合等级
# ============================================================
enum FusionGrade {
	SPIRIT_RANK = 0,    # 灵级 (普通二合自动记录)
	IMMORTAL_RANK = 1,  # 仙级 (双体系融合)
	CHAOS_RANK = 2,     # 混沌级 (三体系以上, 隐藏)
}

# ============================================================
# 境界 (Realm)
# ============================================================
enum Realm {
	QI_REFINING = 0,   # 练气
	FOUNDATION = 1,    # 筑基
	GOLDEN_CORE = 2,   # 金丹
	NASCENT_SOUL = 3,  # 元婴
	SPIRIT_SEVERING = 4, # 化神
	TRIBULATION = 5,   # 渡劫
	GREAT_ASCENSION = 6, # 大乘
}

const REALM_NAMES: Array[String] = [
	"练气", "筑基", "金丹", "元婴", "化神", "渡劫", "大乘",
]

# 每个境界解锁的神通槽数
const REALM_SLOT_COUNT: Array[int] = [3, 3, 4, 4, 5, 5, 5]

# 每个境界的棋盘大小 (rows, cols)
const REALM_BOARD_SIZE: Array[Vector2i] = [
	Vector2i(5, 6),   # 练气: 5×6
	Vector2i(5, 6),   # 筑基: 5×6
	Vector2i(6, 6),   # 金丹: 6×6
	Vector2i(6, 7),   # 元婴: 6×7
	Vector2i(7, 7),   # 化神: 7×7
	Vector2i(7, 8),   # 渡劫: 7×8
	Vector2i(7, 8),   # 大乘: 7×8
]

# ============================================================
# 游戏状态
# ============================================================
enum GameState {
	MAIN_MENU = 0,
	BOARD_VIEW = 1,
	BATTLE = 2,
	BATTLE_RESULT = 3,
	SECT_VIEW = 4,
	TOME_VIEW = 5,
}

# ============================================================
# 肉鸽选择类型
# ============================================================
enum ChoiceType {
	TECHNIQUE = 0,    # 获得功法
	INSIGHT = 1,      # 心法感悟 (被动BUFF)
	ENCOUNTER = 2,    # 奇遇事件
	ARTIFACT = 3,     # 获得法宝
	BEAST = 4,        # 获得灵兽
}

# ============================================================
# 宗门建筑类型
# ============================================================
enum BuildingType {
	SPIRIT_HALL = 0,    # 灵脉殿
	LIBRARY = 1,        # 藏经阁
	ALCHEMY = 2,        # 丹房
	ARENA = 3,          # 演道场
	BEAST_GARDEN = 4,   # 灵兽园
	GUARD_ARRAY = 5,    # 护山大阵
}

# ============================================================
# 全局常量
# ============================================================

# 棋盘
const DEFAULT_BOARD_ROWS: int = 5
const DEFAULT_BOARD_COLS: int = 6
const MAX_BOARD_ROWS: int = 7
const MAX_BOARD_COLS: int = 8

# 体力
const DEFAULT_STAMINA: int = 100
const STAMINA_RECOVER_INTERVAL: float = 300.0  # 5分钟回1点
const STAMINA_PER_GENERATOR: int = 1           # 点击生成器消耗
const STAMINA_PER_DUNGEON: int = 5             # 进秘境消耗

# 功法
const TECHNIQUE_MAX_LEVEL: int = 10

# 合成链: 到LvN需要的Lv1数量 = 2^(N-1)
static func merges_to_level(level: int) -> int:
	return int(pow(2, level - 1))

# 法宝/丹药/灵兽
const ARTIFACT_MAX_LEVEL: int = 10
const ELIXIR_MAX_LEVEL: int = 3
const BEAST_MAX_LEVEL: int = 8

# 存档
const SAVE_SLOTS: int = 3
