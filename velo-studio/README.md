# Velo Studio (Luau)

Script Roblox Studio untuk game balapan sepeda.

## Penempatan di Roblox Studio Explorer

| File | Lokasi di Studio | Tipe |
| --- | --- | --- |
| `RaceManager.server.lua` | `ServerScriptService` | `Script` |
| `BikeController.client.lua` | `StarterPlayer > StarterPlayerScripts` | `LocalScript` |

## Setup di `Workspace`

1. Buat model sepeda dengan `VehicleSeat` bernama **`BikeSeat`** (atau beri attribute `IsBicycle = true`). Weld seluruh rangka sepeda ke `BikeSeat` dengan `Anchored = false`.
2. Buat folder **`Checkpoints`** berisi `Part` garis checkpoint (`Anchored = true`, `CanCollide = false`, `Transparency = 0.7`) dengan nama angka berurutan: `1`, `2`, `3`, dst.

## Konfigurasi Stamina

Di `BikeController.client.lua`:
- `INFINITE_STAMINA = true` mengaktifkan stamina penuh terus untuk semua pemain (ubah ke `false` untuk mode normal).
- Per pemain bisa dikontrol dari server lewat `player:SetAttribute("InfiniteStamina", true)`.
