@echo off
REM Name: Igiraneza Jean Paul
REM Student ID: 20251SEN292
REM Group: mon
REM Project: TankWatch (vehicle fuel theft detection)
cd /d "%~dp0"
set /p PW=Password for igiraneza_admin: 
set CONN=igiraneza_admin/%PW%@//localhost:1521/mon_20251sen292_igiraneza_t_db
for /f "usebackq delims=" %%D in (`sqlplus -s %CONN% @diag_dir.sql`) do set TRC=%%D
echo Trace folder: %TRC%
for /f "delims=" %%F in ('dir /b /od "%TRC%\*TW_ROW*.trc"') do set ROWFILE=%%F
for /f "delims=" %%F in ('dir /b /od "%TRC%\*TW_BULK*.trc"') do set BULKFILE=%%F
echo Transaction A: %ROWFILE%
echo Transaction B: %BULKFILE%
tkprof "%TRC%\%ROWFILE%" tkprof_row_by_row.txt sys=no sort=prsela,exeela,fchela
tkprof "%TRC%\%BULKFILE%" tkprof_bulk.txt sys=no sort=prsela,exeela,fchela
dir tkprof_*.txt
pause
