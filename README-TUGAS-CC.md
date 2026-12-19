# Proyek Voting - Tugas Besar Cloud Computing

Paket ini berisi proyek Example Voting App dari Docker Samples, ditambah halaman profil kelompok pada container Nginx. Jalankan menggunakan Docker Compose di laptop.

## Mulai di Windows

1. Pasang **Docker Desktop** dari <https://docs.docker.com/get-started/get-docker/>. Jika diminta, ikuti pengaturan WSL 2. Gunakan mode **Linux containers**.
2. Buka Docker Desktop dan tunggu sampai engine berjalan.
3. Ekstrak ZIP. Masuk ke folder `example-voting-app`, yaitu folder yang memiliki `docker-compose.yml`.
4. Klik dua kali **JALANKAN.cmd**, atau buka Command Prompt/Terminal di folder tersebut dan jalankan:

```console
docker compose up -d --build
docker compose ps
```

Build pertama perlu mengunduh image/dependensi dan bisa memakan waktu. Perintah berhasil ketika enam layanan berjalan: `vote`, `redis`, `worker`, `db`, `result`, dan `web-kelompok`.

| Halaman | Alamat |
| --- | --- |
| Voting Cats atau Dogs | <http://localhost:8080> |
| Hasil voting | <http://localhost:8081> |
| Profil kelompok | <http://localhost:8090> |

Coba pilih Cats atau Dogs, lalu buka hasil. Satu identitas browser menyimpan satu pilihan aktif; mengganti pilihan memperbarui suara yang sama. Gunakan browser/profil berbeda jika ingin mencoba beberapa pemilih.

## Isi identitas kelompok

Edit `web-kelompok/index.html`: ganti `[Nomor]`, `[Nama Anggota 1]` sampai `[Nama Anggota 5]`, serta `[Isi NPM]`. Jika anggota hanya empat orang, hapus kartu anggota kelima. Hapus juga paragraf `edit-note` setelah identitas diisi.

Kemudian bangun ulang web kelompok:

```console
docker compose up -d --build web-kelompok
```

## Perintah yang dipakai saat tugas

```console
# Lihat semua status, termasuk layanan yang dihentikan
docker compose ps --all

# Simulasi worker; lakukan db dan redis secara terpisah
docker compose stop worker
# Coba vote dan amati hasil, lalu pulihkan
docker compose start worker
docker compose up -d

# Pemakaian sumber daya; ambil saat sepi dan saat sedang ramai
docker stats --no-stream

# Log worker
docker compose logs --tail 20 worker
```

Mulai setiap percobaan setelah semua layanan pulih. `depends_on` membantu urutan startup, tetapi bukan jaminan semua layanan otomatis pulih ketika dependensinya berhenti. Setelah percobaan `db`, periksa juga `worker` dan `result`.

### Backup database tanpa masalah encoding PowerShell lama

Perintah berikut bisa dipakai di **Command Prompt atau PowerShell**. Periksa bahwa setiap perintah berhasil sebelum lanjut:

```console
docker compose exec -T db pg_dump -U postgres -d postgres --file /tmp/backup-cc.sql
docker compose cp db:/tmp/backup-cc.sql backup.sql
```

Buka `backup.sql`, cari `CREATE TABLE public.votes`, dan ambil screenshot nama file, ukuran file, serta isinya. File tersebut baru ada setelah perintah benar-benar dijalankan; paket ini tidak menyertakan backup rekaan.

Skrip opsional berikut memeriksa hasil dan mempertahankan backup lama bila pembuatan backup baru gagal:

```powershell
.\scripts\backup-db.ps1
```

Di Linux/macOS/WSL:

```bash
bash scripts/backup-db.sh
```

Jika Windows menolak menjalankan `.ps1`, gunakan dua perintah Docker manual di atas. Tidak perlu mengubah kebijakan PowerShell untuk menjalankan proyek.

### Catatan bukti percobaan (opsional)

```powershell
.\scripts\kumpulkan-bukti.ps1 -Label sepi
.\scripts\kumpulkan-bukti.ps1 -Label ramai
```

Skrip ini hanya membaca kondisi saat dijalankan dan menyimpan status container, `docker stats`, log worker, panjang antrean Redis, dan hitungan suara database ke folder `evidence`. Error pada layanan yang sedang dimatikan dicatat beserta exit code. Skrip ini tidak menghentikan layanan, tidak membuat suara, dan tidak membuat screenshot. Screenshot terminal dan browser tetap diambil sendiri saat percobaan.

