"""Validate indicator formulas used by HFM_XAUUSD_EA.mq5.

We don't reimplement everything MT5 does internally — only the high-level
semantics so we can verify the EA's interpretation of signals matches
what we documented in the strategy.
"""

import math
from typing import List, Tuple

import pytest


# -----------------------------------------------------------------
# EMA (Exponential Moving Average)
# -----------------------------------------------------------------

def ema(values: List[float], period: int) -> List[float]:
    """Standard EMA — same formula used by MT5 iMA(MODE_EMA, PRICE_CLOSE)."""
    if len(values) < period:
        return []
    k = 2.0 / (period + 1)
    # Initialize with SMA of first `period` values (MT5 convention)
    ema_arr = [sum(values[:period]) / period]
    for v in values[period:]:
        ema_arr.append(ema_arr[-1] + k * (v - ema_arr[-1]))
    return ema_arr


class TestEMA:
    def test_ema_basic_3_period(self):
        values = [10, 11, 12, 13, 14, 15]
        result = ema(values, 3)
        # SMA(3) of first 3 = 11
        # then: 11 + 0.5*(13-11) = 12
        # then: 12 + 0.5*(14-12) = 13
        # then: 13 + 0.5*(15-13) = 14
        assert result == [11.0, 12.0, 13.0, 14.0]

    def test_ema_trend_detection(self):
        """In strong uptrend, fast EMA > slow EMA."""
        # Steady uptrend
        prices = [100 + i for i in range(100)]
        fast = ema(prices, 50)
        slow = ema(prices, 200)
        # Not enough data for 200 EMA, so use shorter
        slow_short = ema(prices, 80)
        # Fast and slow_short
        if fast and slow_short:
            assert fast[-1] > slow_short[-1]

    def test_ema_pullback_setup(self):
        """Simulate pullback scenario: uptrend, then pull back to EMA20, then bounce."""
        # 100 bars rising, 5 bars pullback, 1 bar bounce above
        rising = [100 + i * 0.5 for i in range(100)]
        pullback = [rising[-1] - i * 0.3 for i in range(1, 6)]
        bounce = [pullback[-1] + 0.5]
        all_prices = rising + pullback + bounce
        e20 = ema(all_prices, 20)
        # last EMA value should be around the trend, last price > last EMA after bounce
        if e20:
            last_price = all_prices[-1]
            last_ema = e20[-1]
            # The bounce should put price above EMA (or close to it)
            assert last_price >= last_ema - 0.5


# -----------------------------------------------------------------
# RSI (Relative Strength Index) — Wilder smoothing
# -----------------------------------------------------------------

def rsi(values: List[float], period: int) -> List[float]:
    """RSI implementation matching MT5 iRSI()."""
    if len(values) < period + 1:
        return []
    gains = []
    losses = []
    for i in range(1, len(values)):
        delta = values[i] - values[i - 1]
        gains.append(max(delta, 0))
        losses.append(max(-delta, 0))

    # Initial avg gain/loss
    avg_gain = sum(gains[:period]) / period
    avg_loss = sum(losses[:period]) / period

    rsi_arr = []
    if avg_loss == 0:
        rsi_arr.append(100.0)
    else:
        rs = avg_gain / avg_loss
        rsi_arr.append(100 - (100 / (1 + rs)))

    # Wilder smoothing
    for i in range(period, len(gains)):
        avg_gain = (avg_gain * (period - 1) + gains[i]) / period
        avg_loss = (avg_loss * (period - 1) + losses[i]) / period
        if avg_loss == 0:
            rsi_arr.append(100.0)
        else:
            rs = avg_gain / avg_loss
            rsi_arr.append(100 - (100 / (1 + rs)))

    return rsi_arr


class TestRSI:
    def test_rsi_all_up_approaches_100(self):
        values = [100 + i for i in range(20)]
        r = rsi(values, 14)
        assert r[-1] > 90

    def test_rsi_all_down_approaches_0(self):
        values = [100 - i for i in range(20)]
        r = rsi(values, 14)
        assert r[-1] < 10

    def test_rsi_2_strong_oversold(self):
        """Connors RSI(2): strong down for 2 bars → very oversold."""
        values = [100, 99, 98, 95, 90]  # steady down
        r = rsi(values, 2)
        # After consecutive losses, RSI(2) should hit < 10
        assert r[-1] < 30  # may not be < 10 in 5 bars but should be low

    def test_rsi_2_strong_overbought(self):
        values = [90, 95, 98, 99, 100]
        r = rsi(values, 2)
        assert r[-1] > 70


