//+------------------------------------------------------------------+
//|                                              HFM_XAUUSD_EA.mq5   |
//|                          Trend-Pullback + RSI(2) Mean Reversion  |
//|        For HFM Markets XAU/USD on MT5 (Cent / Premium / Pro / 0) |
//|                                                                  |
//|  Repo: https://github.com/ikan12542141/hfm-xauusd-ea             |
//|  License: MIT (see LICENSE)                                      |
//|                                                                  |
//|  PERINGATAN / WARNING:                                           |
//|  Trading XAU/USD dengan leverage punya risiko TINGGI. EA ini     |
//|  alat bantu, BUKAN jaminan profit. Backtest dulu di Strategy     |
//|  Tester sebelum dipakai live. Always start on Demo / Cent.       |
//+------------------------------------------------------------------+
#property copyright "ikan12542141 - MIT License"
#property link      "https://github.com/ikan12542141/hfm-xauusd-ea"
#property version   "1.00"
#property strict
#property description "HFM XAU/USD Scalping EA"
#property description "Strategy A: Trend-Pullback (M5 + M15 trend filter)"
#property description "Strategy B: RSI(2) Mean Reversion (M5 + EMA200 filter)"
#property description "Dynamic position sizing for ALL HFM account types"

#include <Trade/Trade.mqh>
#include <Trade/PositionInfo.mqh>
#include <Trade/SymbolInfo.mqh>

//+------------------------------------------------------------------+
//| Constants & enums                                                |
//+------------------------------------------------------------------+
#define EA_NAME           "HFM_XAUUSD_EA"
#define EA_VERSION        "1.00"
#define LOG_SUBDIR        "HFM_XAUUSD_EA"

// Magic numbers — unique per strategy mode untuk separasi posisi
#define MAGIC_STRAT_A     7777001
#define MAGIC_STRAT_B     7777002

enum ENUM_STRATEGY_MODE
{
   STRAT_A_ONLY        = 0,  // Strategy A only (Trend-Pullback)
   STRAT_B_ONLY        = 1,  // Strategy B only (RSI(2) Mean Reversion)
   STRAT_BOTH          = 2   // Keduanya aktif (advanced, butuh validasi demo)
};

enum ENUM_LOG_LEVEL
{
   LOG_ERROR           = 0,
   LOG_WARN            = 1,
   LOG_INFO            = 2,
   LOG_DEBUG           = 3
};

//+------------------------------------------------------------------+
//| INPUT PARAMETERS (grouped)                                       |
//+------------------------------------------------------------------+
input group "=== 1. Strategy Selection ==="
input ENUM_STRATEGY_MODE InpStrategyMode = STRAT_A_ONLY;            // Strategy mode (mulai dengan A only)

input group "=== 2. Risk Management ==="
input double InpRiskPercent             = 0.5;                       // Risk per trade (% dari equity)
input double InpDailyLossPercent        = 3.0;                       // Max kerugian harian (% equity) sebelum EA stop trade
input double InpEmergencyDrawdownPct    = 30.0;                      // Emergency stop jika equity drop >= ini % dari peak
input int    InpMaxConcurrentPositions  = 1;                         // Max posisi terbuka simultan (per strategy)
input bool   InpAllowOppositeStrategies = false;                     // Boleh A long & B short bersamaan? (default no)

input group "=== 3. Order Execution ==="
input int    InpSlippagePoints          = 10;                        // Max slippage (points) — gold biasanya 1-3 points
input int    InpMaxSpreadPoints         = 50;                        // Skip jika spread > X points
input int    InpMaxRetries              = 3;                         // Retry OrderSend pada error transient
input int    InpRetryDelayMs            = 250;                       // Delay antar retry (ms)

input group "=== 4. Session Filter (Server Time UTC offset auto-detected) ==="
input bool   InpUseSessionFilter        = true;                      // Aktifkan session filter
input int    InpAsiaStartHour           = 23;                        // Asia open (UTC)
input int    InpAsiaEndHour             = 6;                         // Asia close (UTC)
input int    InpLondonStartHour         = 7;                         // London open (UTC)
input int    InpLondonEndHour           = 12;                        // London close (UTC)
input int    InpNYStartHour             = 12;                        // NY open (UTC)
input int    InpNYEndHour               = 17;                        // NY close (UTC)
input bool   InpTradeAsia               = false;                     // Trade saat sesi Asia (low vol, biasanya skip utk A)
input bool   InpTradeLondon             = true;                      // Trade saat sesi London
input bool   InpTradeNY                 = true;                      // Trade saat sesi NY
input bool   InpAvoidFridayClose        = true;                      // Avoid trading 2 jam sebelum tutup Jumat

input group "=== 5. News Filter ==="
input bool   InpUseNewsFilter           = true;                      // Aktifkan news filter (butuh MT5 calendar enabled)
input int    InpNewsBlackoutMinBefore   = 30;                        // Pause X menit sebelum high-impact event
input int    InpNewsBlackoutMinAfter    = 30;                        // Pause X menit setelah event
input bool   InpFilterUSD               = true;                      // Filter event USD (NFP, FOMC, CPI, dll)
input bool   InpFilterEUR               = true;                      // Filter event EUR (ECB)
input bool   InpFilterGBP               = false;                     // Filter event GBP

input group "=== 6. Strategy A: Trend-Pullback ==="
input int    InpA_TrendTF               = PERIOD_M15;                // Higher TF utk trend filter
input int    InpA_TrendEmaFast          = 50;                        // EMA fast HTF
input int    InpA_TrendEmaSlow          = 200;                       // EMA slow HTF
input int    InpA_EntryTF               = PERIOD_M5;                 // Entry TF
input int    InpA_PullbackEma           = 20;                        // EMA pullback target di entry TF
input int    InpA_RsiPeriod             = 14;                        // RSI period
input double InpA_RsiBullThresh         = 50.0;                      // RSI > X untuk konfirmasi long
input double InpA_RsiBearThresh         = 50.0;                      // RSI < X untuk konfirmasi short
input int    InpA_AdxPeriod             = 14;                        // ADX period
input double InpA_AdxMin                = 20.0;                      // Min ADX (trend strength gate)
input int    InpA_PullbackLookback      = 5;                         // Berapa bar terakhir harus menyentuh EMA pullback
input int    InpA_AtrPeriod             = 14;                        // ATR period utk SL
input double InpA_AtrSlMultiplier       = 1.5;                       // SL = entry +/- X * ATR
input double InpA_TP1_R                 = 1.0;                       // TP1 jarak (dalam R = SL distance)
input double InpA_TP2_R                 = 2.5;                       // TP2 jarak (dalam R)
input double InpA_PartialPct            = 50.0;                      // % posisi closed di TP1
input double InpA_TrailAtrMult          = 3.0;                       // Chandelier trail multiplier (setelah TP1)
input int    InpA_MaxHoldMinutes        = 240;                       // Auto-close jika hold > X menit (default 4h)
input bool   InpA_MoveSlToBeAtTp1       = true;                      // Move SL ke BE+spread setelah TP1

