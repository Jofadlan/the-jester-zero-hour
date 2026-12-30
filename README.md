# The Jester: Zero Hour

Narrative card-game roguelike 2D berbasis poker, dibuat dengan Godot 4.6 (GDScript).
Alur cerita mengikuti dokumen cerita lengkap di `story.txt`.

## Menjalankan

Buka `project.godot` di Godot 4.6+, atau:

```
godot --path .
```

Scene utama: `scenes/screens/MainMenu.tscn`.

## Kontrol

| Aksi | Tombol |
| --- | --- |
| Gerak | WASD / Panah |
| Interaksi | E |
| Navigasi UI | Panah / Enter |
| Jeda / Pause | Esc |

## Alur Game (Story)

1. **MainMenu → Story → Act 1 Prologue** (`Act1Prologue.tscn`): dunia terbakar, Jester satu-satunya yang selamat, The Fool anonim muncul dan membisikkan *"Komedi ini berakhir terlalu cepat. Ubah takdir ini, kau bisa melakukannya."*
2. **TutorialScene**: Jester terbangun 20 tahun sebelumnya. Narasi regresi + kontrol + pengenalan kartu.
3. **RoyalHall (Act 2 — hub)**: bicara Priestess → Emperor → Magician. Tiap NPC memberi Joker (Nightly Prowess, The Oily Torch) dan dialog berubah sesuai tier corruption (jester / grey / joker). Tombol **Jelajahi Istana & Kota** membuka Peta Wilayah (8 area), dan pintu ke Prison terbuka setelah Latihan Malam (combat normal) selesai.
4. **Peta Wilayah → 8 area** (`ExploreMenu.tscn` → `ExploreArea.tscn`): Halaman Belakang, Gudang Senjata, Perpustakaan, Pasar Kota, Kuil Kapel, Ruang Alkemis, Desa Perbatasan, Tempat Judi Tersembunyi. Tiap area punya Joker temuan sendiri (sekali per run, bisa dilepas permanen) + fasilitas khusus: toko Potion JP, Wheel of Fortune, The Devil's Bargain, Altar Arcana.
5. **Combat normal** (story): menang → dapat Gold + hadiah Joker acak → kembali ke RoyalHall.
6. **Prison → The Lovers**: masuk zona boss → **Act 3 Nadir** (`Act3Nadir.tscn`) — desa perbatasan, adegan kamar, dilema Knight vs Jester → boss **The Lovers** (2 stage + pilihan naratif).
7. **Act 0 Ending** (`Act0Ending.tscn`): The Fool membuka topeng → dirinya sendiri; kartu The Fool (0); scene tebing; pilihan akhir mengikuti tier corruption: **jester (0–39)** → hanya Tetap Jester, **grey (40–69)** → keduanya terbuka, **joker (70–100)** → hanya Menjadi Joker. Ending Joker / Jester → closing 0 → infinity → `CreditScene` → MainMenu.
8. Progres story tersimpan otomatis; `Lanjutkan Story` melanjutkan save terakhir (Act 1 → Tutorial → RoyalHall).

Mode Endless dari MainMenu membuka layar pemilihan Joker: pilih maksimal 2 Joker dari koleksi, lalu masuk `CombatScene` tanpa progres cerita. Hasil Endless tercatat di **papan skor lokal** (top 5 di `user://profile.cfg`).

## Sistem

- **Combat**: 7 kartu, pilih maksimal 5, kombinasi poker dihitung `(chips + kartu) × mult`. Sort hand (`Urut Rank` / `Urut Suit`).
- **JP**: resource untuk discard dan mengaktifkan Joker. `10 + 4 × jumlah Joker`. **Potion JP** memulihkan 5 JP saat dipakai di pertarungan.
- **Gold**: didapat dari menang combat (normal +15, boss +40); dipakai untuk beli Potion JP (30 Gold) di Pasar Kota.
- **Corruption**: 0–100, tersembunyi. Mengubah tier dialog NPC, warna UI (UICorruptionTint), dan **pilihan ending di Act 0**. Kalah boss +15, Vain Preservation +8, pilihan naratif boss, The Devil's Bargain proporsional per tangga.
- **Joker**: 2 slot aktif + 1 slot inventori; 9 Joker (Nightly Prowess & The Oily Torch dari NPC; 7 lainnya dari Joker discovery per area / hadiah acak / Devil). Setiap tawaran bisa ditolak; Joker yang dilepas hilang permanen. Glosarium lengkap ada di menu jeda → Inventory.
- **Arcana opsional** (Altar Arcana di Kuil): **The Chariot (VII)**, **Justice (XI)**, **Death (XIII)**, **Judgement (XX)**. Menang Death mengubah visual Jester permanen (`death_marked`). **The Devil's Bargain (XV)** — Greed Ladder 7 tangga; **Wheel of Fortune (X)** — roda keberuntungan maks 3× per run; **The Fool (0)** & **The World (XXI)** — kartu naratif.
- **Save**: otomatis ke `user://savegame.cfg` selama story mode; dihapus saat memulai Story baru atau setelah ending selesai.
- **Koleksi & Profil**: Joker yang pernah didapat, ending yang pernah dibuka (`jester` / `joker`), dan papan skor Endless tersimpan permanen di `user://profile.cfg`.

## Audio

