class_name DevilsBargain
extends RefCounted

## The Devil's Bargain (XV) — Greed Ladder 7 anak tangga.
## Setiap tangga: hadiah gold meningkat, corruption ikut naik proporsional.
## Berhenti kapan saja (tetap bawa hasil); tangga ke-7 memberi bonus Potion JP.
## Satu tangga hanya bisa didaki sekali per run (devil_done).

const MAX_STEPS := 7

static func step_count() -> int:
	return MAX_STEPS

static func can_climb(gm) -> bool:
	return not gm.devil_done and gm.devil_step < MAX_STEPS

static func next_reward_preview(gm) -> Dictionary:
	var next_step: int = int(gm.devil_step) + 1
	return {
		"step": next_step,
		"gold": 12 * next_step,
		"corruption": next_step,
		"bonus_potion": next_step >= MAX_STEPS,
	}

static func climb(gm) -> Dictionary:
	if not can_climb(gm):
		return {}
	var next_step: int = int(gm.devil_step) + 1
	var gold_gain: int = 12 * next_step
	var corruption_gain: int = next_step
	gm.devil_step = next_step
	var finished := next_step >= MAX_STEPS
	if finished:
		gm.devil_done = true
		gm.add_potion_jp(1)
	gm.add_gold(gold_gain)
	gm.add_corruption(corruption_gain)
	gm.save_progress()
	return {
		"step": next_step,
		"gold": gold_gain,
		"corruption": corruption_gain,
		"finished": finished,
	}

static func stop(gm) -> void:
	if gm.devil_done:
		return
	gm.devil_done = true
	gm.save_progress()
