@echo off
echo Interactive shell started>>C:\YMF754DS\YMSHELL.TXT
set YMWIN=
call C:\YMF754DS\YMDOS.BAT WIN
if not "%YMWIN%"=="1" goto end
echo Ready>C:\YMF754DS\YMREADY.TAG
echo Yamaha active>>C:\YMF754DS\YMSHELL.TXT
echo Type EXIT to restore Yamaha and return to Windows.
:end