## Berhenti dan lanjut lagi

```console
docker compose stop
docker compose up -d
```

Database memakai volume `db-data`. Jangan gunakan `docker compose down -v` jika ingin mempertahankan data voting; opsi `-v` menghapus volume database.

## Jika belum berhasil

| Masalah | Langkah |
| --- | --- |
| `Cannot connect to the Docker daemon` | Buka Docker Desktop, tunggu engine siap, lalu jalankan lagi. |
| `docker` tidak dikenali | Selesaikan instalasi Docker Desktop, tutup terminal, lalu buka terminal baru. |
| `port is already allocated` | Periksa aplikasi yang memakai port 8080, 8081, atau 8090. Ubah angka kiri pemetaan port bila perlu dan sesuaikan link pada web kelompok. |
| `no configuration file provided` | Buka terminal di folder yang berisi `docker-compose.yml`. |
| Container `Exited`/`unhealthy` | Jalankan `docker compose ps --all`, baca `docker compose logs --tail 50`, lalu perbaiki penyebabnya. |
| Build gagal mengunduh | Periksa koneksi internet, lalu jalankan `docker compose up -d --build` lagi. |
| Hasil tidak berubah | Periksa `worker` dan `db`; ingat bahwa satu browser bukan pemilih baru setiap klik. |

## Panduan tambahan

- `MULAI-DI-SINI.txt`: urutan awal paling singkat.
- `docs/PANDUAN-PERCOBAAN.md`: langkah praktik gangguan, monitoring, dan backup.
- `docs/ARSITEKTUR.md`: alur aplikasi dan penjelasan layanan.

## Isi dan perubahan paket

- `web-kelompok/index.html`: web profil kelompok responsif dalam satu file HTML; Poppins dimuat dari Google Fonts dengan fallback sistem, tautan voting dan hasil mengikuti host halaman.
- `web-kelompok/Dockerfile`: dua baris sesuai brief, `FROM nginx` dan `COPY index.html /usr/share/nginx/html/index.html`.
- `docker-compose.yml`: menambah `web-kelompok` di port `8090:80`, pada jaringan `front-tier`; memanggil healthcheck Redis melalui `sh` dan PostgreSQL melalui `bash` agar tidak bergantung izin executable setelah ekstraksi ZIP. Script PostgreSQL asli menggunakan sintaks Bash.
- `result/server.js`: menambah impor `path` yang diperlukan oleh route fallback HTML asli.
- `scripts/`: bantuan backup dan pengumpulan catatan bukti, bukan hasil percobaan.
- `evidence/`: tempat menyimpan bukti asli setelah dijalankan.

Versi/runtime aplikasi utama dipertahankan dari ZIP sumber (Python/Flask, .NET 7, Node.js 18, Redis, PostgreSQL 15). `seed` adalah layanan tambahan opsional dengan profile `seed`, tidak ikut berjalan pada perintah normal, dan tidak dihitung sebagai enam layanan tugas. Berkas Swarm/Kubernetes bawaan tetap disertakan sebagai bagian proyek awal; tugas ini memakai `docker-compose.yml`.

### Status verifikasi

Konfigurasi YAML, jumlah enam layanan default, jalur build, sintaks JavaScript, serta struktur HTML diperiksa secara statis. Tampilan web belum diverifikasi di browser karena binary browser tidak tersedia pada lingkungan penyusunan. Docker Engine dan .NET SDK tidak tersedia pada lingkungan penyusunan paket, sehingga build image dan eksekusi enam container **belum diuji**. Pengujian nyata dilakukan melalui langkah menjalankan proyek di atas. Tidak ada hasil `docker stats`, log Docker, backup SQL, atau screenshot Docker buatan yang diklaim sebagai hasil eksekusi.

### Sumber dan lisensi

Proyek awal: **Docker Samples, Example Voting App**, <https://github.com/dockersamples/example-voting-app>. Sumber yang dipakai adalah ZIP yang dilampirkan untuk tugas. Berkas `LICENSE` asli (Apache License 2.0) dan atribusi bawaan dipertahankan. Berkas bawaan yang berubah memiliki komentar penanda modifikasi bertanggal 2026-12-09. Tambahan dibuat untuk ketentuan Tugas Besar Cloud Computing FMIPA Universitas Lampung, Ganjil 2026/2027.
