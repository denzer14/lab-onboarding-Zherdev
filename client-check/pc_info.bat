@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion

REM Практическая работа 8. Аудит и анализ клиентского компьютера.
set "REPORT=%~dp0pc_report.txt"
set "APPS_LIST=%TEMP%\pc_apps_list.txt"
set "MATCH_LIST=%TEMP%\pc_matches.txt"
set "BASE_CHECKED=5"
set "BASE_MISSING=0"
set "os="
set "osv="
set "cpu="

> "%REPORT%" echo.
call :log "============================================================"
call :log "Аудит клиентского компьютера"
call :log "Дата и время формирования: %DATE% %TIME%"
call :log "============================================================"

call :log ""
call :log "[1] Операционная система"
for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Caption"`) do if not defined os set "os=%%V"
for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Version"`) do if not defined osv set "osv=%%V"
if defined os (call :log "Название: %os%") else (call :log "Название: данные получить не удалось")
if defined osv (call :log "Версия: %osv%") else (call :log "Версия: данные получить не удалось")

call :log ""
call :log "[2] Процессор"
for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "(Get-CimInstance Win32_Processor).Name -replace '\(','[' -replace '\)',']'"`) do if not defined cpu set "cpu=%%V"
if defined cpu (call :log "Процессор: %cpu%") else (call :log "Процессор: данные получить не удалось")

call :log ""
call :log "[3] Оперативная память"
for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "$x=Get-CimInstance Win32_OperatingSystem; [int][Math]::Round($x.TotalVisibleMemorySize/1048576); [int][Math]::Round($x.FreePhysicalMemory/1048576)"`) do (
  if not defined mem_total (set "mem_total=%%V") else if not defined mem_free set "mem_free=%%V"
)
if defined mem_total (call :log "Всего памяти: %mem_total% ГБ") else (call :log "Всего памяти: данные получить не удалось")
if defined mem_free (call :log "Свободно памяти: %mem_free% ГБ") else (call :log "Свободно памяти: данные получить не удалось")

call :log ""
call :log "[4] Диск C:"
for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "$x=Get-CimInstance Win32_LogicalDisk|Where-Object{$_.DeviceID -eq 'C:'}; [int][Math]::Round($x.Size/1073741824); [int][Math]::Round($x.FreeSpace/1073741824)"`) do (
  if not defined disk_total (set "disk_total=%%V") else if not defined disk_free set "disk_free=%%V"
)
if defined disk_total (call :log "Размер диска C:: %disk_total% ГБ") else (call :log "Размер диска C:: данные получить не удалось")
if defined disk_free (call :log "Свободно на диске C:: %disk_free% ГБ") else (call :log "Свободно на диске C:: данные получить не удалось")

call :log ""
call :log "[5] Установленные программы"
call :log "Идёт опрос реестра..."
powershell -NoProfile -Command "Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue|Where-Object {$_.DisplayName}|Select-Object -ExpandProperty DisplayName|Sort-Object -Unique" > "%APPS_LIST%"
for /f "usebackq delims=" %%P in ("%APPS_LIST%") do (
  echo %%P
  echo %%P>>"%REPORT%"
)
for /f %%N in ('find /c /v "" ^< "%APPS_LIST%"') do set "APP_COUNT=%%N"
if not defined APP_COUNT (call :log "Список установленных программ получить не удалось") else if "%APP_COUNT%"=="0" (call :log "Установленные программы не найдены")

call :log ""
call :log "[6] Рекомендации: базовое офисное ПО"
call :log "Базовый набор выбран с учётом типового офиса."
call :check_missing office "офисный пакет" "Office LibreOffice OpenOffice МойОфис" "Не обнаружен офисный пакет. Рекомендуется LibreOffice или Microsoft 365."
call :check_missing browser "браузер" "Chrome Firefox Edge Яндекс" "Не обнаружен браузер. Рекомендуется Chromium или Firefox."
call :check_missing pdf "PDF-программа" "Acrobat Foxit SumatraPDF" "Не обнаружена PDF-программа. Рекомендуется Acrobat Reader или SumatraPDF."
call :check_missing archive "архиватор" "7-Zip WinRAR WinZip" "Не обнаружен архиватор. Для вложений рекомендуется 7-Zip или WinRAR."
call :check_missing antivirus "антивирус" "Defender Kaspersky ESET Dr.Web" "Антивирус не обнаружен или требует проверки корпоративной политики."

call :log ""
call :log "[7] Рекомендации: ПО вне базового набора"
call :log "Вывод является рекомендацией к проверке, а не указанием к удалению."
call :check_excess "Игровое ПО и платформы" "Steam Epic Games GOG Origin Ubisoft Battle.net Riot game gaming"
call :check_excess "Торрент-клиенты" "torrent uTorrent BitTorrent qBittorrent Vuze"
call :check_excess "Личные мессенджеры" "Discord Telegram WhatsApp Viber Skype"
call :check_excess "Развлечения и оформление" "Wallpaper Engine OBS Soundpad"

call :log ""
call :log "============================================================"
call :log "Итог: проверено категорий базового ПО: %BASE_CHECKED%"
call :log "Рекомендаций выдано: %BASE_MISSING%"
call :log "Отчёт сохранён: %REPORT%"
call :log "============================================================"

del /f /q "%APPS_LIST%" "%MATCH_LIST%" >nul 2>&1
pause
exit /b

:powershell_value
set "TARGET=%~1"
set "LABEL=%~2"
set "QUERY=%~3"
for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "%QUERY%"`) do if not defined %TARGET% set "%TARGET%=%%V"
exit /b

:check_missing
set "FOUND="
for %%K in (%~3) do (
  if not defined FOUND (
    findstr /I /C:"%%~K" "%APPS_LIST%" >nul 2>&1
    if not errorlevel 1 set "FOUND=%%~K"
  )
)
if defined FOUND (
  call :log "Выполнено - %~2: найдено %FOUND%."
) else (
  call :log "Не выполнено - %~4"
  set /a BASE_MISSING+=1
)
exit /b

:check_excess
set "COUNT="
type nul > "%MATCH_LIST%"
for %%K in (%~2) do findstr /I /C:"%%~K" "%APPS_LIST%" >>"%MATCH_LIST%" 2>nul
sort "%MATCH_LIST%" /O "%MATCH_LIST%"
for /f "usebackq delims=" %%P in ("%MATCH_LIST%") do if not "%%P"=="" set "COUNT=1"
if defined COUNT (
  call :log "%~1: требуется проверка."
  set /a BASE_MISSING+=1
) else (
  call :log "%~1: не обнаружено."
)
exit /b

:log
set "MSG=%~1"
if not defined MSG (echo(&echo.>>"%REPORT%") else ((echo %MSG%) & (echo %MSG%>>"%REPORT%"))
exit /b