input group "=== 7. Strategy B: RSI(2) Mean Reversion ==="
input int    InpB_TF                    = PERIOD_M5;                 // Timeframe untuk entry & filter
input int    InpB_TrendEma              = 200;                       // EMA200 trend filter di same TF
input int    InpB_RsiPeriod             = 2;                         // RSI period (Connors classic = 2)
input double InpB_RsiOversold           = 10.0;                      // Long jika RSI < ini
input double InpB_RsiOverbought         = 90.0;                      // Short jika RSI > ini
input bool   InpB_RequireCandlePattern  = false;                     // Butuh konfirmasi bullish/bearish candle?
input int    InpB_AtrPeriod             = 14;                        // ATR period
input double InpB_AtrSlMultiplier       = 1.0;                       // SL = entry +/- X * ATR
input double InpB_AtrTpMultiplier       = 2.0;                       // TP = entry +/- X * ATR (fixed 1:2)
input int    InpB_MaxHoldMinutes        = 120;                       // Auto-close jika hold > X menit (default 2h)

input group "=== 8. Logging ==="
input ENUM_LOG_LEVEL InpLogLevel        = LOG_INFO;                  // Log verbosity
input bool   InpWriteFileLog            = true;                      // Tulis log ke file di MQL5/Files/
input bool   InpPrintToExperts          = true;                      // Print juga ke MT5 Experts tab
input bool   InpAlertOnEntry            = false;                     // Popup alert saat entry/exit
input bool   InpAlertOnEmergencyStop    = true;                      // Alert saat emergency stop

input group "=== 9. Advanced / Diagnostic ==="
input bool   InpAllowOnAnyTimeframe     = false;                     // Default false: hanya boleh attach ke M5
input string InpSymbolOverride          = "";                        // Override symbol (kosong = auto-detect)
input bool   InpDryRun                  = false;                     // Dry run: hitung signal tapi JANGAN open posisi
input int    InpMagicOffset             = 0;                         // Tambahkan ke magic number (utk multi-instance)

//+------------------------------------------------------------------+
//| GLOBAL STATE                                                     |
//+------------------------------------------------------------------+
// Trade objects
CTrade        g_trade;
CPositionInfo g_position;
CSymbolInfo   g_symbol;

// Symbol & timeframe (resolved)
string        g_symbolName;
int           g_chartTF;
double        g_tickSize;
double        g_tickValue;
double        g_contractSize;
double        g_point;
int           g_digits;
double        g_minLot;
double        g_maxLot;
double        g_lotStep;

// Indicator handles — Strategy A
int           g_hA_TrendEmaFast = INVALID_HANDLE;
int           g_hA_TrendEmaSlow = INVALID_HANDLE;
int           g_hA_PullbackEma  = INVALID_HANDLE;
int           g_hA_Rsi          = INVALID_HANDLE;
int           g_hA_Adx          = INVALID_HANDLE;
int           g_hA_Atr          = INVALID_HANDLE;

// Indicator handles — Strategy B
int           g_hB_TrendEma     = INVALID_HANDLE;
int           g_hB_Rsi          = INVALID_HANDLE;
int           g_hB_Atr          = INVALID_HANDLE;

// State tracking
datetime      g_lastBarTimeA    = 0;
datetime      g_lastBarTimeB    = 0;
datetime      g_currentDay      = 0;
double        g_dayStartEquity  = 0.0;
double        g_dayRealizedPnL  = 0.0;
double        g_peakEquity      = 0.0;
bool          g_emergencyStopped= false;
bool          g_dailyLimitHit   = false;

// Position tracking (untuk partial close & trailing)
struct PositionState
{
   ulong  ticket;
   int    magic;
   double initialLot;
   double initialSL;
   double initialTP;
   double entryPrice;
   double riskDistance;     // |entry - initial SL|, dalam price
   bool   tp1Done;
   double tp1Price;
   double tp2Price;
   datetime openTime;
   bool   isLong;
};
PositionState g_states[];

// Log file handle
int           g_logFileHandle   = INVALID_HANDLE;
string        g_logFileName     = "";

//+------------------------------------------------------------------+
//| OnInit                                                           |
//+------------------------------------------------------------------+
int OnInit()
{
   PrintFormat("[%s v%s] Initializing...", EA_NAME, EA_VERSION);

   //--- Resolve symbol
   if(!ResolveSymbol())
   {
      Print("[INIT] FATAL: cannot resolve XAU/USD symbol on this broker. Periksa symbol name di Market Watch.");
      return INIT_FAILED;
   }

   //--- Refresh symbol info
   if(!g_symbol.Name(g_symbolName) || !g_symbol.Refresh())
   {
      Print("[INIT] FATAL: cannot init CSymbolInfo for ", g_symbolName);
      return INIT_FAILED;
   }
   g_tickSize     = g_symbol.TickSize();
   g_tickValue    = g_symbol.TickValue();
   g_contractSize = g_symbol.ContractSize();
   g_point        = g_symbol.Point();
   g_digits       = (int)g_symbol.Digits();
   g_minLot       = g_symbol.LotsMin();
   g_maxLot       = g_symbol.LotsMax();
   g_lotStep      = g_symbol.LotsStep();

   //--- Check timeframe
   g_chartTF = Period();
   if(!InpAllowOnAnyTimeframe && g_chartTF != PERIOD_M5)
   {
      PrintFormat("[INIT] FATAL: attach ke chart M5! Saat ini di TF=%s. Set InpAllowOnAnyTimeframe=true jika sengaja.",
                  EnumToString((ENUM_TIMEFRAMES)g_chartTF));
      return INIT_FAILED;
   }

   //--- Configure trade
   g_trade.SetExpertMagicNumber(MAGIC_STRAT_A + InpMagicOffset);
   g_trade.SetDeviationInPoints((ulong)InpSlippagePoints);
   g_trade.SetTypeFillingBySymbol(g_symbolName);
   g_trade.SetMarginMode();
   g_trade.LogLevel(0);

   //--- Init indicator handles
   if(!InitIndicators())
   {
      Print("[INIT] FATAL: failed to init indicators");
      return INIT_FAILED;
   }

   //--- Init logger
   if(InpWriteFileLog)
   {
      OpenLogFile();
   }

   //--- Reset daily state
   g_currentDay = iTime(g_symbolName, PERIOD_D1, 0);
   g_dayStartEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   g_dayRealizedPnL = 0.0;
   g_peakEquity = MathMax(g_dayStartEquity, AccountInfoDouble(ACCOUNT_BALANCE));

   //--- Restore states for any existing positions
   RebuildPositionStates();

   //--- Sanity log
   LogInfo(StringFormat("Symbol=%s Digits=%d Point=%.5f TickSize=%.5f TickValue=%.5f ContractSize=%.2f MinLot=%.2f MaxLot=%.2f LotStep=%.2f",
            g_symbolName, g_digits, g_point, g_tickSize, g_tickValue, g_contractSize, g_minLot, g_maxLot, g_lotStep));
   LogInfo(StringFormat("Account: balance=%.2f %s, equity=%.2f, leverage=1:%d",
            AccountInfoDouble(ACCOUNT_BALANCE), AccountInfoString(ACCOUNT_CURRENCY),
            AccountInfoDouble(ACCOUNT_EQUITY), AccountInfoInteger(ACCOUNT_LEVERAGE)));
   LogInfo(StringFormat("Strategy mode = %s, Risk/trade = %.2f%%, Daily loss cap = %.2f%%, Dry run = %s",
            EnumToString(InpStrategyMode), InpRiskPercent, InpDailyLossPercent, InpDryRun ? "YES" : "no"));

   //--- Timer for periodic checks (news refresh, daily reset)
   EventSetTimer(30);

   PrintFormat("[%s] Initialized OK. Strategy mode=%s. Symbol=%s.", EA_NAME, EnumToString(InpStrategyMode), g_symbolName);
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| OnDeinit                                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   LogInfo(StringFormat("Deinit reason=%d", reason));
   EventKillTimer();
   ReleaseIndicators();
   CloseLogFile();
}

