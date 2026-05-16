# Pre-Live Checklist — HFM XAU/USD EA

**WAJIB di-check satu per satu sebelum aktivasi di akun live.**

Salin checklist ini, print, dan centang semua sebelum klik "Start" di chart live.

---

## A. Strategy Validation (paling penting)

- [ ] Backtest **minimal 12 bulan** sudah dilakukan dengan modeling "Every tick based on real ticks"
- [ ] Profit Factor **> 1.3** secara konsisten
- [ ] Max Drawdown **< 25%**
- [ ] Total trades > 100 (sample valid)
- [ ] Win rate dalam range expected (A: 40-55%, B: 55-65%)
- [ ] Equity curve **smooth**, tidak dominated by lucky trades
- [ ] Forward test di **demo account** ≥ 30 hari → hasilnya match backtest (gap < 50%)
- [ ] Saya bisa tidur nyenyak kalau besok ada -10% drawdown ← jika tidak, JANGAN live

---

## B. MT5 Setup

- [ ] MT5 terminal versi terbaru (Help → Check for Updates)
- [ ] Algo trading **ENABLED** di Tools → Options → Expert Advisors
- [ ] Algo Trading button di toolbar **AKTIF** (hijau)
- [ ] EA `HFM_XAUUSD_EA.ex5` compiled tanpa error/warning
- [ ] Calendar enabled (View → Toolbox → Calendar) dan ada event ter-load
- [ ] Symbol XAUUSD ada di Market Watch dan EA bisa deteksi
- [ ] Chart aktif di **XAUUSD M5** dengan EA attached

---

## C. Account Setup

- [ ] Akun **Cent** (jika modal < $100) atau Premium/Pro (jika modal lebih besar)
- [ ] Balance sesuai dengan apa yang Anda **siap kehilangan TOTAL**
- [ ] Negative balance protection aktif (HFM default: YA)
- [ ] Tidak ada bonus yang akan dipotong jika withdraw early
- [ ] 2FA aktif di account dashboard HFM (untuk withdraw)
- [ ] Withdrawal method (e-wallet / bank) sudah diverifikasi

---

## D. Parameter Sanity Check

Periksa dialog input EA satu per satu:

- [ ] `InpStrategyMode` = **STRAT_A_ONLY** (mulai konservatif)
- [ ] `InpRiskPercent` = **0.5** atau lebih kecil
- [ ] `InpDailyLossPercent` = **3.0** atau lebih kecil
- [ ] `InpEmergencyDrawdownPct` = **30.0** (atau lebih kecil)
- [ ] `InpMaxConcurrentPositions` = **1**
- [ ] `InpUseNewsFilter` = **true**
- [ ] `InpUseSessionFilter` = **true**
- [ ] `InpDryRun` = **false** (untuk live; tapi pastikan untuk SET TRUE selama familiarization)
- [ ] `InpAlertOnEntry` = **true** untuk minggu pertama (Anda monitor manual)
- [ ] Magic offset = 0 (kecuali Anda jalankan multi-instance)

---

## E. Risk Awareness

- [ ] Saya paham bahwa **EA bisa rugi**, tidak ada jaminan profit
- [ ] Saya paham max possible loss per trade = `InpRiskPercent` × balance
- [ ] Saya paham max possible loss per day = `InpDailyLossPercent` × balance + open positions floating loss
- [ ] Saya paham emergency drawdown stop pada `InpEmergencyDrawdownPct` % dari peak
- [ ] Saya paham EA bisa di-stop manual kapan saja (remove dari chart)
- [ ] Saya paham slippage saat news = bisa fill jauh dari yang diharapkan
- [ ] Saya paham broker outage / connection loss bisa terjadi → posisi tetap aktif

---

## F. Monitoring Plan

- [ ] Saya akan **check log harian** minimal 1× sehari (file di `MQL5/Files/`)
- [ ] Saya akan **screenshot** equity & balance tiap akhir hari trading
- [ ] Saya punya **journal** untuk track win/loss + alasannya
- [ ] Saya akan **review** setiap 7 hari: jumlah trade, WR, PF, DD
- [ ] Saya tahu **kapan stop**: jika 3 minggu negatif berturut-turut → pause, evaluasi

