# WaveConfig — 单波敌军配置 Resource
class_name WaveConfig
extends Resource

@export var wave_name: String = ""          # 波次名称（如 "妖兽先锋"）
@export var enemies: Array = []             # Array[EnemySpawnEntry]
@export var choice_count: int = 1           # 本波后出现几次选择
@export var spawn_delay: float = 0.5        # 敌人生成间隔（秒）
