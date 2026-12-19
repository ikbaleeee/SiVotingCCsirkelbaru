# Panduan percobaan proyek

Gunakan terminal pada folder yang berisi `docker-compose.yml`. Panduan ini berisi langkah menjalankan percobaan, bukan hasil pengamatan. Ambil hasil dan screenshot dari Docker Desktop di laptop kelompok.

## 1. Pastikan kondisi awal berjalan

Buka Docker Desktop, lalu jalankan:

```console
docker compose up -d --build
docker compose ps --all
```

Pastikan `vote`, `redis`, `worker`, `db`, `result`, dan `web-kelompok` berjalan. `redis`, `db`, dan `vote` memiliki pemeriksaan kesehatan; tunggu sampai healthy bila masih starting. Worker, result, dan web kelompok tidak diberi healthcheck dalam konfigurasi ini.

Buka [voting](http://localhost:8080), [hasil](http://localhost:8081), dan [web kelompok](http://localhost:8090). Kirim satu suara, kemudian cek apakah pilihan muncul pada halaman hasil. Ubah pilihan dari browser yang sama: pilihan aktif seharusnya berpindah, sedangkan jumlah pemilih unik tetap. Untuk mencoba pemilih lain, gunakan browser atau profil berbeda.

Sebelum setiap simulasi, kembalikan sistem ke kondisi ini. Selesaikan pemulihan satu percobaan sebelum memulai percobaan berikutnya.

## 2. Simulasi gangguan satu per satu

### A. Worker berhenti

```console
docker compose stop worker
docker compose ps --all
```

Saat worker berhenti, coba mengirim pilihan lewat browser. Amati halaman hasil dan cek antrean:

```console
docker compose exec -T redis redis-cli LLEN votes
```

Catat apakah formulir masih menerima suara, apakah pilihan pada hasil berubah, dan berapa panjang antrean. Screenshot status worker dan keadaan browser. Redis masih harus berjalan pada percobaan ini.

Pulihkan worker:

```console
docker compose start worker
docker compose ps --all
```

Tunggu pemrosesan, lalu periksa kembali halaman hasil dan panjang antrean. Jika ada layanan lain berhenti, gunakan `docker compose up -d`. Simpan bukti sesudah pulih.

### B. Database berhenti

Mulai setelah seluruh layanan kembali berjalan.

```console
docker compose stop db
docker compose ps --all
```

Coba vote, buka hasil, lalu baca log:

```console
docker compose logs --tail 20 worker result
```

Catat apakah halaman hasil masih menampilkan nilai lama, apakah worker/result berhenti atau mengeluarkan error, dan bagaimana respons voting. Screenshot percobaan database tetap diperlukan meskipun contoh laporan dosen hanya menyediakan kotak gambar untuk worker dan Redis.

Pulihkan database dan layanan aplikasi:

```console
docker compose start db
docker compose up -d
docker compose ps --all
```

Tunggu database healthy. Jika worker/result terlihat berjalan tetapi hasil tetap tidak dapat diperbarui, bangun kembali koneksi kedua aplikasi dengan:

```console
docker compose restart worker result
```

Kirim suara baru dan periksa hasil sebelum beralih ke percobaan Redis. Catat perintah pemulihan yang benar-benar diperlukan pada laptop. Tidak semua error koneksi otomatis hilang hanya dengan menyalakan database.

### C. Redis berhenti

```console
docker compose stop redis
docker compose ps --all
```

Buka halaman voting, kemudian **klik salah satu pilihan**. Membuka halaman tanpa mengirim pilihan belum menguji akses Redis pada kode ini. Catat respons setelah klik, keadaan hasil, dan status worker.

```console
docker compose logs --tail 20 vote worker
```

Pulihkan:

```console
docker compose start redis
docker compose up -d
docker compose ps --all
```

Kirim pilihan lagi dan pastikan hasil kembali berubah. Bila worker masih bermasalah, baca log lalu gunakan `docker compose restart worker`. Simpan screenshot gangguan dan pemulihan.

## 3. Monitoring saat sepi dan ramai

Saat tidak ada aktivitas voting:

```console
docker stats --no-stream
```

Ambil screenshot pertama. Selanjutnya minta anggota lain berganti pilihan dari beberapa browser, lalu jalankan perintah yang sama **ketika aktivitas berlangsung** dan ambil screenshot kedua.

Bandingkan CPU %, pemakaian memori, serta NET I/O dari layanan yang sama. CPU adalah hasil sampling, sehingga klik yang sudah selesai sebelum pengambilan data dapat tidak terlihat. NET I/O merupakan total lalu lintas selama container berjalan; perhatikan selisih dalam interval pengamatan, bukan menyebutnya sebagai kecepatan sesaat. Jangan mengisi angka yang tidak muncul pada terminal.

Opsional, simpan catatan teks pada setiap kondisi menggunakan PowerShell:

```powershell
.\scripts\kumpulkan-bukti.ps1 -Label sepi
.\scripts\kumpulkan-bukti.ps1 -Label ramai
```

Jalankan kedua perintah pada waktunya masing-masing, bukan sekaligus tanpa aktivitas di antaranya. Script ini merekam status saat dipanggil dan **tidak membuat beban voting**. Jika script PowerShell diblokir, gunakan perintah Docker manual dan screenshot terminal.

## 4. Membaca log worker

```console
docker compose logs --tail 20 worker
```

Pilih 5-10 baris yang benar-benar muncul pada terminal. Beberapa teks yang didefinisikan dalam kode `worker/Program.cs` adalah:

| Pesan pada kode | Makna jika ditemukan di log |
| --- | --- |
| Connected to db | Koneksi PostgreSQL berhasil dibuka. |
| Found redis at ... | Nama layanan Redis berhasil diterjemahkan menjadi alamat IP. |
| Connecting to redis | Worker mencoba membuka koneksi Redis. |
| Processing vote for ... | Worker telah mengambil pesan suara untuk diproses. |
| Reconnecting Redis / Reconnecting DB | Worker mencoba membuka kembali koneksi terkait. |

Pesan `Processing vote` dicetak sebelum operasi penyimpanan selesai, sehingga pesan ini sendiri belum membuktikan transaksi berhasil. Bila perlu, verifikasi data aktual:

```console
docker compose exec -T db psql -U postgres -d postgres -c "SELECT vote, COUNT(*) FROM votes GROUP BY vote ORDER BY vote;"
```

## 5. Backup database

Jalankan setelah `db` dan worker sehat serta sudah ada suara percobaan.

**Cara manual yang dapat dipakai pada Command Prompt maupun PowerShell:**

```console
docker compose exec -T db pg_dump -U postgres -d postgres --file /tmp/backup-cc.sql
docker compose cp db:/tmp/backup-cc.sql backup.sql
```

Periksa keberhasilan perintah pertama sebelum menjalankan perintah kedua. Pada penggunaan ulang, simpan salinan backup sebelumnya bila dibutuhkan. Cara ini menulis dump di dalam container lalu menyalin berkasnya, sehingga tidak menggunakan operator redirection teks PowerShell lama.

**Cara melalui script, dengan pemeriksaan kegagalan dan file sementara:**

```powershell
.\scripts\backup-db.ps1
```

Atau pada Linux/macOS/WSL:

```bash
bash scripts/backup-db.sh
```

Lihat ukuran dan isi menggunakan PowerShell:

```powershell
Get-Item .\backup.sql | Select-Object Name, Length
Select-String -Path .\backup.sql -Pattern 'CREATE TABLE public.votes' -Context 0,5
```

Jika memakai Command Prompt, jalankan `dir backup.sql` untuk ukuran dan `notepad backup.sql` untuk isi, lalu cari `CREATE TABLE public.votes`. Ambil screenshot yang memperlihatkan nama file, ukuran, dan definisi tabel. File backup harus hasil `pg_dump` sebenarnya.

Untuk rencana 3-2-1, gunakan data aktif pada volume database di laptop, salinan dump pada flashdisk/SSD eksternal, dan salinan dump di penyimpanan cloud kelompok. Dump pada disk laptop yang sama dengan data aktif belum memberikan pemisahan media fisik. Menyalin ke media eksternal atau cloud dilakukan sendiri; script tidak mengunggah berkas.

## 6. Web kelompok dan bukti enam layanan

Edit identitas dalam `web-kelompok/index.html`, lalu:

```console
docker compose up -d --build web-kelompok
docker compose ps
```

Ambil screenshot terminal yang menunjukkan enam layanan berjalan dan screenshot [localhost:8090](http://localhost:8090). Dockerfile dan konfigurasi Compose yang diminta tugas sudah ada dalam proyek.

## Selesai praktik

Gunakan `BERHENTI.cmd` pada Windows atau `docker compose stop` dari terminal. Untuk mulai lagi, gunakan `JALANKAN.cmd` atau `docker compose up -d`. Volume database tetap tersimpan selama tidak dihapus.

## Acuan

- Brief Tugas Besar Cloud Computing yang dilampirkan, halaman 4-6: tiga simulasi, monitoring, backup, dan web kelompok.
- Kode lokal `docker-compose.yml`, `vote/app.py`, `worker/Program.cs`, dan `result/server.js` untuk perilaku aplikasi.
- [Docker Compose ps](https://docs.docker.com/reference/cli/docker/compose/ps/): opsi `--all` menampilkan container berhenti.
- [Docker stats](https://docs.docker.com/reference/cli/docker/container/stats/): CPU, memori, dan I/O.
- [Docker Compose exec](https://docs.docker.com/reference/cli/docker/compose/exec/) dan [cp](https://docs.docker.com/reference/cli/docker/compose/cp/): eksekusi tanpa TTY dan penyalinan berkas.
- [PostgreSQL 15 pg_dump](https://www.postgresql.org/docs/15/app-pgdump.html): dump database ke berkas SQL.
