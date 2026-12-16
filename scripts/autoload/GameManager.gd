extends Node

## State global satu run. Direset lewat reset_progress() dari MainMenu.

# Joker yang terpasang (maksimal 2).
var joker_slots: Array = [null, null]

# Corruption meter (0–100). Disembunyikan dari player.
var corruption: int = 0

# Progress cerita.
var talked_to_priestess: bool = false
var talked_to_emperor: bool = false
var talked_to_magician: bool = false
var normal_combat_cleared: bool = false
var boss_defeated: bool = false
var combat_cleared_popup_shown: bool = false

var combat_mode: String = "normal"  # "normal" | "boss"
var story_mode: bool = false        # false = endless dari MainMenu
var tutorial_done: bool = false        # tutorial cerita (TutorialScene)
var combat_tutorial_done: bool = false # tutorial combat (CombatScene)
var target_spawn_node: String = ""

func complete_talk(npc_type: String) -> void:
	match npc_type:
		"priestess": talked_to_priestess = true
		"emperor":   talked_to_emperor = true
		"magician":  talked_to_magician = true

func add_corruption(amount: int) -> void:
	corruption = clamp(corruption + amount, 0, 100)
	UICorruptionTint.force_sync()

func get_corruption_tier() -> String:
	if corruption <= 39:
		return "jester"
	elif corruption <= 69:
		return "grey"
	return "joker"

func complete_tutorial() -> void:
	tutorial_done = true

func get_joker_count() -> int:
	var count := 0
	for joker in joker_slots:
		if joker != null:
			count += 1
	return count

func reset_progress() -> void:
	joker_slots = [null, null]
	corruption = 0
	talked_to_priestess = false
	talked_to_emperor = false
	talked_to_magician = false
	normal_combat_cleared = false
	boss_defeated = false
	combat_cleared_popup_shown = false
	combat_mode = "normal"
	tutorial_done = false
	combat_tutorial_done = false
	target_spawn_node = ""
	UICorruptionTint.force_sync()
