//+------------------------------------------------------------------+
//|  MTF Signal Dashboard                                            |
//|  Calculates EMA/RSI/MACD directly from price — no async handles |
//|  Author  : Mohammed Ryiadh  |  Version : 2.0                    |
//+------------------------------------------------------------------+
#property copyright   "Mohammed Ryiadh"
#property version     "2.00"
#property description "Multi-Timeframe Signal Dashboard"
#property indicator_chart_window
#property indicator_plots 0

input group             "=== Timeframes ==="
input ENUM_TIMEFRAMES   InpTF1      = PERIOD_M15;
input ENUM_TIMEFRAMES   InpTF2      = PERIOD_H1;
input ENUM_TIMEFRAMES   InpTF3      = PERIOD_H4;
input ENUM_TIMEFRAMES   InpTF4      = PERIOD_D1;

input group             "=== Indicator Settings ==="
input int               InpEMAFast  = 20;
input int               InpEMASlow  = 50;
input int               InpRSIPer   = 14;
input double            InpRSI_OB   = 65.0;
input double            InpRSI_OS   = 35.0;
input int               InpMACDFast = 12;
input int               InpMACDSlow = 26;
input int               InpMACDSig  = 9;

input group             "=== Panel ==="
input int               InpX        = 10;
input int               InpY        = 30;
input int               InpFontSz   = 9;
input color             InpBuyClr   = clrLimeGreen;
input color             InpSellClr  = clrOrangeRed;
input color             InpNeutClr  = C'140,140,140';
input color             InpBgClr    = C'18,18,18';
input color             InpBordClr  = C'55,55,55';

#define N_TF 4
ENUM_TIMEFRAMES g_tfs[N_TF];
string          g_tf_names[N_TF];
const string    PFX     = "MTFD_";
const int       BARS    = 150;
const int       PNL_W   = 195;
const int       PNL_H   = 148;
const int       ROW_H   = 18;

//+------------------------------------------------------------------+
//| Math helpers — direct calculation, no handles                    |
//+------------------------------------------------------------------+
void EMAArray(const double &src[], int n, int period, double &out[])
{
   ArrayResize(out, n);
   ArrayInitialize(out, 0.0);
   if(n < period) return;
   double k = 2.0 / (period + 1.0), val = 0.0;
   for(int i = 0; i < period; i++) val += src[i];
   val /= period;
   out[period - 1] = val;
   for(int i = period; i < n; i++) { val = src[i]*k + val*(1.0-k); out[i] = val; }
}

double EMALast(const double &src[], int n, int period)
{
   if(n < period) return 0.0;
   double k = 2.0/(period+1.0), val = 0.0;
   for(int i = 0; i < period; i++) val += src[i];
   val /= period;
   for(int i = period; i < n; i++) val = src[i]*k + val*(1.0-k);
   return val;
}

double RSILast(const double &close[], int n, int period)
{
   if(n < period + 1) return 50.0;
   double ag = 0.0, al = 0.0;
   for(int i = 1; i <= period; i++)
   {
      double d = close[i] - close[i-1];
      if(d > 0) ag += d; else al -= d;
   }
   ag /= period; al /= period;
   for(int i = period + 1; i < n; i++)
   {
      double d = close[i] - close[i-1];
      double g = (d > 0) ? d : 0.0;
      double l = (d < 0) ? -d : 0.0;
      ag = (ag*(period-1) + g) / period;
      al = (al*(period-1) + l) / period;
   }
   if(al == 0.0) return 100.0;
   return 100.0 - 100.0/(1.0 + ag/al);
}

bool MACDHist2(const double &close[], int n,
               int fast, int slow, int sig_p,
               double &hc, double &hp)
{
   hc = 0.0; hp = 0.0;
   int need = slow + sig_p + 3;
   if(n < need) return false;

   double ef[], es[];
   EMAArray(close, n, fast, ef);
   EMAArray(close, n, slow, es);

   // MACD line valid from index (slow-1)
   int start     = slow - 1;
   int macd_size = n - start;
   if(macd_size < sig_p + 2) return false;

   double ml[];
   ArrayResize(ml, macd_size);
   for(int i = 0; i < macd_size; i++) ml[i] = ef[start+i] - es[start+i];

   double sl[];
   EMAArray(ml, macd_size, sig_p, sl);

   int last = macd_size - 1;
   if(sl[last] == 0.0 || sl[last-1] == 0.0) return false;

   hc = ml[last]   - sl[last];
   hp = ml[last-1] - sl[last-1];
   return true;
}

//+------------------------------------------------------------------+
//| Calculate signal for one timeframe — pure price math             |
//+------------------------------------------------------------------+
string CalcSignal(ENUM_TIMEFRAMES tf)
{
   double close[];
   ArraySetAsSeries(close, false);
   int copied = CopyClose(_Symbol, tf, 0, BARS, close);
   if(copied < InpEMASlow + InpMACDSig + 5) return "...";

   double ef  = EMALast(close, copied, InpEMAFast);
   double es  = EMALast(close, copied, InpEMASlow);
   double rsi = RSILast(close, copied, InpRSIPer);
   double hc, hp;
   bool   macd_ok = MACDHist2(close, copied, InpMACDFast, InpMACDSlow, InpMACDSig, hc, hp);

   int votes = 0;

   // EMA
   if(ef > es * 1.001)      votes++;
   else if(ef < es * 0.999) votes--;

   // RSI
   if(rsi < InpRSI_OS)      votes++;
   else if(rsi > InpRSI_OB) votes--;

   // MACD histogram direction
   if(macd_ok)
   {
      if(hc > 0.0 && hc > hp)      votes++;
      else if(hc < 0.0 && hc < hp) votes--;
   }

   if(votes >= 2)       return "▲ BUY";
   else if(votes <= -2) return "▼ SELL";
   return "● NEUTRAL";
}

