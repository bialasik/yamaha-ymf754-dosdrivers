@echo off
if exist C:\YMF754DS\YMTECRA.TAG goto tecra
if exist C:\YMF754DS\YMREADY.TAG goto portable
echo No audio profile active>C:\YMF754DS\YMRET.TXT
goto back
:portable
echo AUTO active. Reboot before Windows.
goto end
:tecra
C:\YMF754DS\YMFON.COM /OFF>C:\YMF754DS\YMRET.TXT
if errorlevel 1 goto failed
C:\YMF754DS\YMFDIAG.COM /R
del C:\YMF754DS\YMTECRA.TAG
del C:\YMF754DS\YMREADY.TAG
echo Automatic EXIT cleanup>>C:\YMF754DS\YMRET.TXT
type C:\YMF754DS\YMRET.TXT
:back
if not "%1"=="AUTO" goto done
C:\YMF754DS\YMBACK.COM /W98
if errorlevel 1 goto manual
echo EXIT queued>>C:\YMF754DS\YMRET.TXT
:done
exit
:manual
echo Type EXIT at the next prompt.
exit
:failed
type C:\YMF754DS\YMRET.TXT
echo Yamaha restore failed. Save your work and restart the computer.
:end
