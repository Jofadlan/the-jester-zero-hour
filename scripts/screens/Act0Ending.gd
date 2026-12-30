extends CutsceneScreen

## ACT 0 — TRANSFORMASI "THE FOOL" + OPEN ENDING
## The Fool membuka topeng → dirinya sendiri. Kartu The Fool (0) diberikan.
## Di tebing: pilihan akhir. Tier corruption menentukan pilihan yang tersedia:
##   jester (0-39)  → hanya "Tetap Jester"
##   grey   (40-69) → keduanya tersedia (pilihan final yang bermakna)
##   joker  (70-100)→ hanya "Menjadi Joker"
## Setelah ending → closing (kartu 0 → infinity) → CreditScene.

const BG_BURNING := "res://assets/art/act1_burning.png"
const BG_UNMASKED := "res://assets/art/fool_unmasked.png"
const BG_CLIFF := "res://assets/art/cliff_fool.png"
const BG_JOKER := "res://assets/art/joker_form.png"
const BG_ENDING_JOKER := "res://assets/art/ending_joker.png"
const BG_ENDING_JESTER := "res://assets/art/ending_jester.png"
const BG_INFINITY := "res://assets/art/ending_infinity.png"

const PORTRAIT_FOOL := "res://assets/art/portrait_fool.png"
const PORTRAIT_JESTER := "res://assets/art/portrait_jester.png"
const PORTRAIT_JOKER := "res://assets/art/portrait_joker.png"

var _chosen_ending: String = ""

func _ready() -> void:
	_base_ready("ACT 0 — TRANSFORMASI “THE FOOL”", "act0", false)
	_run_steps(_build_reveal_steps(), Callable(self, "_on_finished"))

