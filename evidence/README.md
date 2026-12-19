# Bukti dari laptop kelompok

Folder ini belum berisi hasil percobaan. Simpan screenshot dan catatan yang benar-benar diambil setelah Docker berjalan.

Bukti yang diperlukan sesuai brief:

- Diagram arsitektur lima layanan dengan arah aliran data.
- Percobaan stop dan pemulihan worker, db, serta redis, satu per satu.
- `docker stats --no-stream` saat sepi dan saat sedang ramai.
- Potongan log worker 5-10 baris.
- File backup.sql: nama/ukuran file dan potongan `CREATE TABLE public.votes`.
- `docker compose ps` menunjukkan enam layanan berjalan.
- Halaman web kelompok pada localhost:8090.

Snapshot teks dari `scripts/kumpulkan-bukti.ps1` merupakan catatan pendukung dan tidak menggantikan screenshot. Error/exit code nonzero adalah hasil pengamatan, bukan bukti perintah berhasil.