//+------------------------------------------------------------------+
int OnInit()
{
   g_tfs[0]=InpTF1; g_tfs[1]=InpTF2; g_tfs[2]=InpTF3; g_tfs[3]=InpTF4;
   g_tf_names[0]=TFStr(InpTF1); g_tf_names[1]=TFStr(InpTF2);
   g_tf_names[2]=TFStr(InpTF3); g_tf_names[3]=TFStr(InpTF4);
   BuildPanel();
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason) { ObjectsDeleteAll(0,PFX); ChartRedraw(); }

int OnCalculate(const int rates_total, const int prev_calculated,
                const datetime &time[], const double &open[],
                const double &high[], const double &low[], const double &close[],
                const long &tv[], const long &vol[], const int &spread[])
{
   RefreshPanel();
   return rates_total;
}

//+------------------------------------------------------------------+
void RefreshPanel()
{
   int buys = 0, sells = 0;
   for(int i = 0; i < N_TF; i++)
   {
      string sig = CalcSignal(g_tfs[i]);
      color  clr = SigColor(sig);
      SetLbl(PFX+"TF_" +IntegerToString(i), g_tf_names[i], clrWhite);
      SetLbl(PFX+"SIG_"+IntegerToString(i), sig,           clr);
      if(sig=="▲ BUY")  buys++;
      if(sig=="▼ SELL") sells++;
   }
   string stxt; color sclr;
   if(buys > sells)
      { stxt="▲ BUY  ("+IntegerToString(buys)+"/"+IntegerToString(N_TF)+")";  sclr=InpBuyClr; }
   else if(sells > buys)
      { stxt="▼ SELL ("+IntegerToString(sells)+"/"+IntegerToString(N_TF)+")"; sclr=InpSellClr; }
   else
      { stxt="◆ NEUTRAL"; sclr=InpNeutClr; }
   SetLbl(PFX+"SVAL", stxt, sclr);
   ChartRedraw();
}

//+------------------------------------------------------------------+
void BuildPanel()
{
   MkRect(PFX+"BG", InpX, InpY, PNL_W, PNL_H, InpBgClr, InpBordClr);
   MkLbl(PFX+"HDR",    "MTF SIGNAL DASHBOARD",
         InpX+8, InpY+6,  InpFontSz-1, C'180,180,180');
   MkLbl(PFX+"CHDR_TF","TIMEFRAME",
         InpX+8, InpY+24, InpFontSz-1, C'90,90,90');
   MkLbl(PFX+"CHDR_SG","SIGNAL",
         InpX+68,InpY+24, InpFontSz-1, C'90,90,90');
   for(int i = 0; i < N_TF; i++)
   {
      int y = InpY + 44 + i*ROW_H;
      MkLbl(PFX+"TF_" +IntegerToString(i), "---", InpX+8,  y, InpFontSz, clrWhite);
      MkLbl(PFX+"SIG_"+IntegerToString(i), "---", InpX+68, y, InpFontSz, InpNeutClr);
   }
   MkRect(PFX+"SEP", InpX+4, InpY+PNL_H-28, PNL_W-8, 1, InpBordClr, InpBordClr);
   MkLbl(PFX+"SLBL","SIGNAL:", InpX+8,  InpY+PNL_H-20, InpFontSz, C'160,160,160');
   MkLbl(PFX+"SVAL","...",     InpX+68, InpY+PNL_H-20, InpFontSz, InpNeutClr);
}

//+------------------------------------------------------------------+
color SigColor(const string &s)
{
   if(s=="▲ BUY")  return InpBuyClr;
   if(s=="▼ SELL") return InpSellClr;
   return InpNeutClr;
}

string TFStr(ENUM_TIMEFRAMES tf)
{
   switch(tf)
   {
      case PERIOD_M1:  return "M1";   case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";  case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";   case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";   case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN";   default:         return "??";
   }
}

void MkRect(string n, int x, int y, int w, int h, color bg, color brd)
{
   ObjectCreate(0,n,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,  x); ObjectSetInteger(0,n,OBJPROP_YDISTANCE,  y);
   ObjectSetInteger(0,n,OBJPROP_XSIZE,      w); ObjectSetInteger(0,n,OBJPROP_YSIZE,      h);
   ObjectSetInteger(0,n,OBJPROP_BGCOLOR,   bg); ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,brd);
   ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_BACK,false); ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
}

void MkLbl(string n, string txt, int x, int y, int fsz, color clr)
{
   if(ObjectFind(0,n)<0) ObjectCreate(0,n,OBJ_LABEL,0,0,0);
   ObjectSetString(0, n,OBJPROP_TEXT,     txt);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x); ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE, fsz);
   ObjectSetString(0, n,OBJPROP_FONT,     "Courier New");
   ObjectSetInteger(0,n,OBJPROP_COLOR,    clr);
   ObjectSetInteger(0,n,OBJPROP_CORNER,   CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_ANCHOR,   ANCHOR_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_BACK,false); ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
}

void SetLbl(string n, string txt, color clr)
{ ObjectSetString(0,n,OBJPROP_TEXT,txt); ObjectSetInteger(0,n,OBJPROP_COLOR,clr); }
//+------------------------------------------------------------------+
