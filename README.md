# Example Voting App - Cloud Computing

![Docker](https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.11-3776AB?logo=python&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-18-339933?logo=nodedotjs&logoColor=white)
![.NET](https://img.shields.io/badge/.NET-7.0-512BD4?logo=dotnet&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15-4169E1?logo=postgresql&logoColor=white)
![Redis](https://img.shields.io/badge/Redis-Alpine-DC382D?logo=redis&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-009639?logo=nginx&logoColor=white)
![License](https://img.shields.io/badge/License-Apache%202.0-blue)

Proyek Tugas Besar mata kuliah **Cloud Computing** oleh Kelompok 2, Program Studi S1 Ilmu Komputer, FMIPA, Universitas Lampung, semester ganjil 2026/2027.

Aplikasi ini merupakan pengembangan dari [Docker Samples - Example Voting App](https://github.com/dockersamples/example-voting-app), sebuah aplikasi voting terdistribusi yang menjalankan beberapa layanan dalam container. Pengguna dapat memilih **Cats** atau **Dogs**, kemudian melihat perubahan hasil voting secara real-time. Proyek ini juga dilengkapi halaman profil kelompok yang dijalankan menggunakan Nginx.

## Fitur Utama

- Voting dua pilihan (Cats atau Dogs) melalui antarmuka web berbasis Flask.
- Pemrosesan suara secara asinkron melalui antrean Redis dan worker .NET.
- Penyimpanan pilihan pengguna secara persisten menggunakan PostgreSQL dan Docker volume.
- Visualisasi hasil voting secara real-time melalui Node.js dan Socket.IO.
- Halaman profil Kelompok 2 yang berisi informasi anggota, alur aplikasi, dan tautan menuju halaman voting serta hasil.
- Orkestrasi enam layanan menggunakan Docker Compose, dengan health check pada `vote`, `redis`, dan `db`.
- Skrip pendukung backup database serta pengumpulan bukti monitoring untuk kebutuhan praktikum.

## Arsitektur Sistem

![Diagram arsitektur aplikasi voting](docs/Arsitektur_Voting.png)

Aplikasi voting terdiri atas lima layanan inti. Layanan keenam, `web-kelompok`, merupakan halaman profil independen yang tidak ikut memproses suara.

### Komponen dan Teknologi

| Service | Teknologi | Fungsi | Port host |
| --- | --- | --- | --- |
| `vote` | Python 3.11, Flask | Menerima pilihan pengguna dan mengirimkan pesan ke Redis | `8080` |
| `redis` | Redis (Alpine) | Menampung antrean suara sementara | Internal `6379` |
| `worker` | C#, .NET 7 | Mengambil suara dari Redis dan menyimpannya ke PostgreSQL | Tidak dipublikasikan |
| `db` | PostgreSQL 15 (Alpine) | Menyimpan data pilihan pada tabel `votes` | Internal `5432` |
| `result` | Node.js 18, Express, AngularJS, Socket.IO | Menghitung dan menampilkan hasil voting | `8081` |
| `web-kelompok` | HTML, CSS, JavaScript, Nginx | Menyajikan halaman profil dan informasi kelompok | `8090` |

### Alur Kerja Aplikasi

1. Pengguna membuka halaman voting dan memilih Cats atau Dogs.
2. Flask membaca atau membuat identitas browser melalui cookie `voter_id`, kemudian memasukkan pesan JSON ke antrean Redis bernama `votes` menggunakan `RPUSH`.
3. Worker .NET mengambil pesan dari antrean menggunakan `LPOP` dan memproses data suara.
4. PostgreSQL menyimpan pilihan baru atau memperbarui pilihan sebelumnya jika identitas browser sudah terdaftar.
5. Layanan `result` membaca jumlah suara dari PostgreSQL sekitar setiap satu detik dan mengirimkan hasilnya ke browser melalui Socket.IO.

Satu identitas browser memiliki satu pilihan aktif. Mengganti pilihan dari browser yang sama memperbarui suara sebelumnya, bukan menambah jumlah pemilih unik.

### Docker Network dan Storage

- `front-tier`: menghubungkan layanan web `vote`, `result`, dan `web-kelompok`.
- `back-tier`: menghubungkan `vote`, `result`, `redis`, `worker`, dan `db`.
- `db-data`: named volume yang menyimpan data PostgreSQL agar tetap tersedia ketika container dihentikan atau dibuat ulang tanpa menghapus volume.
- `seed`: layanan tambahan opsional dengan profile `seed`, bukan bagian dari enam layanan default.

## Cara Menjalankan Project

### Prasyarat

- [Docker Desktop](https://docs.docker.com/get-started/get-docker/) untuk Windows/macOS, atau Docker Engine dengan Docker Compose untuk Linux.
- Docker Engine dalam keadaan aktif; gunakan Linux containers pada Windows.
- Koneksi internet saat build pertama untuk mengunduh image dan dependensi.

Tidak perlu memasang Python, Node.js, .NET SDK, Redis, maupun PostgreSQL secara terpisah pada host karena semua layanan berjalan di dalam container.

### Instalasi dan Eksekusi

1. Clone repository ini melalui menu **Code** di GitHub, atau unduh ZIP dan ekstrak.
2. Buka terminal di direktori utama yang memuat `docker-compose.yml`.
3. Jalankan perintah berikut:

   ```bash
   docker compose up -d --build
   ```

4. Periksa status layanan:

   ```bash
   docker compose ps
   ```

   Pastikan keenam layanan utama berjalan dan layanan yang memiliki health check menunjukkan kondisi sehat.

Pengguna Windows juga dapat menjalankan `JALANKAN.cmd` setelah Docker Desktop aktif.

### Akses Aplikasi

| Halaman | URL |
| --- | --- |
| Voting Cats vs Dogs | [http://localhost:8080](http://localhost:8080) |
| Hasil voting | [http://localhost:8081](http://localhost:8081) |
| Profil Kelompok 2 | [http://localhost:8090](http://localhost:8090) |

Gunakan browser atau profil browser yang berbeda untuk mensimulasikan beberapa pemilih. Port `9229` merupakan port debugger Node.js yang dipublikasikan hanya pada loopback host (`127.0.0.1`).

## Struktur Project

```text
example-voting-app/
├── vote/                      # Frontend voting berbasis Flask
│   ├── app.py
│   ├── templates/
│   ├── static/
│   ├── requirements.txt
│   └── Dockerfile
├── result/                    # Dashboard hasil voting
│   ├── server.js
│   ├── views/
│   ├── package.json
│   └── Dockerfile
├── worker/                    # Pemrosesan suara menggunakan .NET
│   ├── Program.cs
│   ├── Worker.csproj
│   └── Dockerfile
├── web-kelompok/              # Profil Kelompok 2
│   ├── index.html
│   └── Dockerfile
├── healthchecks/              # Health check Redis dan PostgreSQL
├── seed-data/                 # Generator data voting opsional
├── scripts/                   # Skrip backup dan pengumpulan bukti
├── backups/                   # Direktori backup
├── evidence/                  # Direktori bukti pengujian
├── docs/                      # Diagram dan panduan percobaan
├── k8s-specifications/        # Manifest Kubernetes bawaan
├── docker-compose.yml         # Konfigurasi utama enam layanan
├── docker-compose.images.yml  # Konfigurasi image bawaan
├── docker-stack.yml           # Konfigurasi Docker Swarm bawaan
├── JALANKAN.cmd               # Menjalankan proyek di Windows
├── BERHENTI.cmd               # Menghentikan proyek di Windows
├── README-TUGAS-CC.md         # Panduan teknis tugas
├── README.md
└── LICENSE
```

## Database

Worker membuat tabel `votes` secara otomatis jika belum tersedia.

| Kolom | Tipe data | Keterangan |
| --- | --- | --- |
| `id` | `VARCHAR(255)` | Identitas browser, `NOT NULL`, `UNIQUE` |
| `vote` | `VARCHAR(255)` | Pilihan pengguna, `NOT NULL` (nilai normal `a` atau `b`) |

Data disimpan pada volume `db-data`. Redis hanya digunakan sebagai antrean sementara, bukan sebagai penyimpanan utama hasil voting.

## Praktikum Cloud Computing

Proyek ini digunakan untuk mempelajari komunikasi antarlayanan, simulasi gangguan container, monitoring resource, pengelolaan data persisten, serta backup database.

| Aktivitas | Perintah |
| --- | --- |
| Memeriksa seluruh container | `docker compose ps --all` |
| Monitoring penggunaan resource | `docker stats --no-stream` |
| Melihat log worker | `docker compose logs --tail 20 worker` |
| Simulasi worker berhenti | `docker compose stop worker` |
| Menjalankan kembali worker | `docker compose start worker` |
| Melihat panjang antrean | `docker compose exec redis redis-cli LLEN votes` |
| Menghitung jumlah suara per pilihan | `docker compose exec db psql -U postgres -d postgres -c "SELECT vote, COUNT(*) FROM votes GROUP BY vote;"` |
| Menghentikan sementara seluruh layanan | `docker compose stop` |
| Mengaktifkan kembali layanan | `docker compose up -d` |

Simulasi gangguan Redis dan PostgreSQL dilakukan secara terpisah. Periksa kondisi seluruh layanan dan pulihkan sistem sebelum melanjutkan percobaan berikutnya. Lihat [Panduan Percobaan](docs/PANDUAN-PERCOBAAN.md) untuk prosedur lengkap.

### Backup Database

```bash
docker compose exec -T db pg_dump -U postgres -d postgres --file /tmp/backup-cc.sql
docker compose cp db:/tmp/backup-cc.sql backup.sql
```

Perintah di atas menghasilkan `backup.sql` setelah berhasil dieksekusi. Alternatifnya, jalankan `scripts/backup-db.ps1` di PowerShell atau `bash scripts/backup-db.sh` di Linux/macOS/WSL.

> Hindari `docker compose down -v` jika data voting masih dibutuhkan karena opsi `-v` menghapus volume database.

## Dokumentasi

- [Panduan tugas Cloud Computing](README-TUGAS-CC.md)
- [Penjelasan arsitektur sistem](docs/ARSITEKTUR.md)
- [Diagram arsitektur yang dapat diedit (.drawio)](https://drive.google.com/file/d/1fVf3sR_rOsAxh2OWvC2Zgr7fANmtUHNv/view?usp=sharing)
- [Panduan simulasi gangguan, monitoring dan backup](docs/PANDUAN-PERCOBAAN.md)

## Batasan Sistem

Aplikasi ini dirancang sebagai contoh pembelajaran container dan sistem terdistribusi, bukan sistem pemungutan suara resmi. Identitas pemilih berbasis cookie browser dan tidak menggunakan autentikasi identitas pengguna. Antrean Redis tidak memiliki konfigurasi persistensi eksplisit pada Compose, sehingga suara yang belum tersimpan dapat hilang pada skenario gangguan tertentu. Mekanisme worker juga belum menjamin pemrosesan ulang semua pesan ketika penulisan ke database gagal.

Konfigurasi bawaan masih menggunakan kredensial database contoh dan mode pengembangan; jangan gunakan langsung untuk deployment publik tanpa penyesuaian keamanan. Manifest Kubernetes dan Docker Swarm merupakan konfigurasi bawaan upstream, sedangkan panduan proyek kelompok ini berfokus pada Docker Compose.

## Anggota Kelompok

**Kelompok 2 - Cloud Computing**  
S1 Ilmu Komputer, FMIPA, Universitas Lampung

| No. | Nama |
| --- | --- |
| 1 | Putri Maharani |
| 2 | Reggy Desvita Kamal |
| 3 | Ikbal Feri Amanda |
| 4 | Arkhan Al-Hakim Larabe |

## Sumber dan Lisensi

Proyek ini diadaptasi dari [Docker Samples - Example Voting App](https://github.com/dockersamples/example-voting-app) untuk kebutuhan Tugas Besar Cloud Computing. Pengembangan kelompok mencakup penambahan web profil, penyesuaian konfigurasi Compose, serta dokumentasi dan skrip pendukung praktikum.

Proyek sumber menggunakan [Apache License 2.0](LICENSE). Atribusi kepada Docker Samples dan berkas lisensi asli dipertahankan.
