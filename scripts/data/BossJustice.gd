class_name BossJustice
extends RefCounted

## Justice (XI) — Boss Arcana opsional.
## Filosofi: rasa bersalah, timbangan, sebab-akibat.

static func create() -> BossData:
	return BossData.new("JUSTICE", [
		BossData.StageData.new(320),
		BossData.StageData.new(480, "discard_random_2"),
	])

static func create_narrative_phases() -> Array:
	return [
		NarrativePhase.new(0, 2,
			"Timbangan itu bergoyang pelan, menimbang sesuatu yang tidak kau lihat.\n\n" +
			"\"Kau menyelamatkan satu nyawa. Kau menghancurkan seratus lainnya.\"\n" +
			"\"Menurutmu, apa yang adil?\"",
			[
				NarrativePhase.Choice.new(
					"\"Tidak ada yang adil. Aku hanya mencoba.\"",
					-5
				),
				NarrativePhase.Choice.new(
					"\"Maka biarkan aku menanggung semuanya.\"",
					10
				),
			]
		),

		NarrativePhase.new(1, 1,
			"Timbangan itu berhenti — tepat di tengah.\n\n" +
			"\"Kau tahu apa yang paling berat?\"\n" +
			"\"Bukan dosa. Tapi keyakinan bahwa kau berhak memutuskan.\"",
			[
				NarrativePhase.Choice.new(
					"\"Aku tidak berhak. Aku hanya tidak bisa diam.\"",
					-4
				),
				NarrativePhase.Choice.new(
					"\"Seseorang harus memutuskan.\"",
					8
				),
			]
		),
	]
