"""Validate position sizing math used by HFM_XAUUSD_EA.mq5.

Mirrors the CalculateLotSize() function from the EA in plain Python so we can
verify the math is correct for various account configurations.

EA formula (MQL5):
    risk_amount  = equity * risk_pct / 100
    ticks        = sl_distance / tick_size
    value_per_lot = ticks * tick_value
    raw_lot      = risk_amount / value_per_lot
    norm_lot     = floor(raw_lot / lot_step) * lot_step
    clamp to [min_lot, max_lot]; if < min_lot → skip (return 0)
"""

import math
from dataclasses import dataclass

import pytest


@dataclass(frozen=True)
class SymbolSpec:
    """Symbol specs as returned by SymbolInfoDouble() in MT5."""

    tick_size: float        # SYMBOL_TRADE_TICK_SIZE
    tick_value: float       # SYMBOL_TRADE_TICK_VALUE (in account currency)
    contract_size: float    # SYMBOL_TRADE_CONTRACT_SIZE
    min_lot: float
    max_lot: float
    lot_step: float


# HFM Cent account: 1 lot = 1 oz, tick value 0.01 USD per 1 lot (= 1 USC)
HFM_CENT_XAUUSD = SymbolSpec(
    tick_size=0.01,
    tick_value=1.0,        # in USC (account currency)
    contract_size=1.0,
    min_lot=0.01,
    max_lot=200.0,
    lot_step=0.01,
)

# HFM Premium/Pro/Zero: 1 lot = 100 oz, tick value 1 USD per 1 lot
HFM_PREMIUM_XAUUSD = SymbolSpec(
    tick_size=0.01,
    tick_value=1.0,        # in USD (account currency)
    contract_size=100.0,
    min_lot=0.01,
    max_lot=60.0,
    lot_step=0.01,
)


def calculate_lot_size(
    equity: float,
    risk_pct: float,
    sl_distance_price: float,
    spec: SymbolSpec,
) -> float:
    """Mirror of EA CalculateLotSize().

    Returns 0 if calculated lot < min_lot (i.e. should skip trade).
    """
    if sl_distance_price <= 0 or equity <= 0:
        return 0.0

    risk_amount = equity * risk_pct / 100.0
    ticks = sl_distance_price / spec.tick_size
    if ticks <= 0:
        return 0.0

    value_per_lot = ticks * spec.tick_value
    if value_per_lot <= 0:
        return 0.0

    raw_lot = risk_amount / value_per_lot
    # floor to lot_step
    norm_lot = math.floor(raw_lot / spec.lot_step) * spec.lot_step
    # normalize float precision
    norm_lot = round(norm_lot, 2)

    if norm_lot < spec.min_lot:
        return 0.0
    if norm_lot > spec.max_lot:
        norm_lot = spec.max_lot

    return norm_lot


# -----------------------------------------------------------------
# CENT ACCOUNT TESTS (user's actual situation: $6 USD = 600 USC)
# -----------------------------------------------------------------

class TestCentAccount:
    """User has Rp 100k ~ $6 USD = 600 USC on HFM Cent."""

    def test_basic_cent_sizing_normal_atr(self):
        """Modal 600 USC, risk 0.5%, ATR-based SL of $3 → 0.01 lot."""
        lot = calculate_lot_size(
            equity=600.0,         # 600 USC
            risk_pct=0.5,
            sl_distance_price=3.0,  # $3 price movement = 1.5 × ATR of $2
            spec=HFM_CENT_XAUUSD,
        )
        # risk = 3 USC. ticks = 3.0 / 0.01 = 300. value_per_lot = 300 * 1 = 300 USC
        # raw = 3 / 300 = 0.01. norm = 0.01 ✓
        assert lot == 0.01

    def test_cent_wider_sl_still_fits(self):
        """SL $1.50 (tighter) → larger lot possible."""
        lot = calculate_lot_size(
            equity=600.0,
            risk_pct=0.5,
            sl_distance_price=1.5,
            spec=HFM_CENT_XAUUSD,
        )
        # ticks=150, value_per_lot=150, raw=0.02, norm=0.02
        assert lot == 0.02

    def test_cent_very_wide_sl_skips(self):
        """SL $10 (very wide) at 0.5% risk → required lot below minimum → skip."""
        lot = calculate_lot_size(
            equity=600.0,
            risk_pct=0.5,
            sl_distance_price=10.0,
            spec=HFM_CENT_XAUUSD,
        )
        # ticks=1000, value_per_lot=1000, raw=0.003, < 0.01 min → 0
        assert lot == 0.0

    def test_cent_higher_modal_more_lot(self):
        """Modal 6000 USC ($60), same SL → bigger lot."""
        lot = calculate_lot_size(
            equity=6000.0,
            risk_pct=0.5,
            sl_distance_price=3.0,
            spec=HFM_CENT_XAUUSD,
        )
        # risk=30, ticks=300, raw=0.1, norm=0.1
        assert lot == 0.1

    def test_cent_higher_risk_pct(self):
        """1% risk doubles the lot."""
        lot = calculate_lot_size(
            equity=600.0,
            risk_pct=1.0,
            sl_distance_price=3.0,
            spec=HFM_CENT_XAUUSD,
        )
        assert lot == 0.02

    def test_cent_zero_sl_returns_zero(self):
        """Defensive: SL=0 → skip."""
        lot = calculate_lot_size(
            equity=600.0, risk_pct=0.5, sl_distance_price=0.0, spec=HFM_CENT_XAUUSD,
        )
        assert lot == 0.0

    def test_cent_zero_equity_returns_zero(self):
        """Defensive: empty account → skip."""
        lot = calculate_lot_size(
            equity=0.0, risk_pct=0.5, sl_distance_price=3.0, spec=HFM_CENT_XAUUSD,
        )
        assert lot == 0.0


