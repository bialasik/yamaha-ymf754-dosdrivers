@echo off
echo Interactive shell started>>C:\YMF754DS\YMSHELL.TXT
set YMSESSION=W98
set PATH=%PATH%;C:\YMF754DS
echo Testing standard YMPCI /AUTO. No automatic fallback.
call C:\YMF754DS\YMSTART.BAT
if exist C:\YMF754DS\YMREADY.TAG goto active
echo AUTO failed>>C:\YMF754DS\YMSHELL.TXT
echo For the Tecra 8200 profile type YMSTART /TECRA
echo Type EXIT to return to Windows.
goto end
:active
echo AUTO succeeded. Reboot before Windows.
:end
