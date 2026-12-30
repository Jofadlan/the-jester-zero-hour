class_name BossChariot
extends RefCounted

## The Chariot (VII) — Boss Arcana opsional.
## Filosofi: kemauan, momentum, kendali. Tiga stage; semakin cepat semakin tak terkendali.

static func create() -> BossData:
	return BossData.new("THE CHARIOT", [
		BossData.StageData.new(260),
		BossData.StageData.new(380, "hands_3"),
		BossData.StageData.new(520, "discard_random_2"),
	])

static func create_narrative_phases() -> Array:
	return [
		NarrativePhase.new(0, 2,
			"Roda kereta itu berputar tanpa henti.\n\n" +
			"\"Kau mengira kau yang mengendalikannya?\"\n" +
			"\"Momentum tidak peduli siapa yang memegang tali kekang.\"",
			[
				NarrativePhase.Choice.new(
					"\"Kalau begitu aku akan berhenti menariknya.\"",
					-4
				),
				NarrativePhase.Choice.new(
					"\"Justru karena itu aku harus terus maju.\"",
					7
				),
			]
		),

		NarrativePhase.new(1, 2,
			"Kereta itu makin cepat. Kau hampir tidak bisa melihat jalannya.\n\n" +
			"\"Maju terus adalah satu-satunya caramu merasa hidup.\"\n" +
			"\"Tapi kau tidak tahu lagi apakah kau mengemudi — atau dikejar.\"",
			[
				NarrativePhase.Choice.new(
					"\"Aku tahu ke mana aku pergi.\"",
					-5
				),
				NarrativePhase.Choice.new(
					"\"...Mungkin aku memang hanya lari.\"",
					9
				),
			]
		),
	]
