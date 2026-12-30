class_name BossJudgement
extends RefCounted

## Judgement (XX) — Boss Arcana opsional.
## Filosofi: kebangkitan, panggilan terakhir, pertanggungjawaban.
## Tiga stage; stage terakhir paling berat.

static func create() -> BossData:
	return BossData.new("JUDGEMENT", [
		BossData.StageData.new(400),
		BossData.StageData.new(520, "discard_random_3"),
		BossData.StageData.new(680, "hands_3"),
	])

static func create_narrative_phases() -> Array:
	return [
		NarrativePhase.new(0, 2,
			"Sangkakala itu berbunyi tanpa suara. Kubur-kubur itu terbuka.\n\n" +
			"\"Semua yang pernah kau tinggalkan bangkit untuk menghadapmu.\"\n" +
			"\"Apa yang akan kau katakan kepada mereka?\"",
			[
				NarrativePhase.Choice.new(
					"\"Aku minta maaf. Aku tidak tahu apa yang harus kulakukan.\"",
					-6
				),
				NarrativePhase.Choice.new(
					"\"Aku melakukan apa yang bisa kulakukan. Itu saja.\"",
					8
				),
			]
		),

		NarrativePhase.new(1, 2,
			"\"Kau dipanggil untuk terakhir kalinya.\"\n" +
			"\"Bukan untuk diselamatkan. Bukan untuk dihancurkan.\"\n" +
			"\"Tapi untuk menjawab.\"",
			[
				NarrativePhase.Choice.new(
					"\"Aku menjawab: aku tidak tahu.\"",
					-4
				),
				NarrativePhase.Choice.new(
					"\"Aku menjawab: biar aku yang menentukan.\"",
					10
				),
			]
		),
	]
