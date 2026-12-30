extends CutsceneScreen

## ACT 1 — SANG SAKSI KEHANCURAN
## Dunia terbakar, Jester satu-satunya yang selamat, The Fool anonim muncul
## dan membisikkan kalimat kunci. Setelah selesai → TutorialScene (regresi).

const BG_RUIN := "res://assets/art/act1_burning.png"
const BG_FOOL := "res://assets/art/fool_smoke.png"

func _ready() -> void:
	_base_ready("ACT 1 — SANG SAKSI KEHANCURAN", "act1", true)
	_run_steps(_build_steps(), Callable(self, "_on_finished"))

func _build_steps() -> Array:
	return [
		{
			"bg": BG_RUIN,
			"text": "Dunia sedang terbakar. Tidak ada metafora.\n\nLangit benar-benar berwarna merah darah, seperti lukisan neraka yang hidup. Mayat para ksatria dan raja bertumpuk menjadi gunung di mana burung gagak berpesta. Asap hitam membumbung tinggi dari kota-kota yang rata dengan tanah.",
		},
		{
			"text": "Jester berdiri di atas puing-puing kastil yang dulu menjadi tempat ia bekerja.\n\nTongkat bauble-nya retak di beberapa bagian, lonceng-lonceng kecilnya sudah tidak berbunyi lagi.",
		},
		{
			"text": "Ia melihat sekeliling dan menyadari satu hal yang mengerikan sekaligus lucu:\n\nIa adalah satu-satunya yang selamat.",
		},
		{
			"text": "Bukan karena ia kuat. Bukan karena ia pintar.\n\nTapi karena ia terlalu tidak berarti untuk dibunuh. Para prajurit melewatinya seperti melewati batu di pinggir jalan. Monster-monster yang menghancurkan dunia ini mengabaikannya seperti mengabaikan semut.",
		},
		{
			"text": "Ia tertawa. Tawa pertama setelah berjam-jam, mungkin berhari-hari.\n\nTawa seorang pria yang menyadari betapa absurdnya dirinya. Di tengah kiamat, seorang badut tetap hidup sementara para raja mati.",
		},
		{
			"bg": BG_FOOL,
			"text": "Saat realitas mulai hancur menjadi abu — bukan kiasan, realitas benar-benar hancur seperti kertas terbakar — sebuah sosok muncul dari kabut kehancuran.\n\nSosok The Fool yang anonim.",
		},
		{
			"text": "Wajahnya tidak jelas, seperti bayangan yang terbentuk dari asap. Atau seperti wajah yang terus berubah, tidak pernah sama dalam dua kedipan mata.\n\nTapi matanya... matanya terasa familiar. Seperti melihat cermin yang retak.",
		},
		{
			"text": "Sosok itu mendekat. Jester tidak bisa bergerak. Mungkin karena takut. Mungkin karena realitas sudah terlalu hancur untuk digerakkan.\n\nLalu sosok itu membisikkan sesuatu. Suaranya seperti suaranya sendiri, tapi juga seperti ribuan orang berbicara bersamaan dalam satu bisikan:",
		},
		{
			"speaker": "The Fool",
			"text": "“Komedi ini berakhir terlalu cepat. Ubah takdir ini, kau bisa melakukannya.”",
		},
		{
			"speaker": "The Jester",
			"text": "Jester ingin bertanya. Siapa kau? Bagaimana caranya? Mengapa aku?\n\nTapi sebelum kata-kata keluar, semuanya gelap.",
		},
	]

func _on_finished() -> void:
	GameManager.act1_done = true
	GameManager.save_progress()
	get_tree().change_scene_to_file("res://scenes/screens/TutorialScene.tscn")
