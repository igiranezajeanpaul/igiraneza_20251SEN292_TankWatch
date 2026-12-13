@echo off
REM Name: Igiraneza Jean Paul
REM Student ID: 20251SEN292
REM Group: mon
REM Project: TankWatch (vehicle fuel theft detection)
cd /d "%~dp0ctl"
set /p PW=Password for igiraneza_admin: 
set CONN=igiraneza_admin/%PW%@//localhost:1521/mon_20251sen292_igiraneza_t_db
for %%T in (stg_readings stg_vehicles stg_tank_readings stg_refuels stg_simulated_events) do sqlldr userid=%CONN% control=%%T.ctl log=..\..\..\screenshots\sqlldr_%%T.log bad=%TEMP%\%%T.bad
pause
