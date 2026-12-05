22000 REM @range 22000-22999
22001 REM APP/HTTP/CONTROLLERS/HELLOCONTROLLER.BAS
22002 REM GET /hello?name=... TRY ?name=<script>alert(1)</script>. GO ON.
22010 QN$ = "name" : GOSUB 2600
22020 IF QV$ = "" THEN QV$ = "World"
22030 K$ = "title" : V$ = "Hello" : GOSUB 3800
22040 K$ = "name" : V$ = QV$ : GOSUB 3800
22050 VIEW$ = "hello" : GOSUB 3700
22060 RETURN
