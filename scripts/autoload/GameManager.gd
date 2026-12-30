extends Node

## State global satu run. Direset lewat reset_progress() dari MainMenu.

const DEFAULT_SAVE_PATH := "user://savegame.cfg"
var save_path: String = DEFAULT_SAVE_PATH
const DEFAULT_PROFILE_PATH := "user://profile.cfg"
var profile_path: String = DEFAULT_PROFILE_PATH

# Joker yang pernah didapat di Story (persisten lintas save/run).
var unlocked_jokers: Array[int] = []

# Joker yang terpasang (maksimal 2).
var joker_slots: Array = [null, null]

# 1 slot inventori Joker di story mode.
var joker_inventory: JokerData = null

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

# Hadiah Joker setelah menang combat normal (story mode).
var combat_wins: int = 0
var pending_joker_reward: int = -1

# ── Ekonomi & item ────────────────────────────────
var gold: int = 0
var potion_jp: int = 0

# ── Progres naratif (Act 1 prolog / Act 3 / ending) ──
var act1_done: bool = false
var act3_done: bool = false
var ending_seen: String = ""          # "" | "jester" | "joker"
var death_marked: bool = false        # The Death (XIII): perubahan visual permanen
var arcana_defeated: Array[String] = []
var discovered_areas: Array[String] = []  # area yang Joker-nya sudah diambil/dilepas di run ini
var wheel_spins_left: int = 3         # Wheel of Fortune (X) maks 3x per run
var devil_step: int = 0               # The Devil's Bargain (XV) — tangga 0..7
var devil_done: bool = false
var current_area: String = "royalhall"

# ── Profil persisten (lintas save/run) ────────────
var endings_unlocked: Array[String] = []
var endless_leaderboard: Array = []   # [{ "stage": int, "score": int }]

const GOLD_REWARD_NORMAL := 15
const GOLD_REWARD_BOSS := 40
const ENDLESS_LEADERBOARD_MAX := 5

const STORY_JOKER_REWARDS := [
	JokerData.JokerType.THE_INVISIBLE_SEMUT,
	JokerData.JokerType.HIDDEN_SINEW,
	JokerData.JokerType.TACTICIANS_SATIRE,
	JokerData.JokerType.THE_LATE_ARRIVAL,
	JokerData.JokerType.SHADOW_MENTOR,
	JokerData.JokerType.VAIN_PRESERVATION,
]

func _ready() -> void:
	load_profile()

func complete_talk(npc_type: String) -> void:
	match npc_type:
		"priestess": talked_to_priestess = true
		"emperor":   talked_to_emperor = true
		"magician":  talked_to_magician = true
	save_progress()

func add_corruption(amount: int) -> void:
	corruption = clamp(corruption + amount, 0, 100)
	UICorruptionTint.force_sync()
	save_progress()

func get_corruption_tier() -> String:
	if corruption <= 39:
		return "jester"
	elif corruption <= 69:
		return "grey"
	return "joker"

func complete_tutorial() -> void:
	tutorial_done = true
	save_progress()

func get_joker_count() -> int:
	var count := 0
	for joker in joker_slots:
		if joker != null:
			count += 1
	return count

func has_empty_joker_slot() -> bool:
	return joker_slots[0] == null or joker_slots[1] == null

## Antrikan Joker hadiah acak untuk kemenangan combat normal berikutnya.
func queue_joker_reward() -> void:
	var candidates: Array[int] = []
	for joker_type in STORY_JOKER_REWARDS:
		if not unlocked_jokers.has(joker_type):
			candidates.append(joker_type)
	if candidates.is_empty():
		candidates = STORY_JOKER_REWARDS.duplicate()
	pending_joker_reward = candidates.pick_random()
	combat_wins += 1
	save_progress()

## Tawarkan Joker (mis. hadiah NPC) lewat alur pending reward.
func offer_joker(joker_type: int) -> void:
	pending_joker_reward = joker_type
	save_progress()