func _build_reveal_steps() -> Array:
	return [
		{
			"bg": BG_BURNING,
			"text": "Tanggal kehancuran tiba.\n\nTapi tidak seperti yang ia ingat. Dunia tidak hancur dalam satu ledakan besar. Dunia hancur perlahan, seperti pasien yang mati kehabisan darah satu per satu.",
		},
		{
			"text": "Jester berdiri di tengah pasar yang terbakar. Kali ini ia tidak sendirian. Ada beberapa orang yang masih hidup, berlarian panik, mencari tempat berlindung yang tidak ada.\n\nLalu ia melihatnya. Sosok The Fool yang anonim. Muncul dari balik api, melangkah melewati puing-puing.",
		},
		{
			"speaker": "The Jester",
			"portrait": PORTRAIT_JESTER,
			"text": "“Kau lagi. Apa kau puas melihat lelucon ini berulang?”",
		},
		{
			"bg": BG_UNMASKED,
			"portrait": "",
			"text": "Di balik wajah yang kabur itu, di balik asap dan bayangan, ada sesuatu yang familiar. Bukan matanya saja, tapi seluruhnya.\n\nCara berdiri. Cara menunduk sedikit ke kiri. Cara tangan kanannya sedikit gemetar.\n\nItu adalah caranya sendiri.",
		},
		{
			"text": "Sosok itu mengangkat tangan. Perlahan, ia membuka topeng asap di wajahnya.\n\nDan Jester melihat dirinya sendiri. Bukan dirinya yang sekarang — tapi dirinya dengan kulit pucat, senyum lebar yang tidak wajar, dan mata kosong yang pernah melihat terlalu banyak kehancuran.",
		},
		{
			"speaker": "The Fool",
			"portrait": PORTRAIT_FOOL,
			"text": "“Aku adalah kau. Kau dari garis waktu sebelumnya. Kau yang gagal menyelamatkan dunia. Kau yang menghancurkannya dengan usahamu sendiri.”",
		},
		{
			"speaker": "The Jester",
			"portrait": PORTRAIT_JESTER,
			"text": "“Jadi... akulah penyebabnya?”",
		},
		{
			"speaker": "The Fool",
			"portrait": PORTRAIT_FOOL,
			"text": "“Kau bertanya apakah kau penyelamat atau perusak. Jawabannya: keduanya. Dan tidak keduanya. Karena tidak ada penyelamat. Tidak ada perusak. Yang ada hanyalah siklus. Orang bodoh yang terus mencoba, terus gagal, dan terus mengirim dirinya kembali untuk mencoba lagi.”",
		},
		{
			"text": "“Tapi kenapa?” Jester hampir berteriak. “Kenapa kita terus melakukan ini?”\n\nSosok itu mendekat. Sekarang mereka berdiri berhadapan, seperti dua sisi cermin yang retak.",
		},
		{
			"speaker": "The Fool",
			"portrait": PORTRAIT_FOOL,
			"text": "“Karena itulah satu-satunya lelucon yang bisa kita buat. Kau tahu apa arti The Fool? The Fool adalah orang yang terus melompat meski tahu jurang di bawahnya tidak berdasar. Karena melompat lebih baik daripada diam.”",
		},
		{
			"portrait": "",
			"text": "Sosok itu mengulurkan tangan. Di telapak tangannya, sebuah kartu muncul. Kartu The Fool. Angka 0 terpampang jelas. Awal dan akhir. Orang bodoh yang melompat tanpa melihat.",
		},
		{
			"speaker": "The Fool",
			"portrait": PORTRAIT_FOOL,
			"text": "“Ini adalah pilihanmu. Bukan untuk mengubah dunia. Tapi untuk memutuskan siapa dirimu saat dunia berakhir.”",
		},
		{
			"speaker": "The Jester",
			"portrait": PORTRAIT_JESTER,
			"text": "“Apa yang terjadi jika aku memilih menjadi Joker?”",
		},
		{
			"speaker": "The Fool",
			"portrait": PORTRAIT_FOOL,
			"text": "“Kau tertawa. Kau menyadari bahwa satu-satunya cara mengakhiri penderitaan ini adalah dengan menghancurkannya lebih dulu. Kau menarik seluruh realitas ke dalam jurang bersamamu. Dunia ini berakhir. Tapi kau juga berakhir.”",
		},
		{
			"speaker": "The Jester",
			"portrait": PORTRAIT_JESTER,
			"text": "“Dan jika aku memilih tetap menjadi Jester?”",
		},
		{
			"speaker": "The Fool",
			"portrait": PORTRAIT_FOOL,
			"text": "“Kau tersenyum. Kau melompat dengan keyakinan bodoh bahwa kali ini akan berbeda. Dunia hancur. Kau mati. Lalu kau bangun lagi di lantai aula kerajaan, dua puluh tahun sebelumnya. Dan siklus dimulai lagi.”",
		},
		{
			"portrait": "",
			"text": "Jester terdiam. Ia melihat kartu di tangannya. Lalu ia melihat ke sekeliling. Dunia sedang sekarat. Api di mana-mana. Orang-orang sekarat. Kekacauan total.\n\nLalu ia tertawa. Bukan tawa histeris. Bukan tawa putus asa. Tapi tawa seseorang yang akhirnya mengerti lelucon terbesar di alam semesta.",
		},
		{
			"speaker": "The Jester",
			"portrait": PORTRAIT_JESTER,
			"text": "“Jadi selama ini, aku adalah penonton dan pemain dalam drama yang sama. Aku adalah orang yang membuat lelucon dan lelucon itu sendiri.”",
		},
		{
			"speaker": "The Jester",
			"portrait": PORTRAIT_JESTER,
			"text": "“Tapi ada satu hal yang masih tidak aku mengerti. Siapa yang memulai siklus ini? Jika aku mengirim diriku kembali, dan diriku yang lain mengirim dirinya kembali, siapa yang pertama?”",
		},
		{
			"portrait": "",
			"text": "Sosok itu diam. Untuk pertama kalinya, ia tidak punya jawaban.\n\nMungkin tidak ada yang pertama. Mungkin siklus ini sudah berlangsung selamanya. Mungkin The Fool bukan hanya kartu, tapi juga simbol dari sesuatu yang tak berawal dan tak berakhir.",
		},
		{
			"speaker": "The Fool",
			"portrait": PORTRAIT_FOOL,
			"text": "“Sudah waktunya. Pilih.”\n\nDan sosok itu hilang.",
		},
		{
			"bg": BG_CLIFF,
			"portrait": "",
			"text": "Jester berjalan. Melewati pasar yang terbakar, melewati mayat-mayat yang bergelimpangan, melewati reruntuhan kastil yang dulu megah.\n\nKakinya membawanya ke sebuah tebing. Tepat seperti gambar di kartu The Fool. Di depannya, jurang yang tidak terlihat dasarnya. Di belakangnya, dunia yang hancur.",
		},
		{
			"text": "Ia membuka kartu itu sekali lagi. The Fool. Angka 0. Kosong. Potensi murni. Tidak ada yang ditentukan. Semua mungkin terjadi.\n\nLalu ia menatap jurang.",
		},
		_build_choice_step(),
	]

func _build_choice_step() -> Dictionary:
	var tier: String = GameManager.get_corruption_tier()
	var joker_allowed := tier != "jester"
	var jester_allowed := tier != "joker"
	var flavor := ""
	if tier == "jester":
		flavor = "\n\nSesuatu di dalam dirinya masih hangat — terlalu hangat untuk menjadi Joker."
	elif tier == "joker":
		flavor = "\n\nSesuatu di dalam dirinya sudah terlalu dingin untuk tetap menjadi Jester."
	else:
		flavor = "\n\nDua jalan sama-sama terbuka di hadapannya."
	return {
		"bg": BG_CLIFF,
		"portrait": "",
		"speaker": "The Jester",
		"text": "Di tepi jurang, kartu The Fool terasa berat di tangannya." + flavor,
		"choices": [
			{
				"text": "Menjadi Joker — tertawa, dan menghancurkan semuanya",
				"disabled": not joker_allowed,
				"action": Callable(self, "_choose_ending").bind("joker"),
				"advance": false,
			},
			{
				"text": "Tetap Jester — melompat dengan keyakinan bodoh",
				"disabled": not jester_allowed,
				"action": Callable(self, "_choose_ending").bind("jester"),
				"advance": false,
			},
		],
	}