//+------------------------------------------------------------------+
//| OnTick (entry point, but logic only runs on new bar)             |
//+------------------------------------------------------------------+
void OnTick()
{
   //--- Daily reset check
   datetime today = iTime(g_symbolName, PERIOD_D1, 0);
   if(today != g_currentDay)
   {
      OnDayChange(today);
   }

   //--- Emergency drawdown check (every tick because emergency)
   if(!g_emergencyStopped && CheckEmergencyDrawdown())
   {
      LogError("EMERGENCY: drawdown exceeded threshold — closing all positions & disabling EA.");
      CloseAllPositions("emergency_drawdown");
      g_emergencyStopped = true;
      if(InpAlertOnEmergencyStop)
         Alert("HFM EA Emergency Stop: max drawdown hit. EA disabled.");
      return;
   }
   if(g_emergencyStopped)
      return;

   //--- Daily loss cap (block new trades but keep managing existing)
   if(!g_dailyLimitHit && CheckDailyLossLimit())
   {
      LogWarn("Daily loss limit hit. Pausing new entries hingga reset besok.");
      g_dailyLimitHit = true;
   }

   //--- Position management (trailing, time exit, TP1 partial)
   ManageOpenPositions();

   //--- Strategy A signals (new bar on A entry TF)
   if(InpStrategyMode == STRAT_A_ONLY || InpStrategyMode == STRAT_BOTH)
   {
      datetime barTimeA = iTime(g_symbolName, (ENUM_TIMEFRAMES)InpA_EntryTF, 0);
      if(barTimeA != g_lastBarTimeA)
      {
         g_lastBarTimeA = barTimeA;
         if(!g_dailyLimitHit)
            EvaluateStrategyA();
      }
   }

   //--- Strategy B signals (new bar on B TF)
   if(InpStrategyMode == STRAT_B_ONLY || InpStrategyMode == STRAT_BOTH)
   {
      datetime barTimeB = iTime(g_symbolName, (ENUM_TIMEFRAMES)InpB_TF, 0);
      if(barTimeB != g_lastBarTimeB)
      {
         g_lastBarTimeB = barTimeB;
         if(!g_dailyLimitHit)
            EvaluateStrategyB();
      }
   }
}

//+------------------------------------------------------------------+
//| OnTrade — refresh position state when trades close/modify        |
//+------------------------------------------------------------------+
void OnTrade()
{
   RebuildPositionStates();
   UpdateDailyRealizedPnL();
}

//+------------------------------------------------------------------+
//| OnTimer — periodic housekeeping                                  |
//+------------------------------------------------------------------+
void OnTimer()
{
   // Refresh symbol info (spread changes, etc.)
   g_symbol.RefreshRates();
   // Update peak equity
   double eq = AccountInfoDouble(ACCOUNT_EQUITY);
   if(eq > g_peakEquity) g_peakEquity = eq;
}

//+------------------------------------------------------------------+
//| OnDayChange — reset daily counters                               |
//+------------------------------------------------------------------+
void OnDayChange(datetime newDay)
{
   LogInfo(StringFormat("Day rollover. Yesterday realized PnL = %.2f %s. Resetting daily counters.",
            g_dayRealizedPnL, AccountInfoString(ACCOUNT_CURRENCY)));
   g_currentDay = newDay;
   g_dayStartEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   g_dayRealizedPnL = 0.0;
   g_dailyLimitHit = false;
   // Rotate log file if needed
   if(InpWriteFileLog) { CloseLogFile(); OpenLogFile(); }
}

//+------------------------------------------------------------------+
//| Resolve symbol name across account types                         |
//+------------------------------------------------------------------+
bool ResolveSymbol()
{
   if(StringLen(InpSymbolOverride) > 0)
   {
      g_symbolName = InpSymbolOverride;
      if(SymbolSelect(g_symbolName, true) && SymbolInfoInteger(g_symbolName, SYMBOL_SELECT))
         return true;
      PrintFormat("[INIT] Override symbol '%s' not found in Market Watch.", g_symbolName);
      return false;
   }

   // Try chart symbol first (most reliable when attached to right chart)
   string chartSym = _Symbol;
   if(IsGoldSymbol(chartSym))
   {
      g_symbolName = chartSym;
      return true;
   }

   // Fallback list of common HFM gold symbols
   string candidates[] = {"XAUUSD","XAUUSDc","XAUUSD.E","XAUUSD.","GOLD","GOLDc","GOLD."};
   for(int i = 0; i < ArraySize(candidates); i++)
   {
      if(SymbolSelect(candidates[i], true))
      {
         g_symbolName = candidates[i];
         PrintFormat("[INIT] Auto-detected symbol: %s", g_symbolName);
         return true;
      }
   }
   return false;
}

bool IsGoldSymbol(const string sym)
{
   string upper = sym;
   StringToUpper(upper);
   return (StringFind(upper, "XAU") >= 0 || StringFind(upper, "GOLD") >= 0);
}