## Pasang Joker hadiah ke slot yang dipilih (0 atau 1).
func take_pending_joker(slot_index: int) -> JokerData:
	if pending_joker_reward < 0:
		return null
	var reward_type := pending_joker_reward
	var joker := JokerFactory.create_by_type(reward_type)
	pending_joker_reward = -1
	if joker == null:
		save_progress()
		return null
	joker.reveal()
	joker_slots[clamp(slot_index, 0, 1)] = joker
	unlock_joker(reward_type)
	save_progress()
	return joker

## Simpan Joker hadiah ke slot inventori (1 slot).
func store_pending_joker() -> JokerData:
	if pending_joker_reward < 0:
		return null
	var reward_type := pending_joker_reward
	var joker := JokerFactory.create_by_type(reward_type)
	pending_joker_reward = -1
	if joker == null:
		save_progress()
		return null
	joker.reveal()
	joker_inventory = joker
	unlock_joker(reward_type)
	save_progress()
	return joker

## Tolak Joker hadiah: tidak masuk slot/inventori/koleksi.
func decline_pending_joker() -> void:
	pending_joker_reward = -1
	save_progress()

## Pasang Joker dari inventori ke slot; Joker lama pindah ke inventori.
func equip_inventory_joker(slot_index: int) -> JokerData:
	if joker_inventory == null:
		return null
	var idx: int = clamp(slot_index, 0, 1)
	var incoming: JokerData = joker_inventory
	joker_inventory = joker_slots[idx]
	joker_slots[idx] = incoming
	save_progress()
	return incoming

## Pindahkan Joker dari slot ke inventori; tukar jika inventori terisi.
func move_slot_to_inventory(slot_index: int) -> JokerData:
	var idx: int = clamp(slot_index, 0, 1)
	if joker_slots[idx] == null:
		return null
	var outgoing: JokerData = joker_slots[idx]
	joker_slots[idx] = joker_inventory
	joker_inventory = outgoing
	save_progress()
	return outgoing

func reset_progress() -> void:
	joker_slots = [null, null]
	joker_inventory = null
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
	combat_wins = 0
	pending_joker_reward = -1
	gold = 0
	potion_jp = 0
	act1_done = false
	act3_done = false
	ending_seen = ""
	death_marked = false
	arcana_defeated = []
	discovered_areas = []
	wheel_spins_left = 3
	devil_step = 0
	devil_done = false
	current_area = "royalhall"
	UICorruptionTint.force_sync()

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func clear_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func load_profile() -> void:
	unlocked_jokers.clear()
	endings_unlocked.clear()
	endless_leaderboard.clear()
	var cfg := ConfigFile.new()
	if cfg.load(profile_path) != OK:
		return
	var stored = cfg.get_value("collection", "unlocked_jokers", [])
	if stored is Array:
		for value in stored:
			var joker_type := int(value)
			if joker_type >= 0 and not unlocked_jokers.has(joker_type):
				unlocked_jokers.append(joker_type)
	var stored_endings = cfg.get_value("profile", "endings_unlocked", [])
	if stored_endings is Array:
		for e in stored_endings:
			var ending_id := str(e)
			if ending_id != "" and not endings_unlocked.has(ending_id):
				endings_unlocked.append(ending_id)
	var stored_lb = cfg.get_value("profile", "endless_leaderboard", [])
	if stored_lb is Array:
		for entry in stored_lb:
			if entry is Dictionary and entry.has("stage") and entry.has("score"):
				endless_leaderboard.append({
					"stage": int(entry["stage"]),
					"score": int(entry["score"]),
				})

func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("collection", "unlocked_jokers", unlocked_jokers)
	cfg.set_value("profile", "endings_unlocked", endings_unlocked)
	cfg.set_value("profile", "endless_leaderboard", endless_leaderboard)
	cfg.save(profile_path)

func unlock_joker(joker_type: int) -> void:
	if joker_type < 0:
		return
	if not unlocked_jokers.has(joker_type):
		unlocked_jokers.append(joker_type)
		save_profile()

func get_unlocked_joker_types() -> Array[int]:
	return unlocked_jokers.duplicate()

func clear_profile() -> void:
	unlocked_jokers.clear()
	endings_unlocked.clear()
	endless_leaderboard.clear()
	if FileAccess.file_exists(profile_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))

