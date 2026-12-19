@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"
if errorlevel 1 goto failed
where docker >nul 2>&1
if errorlevel 1 goto failed
echo Menghentikan container proyek voting ini...
docker compose stop
if errorlevel 1 goto failed
echo Selesai. Volume database tetap tersimpan.
echo Klik JALANKAN.cmd untuk menjalankan proyek kembali.
pause
exit /b 0

:failed
echo Gagal menghentikan proyek. Periksa Docker Desktop dan pesan di atas.
pause
exit /b 1
