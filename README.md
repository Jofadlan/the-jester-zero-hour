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
2. Bicara dengan Priestess → Emperor → Magician untuk dapat Joker dan buka combat.
3. Menang combat normal → dapat hadiah Joker (pilih/swap slot) → `Prison` → boss The Lovers.
4. Menang boss → `CreditScene`.
5. Progres story tersimpan otomatis; `Lanjutkan Story` di MainMenu melanjutkan save terakhir.

Mode Endless dari MainMenu membuka layar pemilihan Joker: pilih maksimal 2 Joker dari koleksi yang sudah pernah didapat di Story, lalu masuk `CombatScene` tanpa progres cerita.

Menu pause (`Esc`) tersedia di scene gameplay dan berisi Inventory kartu (52 kartu) dengan tombol `Urut Rank` dan `Urut Suit`.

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

Autoload: `GameManager` (state run + profile koleksi Joker), `UICorruptionTint` (warna UI ikut corruption), dan `PauseMenu` (menu jeda + inventory).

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
- **Joker**: 2 slot, efek per hand. Nightly Prowess dan The Oily Torch didapat dari NPC; enam Joker lain didapat bergiliran dari hadiah kemenangan combat normal di story mode. Saat slot penuh, pilih slot yang diganti.
- **Koleksi Joker**: Joker yang pernah didapat di Story tersimpan permanen di `user://profile.cfg` dan bisa dipilih untuk Endless Mode.
- **Save**: otomatis ke `user://savegame.cfg` selama story mode; dihapus saat memulai Story baru atau setelah CreditScene selesai.

## Belum dikerjakan

- Audio (musik/SFX) belum ada.
- Endless belum punya batas/leaderboard.
- Corruption belum punya konsekuensi besar di luar dialog/warna UI/pilihan naratif boss.