# -----------------------------------------------------------------
# PREMIUM/PRO/ZERO ACCOUNT TESTS
# -----------------------------------------------------------------

class TestPremiumAccount:
    """User upgrades to $500+ Pro/Premium."""

    def test_premium_6_usd_does_not_fit(self):
        """User's current $6 on Premium → cannot trade (per our research)."""
        lot = calculate_lot_size(
            equity=6.0,
            risk_pct=0.5,
            sl_distance_price=3.0,
            spec=HFM_PREMIUM_XAUUSD,
        )
        # risk=0.03, ticks=300, value_per_lot=300 USD, raw=0.0001, < 0.01 min → 0
        assert lot == 0.0

    def test_premium_500_usd_normal_sl(self):
        """$500 modal, 0.5% risk, SL $3 → 0.01 lot."""
        lot = calculate_lot_size(
            equity=500.0,
            risk_pct=0.5,
            sl_distance_price=3.0,
            spec=HFM_PREMIUM_XAUUSD,
        )
        # risk=2.5, ticks=300, raw=0.0083, < 0.01 → 0 (still too tight!)
        assert lot == 0.0

    def test_premium_500_usd_tight_sl(self):
        """$500 modal, 0.5% risk, SL $1.50 → still close to min."""
        lot = calculate_lot_size(
            equity=500.0,
            risk_pct=0.5,
            sl_distance_price=1.5,
            spec=HFM_PREMIUM_XAUUSD,
        )
        # risk=2.5, ticks=150, raw=0.0167, norm=0.01
        assert lot == 0.01

    def test_premium_1000_usd_normal_atr_3(self):
        """$1000 modal, 0.5% risk, SL $3 → 0.01 lot."""
        lot = calculate_lot_size(
            equity=1000.0,
            risk_pct=0.5,
            sl_distance_price=3.0,
            spec=HFM_PREMIUM_XAUUSD,
        )
        # risk=5, ticks=300, raw=0.0167, norm=0.01
        assert lot == 0.01

    def test_premium_2000_usd_normal_atr_3(self):
        """$2000 modal, 0.5% risk → bigger lot."""
        lot = calculate_lot_size(
            equity=2000.0,
            risk_pct=0.5,
            sl_distance_price=3.0,
            spec=HFM_PREMIUM_XAUUSD,
        )
        # risk=10, ticks=300, raw=0.0333, norm=0.03
        assert lot == 0.03

    def test_premium_caps_at_max_lot(self):
        """Huge equity should cap at max_lot."""
        lot = calculate_lot_size(
            equity=1_000_000.0,
            risk_pct=1.0,
            sl_distance_price=1.0,
            spec=HFM_PREMIUM_XAUUSD,
        )
        # raw = 10000 / 100 = 100, but max_lot=60 → 60
        assert lot == HFM_PREMIUM_XAUUSD.max_lot


# -----------------------------------------------------------------
# RISK-REWARD CALCULATION TESTS
# -----------------------------------------------------------------

def calculate_tp_from_r(entry: float, sl: float, r_multiple: float, is_long: bool) -> float:
    """Mirror of how EA calculates TP from R-multiple of SL distance."""
    risk_dist = abs(entry - sl)
    if is_long:
        return entry + r_multiple * risk_dist
    return entry - r_multiple * risk_dist


class TestRMultiple:
    def test_long_tp1_at_1r(self):
        # entry 2000, sl 1997 (3 below), R=3
        # tp1 = entry + 1R = 2003
        tp = calculate_tp_from_r(entry=2000, sl=1997, r_multiple=1.0, is_long=True)
        assert tp == 2003.0

    def test_long_tp2_at_2_5r(self):
        tp = calculate_tp_from_r(entry=2000, sl=1997, r_multiple=2.5, is_long=True)
        assert tp == 2007.5

    def test_short_tp1_at_1r(self):
        # entry 2000, sl 2003 (3 above), R=3
        # tp1 = entry - 1R = 1997
        tp = calculate_tp_from_r(entry=2000, sl=2003, r_multiple=1.0, is_long=False)
        assert tp == 1997.0

    def test_short_tp2_at_2_5r(self):
        tp = calculate_tp_from_r(entry=2000, sl=2003, r_multiple=2.5, is_long=False)
        assert tp == 1992.5


# -----------------------------------------------------------------
# DRAWDOWN AND EXPECTANCY TESTS
# -----------------------------------------------------------------