func _choose_ending(ending_id: String) -> void:
	_chosen_ending = ending_id
	if ending_id == "joker":
		_run_steps(_build_joker_ending_steps(), Callable(self, "_on_finished"))
	else:
		_run_steps(_build_jester_ending_steps(), Callable(self, "_on_finished"))

func _build_joker_ending_steps() -> Array:
	return [
		{
			"bg": BG_JOKER,
			"portrait": "",
			"bgm": "ending_joker",
			"chapter": "END — MENJADI JOKER",
			"text": "Jester tertawa. Bukan tawa pelawak yang menghibur, tapi tawa orang gila yang akhirnya melihat kebenaran.",
		},
		{
			"speaker": "The Joker",
			"portrait": PORTRAIT_JOKER,
			"text": "“Jika dunia ini takdirnya hancur, biar aku yang menghancurkannya!”",
		},
		{
			"portrait": "",
			"text": "Ia melepaskan topeng jesternya. Wajah di bawahnya bukan lagi wajah pelawak yang ceria. Kulitnya memutih — bukan karena bedak, tapi karena stres dan sihir yang selama ini tidak ia sadari mengalir dalam tubuhnya. Matanya melebar. Senyumnya mengembang melebihi batas wajar.\n\nIa menjadi Joker. Entitas kegilaan yang lahir dari siklus penderitaan tanpa akhir.",
		},
		{
			"bg": BG_ENDING_JOKER,
			"text": "Ia melompat. Tapi bukan ke bawah. Ia melompat ke atas, ke langit, menarik seluruh realitas bersamanya.\n\nApi, asap, mayat, puing-puing, semuanya tersedot ke dalam dirinya. Dunia ini runtuh, runtuh, runtuh—",
		},
		{
			"text": "Lalu diam.\n\nTidak ada apa-apa.",
		},
	]

func _build_jester_ending_steps() -> Array:
	return [
		{
			"bg": BG_ENDING_JESTER,
			"portrait": "",
			"bgm": "ending_jester",
			"chapter": "END — TETAP JESTER",
			"text": "Jester tersenyum. Bukan senyum putus asa. Bukan senyum gila. Tapi senyum naif seorang pelawak yang tidak tahu apa-apa.",
		},
		{
			"text": "Ia melangkah.\n\nTapi tidak langsung jatuh. Untuk sesaat, ia melayang di udara. Matanya tertutup. Wajahnya tenang.",
		},
		{
			"text": "Ia tahu ini tidak akan berhasil. Ia tahu ia akan bangun lagi di lantai aula kerajaan, dua puluh tahun sebelumnya. Ia tahu siklus ini akan terus berulang.\n\nTapi setidaknya, untuk saat ini, ia bisa merasakan kedamaian sesaat sebelum jatuh.",
		},
		{
			"text": "Ia jatuh.\n\nGelap.",
		},
	]

func _on_finished() -> void:
	if _chosen_ending == "":
		return
	if _chosen_ending == "joker":
		_run_steps(_build_closing_steps(), Callable(self, "_on_closing_finished"))
	else:
		_run_steps(_build_closing_steps(), Callable(self, "_on_closing_finished"))

func _build_closing_steps() -> Array:
	return [
		{
			"bg": BG_INFINITY,
			"portrait": "",
			"bgm": "infinity",
			"chapter": "CLOSING — INFINITY",
			"text": "Kamera menyorot tanah di tepi tebing. Di antara debu dan abu, sebuah kartu tergeletak. Kartu The Fool.",
		},
		{
			"text": "Angka 0 di kartu itu perlahan berubah. Ia membentuk lingkaran yang tidak putus.\n\nInfinity. Tak terbatas.",
		},
		{
			"speaker": "",
			"text": "“Apakah dia menyelamatkan dunia? Atau dialah alasan kenapa dunia harus hancur berulang kali?”",
		},
		{
			"text": "Jeda panjang. Layar gelap.\n\nLalu bisikan. Sangat pelan. Hampir tidak terdengar.\n\n“Komedi ini berakhir terlalu cepat. Ubah takdir ini, kau bisa melakukannya.”",
		},
		{
			"text": "Tapi bagaimana jika takdirnya adalah terus mengulang komedi yang sama?\n\nS'lamanya.",
			"button": "Selesai ▶",
		},
	]

func _on_closing_finished() -> void:
	GameManager.unlock_ending(_chosen_ending)
	GameManager.clear_save()
	get_tree().change_scene_to_file("res://scenes/screens/CreditScene.tscn")
