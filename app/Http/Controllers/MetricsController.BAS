24000 REM @range 24000-24999
24001 REM APP/HTTP/CONTROLLERS/METRICSCONTROLLER.BAS
24002 REM GET /metrics. PROMETHEUS SCRAPES US. WE SCRAPE THE LOG. CIRCLE OF LIFE.
24003 REM LABELS USE THE ROUTE PATTERN, NEVER THE RAW PATH. CARDINALITY IS A CHOICE.
24004 REM PARSING IS SLOW (BASIC), SO WE KEEP A CACHE: EACH SCRAPE ONLY PARSES THE NEW LINES.
24010 DIM MK$(60), MN(60), HB(10), HL(10), TK$(10), CMK$(60), CMN(60), CH(10)
24020 NS = 0 : DR = 0 : HN = 0 : HS = 0 : SK = 0 : LN = 0 : Q$ = CHR$(34)
24030 HL(1) = 5 : HL(2) = 10 : HL(3) = 25 : HL(4) = 50 : HL(5) = 100
24040 HL(6) = 250 : HL(7) = 500 : HL(8) = 1000 : HL(9) = 2500 : HL(10) = 5000
24050 FOR HI = 1 TO 10
24052 HB(HI) = 0
24054 NEXT HI
24060 IF LOGFILE$ = "" THEN 24400
24070 IF CACHEIN$ <> "" THEN GOSUB 24600
24080 OPEN "I", #4, LOGFILE$
24090 REM SKIP THE LINES THE CACHE ALREADY COUNTED. READING IS CHEAP. PARSING IS NOT.
24100 IF LN >= SK THEN 24140
24110 IF EOF(4) THEN CLOSE #4 : GOSUB 24680 : GOTO 24080
24120 LINE INPUT #4, L$ : LN = LN + 1
24130 GOTO 24100
24140 IF EOF(4) THEN CLOSE #4 : GOTO 24360
24150 LINE INPUT #4, L$ : LN = LN + 1
24160 GOSUB 24500
24170 IF LM$ = "" THEN 24140
24180 LB$ = "method=" + Q$ + LM$ + Q$ + ",route=" + Q$ + LR$ + Q$ + ",status=" + Q$ + LS$ + Q$
24190 SF = 0
24200 IF NS = 0 THEN 24240
24210 FOR SI = 1 TO NS
24220 IF MK$(SI) = LB$ THEN SF = SI
24230 NEXT SI
24240 IF SF = 0 AND NS < 60 THEN NS = NS + 1 : MK$(NS) = LB$ : MN(NS) = 0 : SF = NS
24250 IF SF = 0 THEN DR = DR + 1
24260 IF SF > 0 THEN MN(SF) = MN(SF) + 1
24270 HN = HN + 1 : HS = HS + LD
24280 FOR HI = 1 TO 10
24290 IF LD <= HL(HI) THEN HB(HI) = HB(HI) + 1
24300 NEXT HI
24310 GOTO 24140
24360 IF CACHEOUT$ <> "" THEN GOSUB 24700
24400 REM EXPOSITION FORMAT 0.0.4. PLAIN TEXT, LIKE EVERYTHING WORTH READING.
24402 CTYPE$ = "text/plain; version=0.0.4; charset=utf-8" : GOSUB 2100
24404 PRINT #9, "# HELP laravel_basic_build_info Version, interpreter and environment. Always 1, like the first line of a program."
24406 PRINT #9, "# TYPE laravel_basic_build_info gauge"
24408 PRINT #9, "laravel_basic_build_info{version=" + Q$ + APPVERSION$ + Q$ + ",interpreter=" + Q$ + "bwBASIC" + Q$ + ",env=" + Q$ + APPENV$ + Q$ + "} 1"
24410 IF APPSTARTED$ = "" THEN 24420
24411 PRINT #9, "# HELP laravel_basic_start_time_seconds When ./gosubtisan serve said READY, in Unix time."
24412 PRINT #9, "# TYPE laravel_basic_start_time_seconds gauge"
24413 PRINT #9, "laravel_basic_start_time_seconds " + APPSTARTED$
24414 NV = VAL(REQNOW$) - VAL(APPSTARTED$) : GOSUB 24590
24415 PRINT #9, "# HELP laravel_basic_uptime_seconds Seconds since READY. Restarting resets it, like a C64."
24416 PRINT #9, "# TYPE laravel_basic_uptime_seconds gauge"
24417 PRINT #9, "laravel_basic_uptime_seconds " + N$
24420 PRINT #9, "# HELP laravel_basic_http_requests_total Requests served, by method, route pattern and status. Read from the log."
24422 PRINT #9, "# TYPE laravel_basic_http_requests_total counter"
24424 IF NS = 0 THEN 24432
24426 FOR SI = 1 TO NS
24428 NV = MN(SI) : GOSUB 24590 : PRINT #9, "laravel_basic_http_requests_total{" + MK$(SI) + "} " + N$
24430 NEXT SI
24432 PRINT #9, "# HELP laravel_basic_http_request_duration_milliseconds Time from first byte read to log line written. Seconds are for languages with decimals."
24433 PRINT #9, "# TYPE laravel_basic_http_request_duration_milliseconds histogram"
24434 FOR HI = 1 TO 10
24436 NV = HL(HI) : GOSUB 24590 : LE$ = N$
24438 NV = HB(HI) : GOSUB 24590
24440 PRINT #9, "laravel_basic_http_request_duration_milliseconds_bucket{le=" + Q$ + LE$ + Q$ + "} " + N$
24442 NEXT HI
24444 NV = HN : GOSUB 24590 : PRINT #9, "laravel_basic_http_request_duration_milliseconds_bucket{le=" + Q$ + "+Inf" + Q$ + "} " + N$
24446 NV = HS : GOSUB 24590 : PRINT #9, "laravel_basic_http_request_duration_milliseconds_sum " + N$
24448 NV = HN : GOSUB 24590 : PRINT #9, "laravel_basic_http_request_duration_milliseconds_count " + N$
24450 NV = LN : GOSUB 24590
24452 PRINT #9, "# HELP laravel_basic_metrics_log_lines Lines in the request log. Rotate it and we start over."
24454 PRINT #9, "# TYPE laravel_basic_metrics_log_lines gauge"
24456 PRINT #9, "laravel_basic_metrics_log_lines " + N$
24458 GOTO 24800
24500 REM PARSE ONE LOG LINE: [TIME] METHOD TARGET STATUS 45ms ROUTE -> LM$, LS$, LD, LR$
24510 LM$ = "" : NT = 0
24520 P = INSTR(L$, "] ") : IF P = 0 THEN RETURN
24530 R$ = MID$(L$, P + 2)
24540 IF R$ = "" OR NT = 10 THEN 24570
24550 P = INSTR(R$, " ")
24552 IF P = 0 THEN NT = NT + 1 : TK$(NT) = R$ : R$ = "" : GOTO 24540
24554 IF P > 1 THEN NT = NT + 1 : TK$(NT) = LEFT$(R$, P - 1)
24556 R$ = MID$(R$, P + 1)
24558 GOTO 24540
24570 IF NT < 4 THEN RETURN
24572 LS$ = TK$(3) : LD = VAL(TK$(4)) : LR$ = "(unknown)"
24574 IF NT >= 5 THEN LR$ = TK$(5)
24576 LM$ = TK$(1)
24578 RETURN
24590 REM NUMBER TO STRING WITHOUT THE LEADING SPACE STR$ INSISTS ON
24592 N$ = STR$(NV) : IF LEFT$(N$, 1) = " " THEN N$ = MID$(N$, 2)
24594 RETURN
24600 REM LOAD STORAGE/LOGS/METRICS.CACHE. IF ANYTHING LOOKS ODD, START FROM ZERO.
24602 CB = 0 : OPEN "I", #6, CACHEIN$
24604 GOSUB 24660 : IF C$ <> "LBMETRICS1" THEN CB = 1
24606 GOSUB 24660 : CK = VAL(C$)
24608 GOSUB 24660 : CD = VAL(C$)
24610 GOSUB 24660 : CN = VAL(C$)
24612 GOSUB 24660 : CS = VAL(C$)
24614 FOR HI = 1 TO 10
24616 GOSUB 24660 : CH(HI) = VAL(C$)
24618 NEXT HI
24620 GOSUB 24660 : CC = VAL(C$)
24622 IF CC < 0 OR CC > 60 THEN CB = 1 : CC = 0
24624 IF CC = 0 THEN 24632
24626 FOR SI = 1 TO CC
24627 GOSUB 24660 : CMK$(SI) = C$
24628 GOSUB 24660 : CMN(SI) = VAL(C$)
24630 NEXT SI
24632 GOSUB 24660 : IF C$ <> "END" THEN CB = 1
24634 CLOSE #6
24636 IF CB = 1 THEN RETURN
24638 SK = CK : DR = CD : HN = CN : HS = CS : NS = CC
24640 FOR HI = 1 TO 10
24642 HB(HI) = CH(HI)
24644 NEXT HI
24646 IF NS = 0 THEN RETURN
24648 FOR SI = 1 TO NS
24650 MK$(SI) = CMK$(SI) : MN(SI) = CMN(SI)
24652 NEXT SI
24654 RETURN
24660 REM READ ONE CACHE LINE INTO C$. A SHORT FILE IS A BROKEN FILE (CB = 1).
24662 IF EOF(6) THEN CB = 1 : C$ = "" : RETURN
24664 LINE INPUT #6, C$
24666 RETURN
24680 REM THE LOG GOT SHORTER. SOMEONE ROTATED IT. FORGET EVERYTHING, LIKE A RESET BUTTON.
24682 SK = 0 : LN = 0 : NS = 0 : DR = 0 : HN = 0 : HS = 0
24684 FOR HI = 1 TO 10
24686 HB(HI) = 0
24688 NEXT HI
24690 RETURN
24700 REM SAVE THE CACHE. THE NEXT SCRAPE ONLY PARSES WHAT IS NEW.
24702 OPEN "O", #6, CACHEOUT$
24704 PRINT #6, "LBMETRICS1"
24706 NV = LN : GOSUB 24590 : PRINT #6, N$
24708 NV = DR : GOSUB 24590 : PRINT #6, N$
24710 NV = HN : GOSUB 24590 : PRINT #6, N$
24712 NV = HS : GOSUB 24590 : PRINT #6, N$
24714 FOR HI = 1 TO 10
24716 NV = HB(HI) : GOSUB 24590 : PRINT #6, N$
24718 NEXT HI
24720 NV = NS : GOSUB 24590 : PRINT #6, N$
24722 IF NS = 0 THEN 24730
24724 FOR SI = 1 TO NS
24726 PRINT #6, MK$(SI) : NV = MN(SI) : GOSUB 24590 : PRINT #6, N$
24728 NEXT SI
24730 PRINT #6, "END"
24732 CLOSE #6
24734 RETURN
24800 REM SOURCE LINES. THE APP COUNTS ITSELF. NO OTHER FRAMEWORK DOES THIS. NO OTHER FRAMEWORK NEEDS TO.
24810 SL = 0
24820 OPEN "I", #5, "build/APP.BAS"
24830 IF EOF(5) THEN CLOSE #5 : GOTO 24860
24840 LINE INPUT #5, S$ : SL = SL + 1
24850 GOTO 24830
24860 NV = SL : GOSUB 24590
24870 PRINT #9, "# HELP laravel_basic_source_lines Lines in build/APP.BAS, the whole framework plus your app."
24880 PRINT #9, "# TYPE laravel_basic_source_lines gauge"
24890 PRINT #9, "laravel_basic_source_lines " + N$
24900 NV = DR : GOSUB 24590
24910 PRINT #9, "# HELP laravel_basic_metrics_series_dropped_total Log lines that did not fit in 60 series. DIM is forever."
24920 PRINT #9, "# TYPE laravel_basic_metrics_series_dropped_total counter"
24930 PRINT #9, "laravel_basic_metrics_series_dropped_total " + N$
24940 PRINT #9, "# HELP laravel_basic_local_variables Local variables in the codebase. Global scope is a lifestyle."
24950 PRINT #9, "# TYPE laravel_basic_local_variables gauge"
24960 PRINT #9, "laravel_basic_local_variables 0"
24990 RETURN
