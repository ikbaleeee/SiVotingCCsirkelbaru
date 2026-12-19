# Arsitektur aplikasi voting

![Lima layanan dan arah aliran data](Arsitektur_Voting.png)

Diagram ini mengikuti `docker-compose.yml`, `vote/app.py`, `worker/Program.cs`, dan `result/server.js` dalam proyek. File `.drawio` dapat dibuka dan diedit di [diagrams.net](https://app.diagrams.net/). File SVG tersedia untuk gambar vektor.

## Lima kalimat fungsi layanan

1. **vote** menyediakan halaman berbasis Python/Flask untuk menerima pilihan pengguna dan mengirimkannya ke antrean Redis.
2. **redis** menampung suara sementara dalam antrean bernama `votes` sampai diambil oleh worker.
3. **worker** memproses suara dari Redis melalui aplikasi .NET, kemudian menambahkan atau memperbarui pilihan pemilih dalam database.
4. **db** menjalankan PostgreSQL 15 untuk menyimpan suara dalam tabel `votes`, dengan data persisten pada volume `db-data`.
5. **result** membaca hasil penghitungan dari database dan menampilkannya kepada pengguna melalui aplikasi Node.js dan Socket.IO.

## Pemetaan layanan

| Layanan | Akses pada laptop | Jaringan Compose |
| --- | --- | --- |
| vote | localhost:8080 menuju port container 80 | front-tier, back-tier |
| redis | Port internal 6379, tidak dipublikasikan ke laptop | back-tier |
| worker | Tidak menyediakan halaman web | back-tier |
| db | Port internal 5432, tidak dipublikasikan ke laptop | back-tier |
| result | localhost:8081 menuju port container 80 | front-tier, back-tier |
| web-kelompok | localhost:8090 menuju port container 80 | front-tier |

`web-kelompok` merupakan tambahan untuk Bagian 4. Nginx menyajikan halaman profil secara statis; layanan ini tidak menerima atau memproses data suara. Lima layanan inti tetap sama seperti diagram Bagian 1. Browser adalah pengguna layanan, bukan container keenam.

## Cara suara diproses

Flask memasukkan pesan JSON berisi `voter_id` dan `vote` ke Redis menggunakan `RPUSH`. Worker mengambil pesan dengan `LPOP`, lalu menulisnya ke tabel `votes`. Identitas browser baru menghasilkan catatan baru, sedangkan pilihan baru dari identitas yang sama memperbarui catatan sebelumnya. Oleh sebab itu, mengganti pilihan dari browser yang sama tidak menambah jumlah pemilih unik.

Result menjalankan query penghitungan pilihan ke PostgreSQL sekitar setiap satu detik, lalu mengirim hasil ke browser melalui Socket.IO. Panah `db` ke `result` pada diagram menunjukkan aliran hasil query; permintaan query dibuat oleh layanan result.

## Batasan yang relevan untuk percobaan

- Identitas berasal dari cookie browser; aplikasi tidak memverifikasi identitas orang.
- Redis merupakan penampung sementara. Compose ini tidak menetapkan konfigurasi persistensi Redis secara eksplisit.
- Worker mengambil pesan sebelum penulisan database selesai. Gangguan pada waktu itu dapat menyebabkan pesan yang sudah diambil tidak tersimpan; jangan menganggap semua skenario gangguan bebas kehilangan suara.
- Pemeriksaan kesehatan dan ketergantungan startup tidak menggantikan mekanisme pemulihan koneksi aplikasi.
- `seed` adalah layanan opsional berprofil `seed`. Perintah startup biasa menjalankan enam layanan utama termasuk web kelompok, tanpa seeder.
- Port `9229` pada result merupakan debugger lokal bawaan dan dibatasi ke `127.0.0.1`.

Sumber konfigurasi dan perilaku: berkas kode di atas dari arsip proyek yang diberikan, serta [dokumentasi Docker mengenai urutan startup](https://docs.docker.com/compose/how-tos/startup-order/).