//+------------------------------------------------------------------+
//| Init indicator handles                                           |
//+------------------------------------------------------------------+
bool InitIndicators()
{
   // Strategy A
   if(InpStrategyMode == STRAT_A_ONLY || InpStrategyMode == STRAT_BOTH)
   {
      g_hA_TrendEmaFast = iMA(g_symbolName, (ENUM_TIMEFRAMES)InpA_TrendTF, InpA_TrendEmaFast, 0, MODE_EMA, PRICE_CLOSE);
      g_hA_TrendEmaSlow = iMA(g_symbolName, (ENUM_TIMEFRAMES)InpA_TrendTF, InpA_TrendEmaSlow, 0, MODE_EMA, PRICE_CLOSE);
      g_hA_PullbackEma  = iMA(g_symbolName, (ENUM_TIMEFRAMES)InpA_EntryTF, InpA_PullbackEma,  0, MODE_EMA, PRICE_CLOSE);
      g_hA_Rsi          = iRSI(g_symbolName, (ENUM_TIMEFRAMES)InpA_EntryTF, InpA_RsiPeriod, PRICE_CLOSE);
      g_hA_Adx          = iADX(g_symbolName, (ENUM_TIMEFRAMES)InpA_EntryTF, InpA_AdxPeriod);
      g_hA_Atr          = iATR(g_symbolName, (ENUM_TIMEFRAMES)InpA_EntryTF, InpA_AtrPeriod);

      if(g_hA_TrendEmaFast == INVALID_HANDLE || g_hA_TrendEmaSlow == INVALID_HANDLE ||
         g_hA_PullbackEma  == INVALID_HANDLE || g_hA_Rsi == INVALID_HANDLE ||
         g_hA_Adx == INVALID_HANDLE || g_hA_Atr == INVALID_HANDLE)
      {
         Print("[INIT] Strategy A indicator handle invalid.");
         return false;
      }
   }

   // Strategy B
   if(InpStrategyMode == STRAT_B_ONLY || InpStrategyMode == STRAT_BOTH)
   {
      g_hB_TrendEma     = iMA(g_symbolName, (ENUM_TIMEFRAMES)InpB_TF, InpB_TrendEma, 0, MODE_EMA, PRICE_CLOSE);
      g_hB_Rsi          = iRSI(g_symbolName, (ENUM_TIMEFRAMES)InpB_TF, InpB_RsiPeriod, PRICE_CLOSE);
      g_hB_Atr          = iATR(g_symbolName, (ENUM_TIMEFRAMES)InpB_TF, InpB_AtrPeriod);

      if(g_hB_TrendEma == INVALID_HANDLE || g_hB_Rsi == INVALID_HANDLE || g_hB_Atr == INVALID_HANDLE)
      {
         Print("[INIT] Strategy B indicator handle invalid.");
         return false;
      }
   }
   return true;
}

void ReleaseIndicators()
{
   if(g_hA_TrendEmaFast != INVALID_HANDLE) { IndicatorRelease(g_hA_TrendEmaFast); g_hA_TrendEmaFast = INVALID_HANDLE; }
   if(g_hA_TrendEmaSlow != INVALID_HANDLE) { IndicatorRelease(g_hA_TrendEmaSlow); g_hA_TrendEmaSlow = INVALID_HANDLE; }
   if(g_hA_PullbackEma  != INVALID_HANDLE) { IndicatorRelease(g_hA_PullbackEma);  g_hA_PullbackEma  = INVALID_HANDLE; }
   if(g_hA_Rsi          != INVALID_HANDLE) { IndicatorRelease(g_hA_Rsi);          g_hA_Rsi          = INVALID_HANDLE; }
   if(g_hA_Adx          != INVALID_HANDLE) { IndicatorRelease(g_hA_Adx);          g_hA_Adx          = INVALID_HANDLE; }
   if(g_hA_Atr          != INVALID_HANDLE) { IndicatorRelease(g_hA_Atr);          g_hA_Atr          = INVALID_HANDLE; }
   if(g_hB_TrendEma     != INVALID_HANDLE) { IndicatorRelease(g_hB_TrendEma);     g_hB_TrendEma     = INVALID_HANDLE; }
   if(g_hB_Rsi          != INVALID_HANDLE) { IndicatorRelease(g_hB_Rsi);          g_hB_Rsi          = INVALID_HANDLE; }
   if(g_hB_Atr          != INVALID_HANDLE) { IndicatorRelease(g_hB_Atr);          g_hB_Atr          = INVALID_HANDLE; }
}

//+------------------------------------------------------------------+
//| Helper: read 1 indicator value at shift                          |
//+------------------------------------------------------------------+
bool ReadBuffer(int handle, int bufferIndex, int shift, double &outValue)
{
   double tmp[];
   ArraySetAsSeries(tmp, true);
   if(CopyBuffer(handle, bufferIndex, shift, 1, tmp) < 1)
      return false;
   outValue = tmp[0];
   return true;
}

bool ReadBufferN(int handle, int bufferIndex, int shift, int count, double &outArr[])
{
   ArraySetAsSeries(outArr, true);
   ArrayResize(outArr, count);
   if(CopyBuffer(handle, bufferIndex, shift, count, outArr) < count)
      return false;
   return true;
}

//+------------------------------------------------------------------+
//| STRATEGY A: Trend-Pullback                                       |
//+------------------------------------------------------------------+
void EvaluateStrategyA()
{
   if(!CanTradeNow("A")) return;
   if(CountOpenPositionsWithMagic(MAGIC_STRAT_A + InpMagicOffset) >= InpMaxConcurrentPositions) return;

   // Read HTF trend (use shift=1 to use last CLOSED bar — backtest-safe)
   double emaFastHTF, emaSlowHTF;
   if(!ReadBuffer(g_hA_TrendEmaFast, 0, 1, emaFastHTF) ||
      !ReadBuffer(g_hA_TrendEmaSlow, 0, 1, emaSlowHTF))
   {
      LogDebug("A: cannot read HTF EMA values.");
      return;
   }

   double closeHTF = iClose(g_symbolName, (ENUM_TIMEFRAMES)InpA_TrendTF, 1);

   bool bullTrend = (emaFastHTF > emaSlowHTF) && (closeHTF > emaSlowHTF);
   bool bearTrend = (emaFastHTF < emaSlowHTF) && (closeHTF < emaSlowHTF);

   if(!bullTrend && !bearTrend)
   {
      LogDebug("A: no clear trend on HTF.");
      return;
   }

   // Read entry TF values (last closed bar = shift 1)
   double pullbackEma, rsi, adx, atr;
   if(!ReadBuffer(g_hA_PullbackEma, 0, 1, pullbackEma) ||
      !ReadBuffer(g_hA_Rsi,         0, 1, rsi) ||
      !ReadBuffer(g_hA_Adx,         0, 1, adx) ||
      !ReadBuffer(g_hA_Atr,         0, 1, atr))
   {
      LogDebug("A: cannot read entry TF indicator values.");
      return;
   }

   if(adx < InpA_AdxMin)
   {
      LogDebug(StringFormat("A: ADX=%.2f < %.2f (insufficient trend strength).", adx, InpA_AdxMin));
      return;
   }

   if(atr <= 0)
   {
      LogDebug("A: ATR <= 0, skip.");
      return;
   }

   // Check pullback condition: in the last N bars, price touched / went past the pullback EMA
   double lowsArr[], highsArr[];
   ArraySetAsSeries(lowsArr, true);
   ArraySetAsSeries(highsArr, true);
   int lookback = InpA_PullbackLookback;
   if(CopyLow(g_symbolName,  (ENUM_TIMEFRAMES)InpA_EntryTF, 1, lookback, lowsArr) < lookback ||
      CopyHigh(g_symbolName, (ENUM_TIMEFRAMES)InpA_EntryTF, 1, lookback, highsArr) < lookback)
   {
      LogDebug("A: cannot read recent bars for pullback check.");
      return;
   }

   double lastClose = iClose(g_symbolName, (ENUM_TIMEFRAMES)InpA_EntryTF, 1);
   double lastOpen  = iOpen( g_symbolName, (ENUM_TIMEFRAMES)InpA_EntryTF, 1);

   bool pullbackTouchedLong  = false;
   bool pullbackTouchedShort = false;
   for(int i = 0; i < lookback; i++)
   {
      if(lowsArr[i]  <= pullbackEma) pullbackTouchedLong  = true;
      if(highsArr[i] >= pullbackEma) pullbackTouchedShort = true;
   }

   // LONG entry: bull trend + pullback touched + last close > pullback EMA (recross) + bullish candle + RSI > thresh
   if(bullTrend && pullbackTouchedLong && lastClose > pullbackEma && lastClose > lastOpen && rsi > InpA_RsiBullThresh)
   {
      OpenStrategyAPosition(true, atr);
      return;
   }

   // SHORT entry: bear trend + pullback touched + last close < pullback EMA + bearish candle + RSI < thresh
   if(bearTrend && pullbackTouchedShort && lastClose < pullbackEma && lastClose < lastOpen && rsi < InpA_RsiBearThresh)
   {
      OpenStrategyAPosition(false, atr);
      return;
   }

   LogDebug(StringFormat("A: no signal. bull=%d bear=%d rsi=%.2f adx=%.2f", bullTrend, bearTrend, rsi, adx));
}