def expected_value_per_trade(
    win_rate: float,
    avg_win: float,
    avg_loss: float,
) -> float:
    """Expectancy = WR * AvgWin - (1-WR) * AvgLoss (avg_loss as positive)."""
    return win_rate * avg_win - (1.0 - win_rate) * avg_loss


class TestExpectancy:
    def test_strategy_a_baseline_expectancy(self):
        """Strategy A target: WR 45%, R:R 1:1.5 weighted (TP1 + TP2)."""
        # If 100 trades: 45 wins, 55 losses
        # Each win blended: 50% closed at 1R + 50% trailed avg 2R = blended ~1.5R
        # Each loss = -1R
        expectancy = expected_value_per_trade(
            win_rate=0.45, avg_win=1.5, avg_loss=1.0,
        )
        # 0.45*1.5 - 0.55*1.0 = 0.675 - 0.55 = 0.125R per trade → profitable
        assert expectancy > 0
        assert abs(expectancy - 0.125) < 0.001

    def test_strategy_b_baseline_expectancy(self):
        """Strategy B: WR 60%, R:R fixed 1:2."""
        expectancy = expected_value_per_trade(
            win_rate=0.60, avg_win=2.0, avg_loss=1.0,
        )
        # 0.6*2 - 0.4*1 = 1.2 - 0.4 = 0.8R per trade → highly profitable
        assert expectancy > 0
        assert abs(expectancy - 0.8) < 0.001

    def test_breakeven_threshold_strategy_a(self):
        """Strategy A at what WR breaks even (assuming 1.5R avg win, 1R avg loss)?"""
        # 0 = WR*1.5 - (1-WR)*1.0 → WR = 1.0 / 2.5 = 0.4
        expectancy_at_40 = expected_value_per_trade(0.4, 1.5, 1.0)
        assert abs(expectancy_at_40) < 0.001

    def test_negative_expectancy(self):
        """WR 30% with R:R 1:1 is losing strategy."""
        expectancy = expected_value_per_trade(0.3, 1.0, 1.0)
        assert expectancy < 0


def max_consecutive_loss_drawdown(risk_pct: float, n_losses: int) -> float:
    """Approximate drawdown after N consecutive losses (compounded)."""
    equity = 1.0
    for _ in range(n_losses):
        equity *= (1.0 - risk_pct / 100.0)
    return (1.0 - equity) * 100.0


class TestDrawdownScenarios:
    def test_5_consecutive_at_05pct(self):
        dd = max_consecutive_loss_drawdown(0.5, 5)
        assert abs(dd - 2.475) < 0.05  # ~2.5%

    def test_10_consecutive_at_05pct(self):
        dd = max_consecutive_loss_drawdown(0.5, 10)
        assert abs(dd - 4.889) < 0.05  # ~5%

    def test_10_consecutive_at_2pct(self):
        dd = max_consecutive_loss_drawdown(2.0, 10)
        # heavy: 18.3%
        assert dd > 18.0
        assert dd < 19.0


# -----------------------------------------------------------------
# DAILY LOSS LIMIT TEST
# -----------------------------------------------------------------

def daily_loss_hit(start_equity: float, current_equity: float, daily_loss_pct: float) -> bool:
    """Mirror of EA CheckDailyLossLimit()."""
    pnl_today = current_equity - start_equity
    threshold = -start_equity * daily_loss_pct / 100.0
    return pnl_today <= threshold


class TestDailyLossLimit:
    def test_no_loss_yet(self):
        assert not daily_loss_hit(600.0, 605.0, 3.0)

    def test_small_loss_under_limit(self):
        assert not daily_loss_hit(600.0, 595.0, 3.0)  # -5/600 = 0.83% < 3%

    def test_loss_at_exact_limit(self):
        assert daily_loss_hit(600.0, 582.0, 3.0)  # -18/600 = 3.0%

    def test_loss_exceeds_limit(self):
        assert daily_loss_hit(600.0, 580.0, 3.0)  # -20/600 = 3.33%


# -----------------------------------------------------------------
# EMERGENCY DRAWDOWN TEST
# -----------------------------------------------------------------

def emergency_drawdown_triggered(peak_equity: float, current_equity: float, threshold_pct: float) -> bool:
    """Mirror of EA CheckEmergencyDrawdown()."""
    if peak_equity <= 0:
        return False
    dd_pct = (peak_equity - current_equity) / peak_equity * 100.0
    return dd_pct >= threshold_pct


class TestEmergencyDrawdown:
    def test_no_drawdown(self):
        assert not emergency_drawdown_triggered(600.0, 605.0, 30.0)

    def test_at_threshold(self):
        # 600 → 420 = -30%
        assert emergency_drawdown_triggered(600.0, 420.0, 30.0)

    def test_below_threshold(self):
        # 600 → 425 = -29.17%
        assert not emergency_drawdown_triggered(600.0, 425.0, 30.0)

    def test_far_below(self):
        assert emergency_drawdown_triggered(600.0, 100.0, 30.0)


if __name__ == "__main__":
    import sys
    sys.exit(pytest.main([__file__, "-v"]))
