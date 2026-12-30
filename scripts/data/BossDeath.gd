class_name BossDeath
extends RefCounted

## Death (XIII) — Boss Arcana opsional.
## Filosofi: penerimaan, perubahan, akhir yang pasti.
## Setelah dikalahkan: visual Jester berubah permanen (death_marked).

static func create() -> BossData:
	return BossData.new("DEATH", [
		BossData.StageData.new(360),
		BossData.StageData.new(540, "discard_random_3"),
	])

static func create_narrative_phases() -> Array:
	return [
		NarrativePhase.new(0, 2,
			"Sabit itu tidak bergerak. Ia hanya menunggu — seperti sesuatu yang pasti.\n\n" +
			"\"Kau sudah melihatku berkali-kali. Di setiap mayat, di setiap puing, di setiap akhir.\"\n" +
			"\"Kenapa kau masih takut?\"",
			[
				NarrativePhase.Choice.new(
					"\"Karena aku belum selesai.\"",
					-5
				),
				NarrativePhase.Choice.new(
					"\"Karena aku belum pernah menerimanya.\"",
					10
				),
			]
		),

		NarrativePhase.new(1, 1,
			"\"Setiap akhir adalah awal dari sesuatu yang lain.\"\n" +
			"\"Bahkan dirimu — akan menjadi dirimu yang lain.\"",
			[
				NarrativePhase.Choice.new(
					"\"Kalau begitu biarkan aku berubah.\"",
					-3
				),
				NarrativePhase.Choice.new(
					"\"Aku tidak mau menjadi apa pun selain diriku.\"",
					9
				),
			]
		),
	]
