@echo off
chcp 65001 >nul
setlocal EnableExtensions

set "REPORT=%~dp0WSM_check_report.txt"
> "%REPORT%" echo.
echo ====================================================
echo Проверка WSM на рабочей станции
echo Время: %DATE% %TIME%
echo ====================================================
>>"%REPORT%" echo ====================================================
>>"%REPORT%" echo Проверка WSM на рабочей станции
>>"%REPORT%" echo Время: %DATE% %TIME%
>>"%REPORT%" echo ====================================================

echo События входов и блокировок (4624/4625):
wevtutil qe Security /q:"*[System[(EventID=4624 or EventID=4625)]]" /c:20 /f:text
wevtutil qe Security /q:"*[System[(EventID=4624 or EventID=4625)]]" /c:20 /f:text >>"%REPORT%" 2>&1

echo События создания учетных записей (4720/4722):
wevtutil qe Security /q:"*[System[(EventID=4720 or EventID=4722)]]" /c:20 /f:text
wevtutil qe Security /q:"*[System[(EventID=4720 or EventID=4722)]]" /c:20 /f:text >>"%REPORT%" 2>&1

echo События запуска процессов (4688):
wevtutil qe Security /q:"*[System[(EventID=4688)]]" /c:20 /f:text
wevtutil qe Security /q:"*[System[(EventID=4688)]]" /c:20 /f:text >>"%REPORT%" 2>&1

echo События новых служб (7045):
wevtutil qe System /q:"*[System[(EventID=7045)]]" /c:20 /f:text
wevtutil qe System /q:"*[System[(EventID=7045)]]" /c:20 /f:text >>"%REPORT%" 2>&1

echo Отчет сохранен: %REPORT%
pause
