class_name BossData
extends Resource

class StageData:
	var target_score: int
	var effect: String  # "" = tidak ada efek, "discard_random_2" = efek stage 2
	
	func _init(target: int, fx: String = ""):
		target_score = target
		effect = fx

var display_name: String = ""
var stages: Array = []

func _init(name: String, stage_list: Array):
	display_name = name
	stages = stage_list

## Data boss untuk semua mode combat boss (string combat_mode -> BossData).
static func get_boss_for_mode(mode: String) -> BossData:
	match mode:
		"boss_chariot": return BossChariot.create()
		"boss_justice": return BossJustice.create()
		"boss_death": return BossDeath.create()
		"boss_judgement": return BossJudgement.create()
		_: return BossLovers.create()

## Arcana id yang terkait tiap mode boss ("" = bukan arcana opsional).
static func get_arcana_id_for_mode(mode: String) -> String:
	match mode:
		"boss_chariot": return "chariot"
		"boss_justice": return "justice"
		"boss_death": return "death"
		"boss_judgement": return "judgement"
		_: return ""

## Narrative phase untuk mode boss tertentu.
static func get_narrative_phases_for_mode(mode: String) -> Array:
	match mode:
		"boss_chariot": return BossChariot.create_narrative_phases()
		"boss_justice": return BossJustice.create_narrative_phases()
		"boss_death": return BossDeath.create_narrative_phases()
		"boss_judgement": return BossJudgement.create_narrative_phases()
		_: return BossLovers.create_narrative_phases()

static func is_arcana_mode(mode: String) -> bool:
	return mode in ["boss_chariot", "boss_justice", "boss_death", "boss_judgement"]
