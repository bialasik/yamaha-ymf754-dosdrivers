@echo off
C:\YMF754DS\YMFON.COM /OFF>C:\YMF754DS\YMRET.TXT
if errorlevel 1 goto failed
C:\YMF754DS\YMFDIAG.COM /R
echo Automatic EXIT cleanup>>C:\YMF754DS\YMRET.TXT
type C:\YMF754DS\YMRET.TXT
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
