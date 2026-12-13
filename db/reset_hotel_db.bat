@echo off
rem Hotel JAMJAM - reset the "hotel" DB with db\hotel.sql (structure + demo data)
rem Demo dates follow the day you run it, so run this on the presentation morning.
setlocal

set "SQL=%~dp0hotel.sql"
set "MYSQL="

rem 1) mysql on PATH  2) common MySQL / MariaDB install folders
for /f "delims=" %%m in ('where mysql 2^>nul') do if not defined MYSQL set "MYSQL=%%m"
if not defined MYSQL for /d %%d in ("C:\DevTools\DB\MariaDB" "C:\Program Files\MariaDB*" "C:\Program Files\MySQL\MySQL Server*" "C:\xampp\mysql") do if not defined MYSQL if exist "%%~d\bin\mysql.exe" set "MYSQL=%%~d\bin\mysql.exe"

if not defined MYSQL (
	echo [ERROR] mysql.exe not found.
	echo Add the MySQL/MariaDB bin folder to PATH, or run hotel.sql in HeidiSQL.
	pause
	exit /b 1
)

echo.
echo  Hotel JAMJAM DB reset
echo  - mysql : %MYSQL%
echo  - sql   : %SQL%
echo.
echo  WARNING: all tables in the "hotel" database will be DROPPED and created again.
echo           All reservations/reviews made so far will be lost.
echo.
choice /c YN /m "Continue"
if errorlevel 2 (
	echo Canceled.
	pause
	exit /b 0
)

"%MYSQL%" -uroot -p12345 --default-character-set=utf8mb4 < "%SQL%"
if errorlevel 1 (
	echo.
	echo [ERROR] Failed. Check that MySQL/MariaDB is running and the root password is 12345.
	pause
	exit /b 1
)

echo.
echo Done. Demo data now matches today's date.
pause
