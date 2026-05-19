# 仙途融合 — 脚本架构文档 v0.1

## 1. 架构总览

### 1.1 分层设计

```
┌─────────────────────────────────────────────┐
│                 UI 层 (UI Layer)             │
│  棋盘界面 / 战斗界面 / 宗门界面 / 图鉴界面    │
├─────────────────────────────────────────────┤
│               系统层 (System Layer)          │
│  合成系统 / 战斗系统 / 肉鸽系统 / 融合作系统   │
│  境界系统 / 宗门系统 / 图鉴系统              │
├─────────────────────────────────────────────┤
│               数据层 (Data Layer)            │
│  功法数据 / 法宝数据 / 丹药数据 / 灵兽数据    │
│  秘境数据 / 境界数据 / 融合作配方            │
├─────────────────────────────────────────────┤
│              基建层 (Infrastructure)          │
│  存档管理 / 事件总线 / 资源加载 / 本地化      │
└─────────────────────────────────────────────┘
```

### 1.2 核心原则
- **数据与逻辑分离**：所有游戏数据用 Godot Resource（`.tres`）定义，脚本只写逻辑
- **信号解耦**：系统间通过信号通信，不直接引用
- **Autoload 只做管理**：全局管理器只负责协调，不写具体玩法逻辑
- **棋盘逻辑独立**：合成棋盘是核心，必须与战斗/UI完全解耦

---

## 2. 目录结构

```
scripts/
├── autoload/                    # 全局单例（Godot Autoload）
│   ├── game_manager.gd          # 游戏主控：状态机、场景切换
│   ├── data_manager.gd         # 数据加载：加载/缓存所有 GameData Resource
│   ├── save_manager.gd         # 存档管理：读/写/删存档
│   ├── event_bus.gd            # 事件总线：全局信号定义
│   └── audio_manager.gd       # 音频管理：BGM/SFX 播放
│
├── merge_board/                 # 合成棋盘（核心玩法）
│   ├── merge_board.gd          # 棋盘主控：网格管理、合并逻辑
│   ├── merge_cell.gd           # 单个格子：物品持有、状态
│   ├── merge_generator.gd      # 生成器：点击产出、冷却、升级
│   ├── merge_card.gd           # 可拖拽卡牌：拖拽交互、合并检测
│   └── merge_matcher.gd       # 合并规则：配方匹配、融合判断
│
├── combat/                      # 自动战斗
│   ├── battle_controller.gd    # 战斗主控：波次管理、胜负判定
│   ├── battle_unit.gd          # 战斗单位基类（玩家/妖兽共用）
│   ├── battle_player.gd        # 玩家单位：神通释放、丹药触发
│   ├── battle_enemy.gd         # 妖兽单位：AI行为
│   └── battle_resolver.gd     # 战斗结算：伤害计算、属性修正
│
├── roguelike/                   # 肉鸽系统
│   ├── roguelike_controller.gd # 肉鸽主控：抉择生成、事件调度
│   ├── choice_data.gd          # 抉择定义（Resource）
│   └── choice_ui.gd            # 三选一UI面板
│
├── progression/                 # RPG养成
│   ├── realm_system.gd         # 境界系统：修炼值、突破判定
│   ├── realm_data.gd           # 境界定义（Resource）
│   └── fusion_system.gd        # 功法融合作：配方查询、结果生成
│
├── sect/                        # 宗门经营
│   ├── sect_manager.gd         # 宗门主控：建筑管理、气运计算
│   ├── sect_building.gd        # 单个建筑：等级、升级消耗
│   └── sect_building_data.gd   # 建筑定义（Resource）
│
├── data/                        # 数据资源定义（Resource 类）
│   ├── technique_data.gd       # 功法数据类
│   ├── artifact_data.gd        # 法宝数据类
│   ├── elixir_data.gd          # 丹药数据类
│   ├── beast_data.gd           # 灵兽数据类
│   ├── fusion_recipe.gd        # 融合作配方类
│   ├── dungeon_data.gd         # 秘境数据类
│   ├── realm_data.gd           # 境界数据类
│   └── generator_data.gd       # 生成器数据类
│
├── ui/                          # UI组件
│   ├── merge_board_ui.gd       # 棋盘UI：渲染网格、处理输入
│   ├── battle_ui.gd            # 战斗UI：血条、神通槽、伤害数字
│   ├── realm_ui.gd             # 境界UI：境界展示、突破按钮
│   ├── sect_ui.gd              # 宗门UI：建筑列表、升级面板
│   ├── tome_ui.gd              # 图鉴UI：功法/融合配方浏览
│   ├── main_menu_ui.gd         # 主界面：秘境入口、各系统入口
│   └── components/             # 通用UI组件
│       ├── drag_handle.gd      # 通用拖拽组件
│       ├── card_renderer.gd    # 卡牌渲染
│       └── progress_bar_plus.gd # 增强进度条
│
└── utils/                       # 工具
	├── math_utils.gd            # 数学工具（伤害公式等）
	├── array_utils.gd           # 数组/随机工具
	└── constants.gd             # 全局常量
```

