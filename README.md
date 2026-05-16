# HFM XAU/USD Scalping EA

Expert Advisor MetaTrader 5 untuk trading otomatis XAU/USD (Gold) di broker HFM, dengan dua strategi switchable dan manajemen risiko ketat.

> ⚠️ **DISCLAIMER:** Trading XAU/USD dengan leverage punya risiko TINGGI. EA ini adalah **alat bantu**, BUKAN jaminan profit. **Backtest dulu** di MT5 Strategy Tester, lalu **demo / cent account** ≥ 1 bulan sebelum live trading dengan modal yang Anda sanggup kehilangan total.

---

## Daftar Isi

- [Highlights](#highlights)
- [Quick Start](#quick-start)
- [Strategi](#strategi)
- [Risk Management](#risk-management)
- [Parameter Penting](#parameter-penting)
- [Kompatibilitas Akun HFM](#kompatibilitas-akun-hfm)
- [Roadmap Modal](#roadmap-modal)
- [FAQ](#faq)
- [License](#license)

---

## Highlights

- **2 strategi switchable** dalam satu file `.mq5`:
  - **Strategy A: Trend-Pullback (default)** — trend-following dengan pullback ke EMA, R:R asymmetric 1:1 partial + 1:2.5 trailing
  - **Strategy B: RSI(2) Mean Reversion** — Larry Connors classic, R:R 1:2 fixed
- **Dynamic position sizing** — auto-detect tipe akun (Cent / Premium / Pro / Zero) via `SymbolInfoDouble`, otomatis pakai contract size & tick value yang benar
- **Risk per trade configurable** (default 0.5%)
- **Daily loss cap** + **emergency drawdown** auto-shutdown
- **News filter** via MT5 Economic Calendar (`MqlCalendarValue`) — pause 30 min before/after high-impact USD/EUR/GBP events
- **Session filter** — London + NY default, Asia opt-in
- **Spread filter** — skip trade saat spread blowout (news/illiquid)
- **Trailing stop (Chandelier)** setelah TP1 untuk Strategy A
- **Time-based exit** — auto-close jika hold terlalu lama (4h untuk A, 2h untuk B)
- **No martingale, no grid, no averaging** — pure logic-based
- **CSV-friendly log file** di `MQL5/Files/HFM_XAUUSD_EA_<date>.log`
- **Compatible**: Netting + Hedging accounts
- **Dry-run mode** untuk testing tanpa risk

---

## Quick Start

### 1. Pre-requisites

- MetaTrader 5 terminal (download dari [HFM](https://www.hfm.com/) atau resmi MetaQuotes)
- Akun HFM (Cent recommended untuk modal < $100)
- MT5 Economic Calendar enabled (View → Toolbox → Calendar)

### 2. Install

1. Buka MetaEditor 5 (F4 di MT5 terminal)
2. Buka folder `MQL5/Experts/` di terminal Anda
3. Buat subfolder `HFM_XAUUSD_EA/`
4. Copy `Experts/HFM_XAUUSD_EA/HFM_XAUUSD_EA.mq5` dari repo ini ke folder tersebut
5. Klik kanan file di MetaEditor → **Compile**. Pastikan **0 errors, 0 warnings**.
6. Di MT5 terminal, refresh Navigator → drag `HFM_XAUUSD_EA` ke chart **XAUUSD M5**
7. Centang **Allow algo trading** di tab Common, klik OK

Lengkap step-by-step: lihat [docs/INSTALLATION.md](docs/INSTALLATION.md).

### 3. Backtest dulu (WAJIB)

Sebelum live, backtest minimal 12 bulan data historis:

1. View → Strategy Tester (Ctrl+R)
2. Expert: `HFM_XAUUSD_EA`
3. Symbol: `XAUUSD`
4. Period: `M5`
5. Date: 1 tahun terakhir
6. Modeling: **Every tick based on real ticks** (paling akurat)
7. Klik **Start**

Interpretasi hasil & parameter tuning: lihat [docs/BACKTEST_GUIDE.md](docs/BACKTEST_GUIDE.md).

### 4. Demo / Cent Live

1. Pastikan akun Anda **Cent** (untuk modal < $100) atau **Demo**
2. Setting input parameters: biarkan default dulu (Strategy A only, 0.5% risk)
3. Pasang di chart XAUUSD M5
4. **Monitor harian minimal 2-4 minggu**, catat:
   - Win rate
   - Average win vs average loss
   - Profit factor
   - Drawdown
5. Pre-live checklist: lihat [docs/pre_live_checklist.md](docs/pre_live_checklist.md)

---

## Strategi

### Strategy A: Trend-Pullback (Default)

**Konsep:** Trade searah trend Higher Timeframe, masuk saat pullback ke EMA di Lower Timeframe.

| Komponen | Setting |
|---|---|
| Trend filter TF | M15 |
| Trend filter | EMA50 vs EMA200 (close > slow EMA confirms direction) |
| Entry TF | M5 |
| Pullback target | EMA20 |
| Trigger | Last 5 bars pernah touch EMA20 + last close recross EMA20 |
| Momentum filter | RSI(14) > 50 (long) / < 50 (short) |
| Trend strength filter | ADX(14) ≥ 20 |
| Stop Loss | 1.5 × ATR(14) M5 |
| TP1 | 1 × R (close 50%, move SL to BE) |
| TP2 | 2.5 × R (close 50%, trailing) |
| Trailing | Chandelier: 3 × ATR dari current price |
| Max hold | 4 jam |

**Source / inspirasi:** Adapted from [backtrader-pullback-window-xauusd](https://github.com/ilahuerta-IA/backtrader-pullback-window-xauusd) (5-year backtest 2020-2025: Sharpe 0.89, PF 1.64, WR 55%, DD 5.81%).

**Kenapa cocok untuk XAU/USD M5:**
- Trend-following menangkap impulse moves gold yang sering terjadi di London/NY open
- Pullback entry mengurangi false breakout & "buying the top"
- Asymmetric R:R (TP1 partial + TP2 trail) lock profit cepat sambil membiarkan winner berjalan

### Strategy B: RSI(2) Mean Reversion (Secondary, Asia session)

**Konsep:** Counter-trend di sesi ranging, entry saat RSI ekstrim, exit cepat.

| Komponen | Setting |
|---|---|
| TF | M5 |
| Trend filter | EMA200 (longs hanya di atas, shorts hanya di bawah) |
| Entry RSI | RSI(2) < 10 (long) / > 90 (short) |
| Stop Loss | 1.0 × ATR(14) M5 |
| Take Profit | 2.0 × ATR M5 (fixed R:R 1:2) |
| Max hold | 2 jam |
| No trailing | Fixed exit untuk hindari "giving back" profit |

**Source / inspirasi:** [Larry Connors RSI(2) classic](https://medium.com/@FMZQuant/larry-connors-rsi2-mean-reversion-strategy-861f5a3579e3), proven approach 20+ tahun.

**Kenapa cocok sebagai secondary:**
- Bekerja paling baik di sesi Asia / kondisi ranging
- Diversifikasi: drawdown Strategy A & B tidak korelasi sempurna
- Aktifkan **HANYA** setelah Strategy A profitable di demo ≥ 1 bulan

---

## Risk Management

### Position Sizing (Dynamic)

Setiap trade dihitung lot size-nya dengan formula:

```
risk_amount = account_equity × InpRiskPercent / 100
ticks_at_risk = sl_distance_in_price / SymbolInfo.TickSize
value_per_lot = ticks_at_risk × SymbolInfo.TickValue   (per 1 standard lot)
lot_size = risk_amount / value_per_lot
```

Lot di-floor ke `LotsStep`, di-clamp ke `[LotsMin, LotsMax]`. Jika hasil < minimum lot, **trade di-skip** dengan log "lot too small".

**Contoh** ($6 USD modal di Cent account, 0.5% risk, ATR M5 = $2, SL = 1.5 × ATR = $3):
- balance = 600 USC, risk = 3 USC
- ticks = 3.0 / 0.01 = 300 ticks
- value/lot = 300 × 1 USC = 300 USC per 1 lot
- lot = 3 / 300 = **0.01 lot** (= minimum)

### Multi-Layer Protection

1. **Per-trade SL** — wajib, tidak ada trade tanpa SL
2. **Daily loss cap** — default 3% equity hari; pause new entries hingga reset besok
3. **Emergency drawdown** — default 30% dari equity peak; **close semua posisi + disable EA**
4. **Max concurrent positions** — default 1 (no pyramiding)
5. **Spread filter** — skip jika spread > 50 points
6. **News blackout** — pause 30 min before/after high-impact USD/EUR/GBP events
7. **Friday close avoidance** — no new trades 1 jam sebelum tutup mingguan
8. **Margin check** — skip jika required margin > 90% free margin

---

## Parameter Penting

### Strategy Selection

| Input | Default | Catatan |
|---|---|---|
| `InpStrategyMode` | `STRAT_A_ONLY` | Mulai A saja. Pindah ke `STRAT_BOTH` HANYA setelah A profitable di demo ≥ 1 bulan. |

### Risk Management

| Input | Default | Range Aman |
|---|---|---|
| `InpRiskPercent` | 0.5 | 0.25 – 1.0 (jangan > 2 untuk pemula) |
| `InpDailyLossPercent` | 3.0 | 2 – 5 |
| `InpEmergencyDrawdownPct` | 30.0 | 20 – 40 |
| `InpMaxConcurrentPositions` | 1 | 1 (jangan > 1 di awal) |

### Strategy A

| Input | Default | Tuning Notes |
|---|---|---|
| `InpA_TrendEmaFast` | 50 | Boleh 21–89, tergantung style |
| `InpA_TrendEmaSlow` | 200 | Default 200 paling robust |
| `InpA_PullbackEma` | 20 | Boleh 13–34 |
| `InpA_AdxMin` | 20.0 | < 20 = sideways, skip |
| `InpA_AtrSlMultiplier` | 1.5 | 1.0–2.5 |
| `InpA_TP1_R` | 1.0 | Lock profit cepat |
| `InpA_TP2_R` | 2.5 | Trail bigger winner |
| `InpA_PartialPct` | 50 | % yang di-close di TP1 |
| `InpA_TrailAtrMult` | 3.0 | 2–4, ATR di chandelier trail |

### Strategy B

| Input | Default | Tuning Notes |
|---|---|---|
| `InpB_RsiPeriod` | 2 | Connors classic |
| `InpB_RsiOversold` | 10 | 5–15 |
| `InpB_RsiOverbought` | 90 | 85–95 |
| `InpB_AtrSlMultiplier` | 1.0 | Tight SL, mean reversion harus cepat balik |
| `InpB_AtrTpMultiplier` | 2.0 | 1:2 fixed |

### Session

| Input | Default |
|---|---|
| `InpTradeLondon` | true |
| `InpTradeNY` | true |
| `InpTradeAsia` | false |
| `InpLondonStartHour` | 7 (UTC) |
| `InpLondonEndHour` | 12 (UTC) |
| `InpNYStartHour` | 12 (UTC) |
| `InpNYEndHour` | 17 (UTC) |
| `InpAvoidFridayClose` | true |

Lengkap: lihat input groups di file `.mq5`.

---

## Kompatibilitas Akun HFM

EA otomatis adjust untuk semua tipe akun:

| Akun | Contract Size | Tick Value | Min Lot | Pip Value (0.01 lot) | Modal Realistis |
|---|---|---|---|---|---|
| **Cent** | 1 oz | 0.01 USD | 0.01 | $0.001/pip | **$5 – $500** ✅ |
| **Premium** | 100 oz | 1 USD | 0.01 | $0.10/pip | $500+ |
| **Pro** | 100 oz | 1 USD | 0.01 | $0.10/pip | $500+ (min deposit $100) |
| **Zero Spread** | 100 oz | 1 USD | 0.01 | $0.10/pip | $1,000+ (cocok scalping super tight + commission) |

**Pemilihan otomatis:** EA tidak peduli tipe akun — code yang sama jalan di semuanya karena `CalculateLotSize()` pakai data live dari `SymbolInfoDouble()`.

---

## Roadmap Modal

```
$6 (sekarang) — Cent account
    ↓ Backtest 1 tahun + demo test 2-4 minggu
$6 Cent LIVE — validasi edge di kondisi broker real
    ↓ Jika profit konsisten 1 bulan (PF > 1.2, DD < 20%)
$50-100 Cent — scale up perlahan
    ↓ Profit konsisten 3 bulan
$500+ Pro/Premium — switch akun untuk spread lebih tight
    ↓ Profit konsisten 6 bulan
$2,000+ Pro — modal trading serius
```

**JANGAN langsung skip steps.** Akun yang profitable 1 minggu seringkali rugi 1 bulan berikutnya. Validasi minimal 30 hari di setiap level modal.

---

## FAQ

**Q: Berapa win rate yang realistis?**
A: Strategy A: 40-55% (dengan asymmetric R:R, masih profit di WR 40%). Strategy B: 55-65% (mean reversion fast exit). Real life biasanya 5-10% lebih rendah dari backtest.

**Q: EA tidak open posisi sama sekali?**
A: Cek log file di `MQL5/Files/`. Kemungkinan: (1) outside trading session, (2) news blackout, (3) lot too small (modal kekecilan vs SL distance), (4) spread terlalu lebar, (5) tidak ada signal valid. Set `InpLogLevel = LOG_DEBUG` untuk verbose.

**Q: Bisa dipakai di pair lain selain XAU/USD?**
A: **Tidak direkomendasikan.** EA dituning untuk gold volatility. Forex pairs butuh ATR multiplier & RSI thresholds berbeda. Untuk multi-symbol, butuh customization terpisah.

**Q: Berapa lama backtest yang valid?**
A: Minimum 12 bulan, ideal 2-5 tahun. Gold 2024-2026 mengalami regime change (volatility ekspansi karena option flow). Backtest 5+ tahun cover berbagai regime.

**Q: Bisa dipakai di MT4?**
A: Tidak langsung. File `.mq5` hanya untuk MT5. Untuk MT4 perlu port ke `.mq4` (estimasi 2-4 jam refactoring — beberapa API berbeda, e.g. `iATR()` signature, `MqlCalendarValue` tidak ada di MT4).

**Q: Bagaimana cara cek apakah EA jalan?**
A: Lihat icon EA di pojok kanan atas chart (smiley face = aktif). Tab "Experts" di Toolbox menampilkan log. File log juga di `MQL5/Files/HFM_XAUUSD_EA_<date>.log`.

**Q: Apakah ada Telegram alert?**
A: Belum di v1.0. Bisa ditambahkan via WebRequest ke Telegram Bot API — issue/PR welcome.

**Q: Saya rugi pakai EA ini, apakah saya bisa minta refund?**
A: Tidak. Software MIT-licensed gratis, tidak ada warranty. Trading risk tanggungan sendiri (lihat LICENSE).

---

## Struktur Repo

```
hfm-xauusd-ea/
├── README.md                                  # File ini
├── LICENSE                                    # MIT
├── .gitignore
├── Experts/
│   └── HFM_XAUUSD_EA/
│       └── HFM_XAUUSD_EA.mq5                  # Main EA file (single file deployment)
├── docs/
│   ├── strategy-research.md                   # Riset & justifikasi pemilihan strategi
│   ├── INSTALLATION.md                        # Step-by-step install di MT5
│   ├── BACKTEST_GUIDE.md                      # Panduan backtest & interpretasi
│   ├── pre_live_checklist.md                  # Checklist wajib sebelum live
│   └── money_management.csv                   # Tabel money management
└── tests/
    ├── README.md
    ├── test_risk_manager.py                   # Validasi math position sizing
    └── test_indicators.py                     # Validasi pemahaman indikator
```

---

## Kontribusi

Issues & PRs welcome. Sebelum submit:
1. Test perubahan di MT5 Strategy Tester (minimum 6 bulan data)
2. Pastikan file kompile tanpa warning
3. Update dokumentasi terkait

---

## License

MIT (lihat [LICENSE](LICENSE)). Software disediakan "as-is" tanpa warranty.

Trading carries risk. Author tidak bertanggung jawab atas kerugian yang timbul dari penggunaan software ini.

---

## Acknowledgements

- Larry Connors — RSI(2) Mean Reversion concept
- [backtrader-pullback-window-xauusd](https://github.com/ilahuerta-IA/backtrader-pullback-window-xauusd) — Pullback strategy inspiration
- [MQL5 Reference](https://www.mql5.com/en/docs) — API documentation
- HFM Markets — Trading conditions transparency
