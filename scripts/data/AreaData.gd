class_name AreaData
extends RefCounted

## Data semua area yang bisa dijelajahi lewat Peta Wilayah (ExploreArea).
## Setiap area punya satu Joker yang bisa ditemukan sekali per run (discovery system).
## Joker NPC: Nightly Prowess (Priestess) + The Oily Torch (Emperor) tetap dari RoyalHall.

const ORDER := [
	"halaman", "gudang", "perpustakaan", "pasar",
	"kuil", "alkemis", "desa", "judi",
]

const AREAS := {
	"halaman": {
		"name": "Halaman Belakang Istana",
		"subtitle": "Tempat latihan malam",
		"bg": "res://assets/art/area_halaman.png",
		"prop": "res://assets/art/prop_halaman.png",
		"bgm": "training",
		"npc": "Peralatan Latihan",
		"npc_x": 0.60,
		"npc_y": 0.56,
		"desc": "Halaman gelap di belakang istana. Di sinilah, saat semua orang tidur, Jester berlatih menjadi Knight.",
		"lines": [
			"*Di malam hari, ketika semua orang tidur, ia melakukan sesuatu yang berbeda.*",
			"*Tangan seorang pelawak hanya terbiasa memegang tongkat bauble. Tapi ia ingat gerakan para ksatria di medan perang — bagaimana mereka menyerang, bagaimana mereka jatuh, bagaimana mereka mati.*",
			"*Ia mengulang gerakan itu berulang-ulang di halaman belakang istana yang gelap. Bulan-bulan berlalu. Otot-otot terbentuk di bawah kostum badutnya.*",
		],
		"joker": JokerData.JokerType.THE_INVISIBLE_SEMUT,
		"joker_line": "*Di sela latihan, sesuatu berkilau di antara rumput — sebuah kartu yang nyaris tak terlihat.*",
	},
	"gudang": {
		"name": "Gudang Senjata",
		"subtitle": "Tempat pedang para ksatria",
		"bg": "res://assets/art/area_gudang.png",
		"prop": "res://assets/art/prop_gudang.png",
		"bgm": "hub",
		"npc": "Rak Pedang",
		"npc_x": 0.66,
		"npc_y": 0.56,
		"desc": "Rak-rak pedang dan perisai para ksatria yang akan gugur di medan perang.",
		"lines": [
			"*Di malam hari, ia mencuri pedang dari gudang senjata.*",
			"*Pedang-pedang ini akan dipakai para ksatria di medan perang. Kau ingat bagaimana mereka jatuh.*",
			"*Kau ingat bagaimana mereka menyerang. Bagaimana mereka mati.*",
		],
		"joker": JokerData.JokerType.HIDDEN_SINEW,
		"joker_line": "*Sebuah kartu terselip di antara sarung-sarung pedang yang berdebu.*",
	},
	"perpustakaan": {
		"name": "Perpustakaan Kerajaan",
		"subtitle": "Buku taktik & peta kuno",
		"bg": "res://assets/art/area_perpustakaan.png",
		"prop": "res://assets/art/prop_perpustakaan.png",
		"bgm": "hub",
		"npc": "Meja Peta",
		"npc_x": 0.62,
		"npc_y": 0.57,
		"desc": "Buku-buku taktik perang dan peta kuno yang diam-diam kau baca di malam hari.",
		"lines": [
			"*Buku-buku taktik perang dari perpustakaan kerajaan diam-diam ia baca.*",
			"*Peta-peta kuno ia pelajari. Ia mengingat di mana pasukan akan kalah, di mana jebakan akan dipasang, di mana pengkhianat akan berkhianat.*",
		],
		"joker": JokerData.JokerType.SHADOW_MENTOR,
		"joker_line": "*Di antara halaman buku taktik, sebuah kartu gelap terlipat rapi.*",
	},
	"pasar": {
		"name": "Pasar Kota",
		"subtitle": "Tempat orang biasa bertahan hidup",
		"bg": "res://assets/art/area_pasar.png",
		"prop": "res://assets/art/prop_pasar.png",
		"bgm": "hub",
		"npc": "Kios Pedagang",
		"npc_x": 0.62,
		"npc_y": 0.57,
		"desc": "Pasar yang ramai — dan yang akan menjadi lautan api dua puluh tahun nanti.",
		"lines": [
			"*Pasar kota masih ramai. Para pedagang belum tahu apa yang akan datang.*",
			"*Seorang pedagang tua menatapmu sebentar, lalu menggeser barang dagangannya tanpa berkata apa-apa.*",
		],
		"joker": JokerData.JokerType.THE_LATE_ARRIVAL,
		"joker_line": "*Di balik tumpukan keranjang, sebuah kartu tergeletak — seolah baru saja datang terlambat.*",
		"shop": true,
	},
	"kuil": {
		"name": "Kuil Kapel",
		"subtitle": "Altar Arcana",
		"bg": "res://assets/art/area_kuil.png",
		"prop": "res://assets/art/prop_kuil.png",
		"bgm": "act0",
		"npc": "Altar Arcana",
		"npc_x": 0.50,
		"npc_y": 0.50,
		"desc": "Kapel kecil dengan altar bergambar dua puluh dua Arcana. Di sini, takdir bisa diuji.",
		"lines": [
			"*Altar itu memancarkan cahaya redup. Dua puluh dua Arcana terukir di dindingnya.*",
			"*Empat di antaranya berdenyut, seolah menunggumu: The Chariot, Justice, Death, Judgement.*",
		],
		"joker": -1,
		"joker_line": "",
		"arcana": true,
	},
	"alkemis": {
		"name": "Ruang Alkemis",
		"subtitle": "Ramuan, racun, dan hal-hal terlarang",
		"bg": "res://assets/art/area_alkemis.png",
		"prop": "res://assets/art/prop_alkemis.png",
		"bgm": "hub",
		"npc": "Meja Alkemis",
		"npc_x": 0.64,
		"npc_y": 0.55,
		"desc": "Ruang penuh botol, ramuan, dan bau aneh. Sang Alkemis menyimpan banyak hal yang tidak seharusnya ada.",
		"lines": [
			"*Botol-botol berisi cairan aneh berkilau di rak. Beberapa mendidih tanpa api.*",
			"*Di meja, catatan-catatan penuh coretan tentang kartu, takdir, dan bagaimana keduanya bisa dihitung.*",
		],
		"joker": JokerData.JokerType.TACTICIANS_SATIRE,
		"joker_line": "*Sebuah kartu penuh coretan strategi tergeletak di antara catatan-catatan Alkemis.*",
	},
	"desa": {
		"name": "Desa Perbatasan",
		"subtitle": "Desa yang akan dibakar",
		"bg": "res://assets/art/area_desa.png",
		"prop": "res://assets/art/prop_desa.png",
		"bgm": "act3",
		"npc": "Sumur Desa",
		"npc_x": 0.58,
		"npc_y": 0.57,
		"desc": "Desa kecil di perbatasan. Di masa depan yang kau ingat, desa ini dibakar habis.",
		"lines": [
			"*Desa perbatasan ini akan dibakar habis. Kau tahu itu.*",
			"*Kau bisa mencoba menyelamatkannya. Tapi setiap keberhasilan kecil selalu diikuti firasat buruk — seperti menambal satu lubang di kapal yang bocor di seratus tempat.*",
			"*Air tetap masuk. Kapal tetap akan tenggelam.*",
		],
		"joker": JokerData.JokerType.VAIN_PRESERVATION,
		"joker_line": "*Sebuah kartu tergeletak di bibir sumur, terlapisi debu dan abu.*",
	},
	"judi": {
		"name": "Tempat Judi Tersembunyi",
		"subtitle": "Di bawah kota",
		"bg": "res://assets/art/area_judi.png",
		"prop": "res://assets/art/prop_judi.png",
		"bgm": "training",
		"npc": "Meja Judi",
		"npc_x": 0.62,
		"npc_y": 0.56,
		"desc": "Ruangan tersembunyi di bawah kota. Di sini orang mempertaruhkan segalanya — dan kehilangan segalanya.",
		"lines": [
			"*Ruangan itu pengap. Asap, tawa rendah, dan suara koin yang berpindah tangan.*",
			"*Sebuah roda keberuntungan berputar pelan di sudut ruangan. Dan di ujung lain, sebuah tangga menanjak ke kegelapan.*",
		],
		"joker": JokerData.JokerType.NONE,
		"joker_line": "*Sebuah kartu tanpa gambar tergeletak di meja. Bahkan namanya pun tidak bisa kau baca.*",
		"gamble": true,
	},
}

static func get_area(area_id: String) -> Dictionary:
	if AREAS.has(area_id):
		return AREAS[area_id]
	return AREAS["halaman"]

static func exists(area_id: String) -> bool:
	return AREAS.has(area_id)

static func get_all_ids() -> Array:
	return ORDER.duplicate()