func save_progress() -> void:
	if not story_mode:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "talked_to_priestess", talked_to_priestess)
	cfg.set_value("progress", "talked_to_emperor", talked_to_emperor)
	cfg.set_value("progress", "talked_to_magician", talked_to_magician)
	cfg.set_value("progress", "normal_combat_cleared", normal_combat_cleared)
	cfg.set_value("progress", "boss_defeated", boss_defeated)
	cfg.set_value("progress", "combat_cleared_popup_shown", combat_cleared_popup_shown)
	cfg.set_value("progress", "corruption", corruption)
	cfg.set_value("progress", "tutorial_done", tutorial_done)
	cfg.set_value("progress", "combat_tutorial_done", combat_tutorial_done)
	cfg.set_value("progress", "combat_wins", combat_wins)
	cfg.set_value("progress", "pending_joker_reward", pending_joker_reward)
	cfg.set_value("progress", "gold", gold)
	cfg.set_value("progress", "potion_jp", potion_jp)
	cfg.set_value("progress", "act1_done", act1_done)
	cfg.set_value("progress", "act3_done", act3_done)
	cfg.set_value("progress", "ending_seen", ending_seen)
	cfg.set_value("progress", "death_marked", death_marked)
	cfg.set_value("progress", "arcana_defeated", arcana_defeated.duplicate())
	cfg.set_value("progress", "discovered_areas", discovered_areas.duplicate())
	cfg.set_value("progress", "wheel_spins_left", wheel_spins_left)
	cfg.set_value("progress", "devil_step", devil_step)
	cfg.set_value("progress", "devil_done", devil_done)
	cfg.set_value("progress", "current_area", current_area)
	for i in 2:
		var joker = joker_slots[i]
		var joker_type := int(joker.joker_type) if joker != null else -1
		cfg.set_value("jokers", "slot%d" % i, joker_type)
	cfg.set_value("jokers", "inventory",
		int(joker_inventory.joker_type) if joker_inventory != null else -1)
	cfg.save(save_path)

func load_progress() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return false
	reset_progress()
	talked_to_priestess = bool(cfg.get_value("progress", "talked_to_priestess", false))
	talked_to_emperor = bool(cfg.get_value("progress", "talked_to_emperor", false))
	talked_to_magician = bool(cfg.get_value("progress", "talked_to_magician", false))
	normal_combat_cleared = bool(cfg.get_value("progress", "normal_combat_cleared", false))
	boss_defeated = bool(cfg.get_value("progress", "boss_defeated", false))
	combat_cleared_popup_shown = bool(cfg.get_value("progress", "combat_cleared_popup_shown", false))
	corruption = clamp(int(cfg.get_value("progress", "corruption", 0)), 0, 100)
	tutorial_done = bool(cfg.get_value("progress", "tutorial_done", false))
	combat_tutorial_done = bool(cfg.get_value("progress", "combat_tutorial_done", false))
	combat_wins = int(cfg.get_value("progress", "combat_wins", 0))
	pending_joker_reward = int(cfg.get_value("progress", "pending_joker_reward", -1))
	gold = int(cfg.get_value("progress", "gold", 0))
	potion_jp = int(cfg.get_value("progress", "potion_jp", 0))
	act1_done = bool(cfg.get_value("progress", "act1_done", false))
	act3_done = bool(cfg.get_value("progress", "act3_done", false))
	ending_seen = str(cfg.get_value("progress", "ending_seen", ""))
	death_marked = bool(cfg.get_value("progress", "death_marked", false))
	var stored_arcana = cfg.get_value("progress", "arcana_defeated", [])
	if stored_arcana is Array:
		for a in stored_arcana:
			var arcana_id := str(a)
			if arcana_id != "" and not arcana_defeated.has(arcana_id):
				arcana_defeated.append(arcana_id)
	var stored_areas = cfg.get_value("progress", "discovered_areas", [])
	if stored_areas is Array:
		for a in stored_areas:
			var area_id := str(a)
			if area_id != "" and not discovered_areas.has(area_id):
				discovered_areas.append(area_id)
	wheel_spins_left = clamp(int(cfg.get_value("progress", "wheel_spins_left", 3)), 0, 3)
	devil_step = clamp(int(cfg.get_value("progress", "devil_step", 0)), 0, 7)
	devil_done = bool(cfg.get_value("progress", "devil_done", false))
	current_area = str(cfg.get_value("progress", "current_area", "royalhall"))
	for i in 2:
		var joker_type := int(cfg.get_value("jokers", "slot%d" % i, -1))
		if joker_type >= 0:
			var joker := JokerFactory.create_by_type(joker_type)
			if joker != null:
				joker.reveal()
				joker_slots[i] = joker
				unlock_joker(joker_type)
	var inv_type := int(cfg.get_value("jokers", "inventory", -1))
	if inv_type >= 0:
		var inv_joker := JokerFactory.create_by_type(inv_type)
		if inv_joker != null:
			inv_joker.reveal()
			joker_inventory = inv_joker
			unlock_joker(inv_type)
	combat_mode = "normal"
	target_spawn_node = ""
	UICorruptionTint.force_sync()
	return true

