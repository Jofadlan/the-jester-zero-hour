# The Jester: Zero Hour

Roguelike deckbuilder berbasis poker, dibuat dengan Godot 4.6 (GDScript).

## Menjalankan

Buka `project.godot` di Godot 4.6+, atau:

```
godot --path .
```

Scene utama: `scenes/MainMenu.tscn`.

## Kontrol

| Aksi | Tombol |
| --- | --- |
| Gerak | WASD / Panah |
| Interaksi | E |
| Navigasi UI | Panah / Enter |

## Alur Game

1. MainMenu → Story → `TutorialScene` → `RoyalHall`.
2. Bicara dengan Priestess → Emperor → Magician untuk dapat Joker dan buka combat.
3. Menang combat normal → `Prison` → boss The Lovers.
4. Menang boss → `CreditScene`.

Mode Endless dari MainMenu langsung masuk `CombatScene` tanpa progres cerita.

## Struktur

```
scenes/   scene + script per layar (MainMenu, RoyalHall, Prison, CombatScene, dll)
scripts/  gameplay class: Card, DeckManager, HandEvaluator, Joker*, Boss*, state player
tests/    cek logika tanpa framework
asset/    sprite dan tileset
```

Autoload: `GameManager` (state run) dan `UICorruptionTint` (warna UI ikut corruption).

Test evaluator kartu:

```
godot --headless --path . --script res://tests/test_gameplay.gd
```

## Sistem

- **Combat**: 7 kartu, pilih maksimal 5, kombinasi poker dihitung `(chips + kartu) × mult`.
- **JP**: resource untuk discard dan mengaktifkan Joker. `10 + 4 × jumlah Joker`.
- **Corruption**: 0–100, tersembunyi. Mengubah tier dialog NPC dan warna UI.
- **Joker**: 2 slot, efek per hand.

## Belum dikerjakan

- Audio (musik/SFX) belum ada.
- Save/continue belum ada; progres direset tiap mulai run.
- Joker di luar Nightly Prowess dan The Oily Torch belum punya jalur akuisisi di map.
- Endless belum punya batas/leaderboard.
