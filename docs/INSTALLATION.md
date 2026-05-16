# Panduan Instalasi — HFM XAU/USD EA

## Prasyarat

1. **MetaTrader 5 terminal** terinstall
   - Download dari [hfm.com](https://www.hfm.com/) (versi resmi HFM) atau [metaquotes.net](https://www.metatrader5.com/)
2. **Akun HFM** sudah aktif dan login di terminal (Cent / Premium / Pro / Zero — semuanya kompatibel)
3. **Algo trading enabled** — di terminal MT5: Tools → Options → Expert Advisors → centang "Allow algorithmic trading"

---

## Langkah 1: Buka folder Data MT5

1. Di MT5 terminal: **File → Open Data Folder** (atau Ctrl+Shift+D)
2. Akan terbuka folder seperti: `C:\Users\<User>\AppData\Roaming\MetaQuotes\Terminal\<Hash>\`
3. Masuk ke `MQL5/Experts/`

---

## Langkah 2: Copy file EA

1. Buat subfolder baru: `MQL5/Experts/HFM_XAUUSD_EA/`
2. Copy file `Experts/HFM_XAUUSD_EA/HFM_XAUUSD_EA.mq5` dari repo ini ke folder tersebut

Struktur akhir:
```
MQL5/Experts/HFM_XAUUSD_EA/
└── HFM_XAUUSD_EA.mq5
```

---

## Langkah 3: Compile

1. Buka **MetaEditor** (tekan **F4** di MT5 terminal, atau jalankan terpisah)
2. Di Navigator (panel kiri), buka `Experts/HFM_XAUUSD_EA/HFM_XAUUSD_EA.mq5`
3. Tekan **F7** atau klik tombol **Compile** (toolbar atas)
4. Lihat tab **Errors** di bawah:
   - **0 errors, 0 warnings** → siap pakai ✅
   - Jika ada error: catat baris errornya & buka issue di [repo GitHub](https://github.com/ikan12542141/hfm-xauusd-ea/issues)

> Jika compile sukses, file `.ex5` akan otomatis dibuat di folder yang sama. Itulah binary yang akan dijalankan MT5.

---

## Langkah 4: Refresh & attach ke chart

1. Kembali ke **MT5 terminal**
2. Di **Navigator** (Ctrl+N) → klik kanan **Expert Advisors** → **Refresh**
3. Cari `HFM_XAUUSD_EA` di list → drag ke chart **XAUUSD M5**
   - Pastikan timeframe chart = **M5**
   - Pastikan symbol = **XAUUSD** (atau XAUUSDc/XAUUSD.E sesuai akun Anda — EA auto-detect)

---

## Langkah 5: Konfigurasi parameters

Saat dialog input parameters muncul:

### Tab "Common"
- ✅ **Allow algo trading**
- ✅ **Allow DLL imports** (TIDAK perlu, EA tidak pakai DLL)
- Magic number: biarkan default

### Tab "Inputs"

Untuk **modal Rp 100.000 (~$6) di Cent account**, gunakan setting berikut (kebanyakan sudah default):

| Group | Input | Recommended Value |
|---|---|---|
| **1. Strategy Selection** | InpStrategyMode | `STRAT_A_ONLY` |
| **2. Risk Management** | InpRiskPercent | `0.5` |
| | InpDailyLossPercent | `3.0` |
| | InpEmergencyDrawdownPct | `30.0` |
| | InpMaxConcurrentPositions | `1` |
| **3. Order Execution** | InpSlippagePoints | `10` |
| | InpMaxSpreadPoints | `50` |
| **4. Session Filter** | InpTradeLondon | `true` |
| | InpTradeNY | `true` |
| | InpTradeAsia | `false` |
| **5. News Filter** | InpUseNewsFilter | `true` |
| | InpFilterUSD | `true` |
| | InpFilterEUR | `true` |
| **6. Strategy A** | Biarkan default | (sudah ditune) |
| **8. Logging** | InpLogLevel | `LOG_INFO` |
| | InpWriteFileLog | `true` |
| **9. Advanced** | InpDryRun | `false` (set `true` untuk testing tanpa real order) |

Klik **OK**.

---

## Langkah 6: Aktivasi

1. Di pojok kanan atas chart, akan muncul **icon EA**:
   - **Smiley face hijau** = EA aktif & trading enabled ✅
   - **Smiley face merah / kosong** = ada masalah (cek Experts tab untuk error)
2. Pastikan **Algo Trading button** di toolbar MT5 (atas) **AKTIF (hijau)**

---

## Langkah 7: Verifikasi

### Cek Experts tab
Klik tab **Experts** di Toolbox bawah. Anda akan lihat output seperti:

```
[INFO] [HFM_XAUUSD_EA v1.00] Initializing...
[INFO] Symbol=XAUUSD Digits=2 Point=0.01000 TickSize=0.01000 TickValue=0.01000 ...
[INFO] Account: balance=600.00 USC, equity=600.00, leverage=1:2000
[INFO] Strategy mode = STRAT_A_ONLY, Risk/trade = 0.50%, Daily loss cap = 3.00%, Dry run = no
[INFO] Initialized OK. Strategy mode=STRAT_A_ONLY. Symbol=XAUUSD.
```

### Cek log file
File log di `MQL5/Files/HFM_XAUUSD_EA_YYYYMMDD.log`. Buka dengan text editor untuk monitor real-time:

```bash
# Windows
type "C:\Users\<User>\AppData\Roaming\MetaQuotes\Terminal\<Hash>\MQL5\Files\HFM_XAUUSD_EA_20260516.log"

# Mac/Linux equivalent
tail -f ~/Library/Application\ Support/com.metaquotes.MetaTrader-5/.../MQL5/Files/HFM_XAUUSD_EA_20260516.log
```

### Cek calendar
View → Toolbox → Calendar. Pastikan ada event yang ter-load (tidak kosong). Jika kosong, news filter tidak akan jalan — EA tetap trade tapi tanpa proteksi news.

---

## Troubleshooting

### Error: "attach ke chart M5!"
EA dirancang untuk M5. Pindahkan chart ke M5. (Atau set `InpAllowOnAnyTimeframe = true` jika sengaja.)

### Error: "cannot resolve XAU/USD symbol"
Symbol gold tidak ditemukan. Solusi:
1. Buka Market Watch (Ctrl+M) → pastikan XAU/USD ada
2. Klik kanan → Show All Symbols
3. Atau set `InpSymbolOverride` ke nama symbol yang tepat di broker Anda

### Error: "lot too small → skip"
Normal — modal kecil + SL lebar → required lot < min. Solusi:
1. Top-up modal
2. Atau turunkan `InpRiskPercent` lebih kecil lagi (tapi ini bukan solusi sebenarnya)
3. Atau pakai akun Cent kalau saat ini di Premium

### EA tidak open trade tapi tidak ada error
Cek log dengan `InpLogLevel = LOG_DEBUG`. Kemungkinan:
- Outside trading session
- News blackout aktif
- Tidak ada signal valid (kondisi market tidak match strategi)
- Spread terlalu wide

### EA stuck atau lambat
1. Restart MT5 terminal
2. Cek CPU usage — EA seharusnya ringan (<5% CPU)
3. Reduce indikator yang lain di chart yang sama
4. Disable beberapa Expert lain jika running multi-EA

---

## Update EA

Saat ada versi baru:
1. Hapus EA dari chart (klik kanan EA icon di chart → Remove)
2. Replace file `HFM_XAUUSD_EA.mq5` dengan versi baru
3. Compile ulang di MetaEditor
4. Refresh Navigator di terminal
5. Drag ulang ke chart
6. Konfigurasi inputs sesuai kebutuhan

State persisten (open positions) akan diadopsi otomatis oleh EA baru.

---

## Uninstall

1. Hapus EA dari semua chart (klik kanan → Remove)
2. Pastikan tidak ada open position (close manual jika perlu)
3. Hapus folder `MQL5/Experts/HFM_XAUUSD_EA/`
4. Hapus log files di `MQL5/Files/HFM_XAUUSD_EA_*.log` (opsional)
