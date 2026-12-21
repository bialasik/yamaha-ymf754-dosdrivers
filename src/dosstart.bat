@echo off
if not exist C:\YMF754DS\YMSHELL.BAT goto end
if not exist C:\YMF754DS\YMEXIT.BAT goto end
echo Starting shell>C:\YMF754DS\YMSHELL.TXT
if exist C:\YMF754DS\YMREADY.TAG del C:\YMF754DS\YMREADY.TAG
if exist C:\YMF754DS\YMREADY.TAG goto failed
if exist C:\YMF754DS\YMTECRA.TAG del C:\YMF754DS\YMTECRA.TAG
if exist C:\YMF754DS\YMTECRA.TAG goto failed
C:\WINDOWS\COMMAND.COM /E:1024 /K C:\YMF754DS\YMSHELL.BAT
echo Shell returned>>C:\YMF754DS\YMSHELL.TXT
C:\YMF754DS\YMEXIT.BAT AUTO
:failed
echo Yamaha shell did not initialize. See C:\YMF754DS\YMSHELL.TXT
:end
