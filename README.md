# The Jester: Zero Hour

Roguelike deckbuilder berbasis poker, dibuat dengan Godot 4.6 (GDScript).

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

## Alur Game

1. MainMenu → Story → `TutorialScene` → `RoyalHall`.
2. Bicara dengan Priestess → Emperor → Magician untuk dapat Joker dan buka combat. Setiap Joker baru bisa dipasang, disimpan di 1 slot inventori, atau ditolak.
3. Menang combat normal → dapat hadiah Joker acak (pilih slot/inventori/tolak) → `Prison` → boss The Lovers.
4. Menang boss → `CreditScene`.
5. Progres story tersimpan otomatis; `Lanjutkan Story` di MainMenu melanjutkan save terakhir.

Mode Endless dari MainMenu membuka layar pemilihan Joker: pilih maksimal 2 Joker dari koleksi yang sudah pernah didapat di Story, lalu masuk `CombatScene` tanpa progres cerita.

Menu pause (`Esc`) tersedia di scene gameplay dan berisi Inventory Joker (slot aktif + 1 slot inventori story + bagian item) tanpa sort. Sort kartu (`Urut Rank` / `Urut Suit`) ada di layar combat untuk mengurutkan hand. Dialog dan popup mengunci gerak player; tombol pilihan/popup bisa dipilih dengan Enter.

## Struktur

```
assets/
  characters/   sprite player dan NPC
  environment/  tileset lantai, dinding, dan latar lokasi
  objects/      objek dekoratif dan animasi (api, dll)
  tilesets/     tilemap kartu dan palet warna
scenes/
  screens/      MainMenu, TutorialScene, EndlessSetup, CreditScene
  world/        RoyalHall, Prison
  combat/       CombatScene
  entities/     Player, NPC
scripts/
  autoload/     GameManager, UICorruptionTint, PauseMenu
  data/         Card, JokerData, JokerFactory, BossData, BossLovers, NarrativePhase
  systems/      DeckManager, HandEvaluator, JPManager, CardVisual
  entities/     Player, NPC
  states/       State, IdleState, JalanState
  screens/      script controller tiap scene
tests/          cek logika tanpa framework
```

Autoload: `GameManager` (state run + profile koleksi Joker), `UICorruptionTint` (warna UI ikut corruption), `CrispSfx` (SFX UI dari Crisp UI Sounds Free), dan `PauseMenu` (menu jeda + inventory).

Test evaluator kartu:

```
godot --headless --path . --script res://tests/test_gameplay.gd
```

Test combat, Joker, save/load, dan alur hadiah Joker:

```
godot --headless --path . --script res://tests/test_combat.gd
godot --headless --path . --script res://tests/test_world.gd
godot --headless --path . --script res://tests/test_ui.gd
```

## Sistem

- **Combat**: 7 kartu, pilih maksimal 5, kombinasi poker dihitung `(chips + kartu) × mult`.
- **JP**: resource untuk discard dan mengaktifkan Joker. `10 + 4 × jumlah Joker`.
- **Corruption**: 0–100, tersembunyi. Mengubah tier dialog NPC dan warna UI.
- **Joker**: 2 slot aktif + 1 slot inventori (story). Nightly Prowess dan The Oily Torch didapat dari NPC; enam Joker lain didapat secara acak dari hadiah kemenangan combat normal di story mode. Setiap tawaran Joker bisa ditolak, dipasang langsung, atau disimpan di inventori; Joker bisa ditukar lewat menu pause.
- **Koleksi Joker**: Joker yang pernah didapat di Story tersimpan permanen di `user://profile.cfg` dan bisa dipilih untuk Endless Mode.
- **Save**: otomatis ke `user://savegame.cfg` selama story mode; dihapus saat memulai Story baru atau setelah CreditScene selesai.

## Aset Godot AssetLib

Tema UI, SFX, dan VFX memakai paket gratis dari Anipixels (CC BY 4.0):

| Asset | ID | Lokasi | Fungsi |
| --- | --- | --- | --- |
| Crisp Quest Free - Fantasy RPG UI Theme | 5551 | `addons/crisp_quest_free/` | Theme kayu ukir + aksen kuningan untuk semua Button, Panel, Label, dialog, dan slot. Aktif sebagai `gui/theme/custom` di `project.godot`. |
| Crisp UI Sounds Free - 20 UI Sounds + CrispSfx | 5549 | `addons/crisp_ui_sounds_free/` | 20 SFX OGG + autoload `CrispSfx`. Klik/hover semua tombol dipasang otomatis lewat `PauseMenu._connect_button_sfx()`; suara khusus dipanggil dengan `CrispSfx.play("confirm")` dll. |
| Crisp Juice Free - 8 Casual Game VFX | 5550 | `addons/crisp_juice_free/` | Sprite-sheet VFX siap pakai. `CombatScene.gd` memakai `star_burst_gold` saat main hand, `confetti_burst_01` saat menang/boss, dan `ring_shockwave_white` saat kalah lewat `CrispVfx.spawn()`. |

Kredit wajib (CC BY 4.0): Crisp Quest Free Theme by Anipixels, Crisp UI Sounds Free by Anipixels, Crisp Juice Free by Anipixels. Kredit juga ditampilkan di slide terakhir `CreditScene`.

## Belum dikerjakan

- Musik dan SFX gameplay (di luar SFX UI) belum ada.
- Endless belum punya batas/leaderboard.
- Corruption belum punya konsekuensi besar di luar dialog/warna UI/pilihan naratif boss.
