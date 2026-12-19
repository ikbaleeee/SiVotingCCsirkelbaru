@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"
if errorlevel 1 goto folder_error

echo PROYEK VOTING - CLOUD COMPUTING
echo.
where docker >nul 2>&1
if errorlevel 1 goto docker_missing
docker compose version >nul 2>&1
if errorlevel 1 goto compose_missing
docker info >nul 2>&1
if errorlevel 1 goto engine_not_ready

echo Memeriksa konfigurasi proyek...
docker compose config --quiet
if errorlevel 1 goto config_error

echo Membangun image dan menjalankan layanan. Build pertama perlu internet.
echo Tunggu sampai proses selesai. Pesan proses ditampilkan di bawah.
docker compose up -d --build --wait --wait-timeout 180
if errorlevel 1 goto startup_error

docker compose ps
if errorlevel 1 goto startup_error
echo.
echo Docker Compose selesai. Coba kirim suara dan periksa hasilnya.
echo Web kelompok : http://localhost:8090
echo Voting       : http://localhost:8080
echo Hasil        : http://localhost:8081
echo.
start "" "http://localhost:8090"
echo Tekan tombol apa saja untuk menutup terminal. Container tetap berjalan.
pause >nul
exit /b 0

:docker_missing
echo Docker belum ditemukan. Instal Docker Desktop, lalu buka kembali file ini.
echo Panduan: README-TUGAS-CC.md
goto failed

:compose_missing
echo Docker Compose belum tersedia. Perbarui atau selesaikan instalasi Docker Desktop.
goto failed

:engine_not_ready
echo Docker Engine belum siap. Buka Docker Desktop, tunggu running, lalu coba lagi.
echo Gunakan mode Linux containers untuk proyek ini.
goto failed

:config_error
echo Konfigurasi belum valid. Periksa pesan di atas dan file docker-compose.yml.
goto failed

:startup_error
echo.
echo Proyek belum siap. Simpan atau screenshot pesan error di atas.
echo Status layanan saat ini:
docker compose ps --all
echo.
echo Periksa README-TUGAS-CC.md untuk panduan masalah umum.
echo Jika opsi --wait tidak dikenali, perbarui Docker Desktop atau gunakan
echo perintah manual: docker compose up -d --build
goto failed

:folder_error
echo Folder proyek tidak dapat dibuka. Ekstrak seluruh ZIP terlebih dahulu.
goto failed

:failed
echo.
echo Tekan tombol apa saja untuk menutup terminal.
pause >nul
exit /b 1