void OpenStrategyAPosition(bool isLong, double atr)
{
   g_symbol.RefreshRates();
   double price  = isLong ? g_symbol.Ask() : g_symbol.Bid();
   double slDist = InpA_AtrSlMultiplier * atr;
   if(slDist <= 0) return;

   double sl   = isLong ? price - slDist : price + slDist;
   double tp2  = isLong ? price + InpA_TP2_R * slDist : price - InpA_TP2_R * slDist;

   // Position size from risk manager
   double lots = CalculateLotSize(slDist);
   if(lots <= 0)
   {
      LogInfo(StringFormat("A: lot too small atau risk math fail. slDist=%.5f atr=%.5f", slDist, atr));
      return;
   }

   string comment = StringFormat("A_%s_atr%.2f", isLong ? "L" : "S", atr);
   if(!ExecuteOpen(isLong, lots, sl, tp2, MAGIC_STRAT_A + InpMagicOffset, comment, atr, true))
   {
      LogError(StringFormat("A: open failed err=%d", GetLastError()));
   }
}

//+------------------------------------------------------------------+
//| STRATEGY B: RSI(2) Mean Reversion                                |
//+------------------------------------------------------------------+
void EvaluateStrategyB()
{
   if(!CanTradeNow("B")) return;
   if(CountOpenPositionsWithMagic(MAGIC_STRAT_B + InpMagicOffset) >= InpMaxConcurrentPositions) return;

   double ema, rsi, atr;
   if(!ReadBuffer(g_hB_TrendEma, 0, 1, ema) ||
      !ReadBuffer(g_hB_Rsi,      0, 1, rsi) ||
      !ReadBuffer(g_hB_Atr,      0, 1, atr))
   {
      LogDebug("B: cannot read indicator values.");
      return;
   }
   if(atr <= 0) return;

   double lastClose = iClose(g_symbolName, (ENUM_TIMEFRAMES)InpB_TF, 1);
   double lastOpen  = iOpen( g_symbolName, (ENUM_TIMEFRAMES)InpB_TF, 1);

   bool aboveTrend = (lastClose > ema);
   bool belowTrend = (lastClose < ema);

   bool wantLong  = aboveTrend && rsi < InpB_RsiOversold;
   bool wantShort = belowTrend && rsi > InpB_RsiOverbought;

   if(InpB_RequireCandlePattern)
   {
      if(wantLong  && !(lastClose > lastOpen)) { LogDebug("B: long signal but no bullish candle."); return; }
      if(wantShort && !(lastClose < lastOpen)) { LogDebug("B: short signal but no bearish candle."); return; }
   }

   if(wantLong)  { OpenStrategyBPosition(true,  atr); return; }
   if(wantShort) { OpenStrategyBPosition(false, atr); return; }

   LogDebug(StringFormat("B: no signal. rsi=%.2f above=%d below=%d", rsi, aboveTrend, belowTrend));
}

void OpenStrategyBPosition(bool isLong, double atr)
{
   g_symbol.RefreshRates();
   double price  = isLong ? g_symbol.Ask() : g_symbol.Bid();
   double slDist = InpB_AtrSlMultiplier * atr;
   double tpDist = InpB_AtrTpMultiplier * atr;
   if(slDist <= 0) return;

   double sl = isLong ? price - slDist : price + slDist;
   double tp = isLong ? price + tpDist : price - tpDist;

   double lots = CalculateLotSize(slDist);
   if(lots <= 0)
   {
      LogInfo(StringFormat("B: lot too small atau risk math fail. slDist=%.5f atr=%.5f", slDist, atr));
      return;
   }

   string comment = StringFormat("B_%s_atr%.2f", isLong ? "L" : "S", atr);
   if(!ExecuteOpen(isLong, lots, sl, tp, MAGIC_STRAT_B + InpMagicOffset, comment, atr, false))
   {
      LogError(StringFormat("B: open failed err=%d", GetLastError()));
   }
}

//+------------------------------------------------------------------+
//| RISK MANAGER: calculate lot size                                 |
//+------------------------------------------------------------------+
double CalculateLotSize(double slDistanceInPrice)
{
   if(slDistanceInPrice <= 0) return 0;
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(equity <= 0) return 0;

   double riskAmount = equity * InpRiskPercent / 100.0;

   // refresh tick value (may change with account currency vs symbol quote)
   g_tickValue    = SymbolInfoDouble(g_symbolName, SYMBOL_TRADE_TICK_VALUE);
   g_tickSize     = SymbolInfoDouble(g_symbolName, SYMBOL_TRADE_TICK_SIZE);
   g_contractSize = SymbolInfoDouble(g_symbolName, SYMBOL_TRADE_CONTRACT_SIZE);

   if(g_tickSize <= 0 || g_tickValue <= 0)
   {
      LogError(StringFormat("RiskManager: invalid tickSize=%.5f or tickValue=%.5f", g_tickSize, g_tickValue));
      return 0;
   }

   double ticks = slDistanceInPrice / g_tickSize;
   if(ticks <= 0) return 0;

   // value lost per 1 lot if SL hit = ticks * tickValue (per 1 lot)
   double valuePerLotAtSl = ticks * g_tickValue;
   if(valuePerLotAtSl <= 0) return 0;

   double rawLot = riskAmount / valuePerLotAtSl;

   // Normalize to lot step
   double normLot = MathFloor(rawLot / g_lotStep) * g_lotStep;

   if(normLot < g_minLot)
   {
      LogInfo(StringFormat("RiskManager: rawLot=%.4f below minLot=%.2f → skip. (equity=%.2f, risk=%.4f, slDist=%.5f, ticks=%.1f, valuePerLot=%.5f)",
              rawLot, g_minLot, equity, riskAmount, slDistanceInPrice, ticks, valuePerLotAtSl));
      return 0;
   }
   if(normLot > g_maxLot)
   {
      LogWarn(StringFormat("RiskManager: rawLot=%.4f above maxLot=%.2f → capping.", rawLot, g_maxLot));
      normLot = g_maxLot;
   }

   // Margin check
   double price = SymbolInfoDouble(g_symbolName, SYMBOL_ASK);
   double marginRequired = 0;
   if(!OrderCalcMargin(ORDER_TYPE_BUY, g_symbolName, normLot, price, marginRequired))
   {
      LogError("RiskManager: OrderCalcMargin failed");
      return 0;
   }
   double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   if(marginRequired > freeMargin * 0.9)
   {
      LogWarn(StringFormat("RiskManager: margin %.2f exceeds 90%% of free margin %.2f → skip.", marginRequired, freeMargin));
      return 0;
   }

   return normLot;
}