- **BGM**: 12 track loop seamless di `assets/music/` (`menu`, `act1`, `tutorial`, `hub`, `training`, `combat`, `boss`, `act3`, `act0`, `ending_jester`, `ending_joker`, `infinity`) — disintesis prosedural lewat `tools/generate_music.py`.
- **SFX gameplay**: 10 suara di `assets/sfx/` (kartu, skor, potion, menang/kalah, gold, narasi) — `tools/generate_sfx.py`, diputar lewat autoload `GameplaySfx`.
- **UI SFX**: 20 suara OGG dari Crisp UI Sounds Free lewat autoload `CrispSfx`.
- **MusicManager** (autoload): ganti track lintas scene dengan crossfade + loop.

## Art

- **Cutscene**: `act1_burning`, `fool_smoke`, `fool_unmasked`, `cliff_fool`, `joker_form`, `ending_joker`, `ending_jester`, `ending_infinity`, `act3_village`, `act3_room` (1152×648).
- **Portrait karakter**: `portrait_jester`, `portrait_fool`, `portrait_joker`.
- **Area**: 8 background + 8 prop (Halaman, Gudang, Perpustakaan, Pasar, Kuil, Alkemis, Desa, Judi).
- Semua di `assets/art/` — dibuat prosedural (PIL + numpy) lewat `tools/generate_art.py`, bebas lisensi.

## Struktur

```
assets/
  art/          ilustrasi cutscene, portrait, background area, prop
  music/        12 track BGM WAV hasil tools/generate_music.py
  sfx/          10 SFX gameplay WAV hasil tools/generate_sfx.py
  characters/   sprite player dan NPC
  environment/  tileset lantai, dinding, latar lokasi
  objects/      objek dekoratif dan animasi (api, dll)
  tilesets/     tilemap kartu dan palet warna
scenes/
  screens/      MainMenu, Act1Prologue, TutorialScene, ExploreMenu, Act3Nadir, Act0Ending, EndlessSetup, CreditScene
  world/        RoyalHall, Prison, ExploreArea
  combat/       CombatScene
  entities/     Player, NPC
scripts/
  autoload/     GameManager, UICorruptionTint, MusicManager, GameplaySfx, PauseMenu
  data/         Card, JokerData, JokerFactory, BossData, BossLovers, BossChariot, BossJustice, BossDeath, BossJudgement, NarrativePhase, AreaData
  systems/      DeckManager, HandEvaluator, JPManager, CardVisual, DevilsBargain
  entities/     Player, NPC
  states/       State, IdleState, JalanState
  screens/      script controller tiap scene (+ CutsceneScreen)
tests/          cek logika tanpa framework
tools/          generator BGM, SFX, dan art prosedural
```

Autoload: `GameManager`, `UICorruptionTint`, `CrispSfx`, `PauseMenu`, `MusicManager`, `GameplaySfx`.

## Test

```
godot --headless --path . --script res://tests/test_gameplay.gd
godot --headless --path . --script res://tests/test_combat.gd
godot --headless --path . --script res://tests/test_world.gd
godot --headless --path . --script res://tests/test_ui.gd
godot --headless --path . --script res://tests/test_story.gd
```

Regenerate aset prosedural:

```
python tools/generate_music.py
python tools/generate_sfx.py
python tools/generate_art.py
```

## Aset Godot AssetLib

Tema UI, SFX, dan VFX memakai paket gratis dari Anipixels (CC BY 4.0):

| Asset | ID | Lokasi | Fungsi |
| --- | --- | --- | --- |
| Crisp Quest Free - Fantasy RPG UI Theme | 5551 | `addons/crisp_quest_free/` | Theme kayu ukir + aksen kuningan untuk semua Button, Panel, Label, dialog, dan slot. Aktif sebagai `gui/theme/custom` di `project.godot`. |
| Crisp UI Sounds Free - 20 UI Sounds + CrispSfx | 5549 | `addons/crisp_ui_sounds_free/` | 20 SFX OGG + autoload `CrispSfx`. Klik/hover semua tombol dipasang otomatis lewat `PauseMenu._connect_button_sfx()`; suara khusus dipanggil dengan `CrispSfx.play("confirm")` dll. |
| Crisp Juice Free - 8 Casual Game VFX | 5550 | `addons/crisp_juice_free/` | Sprite-sheet VFX siap pakai. `CombatScene.gd` memakai `star_burst_gold` saat main hand, `confetti_burst_01` saat menang/boss, dan `ring_shockwave_white` saat kalah lewat `CrispVfx.spawn()`. |

Kredit wajib (CC BY 4.0): Crisp Quest Free Theme by Anipixels, Crisp UI Sounds Free by Anipixels, Crisp Juice Free by Anipixels. Kredit juga ditampilkan di slide terakhir `CreditScene`.

## Belum dikerjakan / catatan jujur

- 22 Major Arcana belum semuanya menjadi konten: yang sudah punya konten = The Fool (0), The Lovers (VI), The Chariot (VII), Wheel of Fortune (X), Justice (XI), Death (XIII), The Devil (XV), Judgement (XX), The World (XXI). Arcana lain belum.
- Art bersifat prosedural/stylized (bukan hand-drawn pixel art); portrait & ilustrasi cutscene masih sederhana.
- BGM disintesis prosedural (bukan orkestrasi penuh).
- Playtest tatap muka & balancing lanjutan belum dilakukan.
- Export akhir (web/Windows) perlu dijalankan ulang setelah perubahan ini.
