# Panduan Backtest — HFM XAU/USD EA

Backtest adalah **wajib** sebelum EA diaktifkan di akun live. Dokumen ini menjelaskan cara backtest yang benar di MT5 Strategy Tester dan cara membaca hasilnya.

---

## Kenapa Backtest Wajib?

1. **Validasi strategi di kondisi market historis** — apakah edge benar-benar ada?
2. **Identifikasi drawdown periode** — bisakah Anda secara emosional menerima -20% drawdown selama 2 minggu?
3. **Tune parameters** untuk broker Anda (spread, commission spesifik)
4. **Catch bugs** sebelum keluarkan uang real

> **Caveat:** Backtest **bukan** prediksi masa depan. Performance live biasanya 20-50% lebih buruk dari backtest karena slippage, spread variation, dan regime change.

---

## Persiapan: Download Data Historis Berkualitas

Default data MT5 dari broker biasanya tidak lengkap. Untuk akurasi tinggi:

1. MT5 → **View → Symbols** (Ctrl+U)
2. Find XAUUSD → klik kanan → **Symbols** → tab Bars / Ticks
3. Klik **Request** untuk download data
4. **Best practice:** download minimal 5 tahun M1 data (untuk every-tick mode)

### Verifikasi kualitas data
- M1 bars: harus continuous, no gaps
- Ticks: minimal untuk periode yang akan ditest

---

## Setting Backtest

1. View → **Strategy Tester** (Ctrl+R)
2. **Expert**: `HFM_XAUUSD_EA`
3. **Symbol**: `XAUUSD` (sesuai broker)
4. **Period**: `M5`
5. **Date**: minimum 1 tahun, ideal 2-5 tahun
6. **Modeling**:
   - **Every tick based on real ticks** = paling akurat (recommended)
   - **Every tick** = OHLC-based simulation, kurang akurat
   - **1 minute OHLC** = paling cepat tapi tidak realistic untuk scalping
7. **Deposit**: set sesuai modal real Anda
   - Cent account: deposit 600 (= $6 USD displayed)
   - Standard: deposit 6 (jika USD account)
8. **Leverage**: 1:2000 (sesuai akun HFM Anda)
9. **Optimization**: OFF (untuk run single backtest pertama)
10. **Visual mode**: ON untuk run pertama (bisa lihat trade di chart)

Click **Start**.

---

## Inputs untuk Backtest Awal

Pakai default sebagaimana di [INSTALLATION.md](INSTALLATION.md). Jangan ubah apa-apa di run pertama agar Anda punya baseline.

---

## Cara Baca Hasil

Setelah backtest selesai, lihat tab:

### 1. Settings → confirm parameters
Pastikan Anda menggunakan setting yang Anda harapkan.

### 2. Results → list semua trade
Periksa beberapa trade random — apakah entry sesuai logika? SL/TP set dengan benar?

### 3. Graph → equity curve
**Yang harus dilihat:**
- ✅ Kurva equity **trending up** secara konsisten
- ✅ **Drawdown** terbatas (ideal < 15%, acceptable < 25%)
- ✅ Tidak ada single trade yang **dominate** total profit (overfitting indicator)
- ❌ Equity kurva flat lalu spike mendadak ke atas = strategy lucky, bukan robust
- ❌ Drawdown periode > 2-3 bulan = sulit dipertahankan psikologis

### 4. Report → metrics utama

| Metric | Arti | Target Minimum |
|---|---|---|
| **Net Profit** | Total profit absolut | > 0 (jelas) |
| **Profit Factor** | Gross profit / gross loss | **> 1.3** (di bawah ini, edge marginal) |
| **Recovery Factor** | Net profit / max drawdown | > 1.5 |
| **Expected Payoff** | Avg profit per trade | > 0 |
| **Sharpe Ratio** | Risk-adjusted return | > 0.5 |
| **Maximal Drawdown** | Drawdown terbesar (absolut) | < 30% modal |
| **Maximal Drawdown %** | Drawdown terbesar (%) | **< 25%** |
| **Profit Trades %** | Win rate | A: 40-55%, B: 55-65% |
| **Average Win / Average Loss** | Ratio | A: > 1.5, B: > 1.5 |
| **Largest Loss Trade** | Single biggest loss | < 2× InpRiskPercent of equity |
| **Total Trades** | Sample size | > 100 untuk validitas statistik |

### 5. Histori → daily/weekly P&L
Look for:
- ✅ Profitable bulan-bulan **terpisah** (tidak hanya 1-2 bulan luck)
- ✅ Recovery dari drawdown
- ❌ Consecutive losing months > 2