//+------------------------------------------------------------------+
//| ORDER EXECUTION                                                  |
//+------------------------------------------------------------------+
bool ExecuteOpen(bool isLong, double lots, double sl, double tp, int magic, string comment, double atrAtEntry, bool isStrategyA)
{
   if(InpDryRun)
   {
      LogInfo(StringFormat("[DRY RUN] would open %s %.2f lot @market, sl=%.2f tp=%.2f magic=%d (%s)",
              isLong ? "BUY" : "SELL", lots, sl, tp, magic, comment));
      return true;
   }

   g_trade.SetExpertMagicNumber(magic);
   g_trade.SetDeviationInPoints((ulong)InpSlippagePoints);
   g_symbol.RefreshRates();

   double price = isLong ? g_symbol.Ask() : g_symbol.Bid();
   bool ok = false;
   for(int attempt = 1; attempt <= InpMaxRetries && !ok; attempt++)
   {
      if(isLong)
         ok = g_trade.Buy(lots, g_symbolName, price, sl, tp, comment);
      else
         ok = g_trade.Sell(lots, g_symbolName, price, sl, tp, comment);
      if(!ok)
      {
         uint retcode = g_trade.ResultRetcode();
         LogWarn(StringFormat("ExecuteOpen attempt %d/%d failed retcode=%u (%s). Retry in %d ms.",
                 attempt, InpMaxRetries, retcode, g_trade.ResultRetcodeDescription(), InpRetryDelayMs));
         Sleep(InpRetryDelayMs);
         g_symbol.RefreshRates();
         price = isLong ? g_symbol.Ask() : g_symbol.Bid();
      }
   }
   if(!ok)
   {
      LogError(StringFormat("ExecuteOpen FAILED after %d attempts.", InpMaxRetries));
      return false;
   }

   ulong ticket = g_trade.ResultOrder();
   LogInfo(StringFormat("OPEN %s %.2f lot %s @%.5f sl=%.5f tp=%.5f ticket=%I64u magic=%d atr=%.5f",
           isLong ? "BUY" : "SELL", lots, g_symbolName, price, sl, tp, ticket, magic, atrAtEntry));

   if(InpAlertOnEntry) Alert(StringFormat("HFM EA OPEN %s %.2f %s", isLong ? "BUY" : "SELL", lots, g_symbolName));

   // Record state for strategy A (which needs TP1 partial + trail)
   if(isStrategyA)
   {
      RecordStrategyAState(ticket, isLong, lots, price, sl, tp, atrAtEntry);
   }

   return true;
}

void RecordStrategyAState(ulong ticket, bool isLong, double lots, double entry, double sl, double tp2, double atr)
{
   double riskDist = MathAbs(entry - sl);
   double tp1Price = isLong ? entry + InpA_TP1_R * riskDist : entry - InpA_TP1_R * riskDist;

   PositionState st;
   st.ticket       = ticket;
   st.magic        = MAGIC_STRAT_A + InpMagicOffset;
   st.initialLot   = lots;
   st.initialSL    = sl;
   st.initialTP    = tp2;
   st.entryPrice   = entry;
   st.riskDistance = riskDist;
   st.tp1Done      = false;
   st.tp1Price     = tp1Price;
   st.tp2Price     = tp2;
   st.openTime     = TimeCurrent();
   st.isLong       = isLong;

   int n = ArraySize(g_states);
   ArrayResize(g_states, n + 1);
   g_states[n] = st;
}

//+------------------------------------------------------------------+
//| Manage open positions: TP1 partial, trail, time exit             |
//+------------------------------------------------------------------+
void ManageOpenPositions()
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!g_position.SelectByIndex(i)) continue;
      if(g_position.Symbol() != g_symbolName) continue;

      ulong  ticket = g_position.Ticket();
      int    magic  = (int)g_position.Magic();
      bool   isLong = (g_position.PositionType() == POSITION_TYPE_BUY);
      double curLot = g_position.Volume();
      double openPrice = g_position.PriceOpen();
      double curSL  = g_position.StopLoss();
      double curTP  = g_position.TakeProfit();
      datetime openTime = (datetime)g_position.Time();

      bool isStrategyA = (magic == MAGIC_STRAT_A + InpMagicOffset);
      bool isStrategyB = (magic == MAGIC_STRAT_B + InpMagicOffset);
      if(!isStrategyA && !isStrategyB) continue;

      g_symbol.RefreshRates();
      double bid = g_symbol.Bid();
      double ask = g_symbol.Ask();
      double curMarket = isLong ? bid : ask;

      // Time-based exit
      int maxHoldMin = isStrategyA ? InpA_MaxHoldMinutes : InpB_MaxHoldMinutes;
      if(maxHoldMin > 0 && TimeCurrent() - openTime >= (datetime)(maxHoldMin * 60))
      {
         LogInfo(StringFormat("Time exit: closing ticket=%I64u (held %d min)", ticket, (int)((TimeCurrent() - openTime) / 60)));
         g_trade.PositionClose(ticket);
         continue;
      }

      // Strategy A: TP1 partial + trailing chandelier
      if(isStrategyA)
      {
         int idx = FindStateIndex(ticket);
         if(idx < 0)
         {
            // State lost (e.g. EA restarted); reconstruct conservatively
            double riskDist = MathAbs(openPrice - (curSL > 0 ? curSL : openPrice));
            if(riskDist > 0)
            {
               double tp1Price = isLong ? openPrice + InpA_TP1_R * riskDist : openPrice - InpA_TP1_R * riskDist;
               PositionState st;
               st.ticket = ticket; st.magic = magic; st.initialLot = curLot;
               st.initialSL = curSL > 0 ? curSL : 0; st.initialTP = curTP > 0 ? curTP : 0;
               st.entryPrice = openPrice; st.riskDistance = riskDist;
               st.tp1Done = false; st.tp1Price = tp1Price;
               st.tp2Price = curTP > 0 ? curTP : (isLong ? openPrice + InpA_TP2_R * riskDist : openPrice - InpA_TP2_R * riskDist);
               st.openTime = openTime; st.isLong = isLong;
               int n = ArraySize(g_states); ArrayResize(g_states, n + 1); g_states[n] = st;
               idx = n;
            }
         }
         if(idx >= 0)
         {
            ManageStrategyAPosition(idx, curMarket, curSL, curTP, curLot, isLong, ticket);
         }
      }
      // Strategy B: fixed TP/SL — no management needed. (Time exit handled above.)
   }
}

