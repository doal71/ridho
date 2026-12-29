# Velo Studio (Luau)

Script Roblox Studio resmi untuk game balapan sepeda (tanpa `loadstring`, `HttpGet`, atau library executor eksternal).

## Penempatan di Roblox Studio Explorer

| File | Lokasi di Studio | Tipe |
| --- | --- | --- |
| `RaceManager.server.lua` | `ServerScriptService` | `Script` |
| `BikeController.client.lua` | `StarterPlayer > StarterPlayerScripts` | `LocalScript` |
| `SettingsPanel.client.lua` | `StarterPlayer > StarterPlayerScripts` | `LocalScript` |

## Sinkronisasi Otomatis dengan Rojo

Folder ini sudah dilengkapi [`default.project.json`](default.project.json) untuk **Rojo 7**:

1. Jalankan di dalam folder `velo-studio/`:
   ```bash
   rojo serve
   ```
2. Buka **Roblox Studio** → jalankan plugin **Rojo** → klik **Connect**.

Atau untuk membangun file place langsung (`.rbxlx`):
```bash
rojo build -o VeloStudio.rbxlx
```

## Setup di `Workspace`

1. Buat model sepeda dengan `VehicleSeat` bernama **`BikeSeat`** (atau beri attribute `IsBicycle = true`). Weld seluruh rangka sepeda ke `BikeSeat` dengan `Anchored = false`.
2. Buat folder **`Checkpoints`** berisi `Part` garis checkpoint (`Anchored = true`, `CanCollide = false`, `Transparency = 0.7`) dengan nama angka berurutan: `1`, `2`, `3`, dst.

## Menu Pengaturan & Dev / Tes (`SettingsPanel.client.lua`)

- Tekan **`RightControl`** atau klik tombol **`Menu`** untuk membuka/menutup window `ScreenGui` bergaya gelap.
- Tab **Umum**: toggle HUD, toggle efek miring (*lean*), slider sensitivitas belok, dan reset kamera.
- Tab **Dev / Tes** (divalidasi di server lewat `RaceManager.server.lua`): toggle `Infinite Stamina`, slider kecepatan uji, respawn ke checkpoint terakhir, dan reset balapan.

## Konfigurasi Stamina & Admin

Di `RaceManager.server.lua`:
- `DEFAULT_INFINITE_STAMINA = true` mengatur stamina default pemain saat masuk (ubah ke `false` untuk mode normal).
- `ADMIN_USER_IDS` berisi daftar `UserId` yang diizinkan memakai tab **Dev / Tes** di server live. Di dalam **Roblox Studio** (`RunService:IsStudio()`), tab **Dev / Tes** otomatis aktif.
