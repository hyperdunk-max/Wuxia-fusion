# CSVLoader — CSV 配置文件加载器
class_name CSVLoader
extends RefCounted

# 加载 CSV 文件，返回 Array[Dictionary]，key=列名, value=字符串
static func load(path: String) -> Array[Dictionary]:
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("CSVLoader: 无法打开文件 %s" % path)
		return []

	var lines: Array[String] = []
	while not file.eof_reached():
		var line = file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		lines.append(line)
	file.close()

	if lines.size() < 2:
		return []

	# 第一行是表头
	var headers = _parse_line(lines[0])
	var result: Array[Dictionary] = []

	for i in range(1, lines.size()):
		var values = _parse_line(lines[i])
		var row = {}
		for j in range(min(headers.size(), values.size())):
			row[headers[j]] = values[j]
		result.append(row)

	return result

# 解析一行 CSV（支持引号包裹字段 + "" 转义）
static func _parse_line(line: String) -> Array[String]:
	var result: Array[String] = []
	var current = ""
	var in_quotes = false
	var i = 0
	var len = line.length()
	while i < len:
		var c = line[i]
		if c == '"':
			if in_quotes and i + 1 < len and line[i + 1] == '"':
				# "" 转义 → 一个 "
				current += '"'
				i += 2
				continue
			else:
				in_quotes = not in_quotes
		elif c == ',' and not in_quotes:
			result.append(current.strip_edges())
			current = ""
		else:
			current += c
		i += 1

	result.append(current.strip_edges())
	return result

# 从 CSV 行中安全获取 int
static func get_int(row: Dictionary, key: String, default: int = 0) -> int:
	var val = row.get(key, "")
	if val == "" or val == null:
		return default
	return int(val)

# 从 CSV 行中安全获取 float
static func get_float(row: Dictionary, key: String, default: float = 0.0) -> float:
	var val = row.get(key, "")
	if val == "" or val == null:
		return default
	return float(val)

# 从 CSV 行中安全获取 string
static func get_str(row: Dictionary, key: String, default: String = "") -> String:
	var val = row.get(key, "")
	if val == "" or val == null:
		return default
	return str(val)

# 从 CSV 行中安全获取 bool
static func get_bool(row: Dictionary, key: String, default: bool = false) -> bool:
	var val = row.get(key, "").to_lower()
	if val == "" or val == null:
		return default
	return val == "true" or val == "1" or val == "yes"

# 从 CSV 行中解析 int 数组（逗号分隔）
static func get_int_array(row: Dictionary, key: String) -> Array:
	var val = row.get(key, "")
	if val == "" or val == null:
		return []
	var parts = val.split(",")
	var result: Array = []
	for p in parts:
		var s = p.strip_edges()
		if s != "":
			result.append(int(s))
	return result

# 从 CSV 行中解析 string 数组（逗号分隔）
static func get_str_array(row: Dictionary, key: String) -> Array:
	var val = row.get(key, "")
	if val == "" or val == null:
		return []
	var parts = val.split(",")
	var result: Array = []
	for p in parts:
		var s = p.strip_edges()
		if s != "":
			result.append(s)
	return result

# 解析十六进制颜色字符串
static func get_color(row: Dictionary, key: String, default: Color = Color.WHITE) -> Color:
	var val = row.get(key, "")
	if val == "" or val == null:
		return default
	val = val.strip_edges()
	if val.begins_with("#"):
		val = val.substr(1)
	if val.length() == 6:
		return Color(
			val.substr(0, 2).hex_to_int() / 255.0,
			val.substr(2, 2).hex_to_int() / 255.0,
			val.substr(4, 2).hex_to_int() / 255.0
		)
	return default