---

## Skenario Wajib Diuji

Test EA Anda di berbagai kondisi market:

### Test 1: 2023 (low volatility year)
- Periode: 2023-01-01 → 2023-12-31
- Expected: maybe profitable but lower returns (mean reversion strategies favored)

### Test 2: 2024 (high volatility year)
- Periode: 2024-01-01 → 2024-12-31
- Expected: trend strategies should shine

### Test 3: 2025 (recent — most relevant)
- Periode: 2025-01-01 → 2025-12-31
- Expected: validasi strategy masih relevan

### Test 4: Stress test — high impact news periods
- Periode: minggu NFP, FOMC announcements
- Verify: news filter benar-benar bekerja (lihat log)

---

## Optimization (Advanced — Setelah Backtest Awal OK)

Strategy Tester punya fitur **Optimization** untuk mencari parameter optimal. **Risiko:** overfitting.

### Cara bertanggung jawab:

1. **Split data:**
   - Training: 2022-01 → 2024-06 (untuk optimize)
   - Validation: 2024-07 → 2025-12 (untuk verify)
2. Optimize **maksimum 2-3 parameter** sekaligus (bukan 10!)
3. Parameter yang OK di-tune:
   - `InpA_AtrSlMultiplier` (range 1.0 – 2.5, step 0.25)
   - `InpA_TP2_R` (range 1.5 – 3.5, step 0.25)
   - `InpA_AdxMin` (range 15 – 30, step 5)
4. **JANGAN** tune RSI thresholds atau EMA periods — itu strategy core, bukan tweak.
5. Setelah optimize, run backtest dengan parameter optimal di **validation data** (yang belum dilihat optimizer). Jika hasil masih bagus → strategy generalize. Jika collapse → overfit, kembali ke default.

### Overfitting red flags:
- ❌ Optimized parameter sangat sensitif (geser 1 step → hasil drastis berbeda)
- ❌ Backtest profit > 100% per tahun (terlalu bagus untuk benar)
- ❌ < 5% drawdown over 5 years
- ❌ Total trades < 50 (sample size kecil)

---

## Setelah Backtest Selesai

Workflow recommended:

```
1. Backtest 1 tahun (default params) ─┐
                                       ├─ Pass? Lanjut. Fail? Tune parameters atau abandon.
2. Backtest 2-5 tahun ─────────────────┤
                                       │
3. Forward test di Demo / Cent live ───┤  Minimum 30 hari real-time
   monitoring harian                   │
                                       │
4. Bandingkan: backtest vs forward     │  Jika gap > 50% → strategy fragile, jangan live besar
                                       │
5. Live di Cent dengan modal kecil ────┘  Modal yang Anda siap kehilangan total
```

---

## Interpretasi: "Strategi ini bagus untuk saya?"

Jawab YA jika:
- [x] Profit Factor > 1.3 selama 2+ tahun backtest
- [x] Max DD < 25%
- [x] Total trades > 100
- [x] Equity curve smooth, tidak dominated by 1-2 trades
- [x] Win rate match expected (A: 40-55%, B: 55-65%)
- [x] Forward test di Demo selama 30 hari menunjukkan pattern serupa
- [x] **Anda bisa tidur nyenyak** kalau besok pagi ada -10% drawdown

Jawab TIDAK jika:
- [ ] PF < 1.3 atau negatif
- [ ] DD > 30%
- [ ] Profitability hanya di 1 tahun, rugi di tahun lain
- [ ] < 50 trades total
- [ ] **Anda akan panik** kalau ada -10% drawdown — psikologi penting

---

## Troubleshooting Backtest

### "Test failed: timeframe not allowed"
Set `InpAllowOnAnyTimeframe = true` jika test di TF selain M5 (tapi ini diluar design).

### Hasil sangat berbeda antar run
Pastikan **Modeling = Every tick based on real ticks**. Mode lain non-deterministic untuk strategy berbasis indicator multi-bar.

### Tidak ada trade sama sekali
Coba:
1. Set `InpUseNewsFilter = false` (calendar data backtest sering tidak available)
2. Set `InpUseSessionFilter = false` untuk lihat raw signal
3. Set `InpLogLevel = LOG_DEBUG` dan baca Experts log

### Trade banyak tapi semua loss
1. Cek spread di backtest config — apakah realistis (1.4 pip untuk Cent)?
2. Pastikan model Every tick, bukan OHLC
3. Periode data — gold post-2024 sangat berbeda dengan pre-2020

### Hasil "Profitable" tapi cuma 5 trade
Tidak valid secara statistik. Perluas periode test.