---

## 3. Autoload（5个）

### 3.1 GameManager
```gdscript
# game_manager.gd — 游戏主控
# 职责：游戏状态机、场景切换、暂停/恢复
# 状态：MainMenu / BoardView / Battle / Result

extends Node

enum GameState { MAIN_MENU, BOARD_VIEW, BATTLE, RESULT, SECT_VIEW }

var current_state: GameState
var current_dungeon_id: String       # 当前秘境ID
var current_wave: int                # 当前波次
var player_build: Array              # 玩家本局Build（进入战斗前从棋盘打包）

signal game_state_changed(old_state, new_state)
signal dungeon_started(dungeon_id)
signal dungeon_completed(result)
```

### 3.2 DataManager
```gdscript
# data_manager.gd — 数据加载与缓存
# 职责：预加载所有 .tres 数据资源，提供查询接口
# 不写逻辑，只提供数据

extends Node

# 缓存的资源字典
var techniques: Dictionary = {}      # id -> TechniqueData
var artifacts: Dictionary = {}
var elixirs: Dictionary = {}
var beasts: Dictionary = {}
var fusion_recipes: Dictionary = {}  # key -> FusionRecipe
var dungeons: Dictionary = {}
var realms: Dictionary = {}
var generators: Dictionary = {}
var roguelike_choices: Dictionary = {}

func load_all_data() -> void
func get_technique(id: String) -> TechniqueData
func get_recipes_for_technique(id: String) -> Array[FusionRecipe]
func get_random_choice(pool: String) -> ChoiceData
```

### 3.3 SaveManager
```gdscript
# save_manager.gd — 存档管理
# 职责：序列化/反序列化玩家数据，多存档位管理
# 存档格式：JSON（便于调试，小游戏环境够用）

extends Node

const SAVE_SLOTS = 3
const SAVE_PATH = "user://save_{slot}.json"

# 存档数据结构
class PlayerSave:
	var realm_level: int              # 当前境界（0-6）
	var cultivation_points: int       # 修炼值
	var spirit_stones: int            # 灵石
	var stamina: int                  # 体力
	var max_stamina: int              # 体力上限
	var board_rows: int               # 棋盘行数
	var board_cols: int               # 棋盘列数
	var unlocked_systems: Array       # 已解锁道法体系
	var unlocked_generators: Array    # 已解锁生成器
	var tome_progress: Dictionary     # 图鉴完成度
	var sect_buildings: Dictionary    # 宗门建筑等级
	var sect_karma: int               # 宗门气运
	var completed_dungeons: Array     # 已通关秘境
	var last_save_time: int

func save(slot: int) -> void
func load(slot: int) -> PlayerSave
func delete(slot: int) -> void
func has_save(slot: int) -> bool
```

### 3.4 EventBus
```gdscript
# event_bus.gd — 全局事件总线
# 职责：定义所有跨系统信号，系统间通过此解耦

extends Node

# 合成事件
signal card_merged(card_id, old_level, new_level)
signal card_fused(recipe_id, result_card_id)
signal generator_activated(generator_id)
signal board_full()

# 战斗事件
signal battle_started(dungeon_id)
signal wave_cleared(wave_num)
signal player_damaged(current_hp, max_hp)
signal enemy_killed(enemy_id)
signal battle_won()
signal battle_lost()

# 肉鸽事件
signal choice_presented(choices)
signal choice_selected(choice_id)

# 境界事件
signal realm_breakthrough(new_realm_level)
signal cultivation_gained(amount)

# 宗门事件
signal building_upgraded(building_id, new_level)
signal karma_changed(new_karma)

# 资源事件
signal stamina_changed(current, max)
signal spirit_stones_changed(amount)
```

