extends CutsceneScreen

## ACT 3 — TITIK NADIR (THE BREAKING POINT)
## Spiel sebelum boss The Lovers: desa perbatasan, adegan kamar, dilema
## Knight vs Jester. Setelah selesai → CombatScene (combat_mode = "boss").

const BG_VILLAGE := "res://assets/art/act3_village.png"
const BG_ROOM := "res://assets/art/act3_room.png"

func _ready() -> void:
	_base_ready("ACT 3 — TITIK NADIR", "act3", true)
	_run_steps(_build_steps(), Callable(self, "_on_finished"))

func _build_steps() -> Array:
	return [
		{
			"bg": BG_VILLAGE,
			"text": "Dunia kembali mendekati tanggal yang ia ingat. Tanggal ketika langit berubah merah. Tanggal ketika realitas mulai hancur.",
		},
		{
			"text": "Jester telah melakukan banyak hal. Ia telah mencegah perang-perang kecil. Ia telah menyelamatkan nyawa-nyawa yang seharusnya mati. Ia telah mengubah banyak hal.\n\nTapi ia mulai menyadari sesuatu yang mengerikan.",
		},
		{
			"text": "Semakin banyak ia mencegah perang kecil, semakin besar perang yang muncul sebagai gantinya. Para raja yang seharusnya mati kini bersekongkol untuk perang yang lebih besar. Setiap usahanya untuk menyelamatkan dunia justru menciptakan celah yang lebih besar untuk kehancuran yang lebih gelap.\n\nIa seperti orang yang mencoba memadamkan api dengan minyak.",
		},
		{
			"bg": BG_ROOM,
			"text": "Suatu malam, setelah gagal mencegah pembantaian di sebuah desa perbatasan, Jester duduk sendirian di kamarnya.\n\nIa tidak menangis. Air matanya sudah habis puluhan kali percobaan yang lalu. Ia hanya duduk, menatap dinding, dan berpikir.",
		},
		{
			"text": "Dua jalan terbentang di depannya:\n\nJika ia bertindak sebagai Knight, ia akan terus campur tangan — dan menjadi penyebab tidak langsung dari kehancuran yang lebih besar.\n\nJika ia tetap sebagai Jester, ia akan membiarkan sejarah berjalan seperti yang ia ingat — dan menyaksikan semua orang mati lagi.",
		},
		{
			"speaker": "The Jester",
			"text": "Mungkin dialah yang menyebabkan semua ini. Mungkin di garis waktu pertama, sebelum regresi, ia adalah penyelamat yang gagal.\n\nIa adalah pahlawan dan penjahat dalam cerita yang sama. Ia adalah penyelamat dan perusak. Ia adalah Knight dan Jester.\n\nTapi ia tidak tahu mana yang benar.",
		},
		{
			"bg": BG_ROOM,
			"text": "Di balik pintu penjara bawah, sesuatu menunggu. Cerminan dari pilihan yang belum pernah ia buat.\n\n*Langkah kaki bergema di tangga batu.*",
		},
	]

func _on_finished() -> void:
	GameManager.act3_done = true
	GameManager.save_progress()
	GameManager.combat_mode = "boss"
	get_tree().change_scene_to_file("res://scenes/combat/CombatScene.tscn")
