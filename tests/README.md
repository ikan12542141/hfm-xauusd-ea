# Tests — HFM XAU/USD EA

Python test harness untuk memvalidasi math & logic yang dipakai EA, **offline** tanpa butuh broker / MT5.

## Tujuan

EA ini di-deploy di MT5, tapi math-nya (position sizing, R:R calculation, ATR-based SL/TP) bisa & harus divalidasi di lingkungan Python sebelum trust di production.

## Yang Ditest

1. **`test_risk_manager.py`** — position sizing formula
   - Cent account dengan modal $6
   - Premium/Pro account dengan modal $500
   - Edge cases: SL distance terlalu lebar → skip, lot dikalkulasi → di-round ke lot step
2. **`test_indicators.py`** — pemahaman indikator
   - RSI, EMA, ATR, ADX implementation reference
   - Memastikan formula yang dipakai EA cocok dengan MetaTrader implementation

## Setup

```bash
cd tests/
python -m venv .venv
source .venv/bin/activate    # Windows: .venv\Scripts\activate
pip install pytest pandas numpy
```

## Run

```bash
pytest -v
```

## Catatan

Tests ini **tidak** menjalankan EA itself (tidak bisa, EA = MQL5). Tests validasi formulas & logic yang dimirror di Python untuk verifikasi independen.

Untuk full backtest, gunakan **MT5 Strategy Tester** (lihat [docs/BACKTEST_GUIDE.md](../docs/BACKTEST_GUIDE.md)).