### 3.5 AudioManager
```gdscript
# audio_manager.gd — 音频管理
# 职责：BGM、SFX播放，音量控制
# 轻量实现，不做复杂的音频系统

extends Node

func play_bgm(name: String) -> void
func play_sfx(name: String) -> void
func set_master_volume(vol: float) -> void
```

---

## 4. 核心系统详细设计

### 4.1 合成棋盘（MergeBoard）

这是整个游戏最核心的系统，需要最稳健的设计。

```
┌───────────────────────────────────┐
│        MergeBoard (棋盘主控)       │
│  - 网格数据 (cells: 2D Array)      │
│  - 生成器列表 (generators: Array)   │
│  - add_card() / remove_card()     │
│  - merge(card_a, card_b) -> Card  │
│  - can_merge(a, b) -> bool        │
└──────────┬────────────────────────┘
		   │ owns
	┌──────┴──────┐
	│             │
┌───┴────┐  ┌────┴──────┐
│Cell    │  │Generator   │
│- card  │  │- type      │
│- locked│  │- cooldown  │
│- owner │  │- level     │
└────────┘  │- spawn()   │
			└───────────┘

		 Card (可拖拽卡牌)
		 - card_id: String
		 - card_type: enum (Technique/Artifact/Elixir/Beast)
		 - level: int
		 - data_ref: Resource (指向 DataManager 中缓存的数据)
```

**关键设计决策**：
- **棋盘是纯逻辑层，不依赖任何UI节点**。UI通过读取棋盘数据来渲染，棋盘通过信号通知变化。
- **卡牌用 Resource 引用而非字符串ID查表**，减少 DataManager 查询频率。
- **合并判定由 MergeMatcher 处理**：棋盘调 `can_merge()` → Matcher 查配方表 → 返回结果Card或null。

#### MergeBoard 伪代码
```gdscript
class MergeBoard:
	var cells: Array[Array]      # cells[row][col] -> MergeCell | null
	var generators: Array[MergeGenerator]
	var max_rows: int
	var max_cols: int

	func spawn_card(generator_id, target_cell) -> Card
	func move_card(from_cell, to_cell) -> bool
	func merge_cards(card_a, card_b) -> Card:
		if matcher.is_fusion(card_a, card_b):   # 先查是否满足融合条件
			return matcher.get_fusion_result(card_a, card_b)
		elif matcher.is_normal_merge(card_a, card_b):  # 再查普通二合
			return Card.new(card_a.card_id, card_a.level + 1)
		return null
	func has_empty_cell() -> bool
	func get_empty_cells() -> Array
```

#### MergeMatcher
```gdscript
class MergeMatcher:
	# 普通二合：同id + 同等级 = 升一级
	func is_normal_merge(a, b) -> bool:
		return a.card_id == b.card_id and a.level == b.level and a.level < max_level

	# 融合作：不同id + 特定组合 = 新功法
	func is_fusion(a, b) -> bool:
		var key = FusionRecipe.make_key(a.card_id, b.card_id)
		return key in DataManager.fusion_recipes

	func get_fusion_result(a, b) -> Card:
		var recipe = DataManager.fusion_recipes[FusionRecipe.make_key(a.card_id, b.card_id)]
		return Card.new(recipe.result_id, recipe.result_level)
```

### 4.2 战斗系统（BattleController）

**设计原则**：战斗是自动的，玩家在战斗中的操作仅限于"使用丹药"和"肉鸽选择"。棋盘在战斗前已完成Build构筑。

```
BattleController 状态机：
  Init → PreBattle（展示配置）→ WaveIncoming → WaveFighting
	   → WaveClear → [Choice] → NextWave
	   → [循环直到 BossWave]
	   → BossFighting → Victory/Defeat → Reward

BattleController
├── battle_player: BattlePlayer
│   ├── equipped_techniques: Array[TechniqueData]  # 从棋盘打包的神通
│   ├── equipped_artifacts: Array[ArtifactData]
│   ├── equipped_elixirs: Array[ElixirData]
│   ├── equipped_beasts: Array[BeastData]
│   └── stats: BattleStats (HP, ATK, DEF, SPD, CRIT...)
│
├── enemies: Array[BattleEnemy]    # 当前波次敌人
├── wave_config: WaveConfig        # 波次配置
└── resolver: BattleResolver       # 结算器
```