void ManageStrategyAPosition(int stateIdx, double curMarket, double curSL, double curTP, double curLot, bool isLong, ulong ticket)
{
   PositionState st = g_states[stateIdx];

   // Check TP1 hit (partial close + move SL to BE)
   if(!st.tp1Done)
   {
      bool tp1Hit = (isLong && curMarket >= st.tp1Price) || (!isLong && curMarket <= st.tp1Price);
      if(tp1Hit)
      {
         double partialLot = NormalizeLot(curLot * InpA_PartialPct / 100.0);
         if(partialLot >= g_minLot && partialLot < curLot)
         {
            if(g_trade.PositionClosePartial(ticket, partialLot))
            {
               LogInfo(StringFormat("TP1 hit (A): partial close %.2f lot of ticket=%I64u @market=%.5f",
                       partialLot, ticket, curMarket));

               // Move SL to BE+spread
               if(InpA_MoveSlToBeAtTp1)
               {
                  double spread = (g_symbol.Ask() - g_symbol.Bid());
                  double beSL = isLong ? st.entryPrice + spread : st.entryPrice - spread;
                  if(g_trade.PositionModify(ticket, beSL, curTP))
                  {
                     LogInfo(StringFormat("SL moved to BE+spread: ticket=%I64u newSL=%.5f", ticket, beSL));
                  }
               }
               st.tp1Done = true;
               g_states[stateIdx] = st;
            }
            else
            {
               LogWarn(StringFormat("TP1 partial close failed err=%u (%s)",
                       g_trade.ResultRetcode(), g_trade.ResultRetcodeDescription()));
            }
         }
         else
         {
            // Cannot partial close (rounding too small) — close fully at TP1
            LogInfo(StringFormat("TP1 hit but partialLot %.2f < minLot %.2f; closing full position.", partialLot, g_minLot));
            g_trade.PositionClose(ticket);
            return;
         }
      }
   }
   else
   {
      // Trailing chandelier after TP1
      double atrNow = 0;
      if(ReadBuffer(g_hA_Atr, 0, 0, atrNow) && atrNow > 0)
      {
         double trailDist = InpA_TrailAtrMult * atrNow;
         double newSL = isLong ? curMarket - trailDist : curMarket + trailDist;
         bool tighter = isLong ? newSL > curSL : newSL < curSL;
         if(tighter && MathAbs(newSL - curSL) >= g_point * 5) // avoid tiny modifies
         {
            if(g_trade.PositionModify(ticket, newSL, curTP))
            {
               LogDebug(StringFormat("Trail: ticket=%I64u newSL=%.5f (was %.5f) trailDist=%.5f",
                       ticket, newSL, curSL, trailDist));
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Find state index by ticket                                       |
//+------------------------------------------------------------------+
int FindStateIndex(ulong ticket)
{
   for(int i = 0; i < ArraySize(g_states); i++)
      if(g_states[i].ticket == ticket) return i;
   return -1;
}

//+------------------------------------------------------------------+
//| Rebuild position states from open positions (after restart/trade)|
//+------------------------------------------------------------------+
void RebuildPositionStates()
{
   // Remove states for tickets that no longer exist
   for(int i = ArraySize(g_states) - 1; i >= 0; i--)
   {
      if(!PositionSelectByTicket(g_states[i].ticket))
      {
         ArrayRemove(g_states, i, 1);
      }
   }
}

//+------------------------------------------------------------------+
//| FILTERS                                                          |
//+------------------------------------------------------------------+
bool CanTradeNow(string strategyTag)
{
   if(g_emergencyStopped) return false;
   if(g_dailyLimitHit)    return false;
   if(!IsAllowedSession()) { LogDebug(strategyTag + ": outside trading session."); return false; }
   if(IsFridayClosing())   { LogDebug(strategyTag + ": near Friday close."); return false; }
   if(InpUseNewsFilter && IsNewsBlackout()) { LogDebug(strategyTag + ": news blackout."); return false; }
   if(!IsSpreadOk())       { LogDebug(strategyTag + ": spread too wide."); return false; }
   return true;
}

bool IsAllowedSession()
{
   if(!InpUseSessionFilter) return true;
   MqlDateTime t;
   TimeGMT(t);  // use GMT to match UTC-based session hours
   int h = t.hour;

   bool inAsia   = HourInRange(h, InpAsiaStartHour,   InpAsiaEndHour);
   bool inLondon = HourInRange(h, InpLondonStartHour, InpLondonEndHour);
   bool inNY     = HourInRange(h, InpNYStartHour,     InpNYEndHour);

   if(inLondon && InpTradeLondon) return true;
   if(inNY     && InpTradeNY)     return true;
   if(inAsia   && InpTradeAsia)   return true;
   return false;
}

bool HourInRange(int hour, int startH, int endH)
{
   if(startH <= endH)
      return (hour >= startH && hour < endH);
   else
      // Wrap around midnight (e.g. Asia 23 -> 6)
      return (hour >= startH || hour < endH);
}

bool IsFridayClosing()
{
   if(!InpAvoidFridayClose) return false;
   MqlDateTime t;
   TimeGMT(t);
   // Friday = 5. Avoid trading after 21:00 GMT Friday (broker closes 22:00 typically)
   if(t.day_of_week == 5 && t.hour >= 21) return true;
   return false;
}

bool IsSpreadOk()
{
   g_symbol.RefreshRates();
   long spreadPts = SymbolInfoInteger(g_symbolName, SYMBOL_SPREAD);
   if(spreadPts > 0 && spreadPts <= InpMaxSpreadPoints) return true;
   if(spreadPts == 0) // floating spread sometimes returns 0; compute manually
   {
      double bid = g_symbol.Bid(), ask = g_symbol.Ask();
      double sp = (ask - bid) / g_point;
      return (sp <= InpMaxSpreadPoints);
   }
   return false;
}

//+------------------------------------------------------------------+
//| News filter via MqlCalendar API (fallback: pass-through if API fails) |
//+------------------------------------------------------------------+
bool IsNewsBlackout()
{
   // Query upcoming + recent high-impact events for filtered currencies
   datetime now    = TimeCurrent();
   datetime tFrom  = now - InpNewsBlackoutMinAfter * 60;
   datetime tTo    = now + InpNewsBlackoutMinBefore * 60;

   string currencies[];
   ArrayResize(currencies, 0);
   if(InpFilterUSD) AppendString(currencies, "USD");
   if(InpFilterEUR) AppendString(currencies, "EUR");
   if(InpFilterGBP) AppendString(currencies, "GBP");

   for(int c = 0; c < ArraySize(currencies); c++)
   {
      MqlCalendarValue values[];
      if(CalendarValueHistory(values, tFrom, tTo, NULL, currencies[c]))
      {
         for(int i = 0; i < ArraySize(values); i++)
         {
            MqlCalendarEvent ev;
            if(CalendarEventById(values[i].event_id, ev))
            {
               if(ev.importance == CALENDAR_IMPORTANCE_HIGH)
               {
                  // event time within blackout window?
                  datetime evTime = values[i].time;
                  if(evTime >= now - InpNewsBlackoutMinAfter * 60 &&
                     evTime <= now + InpNewsBlackoutMinBefore * 60)
                  {
                     LogDebug(StringFormat("News blackout: %s %s @%s", currencies[c], ev.name, TimeToString(evTime)));
                     return true;
                  }
               }
            }
         }
      }
   }
   return false;
}

void AppendString(string &arr[], string val)
{
   int n = ArraySize(arr);
   ArrayResize(arr, n + 1);
   arr[n] = val;
}

//+------------------------------------------------------------------+
//| Position counters                                                |
//+------------------------------------------------------------------+
int CountOpenPositionsWithMagic(int magic)
{
   int cnt = 0;
   for(int i = 0; i < PositionsTotal(); i++)
   {
      if(!g_position.SelectByIndex(i)) continue;
      if(g_position.Symbol() != g_symbolName) continue;
      if((int)g_position.Magic() == magic) cnt++;
   }
   return cnt;
}

int CountOpenPositionsAllMagic()
{
   return CountOpenPositionsWithMagic(MAGIC_STRAT_A + InpMagicOffset)
        + CountOpenPositionsWithMagic(MAGIC_STRAT_B + InpMagicOffset);
}

void CloseAllPositions(string reason)
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!g_position.SelectByIndex(i)) continue;
      if(g_position.Symbol() != g_symbolName) continue;
      int magic = (int)g_position.Magic();
      if(magic != MAGIC_STRAT_A + InpMagicOffset && magic != MAGIC_STRAT_B + InpMagicOffset) continue;
      ulong tk = g_position.Ticket();
      if(g_trade.PositionClose(tk))
         LogInfo(StringFormat("Close ticket=%I64u reason=%s", tk, reason));
      else
         LogError(StringFormat("Close failed ticket=%I64u err=%u", tk, g_trade.ResultRetcode()));
   }
}

//+------------------------------------------------------------------+
//| DAILY LOSS & EMERGENCY DD                                        |
//+------------------------------------------------------------------+
void UpdateDailyRealizedPnL()
{
   // Sum closed deals today (for current symbol & our magic numbers)
   datetime startOfDay = (datetime)iTime(g_symbolName, PERIOD_D1, 0);
   if(!HistorySelect(startOfDay, TimeCurrent() + 1)) return;
   double pnl = 0;
   int total = HistoryDealsTotal();
   for(int i = 0; i < total; i++)
   {
      ulong dealTicket = HistoryDealGetTicket(i);
      if(dealTicket == 0) continue;
      string sym = HistoryDealGetString(dealTicket, DEAL_SYMBOL);
      if(sym != g_symbolName) continue;
      long magic = HistoryDealGetInteger(dealTicket, DEAL_MAGIC);
      if(magic != MAGIC_STRAT_A + InpMagicOffset && magic != MAGIC_STRAT_B + InpMagicOffset) continue;
      pnl += HistoryDealGetDouble(dealTicket, DEAL_PROFIT)
           + HistoryDealGetDouble(dealTicket, DEAL_SWAP)
           + HistoryDealGetDouble(dealTicket, DEAL_COMMISSION);
   }
   g_dayRealizedPnL = pnl;
}

bool CheckDailyLossLimit()
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double unrealized = equity - g_dayStartEquity - g_dayRealizedPnL;
   double totalToday = g_dayRealizedPnL + unrealized;
   double lossLimitAbs = -g_dayStartEquity * InpDailyLossPercent / 100.0;
   bool hit = (totalToday <= lossLimitAbs);
   if(hit)
   {
      LogWarn(StringFormat("DailyLossLimit hit: today PnL=%.2f, threshold=%.2f, startEquity=%.2f",
              totalToday, lossLimitAbs, g_dayStartEquity));
   }
   return hit;
}

bool CheckEmergencyDrawdown()
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(g_peakEquity <= 0) return false;
   double ddPct = (g_peakEquity - equity) / g_peakEquity * 100.0;
   return (ddPct >= InpEmergencyDrawdownPct);
}