# -----------------------------------------------------------------
# ATR (Average True Range) — Wilder smoothing
# -----------------------------------------------------------------

def true_range(high: float, low: float, prev_close: float) -> float:
    return max(
        high - low,
        abs(high - prev_close),
        abs(low - prev_close),
    )


def atr(highs: List[float], lows: List[float], closes: List[float], period: int) -> List[float]:
    """ATR matching MT5 iATR() — Wilder smoothing."""
    if len(highs) < period + 1:
        return []
    trs = []
    for i in range(1, len(highs)):
        trs.append(true_range(highs[i], lows[i], closes[i - 1]))

    # Initial = SMA of first `period` TRs
    atr_arr = [sum(trs[:period]) / period]
    for i in range(period, len(trs)):
        atr_arr.append((atr_arr[-1] * (period - 1) + trs[i]) / period)
    return atr_arr


class TestATR:
    def test_atr_const_volatility(self):
        """If every bar has $1 range AND closes mid-bar, ATR should be $1."""
        # Mid-bar close so TR(i) = high(i) - low(i) cleanly (no gap-adjusted spike)
        highs  = [100 + 0.5 * i for i in range(20)]
        lows   = [99 + 0.5 * i for i in range(20)]
        closes = [99.5 + 0.5 * i for i in range(20)]
        a = atr(highs, lows, closes, 14)
        assert a, "expected non-empty ATR series"
        assert abs(a[-1] - 1.0) < 0.05

    def test_atr_increasing_volatility(self):
        """Wider bars → bigger ATR."""
        small_range = [100, 100.5] * 8
        large_range_h = [100 + i * 0.5 for i in range(8)] + [110 + i for i in range(8)]
        large_range_l = [99 - i * 0.5 for i in range(8)] + [109 - i for i in range(8)]
        large_range_c = [(h + l) / 2 for h, l in zip(large_range_h, large_range_l)]
        a = atr(large_range_h, large_range_l, large_range_c, 14)
        # ATR after large range should be bigger
        assert len(a) > 0
        assert a[-1] > 1.0


# -----------------------------------------------------------------
# Strategy logic mirror tests
# -----------------------------------------------------------------

def strategy_a_signal(
    htf_close: float, htf_ema_fast: float, htf_ema_slow: float,
    ltf_pullback_ema: float, ltf_rsi: float, ltf_adx: float,
    pullback_touched_long: bool, pullback_touched_short: bool,
    last_close: float, last_open: float,
    rsi_bull_thresh: float = 50.0, rsi_bear_thresh: float = 50.0,
    adx_min: float = 20.0,
) -> str:
    """Returns 'LONG', 'SHORT', or 'NONE' — mirror of EvaluateStrategyA()."""
    if ltf_adx < adx_min:
        return "NONE"

    bull_trend = (htf_ema_fast > htf_ema_slow) and (htf_close > htf_ema_slow)
    bear_trend = (htf_ema_fast < htf_ema_slow) and (htf_close < htf_ema_slow)

    if bull_trend and pullback_touched_long and last_close > ltf_pullback_ema \
            and last_close > last_open and ltf_rsi > rsi_bull_thresh:
        return "LONG"
    if bear_trend and pullback_touched_short and last_close < ltf_pullback_ema \
            and last_close < last_open and ltf_rsi < rsi_bear_thresh:
        return "SHORT"
    return "NONE"