**战斗结算流程**（BattleResolver）：
```gdscript
# 简化版回合制结算（实际可能用更流畅的ATB或即时制）
func resolve_tick(delta):
	# 1. 处理灵兽行动
	for beast in player.beasts:
		beast.act(enemies)

	# 2. 玩家按神通槽顺序释放
	for tech in player.techniques:
		if tech.cooldown_ready:
			apply_technique(tech, select_target(tech))

	# 3. 敌人生存者行动
	for enemy in alive_enemies:
		enemy.act(player)

	# 4. 检查丹药触发条件
	check_elixir_triggers(player)

	# 5. 清理死亡单位
	cleanup_dead()

	# 6. 胜负判定
	if player.hp <= 0: emit battle_lost()
	if all_enemies_dead(): emit wave_cleared()
```

### 4.3 肉鸽系统（RoguelikeController）

```gdscript
class RoguelikeController:
	# 抉择池管理
	var choice_pool: Array[ChoicePool]
	var presented_this_run: Array[String]  # 本局已展示过的抉择（防重复）

	func generate_choices(count: int = 3) -> Array[ChoiceData]:
		# 从当前池中加权随机抽3个
		# 权重受：当前Build短板、境界、已展示历史影响

	func apply_choice(choice: ChoiceData) -> void:
		match choice.type:
			ChoiceType.TECHNIQUE:
				MergeBoard.spawn_specific_card(choice.technique_id, choice.level)
			ChoiceType.INSIGHT:   # 心法（被动）
				BattlePlayer.add_passive(choice.passive_id)
			ChoiceType.ENCOUNTER: # 奇遇
				resolve_encounter(choice.encounter_id)
			ChoiceType.ARTIFACT:
				MergeBoard.spawn_specific_card(choice.artifact_id, choice.level)
			ChoiceType.BEAST:
				MergeBoard.spawn_specific_card(choice.beast_id, choice.level)
```

### 4.4 功法融合作系统（FusionSystem）

```gdscript
class FusionSystem:
	# 融合配方有三档
	# 灵级：普通二合的结果，自动记录到图鉴
	# 仙级：双体系融合，需要特定配方，融合后配方入图鉴
	# 混沌级：三体系以上融合，隐藏配方（玩家社区发现或通过"推演天机"广告揭示）

	func attempt_fusion(card_a: TechniqueData, card_b: TechniqueData) -> FusionResult:
		var key = FusionRecipe.make_key(card_a.id, card_b.id)
		if key not in DataManager.fusion_recipes:
			return FusionResult.fail("配方未知")

		var recipe = DataManager.fusion_recipes[key]

		# 检查条件
		if card_a.level < recipe.min_level_a: return fail("素材等级不足")
		if card_b.level < recipe.min_level_b: return fail("素材等级不足")
		if recipe.realm_required > SaveManager.data.realm_level: return fail("境界不足")

		# 生成结果
		var result_card = Card.new(recipe.result_id, recipe.result_level)
		EventBus.card_fused.emit(recipe.id, result_card.card_id)
		SaveManager.data.tome_progress[recipe.id] = true  # 解锁图鉴

		return FusionResult.success(result_card)
```

### 4.5 境界系统（RealmSystem）

```gdscript
class RealmSystem:
	func get_current_realm() -> RealmData:
		return DataManager.realms[SaveManager.data.realm_level]

	func add_cultivation(amount: int) -> void:
		SaveManager.data.cultivation_points += amount
		EventBus.cultivation_gained.emit(amount)

		# 自动检查是否满足突破条件
		var next_realm = DataManager.realms[SaveManager.data.realm_level + 1]
		if SaveManager.data.cultivation_points >= next_realm.required_points:
			EventBus.realm_breakable.emit(next_realm)

	func attempt_breakthrough() -> BreakthroughResult:
		var next_realm = DataManager.realms[SaveManager.data.realm_level + 1]

		# 境界突破可能引入"渡劫"概率（后期境界）
		if next_realm.tribulation_rate > 0:
			var success = randf() > next_realm.tribulation_rate
			if not success:
				return BreakthroughResult.fail("渡劫失败，修炼值不返还")  # 可看广告保底

		SaveManager.data.realm_level += 1
		apply_realm_unlocks(next_realm)  # 解锁新体系/棋盘扩展等
		EventBus.realm_breakthrough.emit(SaveManager.data.realm_level)
		return BreakthroughResult.success()
```

### 4.6 宗门经营（SectManager）

