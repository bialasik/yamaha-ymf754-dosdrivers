@echo off
if "%1"=="WIN" goto windows
C:\YMF754DS\YMFDIAG.COM /F
C:\YMF754DS\YMFON.COM /ON>C:\YMF754DS\YMLOG.TXT
if errorlevel 1 goto failed
goto success
:windows
C:\YMF754DS\YMFDIAG.COM /W
C:\YMF754DS\YMFON.COM /WIN>C:\YMF754DS\YMLOG.TXT
if errorlevel 1 goto failed
:success
if "%1"=="WIN" set YMWIN=1
SET BLASTER=A220 I5 D1 T4
goto report
:failed
echo Yamaha setup failed. See C:\YMF754DS\YMLOG.TXT
:report
type C:\YMF754DS\YMLOG.TXT
if "%1"=="WIN" goto savewin
copy C:\YMF754DS\YMLOG.TXT C:\YMF754DS\YMF8.TXT >nul
goto end
:savewin
copy C:\YMF754DS\YMLOG.TXT C:\YMF754DS\YMWIN.TXT >nul
:end