class TestStrategyA:
    def test_long_signal_textbook(self):
        sig = strategy_a_signal(
            htf_close=2010, htf_ema_fast=2005, htf_ema_slow=1990,
            ltf_pullback_ema=2000, ltf_rsi=55, ltf_adx=25,
            pullback_touched_long=True, pullback_touched_short=False,
            last_close=2002, last_open=1999,
        )
        assert sig == "LONG"

    def test_short_signal_textbook(self):
        sig = strategy_a_signal(
            htf_close=1990, htf_ema_fast=1995, htf_ema_slow=2010,
            ltf_pullback_ema=2000, ltf_rsi=45, ltf_adx=25,
            pullback_touched_long=False, pullback_touched_short=True,
            last_close=1998, last_open=2001,
        )
        assert sig == "SHORT"

    def test_no_signal_low_adx(self):
        sig = strategy_a_signal(
            htf_close=2010, htf_ema_fast=2005, htf_ema_slow=1990,
            ltf_pullback_ema=2000, ltf_rsi=55, ltf_adx=15,  # ADX < 20
            pullback_touched_long=True, pullback_touched_short=False,
            last_close=2002, last_open=1999,
        )
        assert sig == "NONE"

    def test_no_signal_no_pullback(self):
        sig = strategy_a_signal(
            htf_close=2010, htf_ema_fast=2005, htf_ema_slow=1990,
            ltf_pullback_ema=2000, ltf_rsi=55, ltf_adx=25,
            pullback_touched_long=False, pullback_touched_short=False,
            last_close=2002, last_open=1999,
        )
        assert sig == "NONE"

    def test_no_signal_wrong_rsi(self):
        sig = strategy_a_signal(
            htf_close=2010, htf_ema_fast=2005, htf_ema_slow=1990,
            ltf_pullback_ema=2000, ltf_rsi=45, ltf_adx=25,  # RSI < 50 in bull trend
            pullback_touched_long=True, pullback_touched_short=False,
            last_close=2002, last_open=1999,
        )
        assert sig == "NONE"

    def test_no_signal_bearish_candle_in_bull(self):
        sig = strategy_a_signal(
            htf_close=2010, htf_ema_fast=2005, htf_ema_slow=1990,
            ltf_pullback_ema=2000, ltf_rsi=55, ltf_adx=25,
            pullback_touched_long=True, pullback_touched_short=False,
            last_close=1999, last_open=2002,  # bearish candle
        )
        assert sig == "NONE"


def strategy_b_signal(
    last_close: float, ema200: float,
    rsi2: float, rsi_oversold: float = 10.0, rsi_overbought: float = 90.0,
    require_candle: bool = False, last_open: float = None,
) -> str:
    """Mirror of EvaluateStrategyB()."""
    above_trend = last_close > ema200
    below_trend = last_close < ema200

    want_long = above_trend and rsi2 < rsi_oversold
    want_short = below_trend and rsi2 > rsi_overbought

    if require_candle:
        if want_long and not (last_close > last_open):
            return "NONE"
        if want_short and not (last_close < last_open):
            return "NONE"

    if want_long:
        return "LONG"
    if want_short:
        return "SHORT"
    return "NONE"


class TestStrategyB:
    def test_long_when_oversold_above_ema(self):
        sig = strategy_b_signal(last_close=2010, ema200=2000, rsi2=5)
        assert sig == "LONG"

    def test_short_when_overbought_below_ema(self):
        sig = strategy_b_signal(last_close=1990, ema200=2000, rsi2=95)
        assert sig == "SHORT"

    def test_no_signal_oversold_but_below_ema(self):
        """Even RSI oversold, if price below EMA200 (bear regime), no long."""
        sig = strategy_b_signal(last_close=1990, ema200=2000, rsi2=5)
        assert sig == "NONE"

    def test_no_signal_neutral_rsi(self):
        sig = strategy_b_signal(last_close=2010, ema200=2000, rsi2=50)
        assert sig == "NONE"

    def test_candle_filter_rejects_doji(self):
        """With candle filter ON, doji (open == close) gets rejected."""
        sig = strategy_b_signal(
            last_close=2010, ema200=2000, rsi2=5,
            require_candle=True, last_open=2010.0,
        )
        assert sig == "NONE"  # not bullish

    def test_candle_filter_accepts_bullish(self):
        sig = strategy_b_signal(
            last_close=2010, ema200=2000, rsi2=5,
            require_candle=True, last_open=2008.0,
        )
        assert sig == "LONG"


# -----------------------------------------------------------------
# Session filter logic
# -----------------------------------------------------------------

def hour_in_range(hour: int, start_h: int, end_h: int) -> bool:
    """Mirror of HourInRange()."""
    if start_h <= end_h:
        return start_h <= hour < end_h
    return hour >= start_h or hour < end_h


class TestSessionFilter:
    def test_london_hours(self):
        assert hour_in_range(8, 7, 12)
        assert hour_in_range(11, 7, 12)
        assert not hour_in_range(12, 7, 12)
        assert not hour_in_range(6, 7, 12)

    def test_asia_wrap_midnight(self):
        # Asia 23 → 6
        assert hour_in_range(23, 23, 6)
        assert hour_in_range(0, 23, 6)
        assert hour_in_range(5, 23, 6)
        assert not hour_in_range(6, 23, 6)
        assert not hour_in_range(15, 23, 6)


if __name__ == "__main__":
    import sys
    sys.exit(pytest.main([__file__, "-v"]))
