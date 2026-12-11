extends Node
## CLÁUDIO — o assistente. Fonte única de falas em contexto.
## Não é menu: é voz com legenda. Áudio definitivo ainda não existe.

signal line_spoken(text: String, context: String)

const LINES_PATH := "res://data/claudio_lines.json"
const MIN_GAP := 3.5  # segundos entre falas automáticas

var _lines: Dictionary = {}
var _cursor: Dictionary = {}
var _gap := 0.0
var _said: Dictionary = {}  # contexts já falados (once)


func _ready() -> void:
	_load_lines()


func _process(delta: float) -> void:
	if _gap > 0.0:
		_gap -= delta


func _load_lines() -> void:
	if not FileAccess.file_exists(LINES_PATH):
		push_warning("CLÁUDIO: arquivo de falas não encontrado.")
		return
	var f := FileAccess.open(LINES_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("CLÁUDIO: falas inválidas em %s" % LINES_PATH)
		return
	_lines = parsed


func has_context(context: String) -> bool:
	return _lines.has(context)


## Diz uma fala do contexto. once=true só fala uma vez por sessão.
func say(context: String, once: bool = false, force: bool = false) -> void:
	if not _lines.has(context):
		return
	if once and _said.has(context):
		return
	if not force and _gap > 0.0:
		return
	var arr: Array = _lines[context]
	if arr.is_empty():
		return
	var i := int(_cursor.get(context, 0)) % arr.size()
	_cursor[context] = i + 1
	_said[context] = true
	_gap = MIN_GAP
	line_spoken.emit(String(arr[i]), context)


func check_clock(minutes: int) -> void:
	# Leituras de relógio nas viradas importantes (docs/roteiro/03).
	if minutes >= 23 * 60 + 30 and not _said.has("late"):
		say("late", true, true)
	elif minutes >= 22 * 60 and not _said.has("evening"):
		say("evening", true, true)


func lines_count() -> int:
	var total := 0
	for k in _lines:
		total += (_lines[k] as Array).size()
	return total