```gdscript
class SectManager:
	var buildings: Dictionary  # building_id -> SectBuilding

	func upgrade_building(building_id: String) -> bool:
		var building = buildings[building_id]
		var cost = building.get_upgrade_cost()

		if SaveManager.data.spirit_stones < cost.spirit_stones: return false
		if SaveManager.data.realm_level < cost.realm_required:  return false

		SaveManager.data.spirit_stones -= cost.spirit_stones
		building.level += 1
		apply_building_effects(building)
		EventBus.building_upgraded.emit(building_id, building.level)
		return true

	func apply_building_effects(building: SectBuilding):
		match building.type:
			BuildingType.SPIRIT_HALL:    # 灵脉殿
				SaveManager.data.board_cols = 5 + building.level
			BuildingType.LIBRARY:        # 藏经阁
				# 每日功法碎片产出增加
				pass
			BuildingType.ALCHEMY:        # 丹房
				DataManager.elixir_max_level = 3 + building.level
			# ... 等

	func calculate_karma() -> int:
		# 综合：通关数 + 图鉴完成度 + 建筑总等级
		pass
```

---

## 5. 数据资源设计（Resource 类）

所有游戏数据以 `.tres` 文件存放在 `resources/` 目录下，Godot编辑器可直接编辑。

### 5.1 TechniqueData（功法）
```gdscript
class_name TechniqueData
extends Resource

@export var id: String
@export var display_name: String
@export var description: String
@export var system: Enums.TaoSystem       # 五行/剑诀/雷法/毒蛊/阵法/灵兽
@export var rarity: Enums.Rarity          # 凡品/灵品/仙品/混沌
@export var max_level: int = 10

# 战斗属性
@export var base_damage: float
@export var cooldown: float               # 冷却时间（秒）
@export var aoe_radius: int = 0           # 0=单体
@export var special_effects: Array[String] # 特殊效果ID列表

@export var icon: Texture2D
@export var upgrade_scale: Curve          # 升级伤害成长曲线
```

### 5.2 FusionRecipe（融合作配方）
```gdscript
class_name FusionRecipe
extends Resource

@export var id: String
@export var grade: Enums.FusionGrade      # 灵级/仙级/混沌级
@export var material_a_id: String
@export var material_b_id: String
@export var min_level_a: int = 1
@export var min_level_b: int = 1
@export var realm_required: int = 0       # 所需境界等级

@export var result_id: String             # 结果功法ID
@export var result_level: int = 3         # 结果起始等级

# 用于快速查询的 key = material_a_id + "|" + material_b_id (排序后)
static func make_key(a_id: String, b_id: String) -> String:
	var ids = [a_id, b_id]
	ids.sort()
	return ids[0] + "|" + ids[1]
```

### 5.3 DungeonData（秘境）
```gdscript
class_name DungeonData
extends Resource

@export var id: String
@export var display_name: String
@export var chapter: int
@export var realm_required: int
@export var stamina_cost: int = 5

@export var waves: Array[WaveConfig]
@export var boss_id: String
@export var choice_pool: String           # 使用哪个抉择池
@export var reward_spirit_stones: int
@export var reward_cultivation: int

@export var background: Texture2D
```

其中 WaveConfig：
```gdscript
class_name WaveConfig
extends Resource

@export var enemies: Array[EnemySpawnEntry]
@export var choice_count: int = 1         # 本波后有几次选择

class EnemySpawnEntry:
	@export var enemy_id: String
	@export var count: int = 1
	@export var level_modifier: float = 1.0
```

---

## 6. 场景结构

```
# 主场景树（运行时）
root/
├── GameManager (Autoload)
├── DataManager (Autoload)
├── SaveManager (Autoload)
├── EventBus (Autoload)
├── AudioManager (Autoload)
│
├── MainScene/
│   ├── TopBar (体力/灵石/境界)
│   ├── MergeBoardUI (棋盘)
│   ├── SystemTabs (宗门/图鉴/设置 入口)
│   └── DungeonButton (进入秘境)
│
├── BattleScene/ (独立场景，切换进入)
│   ├── BattleUI
│   ├── ChoiceOverlay (三选一覆盖层)
│   └── ResultOverlay (结算覆盖层)
│
├── SectScene/ (宗门界面，弹窗式)
│   └── SectUI
│
├── TomeScene/ (图鉴界面，弹窗式)
│   └── TomeUI
```

场景切换流：
```
MainMenu → MainScene (棋盘+主界面)
				├── 点击秘境 → BattleScene
				│               ├── 胜利 → MainScene (带回奖励)
				│               └── 失败 → MainScene
				├── 点击宗门 → SectScene (overlay) → MainScene
				└── 点击图鉴 → TomeScene (overlay) → MainScene
```

