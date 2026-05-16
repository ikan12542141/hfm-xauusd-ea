# Riset Strategi: HFM XAU/USD Scalping EA

**Untuk:** ikan (modal ~$6 USD / Rp 100.000)
**Target:** Cent Account HFM, XAU/USD, scalping otomatis via Expert Advisor MT5
**Risk per trade:** 0.5% (default), live trading langsung (atas pilihan user)
**Tanggal riset:** 16 Mei 2026

---

## 1. Spesifikasi Akun HFM Cent untuk XAU/USD (Verified)

Sumber: [hfm.com](https://www.hfm.com/int/en/trading-instruments/single-product?symbol=XAUUSD) & [HFM Cent Account](https://www.hfm.com/int/en/trading-accounts/cent-account)

| Parameter | Cent Account |
|---|---|
| Mata uang akun | **USC (US Cents)** — $6 USD = **600 USC** |
| Ukuran 1 lot | **1 Ounce** (vs 100 Ounces di Standard) |
| Min lot | 0.01 |
| Tick value per 1 lot | **0.01 USD** |
| Min price increment | 0.01 |
| Spread XAU/USD | **dari 0.32 pip** (1.4 pip rata-rata pada kondisi normal, bisa melebar 5–15 pip saat news) |
| Margin requirement | 0.05% (leverage hingga 1:2000) |
| Max lot per posisi | 200 cent lot |
| Stop out / Margin call | 20% / 50% |
| Symbol | `XAUUSD` (tanpa suffix di Cent; bisa berbeda untuk akun lain seperti `XAUUSD.E`) |

### Konversi penting untuk EA

- Dengan **0.01 lot** (minimum), 1 tick (0.01 USD harga) = **0.0001 USD = 0.01 USC**.
- **0.5% risk** dari 600 USC = **3 USC = 0.03 USD per trade**.
- Dengan 0.01 lot: bisa tahan SL maksimum **~300 tick (=$3 price movement = 30 "pip" gold)** sebelum loss 3 USC tercapai.
- ATR(14) M5 XAU/USD biasanya **$1.50–$4.00** → SL berbasis 1.5× ATR = $2.25–$6.00.
- **Implikasi praktis:** kadang signal akan di-skip karena required lot < 0.01. EA harus mendeteksi ini dan log "skipped: lot too small".

### Margin sanity check
- Harga gold saat ini ~$3,300/oz (asumsi). 0.01 lot di cent = 0.01 oz × $3,300 = $33 notional.
- Margin = 0.05% × $33 = **$0.0165 (1.65 USC)** → modal 600 USC bisa buka ~363 posisi simultan (tapi kita batasi 1 posisi).

---

## 2. Strategi Kandidat yang Saya Review

Saya review 8 strategi yang sering dipromosikan / diteliti untuk XAU/USD scalping. Hasil:

| # | Strategi | Bukti / Source | Win Rate | PF | Verdict |
|---|---|---|---|---|---|
| 1 | **London Open Breakout (klasik)** | [Quant Signals 2026 backtest](https://quant-signals.com/london-breakout-strategy/) | 15% | 0.30 | ❌ **Edge sudah hilang** — DD 69–134% pada XAU/USD, EUR/USD, GBP/USD. Institusi sudah arbitrase. |
| 2 | **EMA Ribbon + MACD + RSI + ADX (7-cond)** | [TradingView GoldScalper Pro v8 (open source)](https://www.tradingview.com/script/Q2PxJ3RB/) | 40–48% | 1.8+ | ✅ **Bagus** — pakai asymmetric R:R (1:2 / 1:5), 11x iterative backtest. Cocok M5. |
| 3 | **Pullback Window 4-Phase State Machine** | [GitHub backtrader-pullback-window-xauusd](https://github.com/ilahuerta-IA/backtrader-pullback-window-xauusd) (5-year backtest 2020-2025) | 55.4% | 1.64 | ✅ **Sangat bagus** — Sharpe 0.89, DD hanya 5.81%, return +44.75%. Tapi kompleks (state machine 4-fase). |
| 4 | **RSI(2) Mean Reversion + 200 EMA** | [Larry Connors RSI2](https://medium.com/@FMZQuant/larry-connors-rsi2-mean-reversion-strategy-861f5a3579e3) — well-published, sudah dipakai dekade | ~60% | 1.4–1.6 | ✅ **Robust** — counter-trend tapi dengan filter trend HTF. Bagus untuk sesi Asia (ranging). |
| 5 | **Stochastic + Dual RSI + ATR** | [FxMath 26484 EA H1 free](https://www.fxmath.com/free-xauusd-gold-trading-ea-fxmath-strategy-26484-stochastic-rsi-expert-advisor/) | claim 70% | 2.75:1 RR | ⚠️ Source biased (jualan EA), tapi konsep solid. H1 bukan scalping. |
| 6 | **Supertrend + EMA + Ichimoku multi-filter** | [SuperScalp Gold EA M15](https://www.mql5.com/en/blogs/post/769215) | claim n/a | n/a | ⚠️ Terlalu banyak indikator → overfitting risk. |
| 7 | **EMA Triple (5/9/13) + Pullback + ATR** | [MSX XAU Plug & Play](https://www.mql5.com/en/blogs/post/767520) | claim n/a | n/a | ⚠️ Konsep simpel, OK, tapi 3 EMA dekat kemungkinan banyak whipsaw di M5. |
| 8 | **Bollinger Bands Mean Reversion + Volume** | berbagai source | ~55% | 1.3 | ⚠️ OK tapi tidak istimewa, banyak false signal saat trending strong. |

### Strategi yang SAYA TOLAK dan KENAPA
- ❌ **Martingale / Grid / Averaging-down** — pasti blow account cepat atau lambat, terutama dengan modal $6.
- ❌ **London Breakout simpel** — edge hilang (data 2024-2025).
- ❌ **High-frequency tick scalping** — spread cent account 1.4 pip rata-rata terlalu lebar untuk profit 2-3 pip per trade.

---

## 3. REKOMENDASI FINAL

Saya rekomendasikan EA dengan **2 strategi switchable** + modul risk management yang sama:

### **Strategi A: Trend-Pullback (Default / Primary)** — adaptasi dari #3 (Pullback) + #2 (EMA structure)

**Konsep:** Trade searah trend Higher Timeframe, masuk saat pullback ke EMA pada Lower Timeframe.

**Rules:**
- **Timeframe trade:** M5
- **Trend filter (HTF):** M15 EMA50 vs EMA200
  - Long bias: EMA50(M15) > EMA200(M15) dan harga > EMA200(M15)
  - Short bias: kebalikannya
- **Entry trigger (M5):**
  - Setelah trend dikonfirmasi, tunggu price pullback ke EMA20(M5)
  - **Long:** Close candle M5 di atas EMA20 setelah pernah menyentuh / di bawah EMA20 dalam 5 bar terakhir, RSI(14) > 50, ADX(14) ≥ 20
  - **Short:** sebaliknya
- **SL:** Entry – 1.5× ATR(14, M5) (long) / Entry + 1.5× ATR (short)
- **TP & exit:**
  - TP1 = 1× SL distance (close 50% posisi, move SL ke breakeven+spread)
  - TP2 = 2.5× SL distance (close 50% sisa) → **R:R asymmetric 1:1 & 1:2.5**
  - Trailing: setelah TP1, trail SL pakai Chandelier (3× ATR dari swing extreme)
- **Time-based exit:** close paksa jika posisi > 4 jam (gold mean-reverts after extreme moves)

**Kenapa pilih ini:**
- Trend-following + pullback adalah konsep paling robust di gold (volatility expansion → contraction pattern).
- Backtest GitHub source [#3] menunjukkan PF 1.64, WR 55%, DD 5.81% over 5 tahun → solid edge.
- Asymmetric R:R memungkinkan profit walaupun WR hanya 40%.

### **Strategi B: RSI(2) Mean Reversion (Secondary, untuk sesi Asia)** — adaptasi dari #4 (Connors RSI2)

**Konsep:** Counter-trend di sesi ranging (Asia), entry saat RSI ekstrim, exit cepat.

**Rules:**
- **Timeframe trade:** M5
- **Trend filter:** EMA200(M5)
  - Long: harga > EMA200, RSI(2) < 10 → masuk pada candle hijau berikutnya
  - Short: harga < EMA200, RSI(2) > 90 → masuk pada candle merah berikutnya
- **Confirmation:** pola candlestick (bullish/bearish engulfing atau hammer/shooting star) opsional
- **SL:** 1.0× ATR(14, M5)
- **TP:** 2.0× ATR (R:R 1:2 fixed)
- **No trailing** — fixed exit untuk hindari giving back profit di mean reversion
- **Time-based exit:** close jika > 2 jam (mean reversion harus cepat)

**Kenapa pilih ini sebagai secondary:**
- Larry Connors RSI(2) sudah dipakai 20+ tahun, terdokumentasi baik.
- Cocok untuk sesi Asia (XAU range-bound).
- Memberi diversifikasi strategy → drawdown dua strategy tidak korelasi sempurna.

### Default mode rekomendasi:
- **Strategi A only** di awal, run di sesi London (07:00–12:00 UTC) + NY (12:00–17:00 UTC).
- Opsi nyalakan Strategi B untuk sesi Asia (23:00–06:00 UTC) **hanya setelah** Strategi A profitable di demo/cent live ≥ 1 bulan.

---

## 4. Modul Wajib di EA (di luar signal)

1. **Risk Manager**
   - Position size dihitung dinamis: `LotSize = (Equity × RiskPercent) / (SL_distance_in_price × ContractSize × TickValuePerLot / TickSize)`
   - Validasi: jika hasil < min lot 0.01 → skip trade & log "lot too small"
   - Validasi: jika hasil > max lot atau max margin → cap di max yang diizinkan
2. **Daily Loss Cap:** stop opening new trades jika realized loss hari ini ≥ 3% equity (18 USC untuk $6 modal)
3. **Max Drawdown Cap:** stop EA total jika equity < 70% initial balance (420 USC) — protective shutdown
4. **Spread Filter:** skip trade jika current spread > `MaxSpreadPoints` (default 50 points = 5 pips). News blowouts > 100 pips terjadi di gold.
5. **Session Filter:** schedule by hour (default London + NY)
6. **News Filter:** pakai `CalendarValueHistory()` MT5 API; pause 30 menit before & 30 menit after high-impact event USD/EUR/GBP. Fallback: hard-coded blackout window via input array.
7. **Max Concurrent Trades:** 1 posisi saja (no pyramiding)
8. **Slippage Guard:** reject if slippage > 10 points
9. **Logger:** tulis ke `Files/HFM_XAUUSD_EA.log` setiap entry, exit, skip, dengan reason
10. **Magic Number:** unique per strategy mode (untuk separasi multi-EA jika nanti scaling)
11. **Newbar-only execution:** logic hanya dievaluasi di candle close (bukan tiap tick) untuk konsistensi backtest vs live
12. **Symbol resolver:** auto-detect symbol name (XAUUSD vs XAUUSD.E vs GOLD)

---

## 5. Realistic Expectation (jujur)

Dengan modal $6 USD, EA ini realistis akan:

| Skenario | Outcome |
|---|---|
| **Sangat optimis (WR 55%, PF 1.6)** | +5-15% per bulan = +30-90 USC/bulan = $0.30-$0.90/bulan |
| **Realistis (WR 45%, PF 1.2)** | +2-5% per bulan = +12-30 USC = $0.12-$0.30/bulan |
| **Bad month (drawdown normal)** | -10 sampai -20% = -60 ke -120 USC = -$0.60 sampai -$1.20 |
| **Worst case (strategy stops working)** | Hilang seluruh modal dalam beberapa minggu |

**Faktanya:** dengan $6 modal, Anda **belajar** trading otomatis & menguji edge. Ini bukan jalan jadi kaya. Untuk profit nominal yang berarti (misalnya $100/bulan), Anda butuh modal awal yang jauh lebih besar (misalnya $5,000+).

**Nilai utama EA ini:**
1. Belajar mekanisme trading otomatis tanpa risiko besar.
2. Validasi apakah strategy bekerja di market live broker Anda (slippage, eksekusi, spread riil) — data ini berharga sebelum scale up.
3. Disiplin: EA tidak emosi, tidak overtrading, tidak chase loss.

---

## 6. Deliverable yang akan saya buat

1. **`HFM_XAUUSD_EA.mq5`** — file Expert Advisor MT5 siap kompile
2. **`README.md`** — penjelasan strategi, parameter, cara install, cara backtest
3. **`INSTALLATION.md`** — step-by-step install di MT5 + setting di chart XAU/USD M5
4. **`BACKTEST_GUIDE.md`** — cara backtest 12 bulan terakhir di MT5 Strategy Tester, interpret hasil
5. **`money_management.csv`** — spreadsheet posisi sizing per balance level
6. **`pre_live_checklist.md`** — checklist wajib sebelum aktifkan di akun live
7. **`tests/`** — script Python untuk validasi logic indikator/risk math (offline, no broker)

---

## 7. Risiko & Disclaimer

- Backtest performance ≠ live performance. Slippage, spread variation, & broker execution bisa potong edge 20–50%.
- Gold di 2025-2026 dalam regime volatilitas tinggi (>$5000 pernah tercapai). Strategy yang bekerja di low-vol regime mungkin tidak bekerja di high-vol regime.
- Saya **tidak** menjamin profit. Apa yang saya jamin: code clean, logic bisa diaudit, risk management ketat.
- **Jangan deposit lebih dari yang Anda siap kehilangan total.**