//+------------------------------------------------------------------+
//| UTILITIES                                                        |
//+------------------------------------------------------------------+
double NormalizeLot(double lot)
{
   double step = g_lotStep > 0 ? g_lotStep : 0.01;
   double normalized = MathFloor(lot / step) * step;
   normalized = MathMax(normalized, g_minLot);
   normalized = MathMin(normalized, g_maxLot);
   return NormalizeDouble(normalized, 2);
}

//+------------------------------------------------------------------+
//| LOGGER                                                           |
//+------------------------------------------------------------------+
void OpenLogFile()
{
   MqlDateTime t;
   TimeCurrent(t);
   g_logFileName = StringFormat("HFM_XAUUSD_EA_%04d%02d%02d.log", t.year, t.mon, t.day);
   g_logFileHandle = FileOpen(g_logFileName, FILE_WRITE | FILE_READ | FILE_TXT | FILE_SHARE_READ | FILE_ANSI);
   if(g_logFileHandle != INVALID_HANDLE)
   {
      FileSeek(g_logFileHandle, 0, SEEK_END);
      string banner = StringFormat("\n=== %s v%s session start at %s ===\n", EA_NAME, EA_VERSION, TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS));
      FileWriteString(g_logFileHandle, banner);
   }
}

void CloseLogFile()
{
   if(g_logFileHandle != INVALID_HANDLE)
   {
      FileWriteString(g_logFileHandle, StringFormat("=== session end at %s ===\n", TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS)));
      FileClose(g_logFileHandle);
      g_logFileHandle = INVALID_HANDLE;
   }
}

void LogWrite(string level, string msg)
{
   string line = StringFormat("[%s] [%s] %s", TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS), level, msg);
   if(InpPrintToExperts) Print(line);
   if(InpWriteFileLog && g_logFileHandle != INVALID_HANDLE)
   {
      FileWriteString(g_logFileHandle, line + "\n");
      FileFlush(g_logFileHandle);
   }
}

void LogError(string msg) { if(InpLogLevel >= LOG_ERROR) LogWrite("ERROR", msg); }
void LogWarn (string msg) { if(InpLogLevel >= LOG_WARN ) LogWrite("WARN",  msg); }
void LogInfo (string msg) { if(InpLogLevel >= LOG_INFO ) LogWrite("INFO",  msg); }
void LogDebug(string msg) { if(InpLogLevel >= LOG_DEBUG) LogWrite("DEBUG", msg); }

//+------------------------------------------------------------------+
//| End of file                                                      |
//+------------------------------------------------------------------+
