@echo off
if not "%2"=="" goto usage
if "%1"=="/TECRA" goto tecra
if "%1"=="/tecra" goto tecra
if not "%1"=="" goto usage
if "%YMSESSION%"=="W98" goto session
if not exist YMPCI.COM goto missing
YMPCI.COM /AUTO
goto check
:session
if exist C:\YMF754DS\YMREADY.TAG goto already
C:\YMF754DS\YMPCI.COM /AUTO>C:\YMF754DS\YMAUTO.TXT
:check
if errorlevel 16 goto failed
if errorlevel 15 goto resumed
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
goto success
:irq10
set BLASTER=A220 I10 D1 T4
goto success
:irq9
set BLASTER=A220 I9 D1 T4
goto success
:irq7
set BLASTER=A220 I7 D1 T4
goto success
:irq5
set BLASTER=A220 I5 D1 T4
goto success
:resumed
set BLASTER=A220 I5 D1 T4
if not "%YMSESSION%"=="W98" goto end
echo TECRA>C:\YMF754DS\YMTECRA.TAG
echo AUTO resumed Tecra>>C:\YMF754DS\YMSHELL.TXT
:success
if not "%YMSESSION%"=="W98" goto end
type C:\YMF754DS\YMAUTO.TXT
echo AUTO>C:\YMF754DS\YMREADY.TAG
echo AUTO active>>C:\YMF754DS\YMSHELL.TXT
goto end
:tecra
if "%YMSESSION%"=="W98" goto wintec
if not exist YMFON.COM goto missing
YMFON.COM /ON
if errorlevel 1 goto failed
set BLASTER=A220 I5 D1 T4
goto end
:wintec
if exist C:\YMF754DS\YMREADY.TAG goto already
set YMWIN=
call C:\YMF754DS\YMDOS.BAT WIN
if not "%YMWIN%"=="1" goto end
echo TECRA>C:\YMF754DS\YMREADY.TAG
echo TECRA>C:\YMF754DS\YMTECRA.TAG
echo TECRA active>>C:\YMF754DS\YMSHELL.TXT
goto end
:already
echo Audio already active. Type EXIT before changing modes.
goto end
:usage
echo Usage: YMSTART or YMSTART /TECRA
goto end
:missing
echo Run YMSTART from the directory containing the driver files.
goto end
:failed
if "%YMSESSION%"=="W98" type C:\YMF754DS\YMAUTO.TXT
echo Setup failed. BLASTER unchanged.
:end