---

## 7. 数据流

### 7.1 单局流程（主要数据流）

```
[MainScene]
	玩家在棋盘上构筑Build
	│
	点击"进入秘境"
	│
	MergeBoard.pack_build()
		→ 导出 player_build: Array[DungeonCardSlot]
		→ 存储到 GameManager.player_build
	│
	场景切换到 BattleScene
	│
	BattleController.init(player_build)
		→ 生成 BattlePlayer
		→ 加载 DungeonData
	│
	[战斗循环]
		├── 每波战斗 → wave_cleared →
		│   RoguelikeController.generate_choices()
		│   → ChoiceUI 展示三选一
		│   → 玩家选择 → apply_choice()
		│       ├── 新功法 → player_build 追加/替换
		│       ├── 被动BUFF → BattlePlayer.add_passive()
		│       ├── 奇遇 → BattlePlayer/Build 变更
		│       └── 法宝/灵兽 → player_build 追加
		│
		└── Boss战 → Victory →
			BattleController.pack_result()
				→ 计算奖励（灵石 + 修炼值 + 功法碎片）
				→ 场景切换回 MainScene
				→ RealmSystem.add_cultivation(reward)
				→ SaveManager.save()
```

### 7.2 关键接口：棋盘到战斗的Build传递

```gdscript
# MergeBoard 导出Build
func pack_build() -> Array:
	var build = []
	for cell in all_cells:
		if cell.card != null:
			build.append({
				"card_id": cell.card.card_id,
				"card_type": cell.card.card_type,
				"level": cell.card.level,
			})
	return build

# BattleController 接收Build
func init_from_build(build: Array):
	for entry in build:
		match entry.card_type:
			CardType.TECHNIQUE:
				var tech_data = DataManager.get_technique(entry.card_id)
				player.add_technique(tech_data, entry.level)
			CardType.ARTIFACT:
				player.add_artifact(DataManager.get_artifact(entry.card_id), entry.level)
			# ... etc
```

---

## 8. 存档设计

### 8.1 存档粒度
- **局外存档**：境界、宗门建筑、图鉴、灵石、体力 — 随时保存
- **不保存**：棋盘当前状态、当前战斗进度 — 退出重来（肉鸽特性）

### 8.2 存档时机
- 秘境通关/失败后自动保存
- 建筑升级后自动保存
- 境界突破后自动保存
- 退出游戏时自动保存
- 每5分钟静默保存一次（棋盘状态单独存临时档，防闪退）

### 8.3 临时棋盘存档（防闪退）
```json
{
  "board_state": {
	"cells": [[{"card_id": "fire_basic", "level": 3}, null, ...], ...],
	"generators": [{"id": "spirit_spring", "cooldown_remaining": 12}, ...]
  },
  "timestamp": 1715859200
}
```
恢复时：如果临时档时间戳比上次通关/退出更新，提示"检测到未完成的构筑，是否恢复？"

---

## 9. 性能考量

| 场景 | 策略 |
|------|------|
| 棋盘渲染 | 用 `draw_rect` / `draw_texture` 批量绘制，不用大量独立 Node2D |
| 战斗 | 控制在 30fps，不需要逐帧更新所有逻辑（0.1s tick 即可） |
| 数据加载 | 所有 Resource 在 DataManager 启动时预加载并缓存 |
| 存档 | JSON 压缩存储，存档文件预估 < 50KB |
| 包体 | 功法/法宝图标用程序化生成（配色+文字）替代图片素材，大幅缩减包体 |

---

## 10. 下一步

Phase 1 编码顺序（按依赖关系）：
1. `constants.gd` + `Enums` — 定义所有枚举和常量
2. `data/` Resource 类 — 功法/法宝/丹药/灵兽数据类
3. `DataManager` — 数据加载（先用硬编码测试数据）
4. `MergeBoard + MergeCell + MergeCard + MergeMatcher` — 核心棋盘
5. `MergeBoardUI` — 棋盘可视化
6. `BattleController + BattlePlayer + BattleEnemy` — 最小战斗
7. `BattleUI` — 战斗可视化
8. `RealmSystem` — 境界系统
9. 串联：棋盘→战斗→结算→返回棋盘
10. `SaveManager` — 存档

---

> *v0.1 — 脚本架构初版，对应策划案 v0.2。具体类接口可能在实现时调整。*
