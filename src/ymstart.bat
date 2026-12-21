@echo off
if not exist YMPCI.COM goto missing
YMPCI.COM /AUTO
if errorlevel 12 goto failed
if errorlevel 11 goto irq11
if errorlevel 10 goto irq10
if errorlevel 9 goto irq9
if errorlevel 8 goto failed
if errorlevel 7 goto irq7
if errorlevel 6 goto failed
if errorlevel 5 goto irq5
goto failed
:irq11
set BLASTER=A220 I11 D1 T4
goto end
:irq10
set BLASTER=A220 I10 D1 T4
goto end
:irq9
set BLASTER=A220 I9 D1 T4
goto end
:irq7
set BLASTER=A220 I7 D1 T4
goto end
:irq5
set BLASTER=A220 I5 D1 T4
goto end
:missing
echo Run YMSTART from the directory containing YMPCI.COM.
goto end
:failed
echo Setup failed. BLASTER unchanged.
:end
