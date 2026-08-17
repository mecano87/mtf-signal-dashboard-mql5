# MTF Signal Dashboard — MQL5 Indicator

**Language:** MQL5 (MetaTrader 5 native)  
**Type:** Custom Indicator (.mq5)  
**Author:** Mohammed Ryiadh

## What It Does

Displays a live multi-timeframe signal panel directly on your MT5 chart.
No external tools needed — compiled and runs natively inside MetaTrader 5.

Shows EMA + RSI + MACD confluence for 4 configurable timeframes, with a
final summary signal (BUY / SELL / NEUTRAL) and agreement count.

## Panel Preview

```
┌──────────────────────────────┐
│  MTF SIGNAL DASHBOARD        │
│  TIMEFRAME    SIGNAL         │
│  M15          ▲ BUY          │
│  H1           ▲ BUY          │
│  H4           ● NEUTRAL      │
│  D1           ▼ SELL         │
├──────────────────────────────│
│  SIGNAL:  ▲ BUY (2/4)        │
└──────────────────────────────┘
```

## Installation

1. Copy `MTF_SignalDashboard.mq5` to:
   `[MT5 data folder]\MQL5\Indicators\`
2. Open MetaEditor → compile the file (F7)
3. Drag the indicator onto any chart from the Navigator panel

## Input Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| InpTF1–4 | M15/H1/H4/D1 | Four timeframes to analyze |
| InpEMAFast | 20 | Fast EMA period |
| InpEMASlow | 50 | Slow EMA period |
| InpRSIPer | 14 | RSI period |
| InpRSI_OB | 65 | RSI overbought level |
| InpRSI_OS | 35 | RSI oversold level |
| InpX / InpY | 10 / 30 | Panel position (pixels) |

## Signal Logic

Each timeframe votes BUY or SELL based on:
- **EMA**: Fast > Slow (1.001 threshold to filter noise)
- **RSI**: Below OS level = BUY, above OB level = SELL
- **MACD histogram**: Rising positive = BUY, falling negative = SELL

Majority vote (2 of 3 indicators) determines each timeframe's signal.
Final summary requires majority of timeframes to agree.