---

## G. Technical / Operations

- [ ] Komputer **selalu online** saat market hours (atau pakai VPS)
- [ ] Internet stabil
- [ ] Tidak ada Windows update otomatis yang akan restart MT5 di tengah trade
- [ ] Power: laptop **tersambung adapter** (atau gunakan VPS)
- [ ] **VPS recommended** untuk reliability — HFM ada partner Beeks/ForexVPS
- [ ] Backup connection: mobile hotspot / second ISP

---

## H. Exit Plan (Kapan Saya Berhenti?)

Tentukan SEKARANG, sebelum live, kapan Anda akan stop:

- [ ] Stop jika **drawdown > 30%** (= emergency stop akan trigger otomatis)
- [ ] Stop jika **3 minggu consecutive negatif**
- [ ] Stop jika **realized loss > X USD** (tulis nominal: ____)
- [ ] Stop jika **psikologis terganggu** (gak bisa tidur, anxiety)
- [ ] Re-evaluate setiap 30 hari

---

## I. Modal Roadmap (Long-term)

- [ ] Modal current: ____ ($ ____)
- [ ] Target waktu Cent live: minimum 30 hari → evaluasi
- [ ] Jika profitable 30 hari, top-up ke: ____ ($ ____)
- [ ] Pindah ke Pro/Premium **HANYA** setelah Cent profitable 3 bulan & modal ≥ $500
- [ ] **JANGAN** scale up modal kalau strategy belum proven di kondisi live

---

## J. Disclosure ke Diri Sendiri

- [ ] Saya **bukan** professional trader; EA ini eksperimen untuk belajar
- [ ] Saya tidak akan **bid all-in** atau pakai modal pinjaman
- [ ] Saya tidak akan **revenge trade** kalau ada streak loss
- [ ] Saya tidak akan **menambah leverage** di luar yang dihitung EA
- [ ] Saya tidak akan **off news filter** "supaya lebih banyak trade"
- [ ] Saya tidak akan **switch ke STRAT_BOTH** sebelum A profitable 1 bulan

---

## K. Tanda Tangan (semua check di atas terpenuhi?)

```
Nama       : ___________________________
Tanggal    : ___________________________
Modal awal : ___________________________

Saya konfirmasi bahwa SAYA telah mereview semua poin di atas
dan SAYA bertanggung jawab penuh atas hasil trading EA ini.

Trading carries risk. EA ini disediakan "as-is" tanpa warranty.
```

---

## Setelah Aktivasi: Daily Routine

**Pagi (sebelum sesi London):**
- [ ] Check MT5 jalan, EA aktif (smiley face di chart)
- [ ] Check log file kemarin — ada error?
- [ ] Check calendar event hari ini — ada NFP/FOMC?
- [ ] Note: equity start of day

**Tengah hari (saat NY open):**
- [ ] Check open positions — sesuai expected?
- [ ] No manual interference (jangan close manual kecuali emergency)

**Malam (setelah NY close):**
- [ ] Note: equity end of day, daily P&L
- [ ] Read log file → ada warning/error?
- [ ] Update journal: jumlah trade, win/loss, alasan

**Mingguan:**
- [ ] Calculate: trades, WR, PF, max DD
- [ ] Compare ke backtest baseline
- [ ] Decide: continue / pause / tune

**Bulanan:**
- [ ] Comprehensive review: kalau profit > 5%, consider modal top-up
- [ ] Kalau loss > 10%: pause, deep dive ke log untuk understand failures
- [ ] Update parameter HANYA jika ada justifikasi statistik (bukan emosional)

---

**Reminder terakhir:**

> EA bagus + manajemen risiko ketat ≠ jaminan profit.
> Tapi: trading sembarangan tanpa EA + tanpa risk management = jaminan rugi.
>
> Disiplin > Strategi > Eksekusi.