# ── Ekonomi ───────────────────────────────────────

func add_gold(amount: int) -> void:
	if amount == 0:
		return
	gold = max(0, gold + amount)
	save_progress()

func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	save_progress()
	return true

func add_potion_jp(count: int = 1) -> void:
	potion_jp = max(0, potion_jp + count)
	save_progress()

func consume_potion_jp() -> bool:
	if potion_jp <= 0:
		return false
	potion_jp -= 1
	save_progress()
	return true

# ── Joker discovery per area (permanen per run) ──

func is_area_discovered(area_id: String) -> bool:
	return discovered_areas.has(area_id)

func mark_area_discovered(area_id: String) -> void:
	if area_id == "" or discovered_areas.has(area_id):
		return
	discovered_areas.append(area_id)
	save_progress()

## Ambil Joker temuan area (dipasang ke slot kosong / inventori). Mengembalikan JokerData atau null.
func take_area_joker(area_id: String, joker_type: int) -> JokerData:
	if discovered_areas.has(area_id):
		return null
	var joker := JokerFactory.create_by_type(joker_type)
	if joker == null:
		return null
	joker.reveal()
	discovered_areas.append(area_id)
	unlock_joker(joker_type)
	if joker_slots[0] == null:
		joker_slots[0] = joker
	elif joker_slots[1] == null:
		joker_slots[1] = joker
	elif joker_inventory == null:
		joker_inventory = joker
	else:
		joker_inventory = joker  # gantikan inventori lama
	save_progress()
	return joker

## Biarkan Joker area menghilang permanen untuk run ini.
func leave_area_joker(area_id: String) -> void:
	if area_id == "" or discovered_areas.has(area_id):
		return
	discovered_areas.append(area_id)
	save_progress()

# ── Arcana ────────────────────────────────────────

func mark_arcana_defeated(arcana_id: String) -> void:
	if arcana_id == "" or arcana_defeated.has(arcana_id):
		return
	arcana_defeated.append(arcana_id)
	save_progress()

func is_arcana_defeated(arcana_id: String) -> bool:
	return arcana_defeated.has(arcana_id)

# ── Ending ────────────────────────────────────────

func unlock_ending(ending_id: String) -> void:
	ending_seen = ending_id
	if ending_id != "" and not endings_unlocked.has(ending_id):
		endings_unlocked.append(ending_id)
		save_profile()
	save_progress()

# ── Endless leaderboard (profil persisten) ────────

func record_endless_result(stage_num: int, score: int) -> void:
	endless_leaderboard.append({"stage": int(stage_num), "score": int(score)})
	endless_leaderboard.sort_custom(func(a, b):
		if int(a["stage"]) != int(b["stage"]):
			return int(a["stage"]) > int(b["stage"])
		return int(a["score"]) > int(b["score"])
	)
	while endless_leaderboard.size() > ENDLESS_LEADERBOARD_MAX:
		endless_leaderboard.pop_back()
	save_profile()

func get_endless_best() -> Dictionary:
	if endless_leaderboard.is_empty():
		return {}
	return endless_leaderboard[0]
